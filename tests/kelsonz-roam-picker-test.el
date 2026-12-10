;;; kelsonz-roam-picker-test.el --- Tests for the SPC ff picker UI  -*- lexical-binding: t; -*-

;;; Commentary:
;; Run from the repository root:
;;
;;   emacs -Q --batch -l tests/kelsonz-roam-picker-test.el
;;
;; 覆盖：像素排版宽度、标题列/时间列对齐、冗余 tag 隐藏、引导线开关、
;; 标题截断、极窄窗口降级、未知分类、选中行色条、时间文案、分类方法、
;; 日记的 today/yesterday 标记、跨过午夜后今日日记的补齐与缓存更新、
;; 主题 face 与 display-template 的安装结果。

;;; Code:

(require 'ert)
(require 'cl-lib)

(defconst kelsonz/test-root
  (file-name-directory
   (directory-file-name
    (file-name-directory (or load-file-name buffer-file-name))))
  "Repository root.")

(setq package-user-dir (expand-file-name "elpa" kelsonz/test-root))
(package-initialize)

(add-to-list 'load-path (expand-file-name "lisp" kelsonz/test-root))
(add-to-list 'custom-theme-load-path (expand-file-name "lisp" kelsonz/test-root))

(require 'org)
(require 'org-roam)
(require 'org-roam-dailies)
(require 'vertico)
(load-theme 'kelsonz-paper-light t)
(require 'kelsonz-roam-picker)

(defconst kelsonz/test-roam-dir "/tmp/kelsonz-roam-picker-test/roam/"
  "Fake roam directory used by the tests.")

(setq org-roam-directory kelsonz/test-roam-dir
      org-roam-dailies-directory "journal/")

(defun kelsonz/test-node (title &optional dir tags days-ago)
  "Create a fake file node TITLE under DIR with TAGS, modified DAYS-AGO."
  (org-roam-node-create
   :title title
   :file (expand-file-name (concat (or dir "cpp") "/note.org")
                           kelsonz/test-roam-dir)
   :level 0
   :tags tags
   :file-mtime (float-time (time-subtract (current-time)
                                          (* (or days-ago 0) 86400)))))

(defun kelsonz/test-daily-node (date &optional tags)
  "Create a fake daily note node dated DATE (YYYY-MM-DD) with TAGS."
  (let ((dir (expand-file-name "journal/" kelsonz/test-roam-dir)))
    (make-directory dir t)
    (let ((file (expand-file-name (concat date ".org") dir)))
      (unless (file-exists-p file)
        (write-region "" nil file nil 'silent))
      (org-roam-node-create
       :title date
       :file file
       :level 0
       :tags tags
       :file-mtime (float-time)))))

(defun kelsonz/test-plain (line)
  "Return LINE without text properties."
  (substring-no-properties line))

(defun kelsonz/test-cols (line)
  "Return the canonical column count of LINE."
  (string-width (kelsonz/test-plain line)))

(defun kelsonz/test-format (node &optional px)
  "Format NODE at PX pixels, defaulting to 1200."
  (kelsonz/roam-picker-format node (or px 1200)))

;;; ── 排版 ────────────────────────────────────────────────────

(ert-deftest kelsonz/roam-picker-fits-width ()
  "格式化结果正好占满可用宽度（右侧留 2 列边距）。"
  (dolist (px '(600 900 1200 1500))
    (dolist (node (list (kelsonz/test-node "std::vector" "cpp" '("stl"))
                        (kelsonz/test-node "线性代数：特征值和特征向量"
                                           "math" '("algebra" "eigen"))))
      (let* ((cw (frame-char-width))
             (line (kelsonz/test-format node px))
             (cols (kelsonz/test-cols line)))
        (should (= cols (- (/ px cw) 2)))))))

(defun kelsonz/test-title-column (line)
  "Return the column where the title starts in LINE."
  (string-width
   (substring (kelsonz/test-plain line) 0 (string-match "spdlog"
                                                       (kelsonz/test-plain line)))))

(ert-deftest kelsonz/roam-picker-title-column-aligned ()
  "CJK 色标与 ASCII 色标后，标题起始列一致。"
  (let* ((cw (frame-char-width))
         (ascii (kelsonz/test-format (kelsonz/test-node "spdlog" "cpp")))
         (cjk   (kelsonz/test-format (kelsonz/test-node "spdlog" "math"))))
    ;; 两种色标占用相同的像素宽度，标题起始列必须相同。
    (should (= (kelsonz/test-title-column ascii)
               (kelsonz/test-title-column cjk)))
    (should (= (kelsonz/test-title-column ascii)
               (+ 1
                  (* kelsonz/roam-picker-gutter-width cw)
                  (* 2 cw))))))

(ert-deftest kelsonz/roam-picker-right-edge-aligned ()
  "不同日期文案的右边缘都落在同一列。"
  (let* ((cw (frame-char-width))
         (today (kelsonz/test-format (kelsonz/test-node "a" "cpp" nil 0) 900))
         (older (kelsonz/test-format (kelsonz/test-node "b" "cpp" nil 30) 900)))
    (should (= (kelsonz/test-cols today) (kelsonz/test-cols older)))
    (should (= (kelsonz/test-cols today) (- (/ 900 cw) 2)))))

(ert-deftest kelsonz/roam-picker-long-title-truncated ()
  "超长标题被截断并带省略号，且不超出窗口。"
  (let* ((cw (frame-char-width))
         (px (* 80 cw))
         (title (apply #'concat (make-list 80 "很长的标题")))
         (line (kelsonz/test-format (kelsonz/test-node title "math") px))
         (plain (kelsonz/test-plain line)))
    (should (string-match-p "…" plain))
    (should (<= (kelsonz/test-cols line) (- (/ px cw) 2)))))

(ert-deftest kelsonz/roam-picker-narrow-window ()
  "极窄窗口只显示分类与标题，不挤出 minibuffer。"
  (let* ((cw (frame-char-width))
         (px (* 25 cw))
         (line (kelsonz/test-format (kelsonz/test-node "spdlog" "cpp") px))
         (plain (kelsonz/test-plain line)))
    (should (<= (kelsonz/test-cols line) (- (/ px cw) 2)))
    (should (string-match-p "spdlog" plain))
    (should-not (string-match-p "今天\\|[0-9][0-9]:[0-9][0-9]" plain))))

;;; ── 内容 ────────────────────────────────────────────────────

(ert-deftest kelsonz/roam-picker-hides-redundant-tag ()
  "与分类目录同名的 tag 不重复显示。"
  (let ((plain (kelsonz/test-plain
                (kelsonz/test-format
                 (kelsonz/test-node "std::vector" "cpp" '("cpp" "stl"))))))
    (should (string-match-p "#stl" plain))
    (should-not (string-match-p "#cpp" plain))))

(ert-deftest kelsonz/roam-picker-leader-toggle ()
  "引导线可关闭。"
  (let ((node (kelsonz/test-node "spdlog" "cpp")))
    (should (string-match-p "·" (kelsonz/test-plain
                                 (kelsonz/test-format node 1200))))
    (let ((kelsonz/roam-picker-leader nil))
      (should-not (string-match-p "·" (kelsonz/test-plain
                                       (kelsonz/test-format node 1200)))))))

(ert-deftest kelsonz/roam-picker-leader-exact-width ()
  "引导线在任意宽度下都严格填充指定像素数。"
  (dolist (px (number-sequence 1 40))
    (should (= px (string-width (kelsonz/roam-picker--leader px))))))

(ert-deftest kelsonz/roam-picker-many-tags-fit ()
  "tag 很多时自动丢弃末尾的 tag，行宽不溢出。"
  (let* ((cw (frame-char-width))
         (px (* 60 cw))
         (tags (mapcar (lambda (i) (format "longtag%d" i))
                       (number-sequence 1 20)))
         (line (kelsonz/test-format (kelsonz/test-node "x" "cpp" tags) px)))
    (should (<= (kelsonz/test-cols line) (- (/ px cw) 2)))
    (should (string-match-p "#longtag" (kelsonz/test-plain line)))))

(ert-deftest kelsonz/roam-picker-unknown-category ()
  "未登记目录使用灰色首字母兜底。"
  (let* ((line (kelsonz/test-format (kelsonz/test-node "misc" "zzz")))
         (plain (kelsonz/test-plain line)))
    (should (string-match-p "Zzz" plain))
    (should (eq (get-text-property 1 'face line) 'kelsonz/roam-cat-other))))

(ert-deftest kelsonz/roam-picker-label-face-applied ()
  "色标使用分类对应的 face。"
  (let ((line (kelsonz/test-format (kelsonz/test-node "x" "math"))))
    (should (eq (get-text-property 1 'face line) 'kelsonz/roam-cat-math))))

;;; ── 日记的相对日标记 ────────────────────────────────────────

(ert-deftest kelsonz/roam-picker-day-tag-labels ()
  "只把 daily 目录里今天/昨天的日期文件标成 today / yesterday。"
  (let* ((now (current-time))
         (today (format-time-string "%Y-%m-%d" now))
         (yesterday (format-time-string "%Y-%m-%d" (time-subtract now 86400)))
         (older (format-time-string "%Y-%m-%d" (time-subtract now (* 3 86400))))
         (daily (kelsonz/test-daily-node today))
         (dir (file-name-directory (org-roam-node-file daily))))
    (should (equal "today"
                   (kelsonz/roam-picker--day-tag (org-roam-node-file daily) now)))
    (should (equal "yesterday"
                   (kelsonz/roam-picker--day-tag
                    (org-roam-node-file (kelsonz/test-daily-node yesterday)) now)))
    (should-not (kelsonz/roam-picker--day-tag
                 (org-roam-node-file (kelsonz/test-daily-node older)) now))
    ;; 非 daily 目录下的同名文件不算
    (should-not (kelsonz/roam-picker--day-tag
                 (expand-file-name (concat today ".org")
                                   (expand-file-name "cpp/" kelsonz/test-roam-dir))
                 now))
    ;; 不是日期文件名的不算
    (should-not (kelsonz/roam-picker--day-tag
                 (expand-file-name "note.org" dir) now))))

(ert-deftest kelsonz/roam-picker-day-tag-in-candidate ()
  "候选行里带 #today / #yesterday，可以直接用 SPC ff 搜。"
  (let* ((now (current-time))
         (today (format-time-string "%Y-%m-%d" now))
         (yesterday (format-time-string "%Y-%m-%d" (time-subtract now 86400)))
         (older (format-time-string "%Y-%m-%d" (time-subtract now (* 3 86400)))))
    (should (string-match-p "#today"
                            (kelsonz/test-plain
                             (kelsonz/test-format (kelsonz/test-daily-node today)))))
    (should (string-match-p "#yesterday"
                            (kelsonz/test-plain
                             (kelsonz/test-format (kelsonz/test-daily-node yesterday)))))
    (should-not (string-match-p "#today\\|#yesterday"
                                (kelsonz/test-plain
                                 (kelsonz/test-format (kelsonz/test-daily-node older)))))
    ;; 开关关掉就没有标记
    (let ((kelsonz/roam-picker-day-tags nil))
      (should-not (string-match-p "#today"
                                  (kelsonz/test-plain
                                   (kelsonz/test-format (kelsonz/test-daily-node today))))))
    ;; 手写的 #today tag 不会重复显示
    (let ((plain (kelsonz/test-plain
                  (kelsonz/test-format (kelsonz/test-daily-node today '("today" "life"))))))
      (should (= 1 (let ((n 0) (start 0))
                     (while (string-match "#today" plain start)
                       (setq n (1+ n) start (match-end 0)))
                     n)))
      (should (string-match-p "#life" plain)))
    ;; 有标记的日记行依然严格占满宽度
    (dolist (px '(600 900 1200))
      (let* ((cw (frame-char-width))
             (line (kelsonz/test-format
                    (kelsonz/test-daily-node today '("life" "diary")) px)))
        (should (= (kelsonz/test-cols line) (- (/ px cw) 2)))))))

;;; ── 跨过午夜后的今日 daily note ─────────────────────────────
;;
;; 标记本身按当前时钟现算，出问题的是「有没有这一行」：候选来自 org-roam
;; 的 SQLite 缓存，而缓存只在启动和保存文件时更新。Emacs 整夜不关时，
;; 第二天既没有文件也没有缓存条目，SPC ff 里搜 #today 自然没有候选。

(defun kelsonz/test-today-file (dir)
  "Return today's daily note path inside roam DIR."
  (expand-file-name (format-time-string "journal/%Y-%m-%d.org") dir))

(defun kelsonz/test-db-node (file)
  "Return the org-roam file node for FILE, or nil."
  (seq-find (lambda (node) (equal (org-roam-node-file node) file))
            (org-roam-node-list)))

(defmacro kelsonz/test-with-roam-dir (&rest body)
  "Run BODY with a throwaway roam directory and database."
  (declare (indent 0))
  `(let* ((dir (file-name-as-directory (make-temp-file "kelsonz-roam-day-" t)))
          (org-roam-directory dir)
          (org-roam-dailies-directory "journal/")
          (org-roam-db-location (expand-file-name "test.db" dir)))
     (unwind-protect
         (progn ,@body)
       (ignore-errors (org-roam-db--close))
       (ignore-errors (delete-directory dir t)))))

(ert-deftest kelsonz/roam-picker-ensure-today-creates-and-indexes ()
  "新的一天还没有文件时，补上文件并写进缓存，候选里带 #today。"
  (kelsonz/test-with-roam-dir
    (let ((file (kelsonz/test-today-file org-roam-directory)))
      (should-not (file-exists-p file))
      (should (equal file (kelsonz/roam-picker--ensure-today)))
      (should (file-exists-p file))
      (should (equal "today" (kelsonz/roam-picker--day-tag file)))
      ;; 缓存里有这一条，SPC ff 才看得见
      (let ((node (kelsonz/test-db-node file)))
        (should node)
        (should (string-match-p "#today"
                                (kelsonz/test-plain (kelsonz/test-format node))))))))

(ert-deftest kelsonz/roam-picker-ensure-today-refreshes-stale-entry ()
  "文件在别处被改过（iCloud / 另一台机器）时，缓存跟着刷新。"
  (kelsonz/test-with-roam-dir
    (let ((file (kelsonz/roam-picker--ensure-today)))
      (should file)
      (should (equal (format-time-string "%Y-%m-%d")
                     (org-roam-node-title (kelsonz/test-db-node file))))
      (with-temp-file file
        (insert ":PROPERTIES:\n:ID: 11111111-2222-3333-4444-555555555555\n"
                ":END:\n#+title: 改过的标题\n"))
      (kelsonz/roam-picker--ensure-today)
      (should (equal "改过的标题" (org-roam-node-title (kelsonz/test-db-node file)))))))

(ert-deftest kelsonz/roam-picker-ensure-today-can-be-disabled ()
  "关掉开关后不动笔记目录。"
  (kelsonz/test-with-roam-dir
    (let ((kelsonz/roam-picker-ensure-today nil)
          (file (kelsonz/test-today-file org-roam-directory)))
      (should-not (kelsonz/roam-picker--ensure-today))
      (should-not (file-exists-p file)))))

(ert-deftest kelsonz/roam-picker-roam-find-ensures-today ()
  "SPC ff 在读取候选之前就把今天的日记补好了。"
  (kelsonz/test-with-roam-dir
    (let* ((file (kelsonz/test-today-file org-roam-directory))
           (ready nil))
      (cl-letf (((symbol-function 'org-roam-node-read)
                 (lambda (&rest _)
                   (setq ready (file-exists-p file))
                   (org-roam-node-create :id "x" :title "x" :file file
                                         :level 0)))
                ((symbol-function 'org-roam-node-visit) #'ignore))
        (kelsonz/roam-find)
        (should ready)))))

;;; ── 时间 ────────────────────────────────────────────────────

(ert-deftest kelsonz/roam-picker-modified-labels ()
  "修改时间文案：今天 HH:MM、昨天、N 天前、MM-DD、YYYY-MM。"
  (should (string-match-p "\\`[0-9][0-9]:[0-9][0-9]\\'"
                          (kelsonz/roam-picker--modified (float-time))))
  (should (equal "昨天"
                 (kelsonz/roam-picker--modified
                  (float-time (time-subtract (current-time) 86400)))))
  (should (equal "3 天前"
                 (kelsonz/roam-picker--modified
                  (float-time (time-subtract (current-time) (* 3 86400))))))
  (should (string-match-p "\\`[0-9][0-9]-[0-9][0-9]\\'"
                          (kelsonz/roam-picker--modified
                           (float-time (time-subtract (current-time)
                                                      (* 30 86400))))))
  (should (string-match-p "\\`[0-9][0-9][0-9][0-9]-[0-9][0-9]\\'"
                          (kelsonz/roam-picker--modified
                           (float-time (time-subtract (current-time)
                                                      (* 400 86400)))))))

;;; ── 集成 ────────────────────────────────────────────────────

(ert-deftest kelsonz/roam-picker-type-method ()
  "org-roam-node-type 返回笔记所在目录名。"
  (should (equal "math" (org-roam-node-type
                         (kelsonz/test-node "x" "math")))))

(ert-deftest kelsonz/roam-picker-template-installed ()
  "display-template 已换成格式化函数。"
  (should (eq org-roam-node-display-template
              #'kelsonz/roam-picker-format)))

(ert-deftest kelsonz/roam-picker-command-exists ()
  "SPC ff 命令存在。"
  (should (commandp 'kelsonz/roam-find)))

(ert-deftest kelsonz/roam-picker-faces-defined ()
  "主题里定义了选择器用到的 face。"
  (dolist (face '(kelsonz/roam-cat-cpp kelsonz/roam-cat-math
                  kelsonz/roam-cat-ai kelsonz/roam-cat-journal
                  kelsonz/roam-cat-other kelsonz/roam-tag
                  kelsonz/roam-day-today kelsonz/roam-day-yesterday
                  kelsonz/roam-time kelsonz/roam-sep))
    (should (facep face)))
  (should (equal "#A93F2C"
                 (face-attribute 'kelsonz/roam-cat-cpp :foreground)))
  (should (equal "#2A5C8A"
                 (face-attribute 'completions-common-part :foreground))))

(ert-deftest kelsonz/roam-picker-selected-bar ()
  "选中行把行首空白换成分类色竖条，非选中行不变。"
  (let* ((line (kelsonz/test-format (kelsonz/test-node "x" "math")))
         (fn (lambda (&rest _) (copy-sequence line)))
         (vertico--index 0)
         (selected (kelsonz/roam-picker--selected-bar fn line "" "" 0 nil))
         (other (kelsonz/roam-picker--selected-bar fn line "" "" 1 nil))
         (foreign (kelsonz/roam-picker--selected-bar
                   (lambda (&rest _) "not-ours") "not-ours" "" "" 0 nil))
         (display (get-text-property 0 'display selected)))
    (should (equal "▎" (substring-no-properties display)))
    (should (equal (face-attribute 'kelsonz/roam-cat-math :foreground)
                   (plist-get (get-text-property 0 'face display) :foreground)))
    ;; 不能带 :weight，否则竖条会渲染成 20px 宽，把整行右移。
    (should-not (plist-get (get-text-property 0 'face display) :weight))
    (should-not (get-text-property 0 'display other))
    ;; 非本选择器的候选（行首没有分类属性）不能动，否则会吃掉第一个字符。
    (should (equal "not-ours" foreign))
    (should-not (get-text-property 0 'display foreign))))

(provide 'kelsonz-roam-picker-test)
;;; kelsonz-roam-picker-test.el ends here

;;;###autoload
(ert-run-tests-batch-and-exit)
