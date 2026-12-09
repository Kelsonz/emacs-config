;;; init-dashboard.el --- 手写启动页  -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; 不装 dashboard.el，自己画一页。
;;
;; 三条设计约束：
;;
;; 1. 不写死颜色。本文件里所有 face 都 :inherit 自主题已经定义好的通用
;;    face（default / shadow / vertical-border / font-lock-* / kelsonz/agenda-*），
;;    换成 kelsonz-amber-dark 或 phosphor 也不会有看不清的角落。
;;    注意刻意不继承 org-* / outline-*：org 在启动时还没加载，那些 face
;;    还不存在，继承它们会让标题在启动瞬间掉成默认色。
;;
;; 2. 不拖慢启动。org 在本配置里是延迟加载的（init-org 用 :commands），
;;    议程一栏放到 idle 定时器里补：静态部分（问候、最近文件、入口）
;;    同步画完就交还控制权，org 什么时候加载完什么时候填。
;;
;; 3. 键盘优先。RET 打开、TAB 跳条目、r 重画、q 离开；这些键在 evil
;;    normal state 下也生效（evil 的 minor-mode map 会盖掉本地 map，
;;    所以下面额外用 evil-define-key 注册了一份）。
;;
;; 入口：启动时直接显示（initial-buffer-choice），或在任意 buffer 里
;;       SPC d（leader）/ M-x kelsonz/dashboard 唤回。

;;; Code:

(require 'subr-x)

;;; ── 可调参数 ──────────────────────────────────────────────────

(defgroup kelsonz/dashboard nil
  "启动页。"
  :group 'convenience
  :prefix "kelsonz/dashboard-")

(defcustom kelsonz/dashboard-buffer-name "*dashboard*"
  "启动页的 buffer 名。"
  :type 'string)

(defcustom kelsonz/dashboard-page-width 76
  "启动页正文宽度（列，含左侧 2 列缩进）。
宽度超过窗口时会退化成左对齐，不会把文字挤出屏幕。"
  :type 'integer)

(defcustom kelsonz/dashboard-recent-count 5
  "「最近打开」显示的条数。"
  :type 'integer)

(defcustom kelsonz/dashboard-on-startup t
  "非 nil 时，Emacs 启动后直接显示启动页。
置 nil 则回到 *scratch*，仍可用 SPC d 手动唤出。"
  :type 'boolean)

(defcustom kelsonz/dashboard-show-agenda t
  "非 nil 时，在启动页上补「今日 / 待办」两栏。"
  :type 'boolean)

(defcustom kelsonz/dashboard-todo-count 4
  "「待办」一栏显示的条数。"
  :type 'integer)

(defcustom kelsonz/dashboard-open-states '("DOING" "NEXT" "TODO" "WAIT")
  "算作「未完成」的 TODO 状态。"
  :type '(repeat string))

;;; ── Faces ────────────────────────────────────────────────────
;;
;; 只声明继承关系，颜色由主题决定（与 init-org.el 里 kelsonz/agenda-*
;; 的写法保持一致）。

(defface kelsonz/dashboard-greeting
  '((t :inherit default :weight bold :height 1.5))
  "启动页问候语：墨色、加粗、1.5 倍。
不继承 org 的 face，因为 org 在启动时还没加载。"
  :group 'kelsonz/dashboard)

(defface kelsonz/dashboard-date
  '((t :inherit shadow))
  "启动页日期行。"
  :group 'kelsonz/dashboard)

(defface kelsonz/dashboard-section
  '((t :inherit font-lock-function-name-face :height 1.05))
  "启动页分栏标题。继承 font-lock-function-name-face（黛蓝、加粗）。"
  :group 'kelsonz/dashboard)

(defface kelsonz/dashboard-rule
  '((t :inherit vertical-border))
  "分栏下方的细线。继承 vertical-border（主题里的浅边框色），比底色重一点、
比正文轻很多。"
  :group 'kelsonz/dashboard)

(defface kelsonz/dashboard-item
  '((t :inherit default))
  "条目正文。"
  :group 'kelsonz/dashboard)

(defface kelsonz/dashboard-meta
  '((t :inherit shadow :height 0.92))
  "条目右侧的元信息（时间、目录、页脚）。"
  :group 'kelsonz/dashboard)

(defface kelsonz/dashboard-key
  '((t :inherit font-lock-keyword-face :weight bold))
  "快捷键。"
  :group 'kelsonz/dashboard)

(defface kelsonz/dashboard-empty
  '((t :inherit shadow :slant italic))
  "空状态提示。"
  :group 'kelsonz/dashboard)

;;; ── 内部常量 / 变量 ──────────────────────────────────────────

(defconst kelsonz/dashboard--indent 2
  "正文左侧缩进列数。")

(defconst kelsonz/dashboard--rule-column 26
  "分栏细线统一从这一列开始，各栏的线才会对齐。")

(defconst kelsonz/dashboard--action 'kelsonz/dashboard-action
  "条目里存动作的属性名。
用带前缀的名字，避免和 button.el 的 action 打架。")

(defvar kelsonz/dashboard--link-keymap
  (let ((map (make-sparse-keymap)))
    (define-key map [mouse-1] #'kelsonz/dashboard--mouse-open)
    (define-key map [mouse-2] #'kelsonz/dashboard--mouse-open)
    map)
  "可点条目共用的鼠标 keymap。")

(defvar-local kelsonz/dashboard--agenda-start nil
  "「今日」区块的起始 marker。")

(defvar-local kelsonz/dashboard--agenda-end nil
  "「今日」区块的结束 marker。")

;;; ── 小工具 ───────────────────────────────────────────────────

(defun kelsonz/dashboard--pad (str width)
  "把 STR 用空格补到 WIDTH 列（按显示宽度算，CJK 记 2 列）。"
  (concat str (make-string (max 0 (- width (string-width str))) ?\s)))

(defun kelsonz/dashboard--clip (str width)
  "把 STR 截到 WIDTH 列，超出部分用 … 代替。"
  (if (<= (string-width str) width)
      str
    (truncate-string-to-width str width nil nil "…")))

(defun kelsonz/dashboard--insert (str &optional face)
  "插入 STR，FACE 非空时套上。"
  (insert (if face (propertize str 'face face) str)))

(defun kelsonz/dashboard--line (&rest segs)
  "插入一行。SEGS 每个是 (STRING . FACE)，或纯字符串。"
  (insert (make-string kelsonz/dashboard--indent ?\s))
  (dolist (seg segs)
    (if (consp seg)
        (kelsonz/dashboard--insert (car seg) (cdr seg))
      (kelsonz/dashboard--insert seg)))
  (insert "\n"))

(defun kelsonz/dashboard--blank (&optional n)
  "插入 N 个空行。"
  (insert (make-string (or n 1) ?\n)))

(defun kelsonz/dashboard--make-clickable (beg end action)
  "把 BEG..END 变成可点条目，ACTION 是无参函数。"
  (when action
    (add-text-properties beg end
                         (list kelsonz/dashboard--action action
                               'keymap kelsonz/dashboard--link-keymap
                               'mouse-face 'highlight
                               'help-echo "RET / 鼠标左键打开"))))

(defun kelsonz/dashboard--row (segs tail action)
  "插入一行：SEGS 拼成左半部分，TAIL 右对齐，ACTION 绑定整行。
SEGS 元素为 (STRING . FACE)；TAIL 为空串则不加右侧元信息。"
  (let* ((left (apply #'concat (mapcar (lambda (s) (if (consp s) (car s) s)) segs)))
         (tail (or tail ""))
         (pad (max 2 (- kelsonz/dashboard-page-width
                        kelsonz/dashboard--indent
                        (string-width left)
                        (string-width tail))))
         (beg (point)))
    (insert (make-string kelsonz/dashboard--indent ?\s))
    (dolist (seg segs)
      (if (consp seg)
          (kelsonz/dashboard--insert (car seg) (cdr seg))
        (kelsonz/dashboard--insert seg)))
    (insert (make-string pad ?\s))
    (kelsonz/dashboard--insert tail 'kelsonz/dashboard-meta)
    (insert "\n")
    (kelsonz/dashboard--make-clickable beg (point) action)))

;;; ── 问候 / 日期 ──────────────────────────────────────────────

(defconst kelsonz/dashboard--weekday-names
  ["日" "一" "二" "三" "四" "五" "六"]
  "decode-time 的星期序号（0 = 周日）对应的中文。")

(defun kelsonz/dashboard--greeting ()
  "按当前时段返回一句问候。"
  (let ((hour (nth 2 (decode-time))))
    (cond ((< hour 5)  "夜深了，留一点精神给明天。")
          ((< hour 11) "早上好。")
          ((< hour 13) "午安。")
          ((< hour 18) "下午好。")
          ((< hour 22) "晚上好。")
          (t           "夜深了，手边的事可以明天再说。"))))

(defun kelsonz/dashboard--date-line ()
  "返回「2026 年 12 月 01 日 · 星期一 · 20:56」这样的日期行。"
  (let ((now (decode-time)))
    (format "%d 年 %02d 月 %02d 日 · 星期%s · %s"
            (nth 5 now) (nth 4 now) (nth 3 now)
            (aref kelsonz/dashboard--weekday-names (nth 6 now))
            (format-time-string "%H:%M"))))

(defun kelsonz/dashboard--section-title (title &optional note)
  "插入一条分栏标题：TITLE、NOTE 之后接一条淡色细线。
细线统一从 `kelsonz/dashboard--rule-column' 开始，各栏对齐。"
  (insert "\n")
  (insert (make-string kelsonz/dashboard--indent ?\s))
  (kelsonz/dashboard--insert title 'kelsonz/dashboard-section)
  (let ((used (+ kelsonz/dashboard--indent (string-width title))))
    (when note
      (insert " ")
      (kelsonz/dashboard--insert note 'kelsonz/dashboard-meta)
      (setq used (+ used 1 (string-width note))))
    (insert (make-string (max 1 (- kelsonz/dashboard--rule-column used)) ?\s))
    (insert (propertize (make-string (max 2 (- kelsonz/dashboard-page-width
                                              kelsonz/dashboard--rule-column))
                                     ?─)
                        'face 'kelsonz/dashboard-rule))
    (insert "\n")))

;;; ── 最近打开 ─────────────────────────────────────────────────

(defun kelsonz/dashboard--file-tail (path)
  "把 PATH 的父目录压成最后两级，返回「roam/」这样的短标签。"
  (let* ((parent (file-name-directory (expand-file-name path)))
         (home (file-name-as-directory (expand-file-name "~")))
         (rel (if (string-prefix-p home parent)
                  (substring parent (length home))
                parent))
         (parts (split-string (directory-file-name rel) "/" t)))
    (if parts
        (concat (string-join (last parts 2) "/") "/")
      "")))

(defun kelsonz/dashboard--file-time (path)
  "返回 PATH 的修改时间，格式 MM-DD HH:MM。"
  (let ((time (ignore-errors (file-attribute-modification-time (file-attributes path)))))
    (if time (format-time-string "%m-%d %H:%M" time) "")))

(defun kelsonz/dashboard--recent-files ()
  "返回最近打开且仍存在的文件，最新的在前。"
  (seq-take (seq-filter #'file-regular-p (bound-and-true-p recentf-list))
            kelsonz/dashboard-recent-count))

(defun kelsonz/dashboard--insert-recent ()
  "插入「最近打开」一栏。"
  (kelsonz/dashboard--section-title "最近打开")
  (let ((files (kelsonz/dashboard--recent-files)))
    (if (null files)
        (kelsonz/dashboard--line (cons "还没有最近文件，随便打开一个开始。"
                                       'kelsonz/dashboard-empty))
      (dolist (file files)
        (let* ((tail (kelsonz/dashboard--file-tail file))
               (budget (max 10 (- kelsonz/dashboard-page-width
                                  kelsonz/dashboard--indent 17 2 (string-width tail))))
               (name (kelsonz/dashboard--clip (file-name-nondirectory file) budget)))
          (kelsonz/dashboard--row
           (list (cons (kelsonz/dashboard--file-time file) 'kelsonz/dashboard-meta)
                 (cons "   " nil)
                 (cons name 'kelsonz/dashboard-item))
           tail
           (let ((path file)) (lambda () (find-file path)))))))))

;;; ── 今日议程 ─────────────────────────────────────────────────

(defun kelsonz/dashboard--entry-sort-key (entry)
  "议程条目的排序键：有时间在前，再按时间、状态。"
  (let* ((time (or (plist-get entry :time) ""))
         (todo (or (plist-get entry :todo) ""))
         (rank (cond ((string= todo "DOING") 0)
                     ((string= todo "NEXT") 1)
                     ((string= todo "TODO") 2)
                     ((member todo '("DONE" "CANCEL")) 4)
                     (t 3))))
    (list (if (string-empty-p time) 1 0) time rank)))

(defun kelsonz/dashboard--entry-lessp (a b)
  "按排序键比较两个议程条目。"
  (let ((ka (kelsonz/dashboard--entry-sort-key a))
        (kb (kelsonz/dashboard--entry-sort-key b)))
    (cond ((/= (nth 0 ka) (nth 0 kb)) (< (nth 0 ka) (nth 0 kb)))
          ((not (string= (nth 1 ka) (nth 1 kb))) (string< (nth 1 ka) (nth 1 kb)))
          (t (< (nth 2 ka) (nth 2 kb))))))

(defun kelsonz/dashboard--entry-from-string (string)
  "把 agenda 行 STRING 转成启动页用的 plist。
`org-agenda-get-day-entries' 返回的是带文本属性的字符串（org-marker、
todo-state、time 等都在属性上），这里回读成普通字段。"
  (let ((marker (get-text-property 0 'org-hd-marker string)))
    (when (and marker (marker-buffer marker))
      (with-current-buffer (marker-buffer marker)
        (save-excursion
          (goto-char marker)
          (let ((heading (org-get-heading t t t t)))
            (list :file (buffer-file-name)
                  :pos (marker-position marker)
                  :todo (org-get-todo-state)
                  :heading heading
                  :time (get-text-property 0 'time string)
                  :type (get-text-property 0 'type string)
                  :priority (org-get-priority (or heading "")))))))))

(defun kelsonz/dashboard--agenda-entries ()
  "返回今天的议程条目（plist 列表）。会顺带加载 org-agenda。"
  (require 'org-agenda)
  (let* ((now (decode-time))
         (date (list (nth 4 now) (nth 3 now) (nth 5 now)))
         (files (ignore-errors (org-agenda-files t)))
         entries)
    (dolist (file files)
      (when (file-exists-p file)
        (dolist (string (ignore-errors (org-agenda-get-day-entries file date)))
          (when-let* ((entry (ignore-errors (kelsonz/dashboard--entry-from-string string))))
            (push entry entries)))))
    ;; 同一个标题可能同时被 todo / scheduled / timestamp 命中，按 (文件 位置 标题) 去重
    (let (seen out)
      (dolist (entry (nreverse entries))
        (let ((key (list (plist-get entry :file)
                         (plist-get entry :pos)
                         (plist-get entry :heading))))
          (unless (member key seen)
            (push key seen)
            (push entry out))))
      (sort out #'kelsonz/dashboard--entry-lessp))))

(defun kelsonz/dashboard--todo-face (todo)
  "按 TODO 关键字返回对应的 agenda 标签 face（主题里已定义好的那套）。"
  (cond ((string= todo "DOING") 'kelsonz/agenda-doing)
        ((string= todo "NEXT")  'kelsonz/agenda-next)
        ((string= todo "TODO")  'kelsonz/agenda-todo)
        ((member todo '("DONE" "DONE!")) 'kelsonz/agenda-done)
        ((member todo '("CANCEL" "CANCELLED")) 'kelsonz/agenda-cancel)
        (t 'kelsonz/agenda-todo)))

(defun kelsonz/dashboard--entry-action (entry)
  "返回跳转到议程 ENTRY 所在位置的动作。"
  (let ((file (plist-get entry :file))
        (pos (plist-get entry :pos))
        (heading (plist-get entry :heading)))
    (lambda ()
      (find-file file)
      (cond
       ((and (integer-or-marker-p pos) (<= pos (point-max)))
        (goto-char pos))
       (heading
        (goto-char (point-min))
        (when (re-search-forward (concat "^\\*+ .*" (regexp-quote heading)) nil t)
          (beginning-of-line))))
      (ignore-errors (org-fold-show-context 'agenda))
      (recenter))))

(defun kelsonz/dashboard--keyword-width (entries)
  "返回一组条目里最长的 TODO 关键字宽度，用来把状态标签对齐。"
  (let ((widths (delq nil (mapcar (lambda (entry)
                                    (let ((todo (plist-get entry :todo)))
                                      (and (stringp todo)
                                           (not (string-empty-p todo))
                                           (string-width todo))))
                                  entries))))
    (if widths (apply #'max widths) 5)))

(defun kelsonz/dashboard--pill (todo width)
  "返回补齐到 WIDTH 的状态标签；没有状态时返回等宽空白。"
  (if (or (null todo) (string-empty-p todo))
      (make-string (+ 2 width) ?\s)
    (concat " " (kelsonz/dashboard--pad todo width) " ")))

(defun kelsonz/dashboard--insert-agenda-row (entry width &optional no-time)
  "插入一条议程。WIDTH 是本区块状态标签的宽度。
NO-TIME 为真时不画时间列（整栏都没有具体时间时省掉这截空白）。"
  (let* ((time (or (plist-get entry :time) ""))
         (todo (or (plist-get entry :todo) ""))
         (heading (or (plist-get entry :heading) "(无标题)"))
         (file (plist-get entry :file))
         (tail (if file (file-name-nondirectory file) ""))
         (time-str (unless no-time
                     (if (string-empty-p time) "      " (format "%5s " time))))
         (pill (kelsonz/dashboard--pill todo width))
         (fixed (+ (if time-str (string-width time-str) 0)
                   (if time-str 2 0)
                   (string-width pill) 1
                   (string-width tail) 2))
         (budget (max 10 (- kelsonz/dashboard-page-width fixed)))
         (heading (kelsonz/dashboard--clip heading budget)))
    (kelsonz/dashboard--row
     (append
      (when time-str
        (list (cons time-str 'kelsonz/dashboard-meta)
              (cons "  " nil)))
      (list (cons pill (if (string-empty-p todo) nil
                         (kelsonz/dashboard--todo-face todo)))
            (cons " " nil)
            (cons heading 'kelsonz/dashboard-item)))
     tail
     (kelsonz/dashboard--entry-action entry))))

(defun kelsonz/dashboard--todo-rank (state)
  "未完成状态在 `kelsonz/dashboard-open-states' 里的位置，越小越靠前。"
  (or (seq-position kelsonz/dashboard-open-states state) 9))

(defun kelsonz/dashboard--todo-lessp (a b)
  "比较两条待办：先按状态（DOING 最前），再按优先级，最后按标题。"
  (let ((ra (kelsonz/dashboard--todo-rank (plist-get a :todo)))
        (rb (kelsonz/dashboard--todo-rank (plist-get b :todo)))
        (pa (or (plist-get a :priority) ""))
        (pb (or (plist-get b :priority) "")))
    (cond ((/= ra rb) (< ra rb))
          ((not (string= pa pb)) (string< pa pb))
          (t (string< (or (plist-get a :heading) "")
                      (or (plist-get b :heading) ""))))))

(defun kelsonz/dashboard--todo-entries (&optional exclude)
  "扫一遍 agenda 文件，返回所有未完成待办。
EXCLUDE 是今天的议程条目，同一个标题不重复出现。
按 `kelsonz/dashboard--todo-lessp' 排序。"
  (require 'org)
  (let (items)
    (dolist (file (ignore-errors (org-agenda-files t)))
      (when (file-exists-p file)
        (with-current-buffer (find-file-noselect file)
          (org-with-wide-buffer
           (org-map-entries
            (lambda ()
              (let ((state (org-get-todo-state)))
                (when (member state kelsonz/dashboard-open-states)
                  (push (list :todo state
                              :heading (org-get-heading t t t t)
                              :file (buffer-file-name)
                              :pos (point)
                              :priority (or (org-entry-get nil "PRIORITY") ""))
                        items))))
            nil 'file)))))
    (let ((excluded (mapcar (lambda (e)
                              (cons (plist-get e :heading) (plist-get e :file)))
                            exclude)))
      (setq items
            (seq-remove (lambda (e)
                          (member (cons (plist-get e :heading) (plist-get e :file))
                                  excluded))
                        items)))
    (sort items #'kelsonz/dashboard--todo-lessp)))

(defun kelsonz/dashboard--insert-todo-row (entry width)
  "插入一条待办（没有时间列，状态标签打头）。"
  (let* ((todo (or (plist-get entry :todo) ""))
         (heading (or (plist-get entry :heading) "(无标题)"))
         (file (plist-get entry :file))
         (tail (if file (file-name-nondirectory file) ""))
         (pill (kelsonz/dashboard--pill todo width))
         (fixed (+ (string-width pill) 1 (string-width tail) 2))
         (budget (max 10 (- kelsonz/dashboard-page-width fixed)))
         (heading (kelsonz/dashboard--clip heading budget)))
    (kelsonz/dashboard--row
     (list (cons pill (if (string-empty-p todo) nil
                        (kelsonz/dashboard--todo-face todo)))
           (cons " " nil)
           (cons heading 'kelsonz/dashboard-item))
     tail
     (kelsonz/dashboard--entry-action entry))))

(defun kelsonz/dashboard--today-text (entries)
  "生成「今日」一栏。"
  (with-temp-buffer
    (let* ((doing (seq-count (lambda (e) (string= (plist-get e :todo) "DOING"))
                             entries))
           (width (kelsonz/dashboard--keyword-width entries))
           (no-time (not (seq-some (lambda (e)
                                     (not (string-empty-p (or (plist-get e :time) ""))))
                                   entries))))
      (kelsonz/dashboard--section-title
       "今日"
       (when entries
         (format "%d 项%s" (length entries)
                 (if (> doing 0) (format " · %d 项进行中" doing) ""))))
      (if (null entries)
          (kelsonz/dashboard--line (cons "今天没有排定的事情。" 'kelsonz/dashboard-empty))
        (dolist (entry (seq-take entries 6))
          (kelsonz/dashboard--insert-agenda-row entry width no-time))))
    (buffer-string)))

(defun kelsonz/dashboard--todos-text (todos)
  "生成「待办」一栏；没有待办就什么都不插。"
  (if (null todos)
      ""
    (with-temp-buffer
      (kelsonz/dashboard--section-title "待办" (format "共 %d 项" (length todos)))
      (let ((width (kelsonz/dashboard--keyword-width todos)))
        (dolist (entry (seq-take todos kelsonz/dashboard-todo-count))
          (kelsonz/dashboard--insert-todo-row entry width)))
      (buffer-string))))

(defun kelsonz/dashboard--agenda-text ()
  "生成「今日 + 待办」两栏的完整文本（含开头空行与分栏标题）。"
  (if (not kelsonz/dashboard-show-agenda)
      ""
    (condition-case err
        (let* ((entries (kelsonz/dashboard--agenda-entries))
               (todos (kelsonz/dashboard--todo-entries entries)))
          (concat (kelsonz/dashboard--today-text entries)
                  (kelsonz/dashboard--todos-text todos)))
      (error
       (with-temp-buffer
         (insert "\n")
         (kelsonz/dashboard--line
          (cons (format "议程读取失败：%s" (error-message-string err))
                'kelsonz/dashboard-empty))
         (buffer-string))))))

(defun kelsonz/dashboard--insert-agenda-slot ()
  "插入「今日」占位，并记住整段的起止位置，供 idle 时回填。
起始 marker 用默认插入类型（nil），这样在它所在位置插入占位文本时
marker 原地不动，正好落在占位段之前。
关掉议程时连占位都不插。"
  (setq kelsonz/dashboard--agenda-start nil
        kelsonz/dashboard--agenda-end nil)
  (when kelsonz/dashboard-show-agenda
    (setq kelsonz/dashboard--agenda-start (copy-marker (point)))
    (kelsonz/dashboard--section-title "今日" "载入中…")
    (setq kelsonz/dashboard--agenda-end (copy-marker (point)))))

(defun kelsonz/dashboard--fill-agenda ()
  "把「今日」区块的内容补上（org 此时可以慢慢加载）。"
  (let ((buffer (get-buffer kelsonz/dashboard-buffer-name)))
    (when (buffer-live-p buffer)
      (with-current-buffer buffer
        (let ((beg (and kelsonz/dashboard--agenda-start
                        (marker-position kelsonz/dashboard--agenda-start)))
              (end (and kelsonz/dashboard--agenda-end
                        (marker-position kelsonz/dashboard--agenda-end))))
          (when (and beg end)
            (let ((text (kelsonz/dashboard--agenda-text))
                  (inhibit-read-only t))
              (delete-region beg end)
              (goto-char beg)
              (insert text)
              (set-marker kelsonz/dashboard--agenda-start beg)
              (set-marker kelsonz/dashboard--agenda-end (point))))
            (kelsonz/dashboard--fit-all))))))

;;; ── 入口（快捷键） ───────────────────────────────────────────

(defconst kelsonz/dashboard--entries
  '(("SPC a"   "议程"       org-agenda)
    ("SPC c"   "捕获"       org-capture)
    ("SPC f f" "找笔记节点" kelsonz/roam-find)
    ("SPC f g" "搜索笔记"   kelsonz/search-notes)
    ("SPC f d" "今日日记"   kelsonz/open-today-daily)
    ("SPC f j" "今日捕获"   org-roam-dailies-capture-today)
    ("SPC f r" "最近文件"   consult-recent-file)
    ("SPC o t" "换主题"     consult-theme))
  "入口列表：(快捷键 说明 命令)。
与 init-kbd.el 里的 leader 绑定保持一致；命令不存在时点击会提示。")

(defun kelsonz/dashboard--entry-cell (row)
  "返回一格「快捷键 + 说明」，快捷键补齐到固定宽度。"
  (let ((key (nth 0 row))
        (label (nth 1 row)))
    (concat (propertize key 'face 'kelsonz/dashboard-key)
            (make-string (max 1 (- 9 (string-width key))) ?\s)
            (propertize label 'face 'kelsonz/dashboard-item))))

(defun kelsonz/dashboard--insert-entries ()
  "插入「入口」一栏，两列排布，每格可点。"
  (kelsonz/dashboard--section-title "入口")
  (dolist (pair (seq-partition kelsonz/dashboard--entries 2))
    (insert (make-string kelsonz/dashboard--indent ?\s))
    (dolist (row pair)
      (let ((beg (point))
            (cell (kelsonz/dashboard--entry-cell row)))
        (insert cell)
        (kelsonz/dashboard--make-clickable
         beg (point)
         (let ((cmd (nth 2 row)))
           (lambda ()
             (if (commandp cmd)
                 (call-interactively cmd)
               (user-error "%s 不可用（对应的包还没装或没加载）" cmd)))))
        (when (eq row (car pair))
          (insert (make-string (max 2 (- 30 (string-width cell))) ?\s)))))
    (insert "\n")))

;;; ── 页脚 ─────────────────────────────────────────────────────

(defun kelsonz/dashboard--config-revision ()
  "读 `user-emacs-directory` 的 git 分支和短 hash，读不到就返回 nil。"
  (ignore-errors
    (let* ((dir (expand-file-name user-emacs-directory))
           (head (expand-file-name ".git/HEAD" dir)))
      (when (file-exists-p head)
        (let ((content (string-trim
                        (with-temp-buffer
                          (insert-file-contents head)
                          (buffer-string)))))
          (if (string-match "\\`ref: refs/heads/\\(.+\\)" content)
              (let* ((branch (match-string 1 content))
                     (ref (expand-file-name (concat ".git/refs/heads/" branch) dir)))
                (if (file-exists-p ref)
                    (format "%s @%s"
                            branch
                            (substring (string-trim
                                        (with-temp-buffer
                                          (insert-file-contents ref)
                                          (buffer-string)))
                                       0 7))
                  branch))
            (format "@%s" (substring content 0 7))))))))

(defun kelsonz/dashboard--startup-seconds ()
  "返回本次启动耗时（秒，字符串），取不到返回 nil。"
  (when (and after-init-time before-init-time)
    (format "%.2f" (float-time (time-subtract after-init-time before-init-time)))))

(defun kelsonz/dashboard--insert-footer ()
  "插入页脚：版本 / 启动耗时 / 配置版本，另起一行放操作提示。"
  (insert "\n")
  (let ((info (string-join
               (delq nil
                     (list (format "Emacs %s" emacs-version)
                           (let ((s (kelsonz/dashboard--startup-seconds)))
                             (and s (format "启动 %s 秒" s)))
                           (kelsonz/dashboard--config-revision)))
               " · ")))
    (kelsonz/dashboard--line (cons (kelsonz/dashboard--clip info kelsonz/dashboard-page-width)
                                   'kelsonz/dashboard-meta))
    (kelsonz/dashboard--line (cons "RET 打开 · TAB 跳转 · r 刷新 · q 离开"
                                   'kelsonz/dashboard-meta))))

;;; ── 渲染 ─────────────────────────────────────────────────────

(defun kelsonz/dashboard--insert-header ()
  "插入页头：问候 + 日期。"
  (kelsonz/dashboard--blank 2)
  (kelsonz/dashboard--line (cons (kelsonz/dashboard--greeting) 'kelsonz/dashboard-greeting))
  (kelsonz/dashboard--blank 1)
  (kelsonz/dashboard--line (cons (kelsonz/dashboard--date-line) 'kelsonz/dashboard-date)))

(defun kelsonz/dashboard--fit-window (window)
  "把 WINDOW 的左右边距调成居中的效果。
窗口比正文还窄时不缩排，改成自动折行，至少不会把右半页切掉。"
  (when (window-live-p window)
    (let* ((total (window-total-width window))
           (side (max 0 (/ (- total kelsonz/dashboard-page-width) 2))))
      (set-window-margins window side side)
      (with-current-buffer (window-buffer window)
        (setq truncate-lines (>= (- total (* 2 side)) kelsonz/dashboard-page-width))))))

(defun kelsonz/dashboard--fit-all ()
  "给所有显示启动页的窗口重新算边距。"
  (dolist (window (window-list nil t))
    (when (eq (window-buffer window) (current-buffer))
      (kelsonz/dashboard--fit-window window))))

(defun kelsonz/dashboard--refit ()
  "在启动页 buffer 里重新算一次窗口边距。"
  (let ((buffer (get-buffer kelsonz/dashboard-buffer-name)))
    (when (buffer-live-p buffer)
      (with-current-buffer buffer
        (kelsonz/dashboard--fit-all)))))

(defun kelsonz/dashboard--frame-resized (_frame)
  "窗口尺寸变化时重新对齐启动页。"
  (kelsonz/dashboard--refit))

(defun kelsonz/dashboard--render (&optional keep-point)
  "重画启动页并返回 buffer。KEEP-POINT 非 nil 时尽量保持光标位置。"
  (let* ((buffer (get-buffer-create kelsonz/dashboard-buffer-name))
         (point (and keep-point (buffer-live-p buffer)
                     (with-current-buffer buffer (point))))
         (inhibit-read-only t))
    (with-current-buffer buffer
      (unless (derived-mode-p 'kelsonz-dashboard-mode)
        (kelsonz-dashboard-mode))
      (erase-buffer)
      (kelsonz/dashboard--insert-header)
      (kelsonz/dashboard--insert-agenda-slot)
      (kelsonz/dashboard--insert-recent)
      (kelsonz/dashboard--insert-entries)
      (kelsonz/dashboard--insert-footer)
      (goto-char (or (and point (min point (point-max))) (point-min)))
      (kelsonz/dashboard--fit-all))
    ;; 渲染时窗口里可能还没换上这个 buffer（initial-buffer-choice 的情况），
    ;; 等它显示出来再对一次边距。
    (run-with-idle-timer 0.05 nil #'kelsonz/dashboard--refit)
    buffer))

(defun kelsonz/dashboard ()
  "打开启动页。"
  (interactive)
  (switch-to-buffer (kelsonz/dashboard--render t))
  (kelsonz/dashboard--fit-all)
  (when kelsonz/dashboard-show-agenda
    (run-with-idle-timer 0.2 nil #'kelsonz/dashboard--fill-agenda)))

(defun kelsonz/dashboard-revert (&rest _)
  "重画启动页，并立刻重算议程。
接受 `revert-buffer-function' 传进来的参数。"
  (interactive)
  (kelsonz/dashboard--render t)
  (kelsonz/dashboard--fill-agenda))

(defun kelsonz/dashboard-quit ()
  "离开启动页：有别的窗口就关掉，否则换到别的 buffer。"
  (interactive)
  (if (and (one-window-p t) (null (window-parent)))
      (let ((other (other-buffer (current-buffer) t)))
        (switch-to-buffer (or other (get-buffer-create "*scratch*"))))
    (quit-window)))

(defun kelsonz/dashboard--startup-choice ()
  "给 `initial-buffer-choice' 用：启动时直接落到启动页。"
  (prog1 (kelsonz/dashboard--render)
    (when kelsonz/dashboard-show-agenda
      (run-with-idle-timer 0.2 nil #'kelsonz/dashboard--fill-agenda))))

;;; ── 交互：打开、跳条目 ───────────────────────────────────────

(defun kelsonz/dashboard--action-at (pos)
  "返回 POS 所在行第一个条目的动作。"
  (or (get-text-property pos kelsonz/dashboard--action)
      (save-excursion
        (goto-char pos)
        (let ((end (line-end-position))
              found)
          (beginning-of-line)
          (while (and (not found) (< (point) end))
            (setq found (get-text-property (point) kelsonz/dashboard--action))
            (unless found (forward-char 1)))
          found))))

(defun kelsonz/dashboard-open ()
  "打开当前位置的条目。"
  (interactive)
  (let ((action (kelsonz/dashboard--action-at (point))))
    (cond ((null action) (user-error "这里没有可以打开的内容"))
          ((functionp action) (funcall action))
          (t (user-error "条目命令未定义")))))

(defun kelsonz/dashboard--mouse-open (event)
  "处理鼠标点击条目。"
  (interactive "e")
  (let ((pos (posn-point (event-start event))))
    (when (integer-or-marker-p pos)
      (goto-char pos)
      (kelsonz/dashboard-open))))

(defun kelsonz/dashboard--find-action (from dir)
  "从 FROM 朝 DIR（1 前 / -1 后）找下一个有条目动作的位置。"
  (let ((pos from) found done)
    (while (and (not done) pos)
      (setq pos (if (> dir 0)
                    (next-single-property-change pos kelsonz/dashboard--action nil (point-max))
                  (previous-single-property-change pos kelsonz/dashboard--action nil (point-min))))
      (cond ((null pos) (setq done t))
            ((get-text-property pos kelsonz/dashboard--action) (setq found pos done t))
            ((= pos (point-max)) (setq done t))))
    found))

(defun kelsonz/dashboard-next-item (&optional arg)
  "跳到下一个条目。"
  (interactive "p")
  (dotimes (_ (or arg 1))
    (let ((pos (kelsonz/dashboard--find-action (point) 1)))
      (if pos (goto-char pos) (user-error "已经是最后一个条目")))))

(defun kelsonz/dashboard-previous-item (&optional arg)
  "跳到上一个条目。"
  (interactive "p")
  (dotimes (_ (or arg 1))
    (let ((pos (or (kelsonz/dashboard--find-action (point) -1)
                   (kelsonz/dashboard--find-action (point-min) 1))))
      (if pos (goto-char pos) (user-error "没有上一个条目")))))

;;; ── 主模式 ───────────────────────────────────────────────────

(defvar kelsonz-dashboard-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "RET") #'kelsonz/dashboard-open)
    (define-key map (kbd "TAB") #'kelsonz/dashboard-next-item)
    (define-key map (kbd "<backtab>") #'kelsonz/dashboard-previous-item)
    (define-key map (kbd "r") #'kelsonz/dashboard-revert)
    (define-key map (kbd "q") #'kelsonz/dashboard-quit)
    map)
  "启动页按键。")

(define-derived-mode kelsonz-dashboard-mode special-mode "Dashboard"
  "启动页主模式。

\\{kelsonz-dashboard-mode-map}"
  (setq-local word-wrap nil)
  (setq-local line-spacing 4)
  (setq-local cursor-type nil)
  (setq-local mode-line-format nil)
  (setq-local kelsonz/dashboard--agenda-start nil)
  (setq-local kelsonz/dashboard--agenda-end nil)
  (hl-line-mode 1)
  ;; visual-line-mode 会顺手把 truncate-lines 置 nil，所以放在它后面设
  (visual-line-mode -1)
  (setq-local truncate-lines t)
  (setq-local revert-buffer-function #'kelsonz/dashboard-revert)
  (display-line-numbers-mode -1))

;; evil 的 minor-mode map 优先级高于本地 map，normal state 下要单独注册，
;; 否则 RET/TAB/q/r 会被 evil 的默认绑定抢走。
(with-eval-after-load 'evil
  (evil-set-initial-state 'kelsonz-dashboard-mode 'normal)
  (evil-define-key 'normal kelsonz-dashboard-mode-map
    (kbd "RET") #'kelsonz/dashboard-open
    (kbd "TAB") #'kelsonz/dashboard-next-item
    (kbd "<backtab>") #'kelsonz/dashboard-previous-item
    (kbd "r") #'kelsonz/dashboard-revert
    (kbd "q") #'kelsonz/dashboard-quit))

;;; ── 挂载 ─────────────────────────────────────────────────────

;; 窗口尺寸变化时重新居中（只对启动页 buffer 生效）
(add-hook 'window-size-change-functions #'kelsonz/dashboard--frame-resized)

;; 只接管「启动后什么都没有」的那一次；带文件参数启动时
;; initial-buffer-choice 会被 Emacs 跳过，文件优先。
;; 默认先落到今天的 daily note（见 kelsonz-org-today.el）；daily
;; 关闭时退回启动页。启动页仍然可以用 SPC d 随时唤回。
(setq initial-buffer-choice
      (when (or (bound-and-true-p kelsonz/org-startup-daily)
                kelsonz/dashboard-on-startup)
        (if (fboundp 'kelsonz/startup)
            #'kelsonz/startup
          #'kelsonz/dashboard--startup-choice)))

;; leader 里留一个入口（SPC d）。general 由 init-kbd 加载。
(with-eval-after-load 'general
  (when (fboundp 'kelsonz/leader-keys)
    (kelsonz/leader-keys
     "d" '(kelsonz/dashboard :which-key "dashboard"))))

(provide 'init-dashboard)

;;; init-dashboard.el ends here
