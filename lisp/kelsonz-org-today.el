;;; kelsonz-org-today.el --- 今日日记入口与 Task 统计  -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; 启动时直接落到今天的 org-roam daily note；daily note 的 header-line
;; 右侧常驻一条全局 task 统计带：
;;
;;     DOING 2   NEXT 3   TODO 7   CANCEL 1   DONE 12
;;
;; 统计的是 agenda 文件里的全部条目，不是「今天」的切片，所以统计带
;; 不需要日期，也不需要「今日」标签。数字为 0 的状态会弱化成背景色。
;;
;; 设计取舍：
;;
;; 1. 不把统计写进文件。统计是「此刻的状态」，写进 .org 会立刻过期，
;;    还会把日记正文顶下去。放在 header-line 里既不占正文，也不会被
;;    导出、搜索或 git diff 看见。
;;
;; 2. 统计只在 daily note 里出现。普通笔记的 header-line 仍然只有
;;    面包屑，避免无关信息分散注意力。
;;
;; 3. 统计是异步补上的。首次打开 daily note 时先显示 blank header，
;;    idle 时再扫 agenda 文件；扫描完成后刷新 header-line。
;;
;; 4. 每个状态胶囊都可点：点开直接生成对应的 Org agenda 视图，列出
;;    这个状态的全部 entry。agenda 里仍然可以用 Org 自己的按键跳转、
;;    filter、clock in，不需要另造一套列表。
;;
;; 5. 颜色全部由主题基座（kelsonz/org-today-*）提供，header-line 在
;;    daily note 里 remap 成和正文一样的底色、无下边框，视觉上和编辑区
;;    连成一片。

;;; Code:

(require 'subr-x)

(declare-function org-agenda "org-agenda" (&optional arg1 arg2))
(defvar org-agenda-custom-commands)

;;; ── 可调参数 ──────────────────────────────────────────────────

(defgroup kelsonz/org-today nil
  "今日日记与 task 统计。"
  :group 'org
  :prefix "kelsonz/org-today-")

(defcustom kelsonz/org-startup-daily t
  "非 nil 时，Emacs 启动后打开今天的 org-roam daily note。
置 nil 则回到启动页（若启用）或 *scratch*。"
  :type 'boolean)

(defcustom kelsonz/org-today-show-stats t
  "非 nil 时，在 daily note 的 header-line 显示 task 统计。"
  :type 'boolean)

(defcustom kelsonz/org-today-states
  '("DOING" "NEXT" "TODO" "CANCEL" "DONE")
  "统计带里展示的 TODO 状态，顺序即显示顺序。
每个状态都统计 agenda 文件里的全部条目。"
  :type '(repeat string))

(defcustom kelsonz/org-today-cache-seconds 20
  "Task 统计的缓存秒数。
同一批 agenda 文件在缓存期内不会重复扫描；保存 Org 文件会立即失效。"
  :type 'integer)

;;; ── Faces ────────────────────────────────────────────────────

(defface kelsonz/org-today-header
  '((t :inherit header-line :underline nil))
  "Daily note 的 header-line。背景与下边框由主题覆盖。"
  :group 'kelsonz/org-today)

(defface kelsonz/org-today-doing
  '((t :inherit header-line :weight bold))
  "DOING 统计胶囊。颜色由主题提供。"
  :group 'kelsonz/org-today)

(defface kelsonz/org-today-next
  '((t :inherit header-line :weight bold))
  "NEXT 统计胶囊。颜色由主题提供。"
  :group 'kelsonz/org-today)

(defface kelsonz/org-today-todo
  '((t :inherit header-line :weight bold))
  "TODO 统计胶囊。颜色由主题提供。"
  :group 'kelsonz/org-today)

(defface kelsonz/org-today-cancel
  '((t :inherit header-line :weight normal))
  "CANCEL 统计胶囊。颜色由主题提供。"
  :group 'kelsonz/org-today)

(defface kelsonz/org-today-done
  '((t :inherit header-line :weight bold))
  "DONE 统计胶囊。颜色由主题提供。"
  :group 'kelsonz/org-today)

(defface kelsonz/org-today-zero
  '((t :inherit header-line :foreground unspecified))
  "计数为 0 时的胶囊。颜色由主题提供。"
  :group 'kelsonz/org-today)

(defface kelsonz/org-today-sep
  '((t :inherit header-line :foreground unspecified))
  "统计胶囊之间的分隔符。颜色由主题提供。"
  :group 'kelsonz/org-today)

;;; ── 今日日记文件 ─────────────────────────────────────────────

(defun kelsonz/today-daily-file (&optional time)
  "返回 TIME（默认当前时间）对应的 daily note 绝对路径。"
  (let ((dir (file-name-as-directory
              (expand-file-name org-roam-dailies-directory org-roam-directory))))
    (expand-file-name (format-time-string "%Y-%m-%d.org" time) dir)))

(defun kelsonz/--ensure-daily-file (file)
  "确保 FILE 存在；新建时写入 title 与 org-roam 需要的 ID。
返回 FILE。"
  (unless (file-exists-p file)
    (make-directory (file-name-directory file) t)
    ;; org 只把文件最开头的抽屉识别为文档级 property drawer；
    ;; 放在 #+title 之后会退化成普通抽屉，org-id / org-roam 读不到 ID。
    ;; 因此这里沿用 org-roam capture 的顺序：先 ID，再 title。
    (require 'org-id)
    (with-temp-file file
      (insert ":PROPERTIES:\n")
      (insert (format ":ID: %s\n" (org-id-new)))
      (insert ":END:\n")
      (insert (format "#+title: %s\n\n" (file-name-base file)))))
  file)

(defun kelsonz/--today-daily-buffer ()
  "返回今天的 daily note buffer，必要时创建文件。"
  (let* ((file (kelsonz/--ensure-daily-file (kelsonz/today-daily-file)))
         (buffer (find-file-noselect file)))
    (with-current-buffer buffer
      (when (derived-mode-p 'org-mode)
        ;; 日记是往里追加的，光标直接放到文件末尾。
        (goto-char (point-max))
        (unless (bolp) (insert "\n"))
        (goto-char (point-max))
        (when (boundp 'org-roam-dailies-find-file-hook)
          (run-hooks 'org-roam-dailies-find-file-hook))))
    buffer))

(defun kelsonz/open-today-daily ()
  "打开今天的 daily note；不存在就创建。
这是 `SPC f d` 与启动入口共用的命令。"
  (interactive)
  (switch-to-buffer (kelsonz/--today-daily-buffer)))

(defun kelsonz/startup ()
  "Emacs 启动时的落地页。
优先今日日记；失败时退回启动页，再退回 *scratch*。"
  (cond
   ((and kelsonz/org-startup-daily
         (file-directory-p (expand-file-name kelsonz/notes-directory)))
    (condition-case err
        (kelsonz/--today-daily-buffer)
      (error
       (message "无法打开今日日记：%s" (error-message-string err))
       (if (fboundp 'kelsonz/dashboard--startup-choice)
           (kelsonz/dashboard--startup-choice)
         (get-buffer-create "*scratch*")))))
   ((and (boundp 'kelsonz/dashboard-on-startup)
         kelsonz/dashboard-on-startup
         (fboundp 'kelsonz/dashboard--startup-choice))
    (kelsonz/dashboard--startup-choice))
   (t (get-buffer-create "*scratch*"))))

;;; ── 统计数据 ─────────────────────────────────────────────────

(defvar kelsonz/org-today--cache nil
  "缓存：(DATE . COUNTS)，COUNTS 是 (STATE . N) 的 alist。")

(defvar kelsonz/org-today--cache-time nil
  "缓存写入时间，用来判断 `kelsonz/org-today-cache-seconds'。")

(defvar kelsonz/org-today--computing nil
  "非 nil 表示已经排队/正在计算，避免重复排队。")

(defvar kelsonz/org-today--timer nil
  "当前 idle 计算计时器。")

(defun kelsonz/org--count ()
  "扫描 agenda 文件，返回各状态的条目数。"
  (let ((counts (mapcar (lambda (state) (cons state 0))
                        kelsonz/org-today-states))
        (files (ignore-errors (org-agenda-files t))))
    (dolist (file files)
      (when (file-exists-p file)
        (with-current-buffer (find-file-noselect file)
          (condition-case nil
              (org-with-wide-buffer
               (org-map-entries
                (lambda ()
                  (let ((cell (assoc (org-get-todo-state) counts)))
                    (when cell
                      (setcdr cell (1+ (cdr cell))))))
                nil 'file))
            (error nil)))))
    counts))

(defun kelsonz/org--refresh-header-lines ()
  "刷新所有 Org buffer 的 header-line。"
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when (derived-mode-p 'org-mode)
        (force-mode-line-update)))))

(defun kelsonz/org--compute-today ()
  "在 idle 时统计 task 数量并刷新 header-line。"
  (setq kelsonz/org-today--computing nil
        kelsonz/org-today--timer nil)
  (let ((today (format-time-string "%Y-%m-%d")))
    (condition-case err
        (setq kelsonz/org-today--cache
              (cons today (kelsonz/org--count))
              kelsonz/org-today--cache-time (current-time))
      (error
       (setq kelsonz/org-today--cache nil
             kelsonz/org-today--cache-time nil)
       (message "Task 统计失败：%s" (error-message-string err))))
    (kelsonz/org--refresh-header-lines)))

(defun kelsonz/org--schedule-today ()
  "安排一次 task 统计；已有排队则什么都不做。"
  (unless kelsonz/org-today--computing
    (setq kelsonz/org-today--computing t)
    (setq kelsonz/org-today--timer
          (run-with-idle-timer 0.08 nil #'kelsonz/org--compute-today))))

(defun kelsonz/org-today-stats ()
  "返回各状态的计数 alist，例如 ((\"TODO\" . 7) ...)。"
  (let* ((today (format-time-string "%Y-%m-%d"))
         (same-day (equal (car-safe kelsonz/org-today--cache) today))
         (fresh (and same-day
                     kelsonz/org-today--cache-time
                     (< (float-time (time-since kelsonz/org-today--cache-time))
                        kelsonz/org-today-cache-seconds))))
    (cond
     (fresh (cdr kelsonz/org-today--cache))
     (same-day
      ;; 先继续显示旧数字，idle 时再悄悄更新，避免 header-line 闪一下。
      (kelsonz/org--schedule-today)
      (cdr kelsonz/org-today--cache))
     (t
      (setq kelsonz/org-today--cache nil
            kelsonz/org-today--cache-time nil)
      (kelsonz/org--schedule-today)
      nil))))

(defun kelsonz/org-today-invalidate (&rest _)
  "让 task 统计立即过期，并安排重算。"
  (setq kelsonz/org-today--cache nil
        kelsonz/org-today--cache-time nil)
  (when (derived-mode-p 'org-mode)
    (kelsonz/org--schedule-today)))

(add-hook 'after-save-hook #'kelsonz/org-today-invalidate)

;;; ── 统计胶囊 ─────────────────────────────────────────────────

(defun kelsonz/org--state-face (state)
  "返回 STATE 对应的 pill face。"
  (pcase state
    ("DOING"  'kelsonz/org-today-doing)
    ("NEXT"   'kelsonz/org-today-next)
    ("TODO"   'kelsonz/org-today-todo)
    ("CANCEL" 'kelsonz/org-today-cancel)
    ("DONE"   'kelsonz/org-today-done)
    (_        'kelsonz/org-today-zero)))

(defun kelsonz/org--pill-map (state)
  "生成 STATE 胶囊的鼠标 keymap。
header-line 的鼠标事件带 [header-line] 前缀，所以和普通文本不同，
必须显式绑定 [header-line mouse-1]；只绑 [mouse-1] 在 header-line
上会被全局的 `mouse-select-window' 吃掉。"
  (let ((map (make-sparse-keymap))
        (open (lambda () (interactive)
                (kelsonz/org-agenda-for-state state))))
    (define-key map [header-line down-mouse-1] #'ignore)
    (define-key map [header-line mouse-1] open)
    (define-key map [mouse-1] open)
    map))

(defun kelsonz/org--today-pill (state count)
  "生成一个 STATE 统计胶囊。COUNT 为 0 时自动换成弱化 face。"
  (propertize (format " %s %d " state count)
              'face (if (zerop count)
                        'kelsonz/org-today-zero
                      (kelsonz/org--state-face state))
              'mouse-face 'highlight
              'help-echo (format "%s：%d 项\n点击打开 agenda" state count)
              'keymap (kelsonz/org--pill-map state)))

(defun kelsonz/org-today-stats-string ()
  "生成 header-line 右侧的 task 统计字符串。
统计还没算好时返回 nil，header-line 显示为空白。"
  (when-let* ((counts (kelsonz/org-today-stats)))
    (concat
     (mapconcat (lambda (state)
                  (kelsonz/org--today-pill
                   state (alist-get state counts 0 nil #'equal)))
                kelsonz/org-today-states
                " ")
     " ")))

;;; ── 点击胶囊 → 对应 agenda 视图 ─────────────────────────────

(defun kelsonz/org-agenda-for-state (state)
  "打开只列出 STATE 条目的 Org agenda 视图。
使用一个临时的 custom command，不污染用户的 agenda 配置。"
  (interactive
   (list (completing-read "状态: " kelsonz/org-today-states nil t)))
  (require 'org-agenda)
  (let* ((counts (kelsonz/org-today-stats))
         (count (alist-get state counts 0 nil #'equal))
         (header (propertize (format "  %s  ·  %d 项" state count)
                             'face 'org-agenda-structure))
         (cmd (list 'todo state
                    (list (list 'org-agenda-overriding-header header))))
         (key "K")
         (entry (list key (format "%s Tasks" state) (list cmd)))
         (org-agenda-custom-commands
          (cons entry org-agenda-custom-commands)))
    (org-agenda nil key)))

;;; ── daily note 判定与 header-line 组装 ───────────────────────

(defun kelsonz/org-daily-buffer-p (&optional buffer)
  "BUFFER（默认当前 buffer）是否是 org-roam daily note。"
  (with-current-buffer (or buffer (current-buffer))
    (and buffer-file-name
         (boundp 'org-roam-directory)
         (file-in-directory-p
          buffer-file-name
          (expand-file-name org-roam-dailies-directory org-roam-directory)))))

(defun kelsonz/org-today-header-line ()
  "Daily note 的 header-line：左边面包屑，右边全局 task 统计。
在文件开头（没有面包屑）时只显示统计；统计还没算好时 header 为空。
窗口太窄时自动放弃统计，只保留面包屑。"
  (if (not (kelsonz/org-daily-buffer-p))
      (kelsonz/header-full-outline-path)
    (let* ((stats (when kelsonz/org-today-show-stats
                    (kelsonz/org-today-stats-string)))
           (width (max 20 (window-width)))
           (stats-width (if stats (string-width stats) 0)))
      (if (or (null stats)
              (> (+ stats-width 30) width))
          (kelsonz/header-full-outline-path nil t)
        (let* (;; checkbox 进度放在面包屑后面、统计带前面（统计带用
               ;; align-to 对齐右缘，拼在后面会被挤出屏幕）
               (prog (and (fboundp 'kelsonz/org-progress-string)
                          (kelsonz/org-progress-string)))
               (prog-str (and prog (concat " " prog)))
               (left (concat
                      (kelsonz/header-full-outline-path
                       (+ stats-width 3
                          (if prog-str (string-width prog-str) 0))
                       t)
                      (or prog-str "")))
               ;; 用 align-to 而不是手算空格数：header-line 的实际绘制宽度
               ;; 和 `window-width' 偶有出入，align-to 直接对齐到窗口右缘，
               ;; 窗口缩放后统计带也不会漂在中间。
               (gap (propertize
                     " "
                     'display `(space :align-to (- right ,(1+ stats-width))))))
          (concat left gap stats))))))

(defun kelsonz/org-today--setup-header ()
  "把 daily note 的 header-line 变成和正文同色的无边框区域。"
  (when (kelsonz/org-daily-buffer-p)
    (unless (memq 'kelsonz/org-today-header
                  (alist-get 'header-line face-remapping-alist))
      (face-remap-add-relative 'header-line 'kelsonz/org-today-header))
    (when kelsonz/org-today-show-stats
      (kelsonz/org--schedule-today))))

(add-hook 'org-mode-hook #'kelsonz/org-today--setup-header)

(provide 'kelsonz-org-today)

;;; kelsonz-org-today.el ends here
