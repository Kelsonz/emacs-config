;;; kelsonz-roam-picker.el --- SPC ff 笔记选择器的美化显示  -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; SPC ff 原来走 org-roam 的字符串模板：
;;
;;     (setq org-roam-node-display-template
;;           (concat "${type:15}${title:*} "
;;                   (propertize "${tags:30}" 'face 'org-tag)))
;;
;; 在宽屏上它有三个问题：
;;   1. type 是裸目录名（ai / cpp / math），和标题同色，没有层次；
;;   2. title 用 * 撑满整行，tags 被推到屏幕最右边，中间留下大片空白；
;;   3. 没有修改时间，看不出笔记新旧；和目录名重复的 tag（cpp → #cpp）也照印。
;;
;; 这里把 display-template 换成一个函数，改成：
;;
;;   ▎数学   线性代数：特征值和特征向量  #algebra #eigen ······· 11-28
;;     C++    std::vector                                    #stl ··· 12-01
;;     日记   2026-12-07  #today ······························ 19:28
;;
;; 设计要点：
;; - 左侧 6 列分类色标（数学/C++/日记…），选中行把行首换成同色竖条；
;; - tags 内联在标题后；与分类目录同名的 tag 自动隐藏，避免重复；
;; - 日记额外带上 #today / #yesterday 检索标记（见下节），输 today 就
;;   只剩今天那篇；打开选择器时先把今天的 daily note 补进文件和缓存，
;;   Emacs 整夜不关也能搜到新的一天；
;; - 修改时间右对齐：今天 HH:MM，昨天，N 天前，更早 MM-DD / YYYY-MM；
;; - 中间用「点状引导线」填满（书籍目录的样式），宽屏不再是大片空白；
;; - CJK 字体（楷体）比等宽英文更宽，排版全部按像素计算
;;   （`string-pixel-width'），保证各行的标题列与时间列严格对齐。
;;
;; 颜色定义在 kelsonz-theme-base.el 的 4.12 节，跟随当前主题。

;;; Code:

(require 'cl-lib)
(require 'subr-x)

(defgroup kelsonz/roam-picker nil
  "SPC ff 笔记选择器的显示样式。"
  :group 'org-roam
  :prefix "kelsonz/roam-picker-")

(defcustom kelsonz/roam-picker-prompt "笔记: "
  "SPC ff 的 minibuffer 提示语。"
  :type 'string)

(defcustom kelsonz/roam-picker-leader t
  "非 nil 时用点状引导线填满标题与时间之间的空白。
设为 nil 则只留空白。"
  :type 'boolean)

(defcustom kelsonz/roam-picker-gutter-width 6
  "左侧分类色标占用的列数（标准英文字符宽度）。"
  :type 'integer)

(defcustom kelsonz/roam-picker-day-tags t
  "非 nil 时给当天的日记候选行加 #today，昨天的加 #yesterday。
标记只在候选行里显示，不写进 .org 文件：每次生成候选行时按文件名里
的日期现算，跨过午夜后自动换成新的一天，不需要定时器，也不改动
iCloud 同步的笔记。"
  :type 'boolean)

(defconst kelsonz/roam-picker-categories
  '(("cpp"           "C++"  kelsonz/roam-cat-cpp)
    ("python"        "Py"   kelsonz/roam-cat-python)
    ("algo"          "算法" kelsonz/roam-cat-algo)
    ("sys"           "系统" kelsonz/roam-cat-sys)
    ("tool"          "工具" kelsonz/roam-cat-tool)
    ("math"          "数学" kelsonz/roam-cat-math)
    ("ai"            "AI"   kelsonz/roam-cat-ai)
    ("learn-with-AI" "学业" kelsonz/roam-cat-study)
    ("life"          "生活" kelsonz/roam-cat-life)
    ("meta"          "元"   kelsonz/roam-cat-meta)
    ("default"       "收件" kelsonz/roam-cat-default)
    ("journal"       "日记" kelsonz/roam-cat-journal)
    ("daily"         "日课" kelsonz/roam-cat-daily)
    ("errata"        "错题" kelsonz/roam-cat-errata))
  "roam 文件所在目录 → (短标签 颜色 face)。
新增目录时在这里补一行即可，未列出的目录用灰色首字母代替。")

;;; ── Face ────────────────────────────────────────────────────
;;
;; 只在这里声明继承关系（和 dashboard / agenda 的写法一致），
;; 具体颜色由主题的 kelsonz/roam-* face 决定；换主题时颜色自动跟随。

(defface kelsonz/roam-cat-cpp
  '((t :inherit error :weight medium)) "SPC ff 分类色标：C++")
(defface kelsonz/roam-cat-python
  '((t :inherit font-lock-string-face :weight medium)) "SPC ff 分类色标：Python")
(defface kelsonz/roam-cat-algo
  '((t :inherit font-lock-keyword-face :weight medium)) "SPC ff 分类色标：算法")
(defface kelsonz/roam-cat-sys
  '((t :inherit font-lock-type-face :weight medium)) "SPC ff 分类色标：系统")
(defface kelsonz/roam-cat-tool
  '((t :inherit font-lock-keyword-face :weight medium)) "SPC ff 分类色标：工具")
(defface kelsonz/roam-cat-math
  '((t :inherit font-lock-function-name-face :weight medium)) "SPC ff 分类色标：数学")
(defface kelsonz/roam-cat-ai
  '((t :inherit font-lock-constant-face :weight medium)) "SPC ff 分类色标：AI")
(defface kelsonz/roam-cat-study
  '((t :inherit font-lock-constant-face :weight medium)) "SPC ff 分类色标：学业")
(defface kelsonz/roam-cat-life
  '((t :inherit font-lock-string-face :weight medium)) "SPC ff 分类色标：生活")
(defface kelsonz/roam-cat-meta
  '((t :inherit shadow :weight medium)) "SPC ff 分类色标：元工作流")
(defface kelsonz/roam-cat-default
  '((t :inherit shadow :weight medium)) "SPC ff 分类色标：收件箱")
(defface kelsonz/roam-cat-journal
  '((t :inherit shadow :weight medium)) "SPC ff 分类色标：日记")
(defface kelsonz/roam-cat-daily
  '((t :inherit font-lock-keyword-face :weight medium)) "SPC ff 分类色标：日课")
(defface kelsonz/roam-cat-errata
  '((t :inherit error :weight medium)) "SPC ff 分类色标：错题")
(defface kelsonz/roam-cat-other
  '((t :inherit shadow :weight medium)) "SPC ff 分类色标：未登记目录")
(defface kelsonz/roam-day-today
  '((t :inherit bold)) "SPC ff 候选行里的 today 标记。")
(defface kelsonz/roam-day-yesterday
  '((t :inherit shadow)) "SPC ff 候选行里的 yesterday 标记。")
(defface kelsonz/roam-tag
  '((t :inherit shadow)) "SPC ff 候选行里的 tag")
(defface kelsonz/roam-time
  '((t :inherit shadow)) "SPC ff 候选行里的修改时间")
(defface kelsonz/roam-sep
  '((t :inherit vertical-border)) "SPC ff 候选行里的点状引导线")

;;; ── 像素级排版工具 ──────────────────────────────────────────
;;
;; 楷体 22.4pt 的汉字占 22pt，而两个等宽英文字符占 24pt。用 `string-width'
;; 按「列」排版时，含汉字的行会整体左移，右对齐的时间列就参差不齐。
;; 所以这里统一按真实像素宽度测量和补齐。

(defvar kelsonz/roam-picker--char-px (make-hash-table :test #'eql)
  "单字符像素宽度缓存。")

(defun kelsonz/roam-picker--char-px (char)
  "Return the pixel width of CHAR in the current frame."
  (or (gethash char kelsonz/roam-picker--char-px)
      (puthash char
               (if (and (display-graphic-p) (fboundp 'string-pixel-width))
                   (round (string-pixel-width (char-to-string char)))
                 (* (char-width char) (frame-char-width)))
               kelsonz/roam-picker--char-px)))

(defun kelsonz/roam-picker--px (string)
  "Return the pixel width of STRING, honouring the CJK font.
按字符累加（单字符宽度有缓存），比反复调用 `string-pixel-width\=' 快；
等宽字体 + 楷体的组合没有 kerning，逐字符求和是准确的。"
  (if (and (display-graphic-p) (fboundp 'string-pixel-width))
      (let ((total 0) (i 0) (len (length string)))
        (while (< i len)
          (setq total (+ total (kelsonz/roam-picker--char-px (aref string i)))
                i (1+ i)))
        total)
    (* (string-width string) (frame-char-width))))

(defun kelsonz/roam-picker--spaces (px)
  "Return a blank string that renders as exactly PX pixels."
  (let* ((cw (frame-char-width))
         (n (max 0 (/ px cw)))
         (rem (- px (* n cw))))
    (concat (make-string n ?\s)
            (when (and (> rem 0) (display-graphic-p))
              (propertize " " 'display (list 'space :width (list rem)))))))

(defun kelsonz/roam-picker--truncate (string px)
  "Truncate STRING to at most PX pixels, appending an ellipsis."
  (if (<= (kelsonz/roam-picker--px string) px)
      string
    (let* ((ellipsis "…")
           (budget (- px (kelsonz/roam-picker--char-px ?…)))
           (used 0) (i 0) (len (length string)))
      (while (and (< i len)
                  (let ((w (kelsonz/roam-picker--char-px (aref string i))))
                    (when (<= (+ used w) budget)
                      (setq used (+ used w))
                      t)))
        (setq i (1+ i)))
      (concat (substring string 0 i) ellipsis))))

(defun kelsonz/roam-picker--leader (px)
  "Return a dotted leader filling exactly PX pixels.
整条引导线一次 propertize，避免每个点都生成一个字符串（否则每次打开
选择器要分配上万个临时字符串）。"
  (let* ((cw (frame-char-width))
         (dot-px (kelsonz/roam-picker--char-px ?·))
         (step (+ dot-px cw))
         (n (max 0 (floor (- px cw) step)))
         (filled (if (> n 0) (* n step) 0)))
    (if (or (<= px cw) (= n 0))
        (kelsonz/roam-picker--spaces px)
      (let ((dots (mapconcat #'identity (make-list n "·") " ")))
        (concat
         " "
         (propertize dots 'face 'kelsonz/roam-sep)
         (kelsonz/roam-picker--spaces (max 0 (- px filled))))))))

;;; ── 分类与修改时间 ──────────────────────────────────────────

(defun kelsonz/roam-picker--style (type)
  "Return (LABEL . FACE) for category directory TYPE."
  (let ((entry (cdr (assoc type kelsonz/roam-picker-categories))))
    (if entry
        (cons (car entry) (cadr entry))
      (cons (capitalize (truncate-string-to-width type 6 nil nil "…"))
            'kelsonz/roam-cat-other))))

(defun kelsonz/roam-picker--modified (time)
  "Return a quiet, human readable modification label for TIME."
  (if (null time)
      ""
    (let* ((days (floor (- (float-time) (float-time time)) 86400)))
      (cond
       ((< days 0) (format-time-string "%m-%d" time))
       ((< days 1) (format-time-string "%H:%M" time))
       ((< days 2) "昨天")
       ((< days 7) (format "%d 天前" days))
       ((< days 60) (format-time-string "%m-%d" time))
       (t (format-time-string "%Y-%m" time))))))

;;; ── 日记的相对日标记 ────────────────────────────────────────
;;
;; daily note 的文件名就是日期（journal/2026-12-07.org），所以「今天 / 昨天」
;; 完全可以从文件名和当前时钟推出来，不需要在文件里写 tag、也不需要
;; 午夜定时器改写文件。每次生成候选行时现算一次，跨过午夜后的下一次
;; SPC ff 自然就是新的一天。

(defconst kelsonz/roam-picker--date-file-regexp
  "\\`[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\'"
  "Daily note 文件名（不含扩展名）的形状。")

(defcustom kelsonz/roam-picker-ensure-today t
  "非 nil 时，打开 SPC ff 前先把今天的 daily note 建好并写进 org-roam 缓存。
标记本身每次现算，但候选来自 org-roam 的 SQLite 缓存，而缓存只在启动
和保存文件时更新：Emacs 整夜不关时，新的一天既没有文件（启动落地页
只跑一次），缓存里也没有对应条目，搜 #today 自然没有候选。这里在打开
选择器前补上这一天，和启动时落到今日日记走同一条路径。"
  :type 'boolean)

(defun kelsonz/roam-picker--dailies-directory ()
  "Return the absolute daily note directory, or nil when unknown."
  (when (boundp 'org-roam-directory)
    (expand-file-name (if (boundp 'org-roam-dailies-directory)
                          org-roam-dailies-directory
                        "journal/")
                      org-roam-directory)))

(defun kelsonz/roam-picker--day-tag (file &optional now)
  "返回每日笔记 FILE 的相对日标记：\"today\"、\"yesterday\" 或 nil。
NOW 默认当前时间；只认 daily 目录里以 YYYY-MM-DD 命名的文件，其他笔记
一律返回 nil。"
  (when (and file
             (string-match-p kelsonz/roam-picker--date-file-regexp
                             (file-name-base file)))
    (let ((dir (kelsonz/roam-picker--dailies-directory))
          (base (file-name-base file))
          (now (or now (current-time))))
      (when (and dir (file-in-directory-p file dir))
        (cond ((equal base (format-time-string "%Y-%m-%d" now)) "today")
              ((equal base (format-time-string "%Y-%m-%d"
                                               (time-subtract now 86400)))
               "yesterday"))))))

;;; ── 跨过午夜后的今日 daily note ─────────────────────────────
;;
;; 上面的相对日标记是按当前时钟现算的，但「有没有这一行」取决于 org-roam
;; 的缓存。整夜不关时，新的一天没人创建文件，缓存里也没有这一天，标记
;; 就无处可贴。打开选择器前补上今天的文件并单独更新这一条缓存即可，
;; 不必整体 `org-roam-db-sync'（仓库里几百个文件，全量扫描太贵）。

(defun kelsonz/roam-picker--ensure-today ()
  "Create today's daily note if missing and index it in the org-roam cache.
返回文件路径；关闭 `kelsonz/roam-picker-ensure-today'、笔记目录不存在
或出错时返回 nil。"
  (when (and kelsonz/roam-picker-ensure-today
             (bound-and-true-p org-roam-directory)
             (file-directory-p org-roam-directory))
    (condition-case err
        (progn
          ;; `kelsonz/today-daily-file' 按 `org-roam-dailies-directory'
          ;; 拼路径，这个变量由 org-roam-dailies 定义。
          (require 'org-roam-dailies)
          (require 'kelsonz-org-today)
          (let ((file (kelsonz/--ensure-daily-file (kelsonz/today-daily-file))))
            ;; 已经有这一条时 update-file 按内容哈希判断，不会重复写入；
            ;; 文件在别处（iCloud / 另一台机器）改过也会顺带更新。
            (when (fboundp 'org-roam-db-update-file)
              (org-roam-db-update-file file))
            file))
      (error
       (message "无法准备今天的日记：%s" (error-message-string err))
       nil))))

;;; ── 候选行格式化 ────────────────────────────────────────────

(defun kelsonz/roam-picker--body-px ()
  "Return the pixel width available to completion candidates.
The candidates are displayed in the minibuffer window, which spans the
frame even when the current window is split."
  (if (display-graphic-p)
      (window-body-width (minibuffer-window) t)
    (* (window-width (minibuffer-window)) (frame-char-width))))

(defun kelsonz/roam-picker--chips (node type)
  "Return the tag chips of NODE as a list of (NAME . FACE).
`today' / `yesterday' 的日记标记排在最前，后面才是文件里真实的
filetags；和分类目录重名的 tag、以及和相对日标记重名的 tag 都去掉。"
  (let* ((day  (and kelsonz/roam-picker-day-tags
                    (kelsonz/roam-picker--day-tag
                     (org-roam-node-file node))))
         (tags (seq-remove
                (lambda (tag)
                  (or (string-equal (downcase tag) (downcase type))
                      (and day (string-equal (downcase tag) day))
                      (and (string-equal type "journal")
                           (member (downcase tag) '("daily" "journal")))))
                (org-roam-node-tags node))))
    (append
     (when day
       (list (cons day (if (equal day "today")
                           'kelsonz/roam-day-today
                         'kelsonz/roam-day-yesterday))))
     (mapcar (lambda (tag) (cons tag 'kelsonz/roam-tag)) tags))))

(defun kelsonz/roam-picker--chip-text (chip)
  "Return the display text of CHIP, with its leading hash."
  (concat "#" (car chip)))

(defun kelsonz/roam-picker--fit-tags (chips target-px fixed-px date-px cw)
  "Drop CHIPS from the end until the candidate fits TARGET-PX.
FIXED-PX is the width already used by the gutter, DATE-PX the width of
the modified column and CW the width of a character."
  (let ((kept nil))
    (dolist (chip chips)
      (let* ((candidate (append kept (list chip)))
             (text (concat "  "
                           (mapconcat #'kelsonz/roam-picker--chip-text
                                      candidate " ")))
             (need (+ fixed-px (kelsonz/roam-picker--px text)
                      date-px (* 6 cw))))
        (when (<= need target-px)
          (setq kept candidate))))
    kept))

(defun kelsonz/roam-picker-format (node &optional width-px)
  "Return a propertized completion candidate for NODE.
WIDTH-PX is the available width in pixels; when nil it is taken from
the minibuffer window.  This function is used as
`org-roam-node-display-template'."
  (let* ((cw       (frame-char-width))
         (body-px  (or width-px (kelsonz/roam-picker--body-px)))
         (target   (- body-px (* 2 cw)))
         (type     (org-roam-node-type node))
         (style    (kelsonz/roam-picker--style type))
         (label    (car style))
         (face     (cdr style))
         (margin   (propertize " " 'kelsonz/roam-cat-face face))
         (title    (or (org-roam-node-title node) ""))
         (chips    (kelsonz/roam-picker--chips node type))
         (gutter   (* kelsonz/roam-picker-gutter-width cw))
         (gap      (* 2 cw))
         (left-base (+ cw gutter gap))
         (date     (kelsonz/roam-picker--modified
                    (org-roam-node-file-mtime node)))
         (date-str (if (string-empty-p date)
                       ""
                     (propertize date 'face 'kelsonz/roam-time)))
         (date-px  (kelsonz/roam-picker--px date-str)))
    (if (< body-px (* 30 cw))
        ;; 极窄窗口：只保留分类和标题，避免撑破 minibuffer。
        (concat margin
                (propertize label 'face face)
                (kelsonz/roam-picker--spaces
                 (- gutter (kelsonz/roam-picker--px label)))
                (make-string 2 ?\s)
                (kelsonz/roam-picker--truncate title
                                               (max (* 4 cw)
                                                    (- target left-base))))
      (let* ((chips (kelsonz/roam-picker--fit-tags
                     chips target left-base date-px cw))
             (inline (if chips
                         (concat "  "
                                 (mapconcat
                                  (lambda (chip)
                                    (propertize (kelsonz/roam-picker--chip-text chip)
                                                'face (cdr chip)))
                                  chips " "))
                       ""))
             (inline-px (kelsonz/roam-picker--px inline))
             (budget (- target left-base inline-px date-px gap))
             (title (kelsonz/roam-picker--truncate
                     title (max (* 4 cw) budget)))
             (title-px (kelsonz/roam-picker--px title))
             (fill (- target left-base title-px inline-px date-px)))
        (concat
         margin
         (propertize label 'face face)
         (kelsonz/roam-picker--spaces (- gutter (kelsonz/roam-picker--px label)))
         (make-string 2 ?\s)
         title
         inline
         (if kelsonz/roam-picker-leader
             (kelsonz/roam-picker--leader (max gap fill))
           (kelsonz/roam-picker--spaces (max gap fill)))
         date-str)))))

;;; ── 选中行左侧色条 ──────────────────────────────────────────
;;
;; vertico 把 `vertico-current' 作为 append 的 face 叠加在候选行上，
;; 但分类色标/标签/日期的 face 优先级更高，选中行不会变粗。这里换一种
;; 强调方式：把行首那格空白换成分类色的竖条（两者像素宽度相同，不会
;; 让选中行错位）。

(defun kelsonz/roam-picker--selected-bar (fn cand prefix suffix index start)
  "Advice around `vertico--format-candidate' adding a selection bar."
  (let ((line (funcall fn cand prefix suffix index start)))
    (when (and (integerp vertico--index)
               (= index vertico--index)
               (> (length line) 0)
               (get-text-property 0 'kelsonz/roam-cat-face line))
      ;; 只取分类色，不带 :weight medium —— 带 medium 时 \u258e 会落到
      ;; 更宽的字体回退上（20px 而不是 12px），选中行就会整体右移。
      (let* ((cat-face (get-text-property 0 'kelsonz/roam-cat-face line))
             (fg (and (facep cat-face)
                      (face-attribute cat-face :foreground nil 'default)))
             (bar-face (if (stringp fg)
                           (list :foreground fg)
                         'highlight)))
        (add-text-properties 0 1
                             (list 'display (propertize "\u258e" 'face bar-face))
                             line)))
    line))

(unless (advice-member-p #'kelsonz/roam-picker--selected-bar
                         'vertico--format-candidate)
  (advice-add 'vertico--format-candidate :around
              #'kelsonz/roam-picker--selected-bar))

;;; ── org-roam 集成 ────────────────────────────────────────────

(defun kelsonz/roam-picker--file-node-p (node)
  "Return non-nil when NODE is a file level node."
  (= (org-roam-node-level node) 0))

;;;###autoload
(defun kelsonz/roam-find (&optional other-window)
  "Find and open an Org-roam file node (SPC ff).
With a prefix argument OTHER-WINDOW, open the note in another window."
  (interactive "P")
  (require 'org-roam)
  ;; 跨过午夜后新的一天还没有 daily note：先补上文件和缓存条目，
  ;; 否则候选里没有 #today 可跳。
  (kelsonz/roam-picker--ensure-today)
  (let ((node (org-roam-node-read nil #'kelsonz/roam-picker--file-node-p
                                  nil nil kelsonz/roam-picker-prompt)))
    (if (org-roam-node-file node)
        (org-roam-node-visit node other-window)
      (org-roam-capture- :node node :props '(:finalize find-file)))))

(with-eval-after-load 'org-roam
  ;; 分类 = 笔记文件所在的目录名。
  (cl-defmethod org-roam-node-type ((node org-roam-node))
    "Return the category directory of NODE."
    (condition-case nil
        (file-name-nondirectory
         (directory-file-name
          (file-name-directory
           (file-relative-name (org-roam-node-file node)
                               org-roam-directory))))
      (error "")))

  (setq org-roam-node-display-template #'kelsonz/roam-picker-format))

(provide 'kelsonz-roam-picker)
;;; kelsonz-roam-picker.el ends here
