;;; kelsonz-org-preview.el --- Org 公式预览的批量并行渲染  -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; 为什么 org 自带的预览不能并行？
;;
;; `org-format-latex' 是一个同步循环：对每个公式依次调用
;; `org-create-formula-image'，后者用 `call-process' 等 xelatex 跑完、
;; 再等 dvisvgm 跑完才返回。Emacs 的 Lisp 线程是协作式的（同一个 OS
;; 线程），等待子进程时整个 Emacs 都停住，所以既不能“边跑边响应”，也
;; 没法在 Lisp 层并行——真正的并行只能来自外部进程。
;;
;; 这里做两件事：
;;
;; 1. 把缺缓存的公式交给多个 `emacs --batch' 子进程，每个子进程用
;;    一次 xelatex + 一次 dvisvgm 渲染一整批公式（一个公式一页），再按
;;    org 的缓存文件名原子写回。xelatex 的启动/宏包/字体开销被整批
;;    摊薄：几百张公式从约 150 秒降到几秒。
;;
;; 2. 通过 advice 接管 `org--latex-preview-region'：`#+STARTUP:
;;    latexpreview'、`org-latex-preview'、缩放重渲等入口只要缺图达到
;;    阈值，就先返回、后台渲染，完成后只做 overlay 放置。Emacs 不再卡
;;    在打开笔记的瞬间。
;;
;; 缓存键仍然是 org 自己的 hash（preamble、颜色、:scale 都在里面），所以
;; 结果与逐条渲染完全等价；换主题/改字号会整篇重渲，但现在只需几秒，
;; 而且是后台跑，不再卡住 Emacs。
;;
;; 用法：
;;   - 默认自动生效；`kelsonz/org-preview-async' 可关掉。
;;   - `M-x kelsonz/org-preview-fast' 强制立即后台渲染当前 buffer。
;;   - `M-x kelsonz/org-preview-cancel' 取消正在跑的批次。
;;   - `M-x kelsonz/org-preview-lint' 列出当前 buffer 里有问题的公式
;;     （括号/环境/&/$ 不配对、\operator 手误、数学模式中文等）。

;;; Code:

(require 'cl-lib)
(require 'seq)
(require 'subr-x)

;; org 相关符号（本文件不强制 require org，避免拖慢启动）
(declare-function org--latex-preview-region "org")
(declare-function org-latex-color-format "org")
(declare-function org-latex-make-preamble "ox-latex")
(declare-function org-export-get-environment "ox")
(declare-function org-export-get-backend "ox")
(declare-function org-element-context "org-element")
(declare-function org-element-parse-buffer "org-element")
(declare-function org-element-map "org-element")
(declare-function org-element-type "org-element")
(declare-function org-element-begin "org-element")
(declare-function org-element-end "org-element")
(declare-function org-element-property "org-element")
(defvar org-preview-latex-image-directory)
(defvar org-preview-latex-default-process)
(defvar org-preview-latex-process-alist)
(defvar org-format-latex-options)
(defvar org-format-latex-header)
(defvar org-latex-default-packages-alist)
(defvar org-latex-packages-alist)

(defgroup kelsonz-org-preview nil
  "Fast, asynchronous LaTeX previews for Org."
  :group 'org
  :prefix "kelsonz/org-preview-")

(defcustom kelsonz/org-preview-async t
  "非 nil 时，缺图较多的情况下自动改用后台批量渲染。"
  :type 'boolean)

(defcustom kelsonz/org-preview-threshold 3
  "缺图数量达到该值时走后台批量渲染；更少时直接用 org 的同步路径。"
  :type 'natnum)

(defcustom kelsonz/org-preview-jobs nil
  "并行 worker 数。nil 表示按 CPU 数自动决定（2..6）。"
  :type '(choice (const :tag "自动" nil) natnum))

(defcustom kelsonz/org-preview-batch-size 40
  "每个 LaTeX 文档最多放多少张公式。
小一点可以在某张公式把 TeX 状态搞坏时减少重编译的代价。"
  :type 'natnum)

(defcustom kelsonz/org-preview-timeout 300
  "后台批次超时秒数，超时后取消。"
  :type 'natnum)

(defconst kelsonz/org-preview--worker
  (expand-file-name "kelsonz-org-preview-worker.el"
                    (or (and load-file-name
                             (file-name-directory load-file-name))
                        (expand-file-name "lisp/" user-emacs-directory)))
  "worker 脚本路径。")

;;; ---------------------------------------------------------------------
;;; 主进程：收集缺图任务
;;; ---------------------------------------------------------------------

(defun kelsonz/org-preview--supported-p ()
  "当前环境能否使用批量渲染。"
  (and (display-graphic-p)
       ;; 缺 TeX 时不要起一批注定失败的 worker
       (executable-find "xelatex")
       (executable-find "dvisvgm")
       (fboundp 'org-create-formula-image)
       (fboundp 'org-latex-make-preamble)
       (let* ((info (cdr (assq org-preview-latex-default-process
                               org-preview-latex-process-alist)))
              (compiler (plist-get info :latex-compiler))
              (converter (plist-get info :image-converter)))
         (and (equal (plist-get info :image-output-type) "svg")
              (consp compiler)
              (consp converter)
              (cl-every #'stringp (append compiler converter))
              ;; 批量出图依赖 dvisvgm 的 --page / %p 分页输出
              (string-match-p "\\bdvisvgm\\b" (string-join converter " "))))))

(defun kelsonz/org-preview--color (color face attr)
  "按 org 的规则解析 COLOR（`auto' / `default' / 具体颜色）。"
  (cond ((eq color 'auto) (face-attribute (or face 'default) attr nil 'default))
        ((eq color 'default) (face-attribute 'default attr nil))
        (t color)))

(defun kelsonz/org-preview--latex-rgb (color)
  "把颜色名转成 LaTeX 的 `r,g,b'；nil / Transparent 返回 nil。"
  (cond ((null color) nil)
        ((equal color "Transparent") nil)
        (t (org-latex-color-format color))))

(defconst kelsonz/org-preview--display-envs
  '("equation" "equation*" "align" "align*" "gather" "gather*"
    "multline" "multline*" "eqnarray" "eqnarray*" "flalign" "flalign*"
    "alignat" "alignat*" "displaymath" "math")
  "不能互相嵌套的 display 数学环境。")

(defun kelsonz/org-preview--braces-p (value)
  "VALUE 的花括号是否配对（跳过 `\\{' `\\}'）。"
  (let ((i 0) (n (length value)) (depth 0) (ok t))
    (while (and ok (< i n))
      (let ((c (aref value i)))
        (cond
         ((and (= c ?\\) (< (1+ i) n))
          (setq i (+ i 2)))
         ((= c ?{)
          (setq depth (1+ depth) i (1+ i)))
         ((= c ?})
          (setq depth (1- depth) i (1+ i))
          (when (< depth 0) (setq ok nil)))
         (t (setq i (1+ i))))))
    (and ok (zerop depth))))

(defun kelsonz/org-preview--envs-p (value)
  "VALUE 的 \\begin/\\end 是否配对，且没有嵌套 display 环境。"
  (let ((pos 0) (stack nil) (display nil) (ok t))
    (while (and ok (string-match "\\\\\\(begin\\|end\\){\\([^}]*\\)}" value pos))
      (let ((kind (match-string 1 value))
            (name (string-trim (match-string 2 value))))
        (setq pos (match-end 0))
        (if (equal kind "begin")
            (progn
              (when (member name kelsonz/org-preview--display-envs)
                (if display (setq ok nil) (setq display name)))
              (push name stack))
          (if (or (null stack) (not (equal (car stack) name)))
              (setq ok nil)
            (when (equal name display) (setq display nil))
            (pop stack)))))
    (and ok (null stack))))

(defconst kelsonz/org-preview--align-envs
  '("align" "align*" "aligned" "alignat" "alignat*" "array" "matrix"
    "pmatrix" "bmatrix" "Bmatrix" "vmatrix" "Vmatrix" "cases" "split"
    "eqnarray" "eqnarray*" "gather" "gather*" "multline" "multline*")
  "允许出现 `&' 的对齐/矩阵环境。")

(defun kelsonz/org-preview--ampersands-p (value)
  "有 `&' 时必须处在对齐/矩阵环境里，否则会报 Misplaced alignment tab。"
  (or (not (string-match-p "&" (replace-regexp-in-string "\\\\&" "" value)))
      (let ((pos 0) (ok nil))
        (while (string-match "\\\\begin{\\([^}]*\\)}" value pos)
          (when (member (string-trim (match-string 1 value))
                        kelsonz/org-preview--align-envs)
            (setq ok t))
          (setq pos (match-end 0)))
        ok)))

(defun kelsonz/org-preview--left-right-p (value)
  "VALUE 里 \\left 与 \\right 数量是否一致。"
  (let ((pos 0) (left 0) (right 0))
    (while (string-match "\\\\\\(left\\|right\\)\\_>" value pos)
      (if (equal (match-string 1 value) "left")
          (setq left (1+ left))
        (setq right (1+ right)))
      (setq pos (match-end 0)))
    (= left right)))

(defun kelsonz/org-preview--dollars-p (value)
  "未转义的 `$' 数量是否为偶数。
环境里嵌的 `$...$' 也算，避免 `\\begin{equation*} ... $x$_{1}$ ...'
这种内层不配平的情况漏检。"
  (let ((s (replace-regexp-in-string "\\\\\\$" "" value)))
    (zerop (% (cl-count ?$ s) 2))))

(defun kelsonz/org-preview--safe-p (value)
  "粗略判断 VALUE 能否安全地放进批量文档。
只做静态检查：真正的排版错误仍由 worker 按日志逐条回退。"
  (and (kelsonz/org-preview--braces-p value)
       (kelsonz/org-preview--envs-p value)
       (kelsonz/org-preview--ampersands-p value)
       (kelsonz/org-preview--left-right-p value)
       (kelsonz/org-preview--dollars-p value)))

;;; ---------------------------------------------------------------------
;;; 公式检查（M-x kelsonz/org-preview-lint）
;;; ---------------------------------------------------------------------

(defconst kelsonz/org-preview--cjk-regexp
  "[一-鿿，。；：！？、（）【】「」《》]"
  "数学模式里会出现、但导出 PDF 时会被丢掉的 CJK 字符。")

(defun kelsonz/org-preview--strip-text (value)
  "去掉 VALUE 里 `\\text{...}' / `\\mbox{...}' 的内容。
这样 `$\\text{中文}$' 不会被误报，而 `$中文$' 会。"
  (let ((s value))
    (while (string-match "\\\\\\(?:text[a-zA-Z]*\\|mbox\\)\\s-*{" s)
      (let ((i (match-end 0))
            (depth 1)
            (n (length s)))
        (while (and (> depth 0) (< i n))
          (cond ((eq (aref s i) ?{) (setq depth (1+ depth)))
                ((eq (aref s i) ?}) (setq depth (1- depth))))
          (setq i (1+ i)))
        (setq s (concat (substring s 0 (match-beginning 0))
                        (substring s i)))))
    s))

(defun kelsonz/org-preview--cjk-outside-text-p (value)
  "VALUE 的数学模式里是否有中文（导出会缺字）。"
  (string-match-p kelsonz/org-preview--cjk-regexp
                  (kelsonz/org-preview--strip-text value)))

(defun kelsonz/org-preview--issues (value)
  "返回 VALUE 的问题说明列表；nil 表示静态检查通过。"
  (let (issues)
    (unless (kelsonz/org-preview--braces-p value)
      (push "花括号不配对" issues))
    (unless (kelsonz/org-preview--envs-p value)
      (push "环境不配对/嵌套非法" issues))
    (unless (kelsonz/org-preview--ampersands-p value)
      (push "& 不在对齐环境" issues))
    (unless (kelsonz/org-preview--left-right-p value)
      (push "\\left/\\right 不配对" issues))
    (unless (kelsonz/org-preview--dollars-p value)
      (push "$ 不配对" issues))
    (when (string-match-p "\\\\operator\\b" value)
      (push "疑似 \\operator（应为 \\operatorname）" issues))
    (when (string-match-p "\\\\item\\b" value)
      (push "\\item 出现在公式里" issues))
    (when (kelsonz/org-preview--cjk-outside-text-p value)
      (push "数学模式中文（建议改用 \\text{}）" issues))
    (nreverse issues)))

(defun kelsonz/org-preview--one-line (value)
  (let ((s (string-trim (replace-regexp-in-string "[ \t\r\n]+" " " value))))
    (if (> (length s) 110)
        (concat (substring s 0 107) "...")
      s)))

(defun kelsonz/org-preview--show-lint (file issues)
  (let ((buf (get-buffer-create "*Org LaTeX Lint*")))
    (with-current-buffer buf
      (let ((inhibit-read-only t))
        (erase-buffer)
        (special-mode)
        (insert (format "公式检查：%s\n%d 处问题；RET 跳转，q 退出。\n\n"
                        file (length issues)))
        (dolist (issue issues)
          (let ((start (point)))
            (insert (format "%5d  %-30s  %s\n"
                            (plist-get issue :line)
                            (string-join (plist-get issue :reasons) "；")
                            (plist-get issue :snippet)))
            (make-text-button start (line-end-position)
                              'action (lambda (_button)
                                        (find-file-other-window file)
                                        (goto-char (plist-get issue :pos))
                                        (recenter))
                              'follow-link t
                              'help-echo "跳转到该公式")))
        (goto-char (point-min))
        (forward-line 2)))
    (display-buffer buf)))

(defun kelsonz/org-preview-lint ()
  "检查当前 org buffer 的公式，列出预览/导出会出问题的地方。"
  (interactive)
  (unless (derived-mode-p 'org-mode)
    (user-error "只在 org-mode buffer 里使用"))
  (require 'org-element)
  (let ((file (or (buffer-file-name) (buffer-name)))
        (issues nil))
    (org-element-map (org-element-parse-buffer)
        '(latex-fragment latex-environment)
      (lambda (el)
        (let ((value (org-element-property :value el))
              (pos (org-element-begin el)))
          (let ((reasons (kelsonz/org-preview--issues value)))
            (when reasons
              (push (list :pos pos
                          :line (line-number-at-pos pos)
                          :reasons reasons
                          :snippet (kelsonz/org-preview--one-line value))
                    issues))))))
    (setq issues (nreverse issues))
    (if (null issues)
        (message "公式检查通过：没有结构问题，也没有数学模式中文")
      (kelsonz/org-preview--show-lint file issues))))

(defun kelsonz/org-preview--make-task (ctx opts dir ext)
  "为 LaTeX 元素 CTX 生成一个任务 plist。"
  (let* ((cbeg (org-element-begin ctx))
         (value (org-element-property :value ctx))
         (face (save-excursion (goto-char cbeg) (face-at-point)))
         (fg (kelsonz/org-preview--color
              (plist-get opts :foreground) face :foreground))
         (bg (kelsonz/org-preview--color
              (plist-get opts :background) face :background))
         ;; 与 `org-format-latex' 内部完全一致的 hash
         (hash (sha1 (prin1-to-string
                      (list org-format-latex-header
                            org-latex-default-packages-alist
                            org-latex-packages-alist
                            opts 'forbuffer value fg bg)))))
    (list :value value
          :outfile (format "%s_%s.%s" dir hash ext)
          :fg fg
          :bg bg)))

(defun kelsonz/org-preview--collect (beg end)
  "收集 [BEG END) 里缺失缓存的公式。
返回 plist 列表，每项含 :value :outfile :fg :bg。
hash 与 org 的 `org-format-latex' 一致，所以生成的文件会被直接复用。"
  (let* ((dir (expand-file-name (concat org-preview-latex-image-directory "org-ltximg")
                                default-directory))
         (info (cdr (assq org-preview-latex-default-process
                          org-preview-latex-process-alist)))
         (ext (or (plist-get info :image-output-type) "png"))
         (opts org-format-latex-options)
         (re "\\$\\|\\\\[([]\\|^[ \t]*\\\\begin{[A-Za-z0-9*]+}")
         (seen (make-hash-table :test #'equal))
         tasks)
    (save-excursion
      (goto-char beg)
      (while (re-search-forward re end t)
        ;; 和 org 一样，在匹配末尾判断是否已经有 overlay
        (unless (eq (get-char-property (point) 'org-overlay-type)
                    'org-latex-overlay)
          (let ((ctx (ignore-errors (org-element-context))))
            (when (and ctx
                       (memq (org-element-type ctx)
                             '(latex-environment latex-fragment)))
              (let* ((task (kelsonz/org-preview--make-task ctx opts dir ext))
                     (outfile (plist-get task :outfile)))
                (unless (or (gethash outfile seen)
                            (file-exists-p outfile))
                  (puthash outfile t seen)
                  (push task tasks)))
              ;; 跳过整个元素，避免把结尾的 $ 或 \end{...} 重复算一遍
              (goto-char (max (point) (or (org-element-end ctx) (point)))))))))
    (nreverse tasks)))

;;; ---------------------------------------------------------------------
;;; 主进程：分批、派发、收尾
;;; ---------------------------------------------------------------------

(defvar kelsonz/org-preview--buffer nil)
(defvar kelsonz/org-preview--region nil)
(defvar kelsonz/org-preview--whole-buffer nil)
(defvar kelsonz/org-preview--tasks nil)
(defvar kelsonz/org-preview--procs nil)
(defvar kelsonz/org-preview--errbufs nil)
(defvar kelsonz/org-preview--data-files nil)
(defvar kelsonz/org-preview--timer nil)
(defvar kelsonz/org-preview--start 0)
(defvar kelsonz/org-preview--total 0)
(defvar kelsonz/org-preview--done 0)
(defvar kelsonz/org-preview--failed 0)
(defvar kelsonz/org-preview--failures nil)
(defvar kelsonz/org-preview--orig-mode-line nil)
(defvar kelsonz/org-preview--inhibit nil)
(defvar kelsonz/org-preview--queue nil)

(defun kelsonz/org-preview--emacs ()
  "返回可用于 `--batch' 的 emacs 可执行文件。"
  (let (candidates)
    (when (bound-and-true-p invocation-directory)
      (push (expand-file-name invocation-name invocation-directory) candidates)
      (push (expand-file-name "Emacs" invocation-directory) candidates))
    (when-let* ((f (executable-find "emacs"))) (push f candidates))
    (when-let* ((f (executable-find "Emacs"))) (push f candidates))
    (or (cl-find-if (lambda (f) (and f (file-executable-p f))) candidates)
        (user-error "找不到 emacs 可执行文件"))))

(defun kelsonz/org-preview--preamble ()
  (require 'ox-latex)
  (org-latex-make-preamble
   (org-export-get-environment (org-export-get-backend 'latex))
   org-format-latex-header 'snippet))

(defun kelsonz/org-preview--make-chunks (fg bg safe bucket)
  "把 BUCKET 切成块；SAFE 为 nil 时用更小的块并标记逐条渲染。"
  (let ((size (if safe kelsonz/org-preview-batch-size 2))
        chunks)
    (while bucket
      (let* ((n (min size (length bucket)))
             (take (seq-take bucket n))
             (chunk (list :fg (or (kelsonz/org-preview--latex-rgb fg) "0,0,0")
                          :bg (kelsonz/org-preview--latex-rgb bg)
                          :single (not safe)
                          :tasks (mapcar (lambda (task)
                                           (list (plist-get task :value)
                                                 (plist-get task :outfile)))
                                         take))))
        (push chunk chunks)
        (setq bucket (nthcdr n bucket))))
    (nreverse chunks)))

(defun kelsonz/org-preview--chunks (tasks)
  "按 (fg bg safe) 分组并切块。
能通过静态检查的公式走批量文档；有疑问的单独渲染，避免一张坏公式
把整批 TeX 状态带偏。"
  (let ((groups (make-hash-table :test #'equal))
        chunks)
    (dolist (task tasks)
      (let* ((safe (kelsonz/org-preview--safe-p (plist-get task :value)))
             (key (list (plist-get task :fg) (plist-get task :bg) safe)))
        (puthash key (cons task (gethash key groups)) groups)))
    (maphash
     (lambda (key bucket)
       (setq chunks
             (nconc (kelsonz/org-preview--make-chunks
                     (nth 0 key) (nth 1 key) (nth 2 key)
                     (nreverse bucket))
                    chunks)))
     groups)
    (nreverse chunks)))

(defun kelsonz/org-preview--partition (chunks jobs)
  "把 CHUNKS 分给 JOBS 个 worker，按公式数做 LPT 均衡。"
  (let ((bins (make-vector jobs nil))
        (loads (make-vector jobs 0))
        (sorted (sort (copy-sequence chunks)
                      (lambda (a b)
                        (> (length (plist-get a :tasks))
                           (length (plist-get b :tasks)))))))
    (dolist (chunk sorted)
      (let ((idx 0) (best most-positive-fixnum))
        (dotimes (i jobs)
          (when (< (aref loads i) best)
            (setq best (aref loads i) idx i)))
        (aset bins idx (cons chunk (aref bins idx)))
        (aset loads idx (+ (aref loads idx)
                           (length (plist-get chunk :tasks))))))
    (mapcar #'nreverse (append bins nil))))

(defun kelsonz/org-preview--dispatch (buffer tasks)
  "在 BUFFER 中为 TASKS 启动后台批次。"
  (let* ((info (cdr (assq org-preview-latex-default-process
                          org-preview-latex-process-alist)))
         (preamble (kelsonz/org-preview--preamble))
         (dpi (if (fboundp 'org--get-display-dpi)
                  (condition-case nil (org--get-display-dpi) (error 140))
                140))
         (scale (or (plist-get org-format-latex-options :scale) 1.0))
         (isa (or (car (plist-get info :image-size-adjust)) 1.0))
         (chunks (kelsonz/org-preview--chunks tasks))
         (jobs (max 1 (min (or kelsonz/org-preview-jobs
                               (max 2 (min 6 (/ (num-processors) 2))))
                           (length chunks))))
         (emacs (kelsonz/org-preview--emacs))
         (data-files nil)
         (procs nil)
         (errbufs nil))
    (setq kelsonz/org-preview--buffer buffer
          kelsonz/org-preview--tasks tasks
          kelsonz/org-preview--start (float-time)
          kelsonz/org-preview--total (length tasks)
          kelsonz/org-preview--done 0
          kelsonz/org-preview--failed 0
          kelsonz/org-preview--failures nil)
    (with-current-buffer buffer
      (setq kelsonz/org-preview--orig-mode-line
            (cons (local-variable-p 'mode-line-process) mode-line-process)))
    (cl-loop for slice in (kelsonz/org-preview--partition chunks jobs)
             for i from 0
             do
             (let* ((data (list :preamble preamble
                                :compile (plist-get info :latex-compiler)
                                :convert (plist-get info :image-converter)
                                :dpi dpi
                                :scale-factor (* isa scale (/ (float dpi) 140.0))
                                :chunks slice))
                    (file (make-temp-file "korgpv-data-" nil ".el")))
               (let ((coding-system-for-write 'utf-8-unix))
                 (with-temp-file file
                   (prin1 data (current-buffer))))
               (push file data-files)
               (let ((errbuf (generate-new-buffer " *korgpv-stderr*"))
                     (process-environment
                      (cons (format "KORGPV_DATA=%s" file) process-environment)))
                 (push errbuf errbufs)
                 (push (make-process
                        :name (format "korgpv-%d" i)
                        :command (list emacs "--batch" "-Q"
                                       "--eval" "(setq load-prefer-newer t)"
                                       "-l" kelsonz/org-preview--worker)
                        :coding 'utf-8-unix
                        :connection-type 'pipe
                        :noquery t
                        :filter #'kelsonz/org-preview--filter
                        :sentinel #'kelsonz/org-preview--sentinel
                        :stderr errbuf)
                       procs))))
    (setq kelsonz/org-preview--data-files data-files
          kelsonz/org-preview--errbufs errbufs
          kelsonz/org-preview--procs procs)
    (kelsonz/org-preview--progress)
    (setq kelsonz/org-preview--timer
          (run-with-timer 0.2 0.2 #'kelsonz/org-preview--poll))))

(defun kelsonz/org-preview--sentinel (proc _event)
  "进程结束时触发一次检查；比纯定时器更可靠。"
  (unless (process-live-p proc)
    (kelsonz/org-preview--poll)))

(defun kelsonz/org-preview--filter (proc chunk)
  "解析 worker 的进度输出。"
  (let* ((pending (or (process-get proc 'korgpv-pending) ""))
         (text (concat pending chunk))
         (lines (split-string text "\n")))
    (process-put proc 'korgpv-pending (car (last lines)))
    (dolist (line (butlast lines))
      (cond
       ((string-match "\\`DONE \\([0-9]+\\)" line)
        (setq kelsonz/org-preview--done
              (+ kelsonz/org-preview--done
                 (string-to-number (match-string 1 line))))
        (kelsonz/org-preview--progress))
       ((string-prefix-p "FAIL " line)
        (setq kelsonz/org-preview--failed (1+ kelsonz/org-preview--failed))
        (push line kelsonz/org-preview--failures))))))

(defun kelsonz/org-preview--progress ()
  "在 mode line 上显示进度。"
  (let ((buf kelsonz/org-preview--buffer)
        (done kelsonz/org-preview--done)
        (total kelsonz/org-preview--total))
    (when (buffer-live-p buf)
      (with-current-buffer buf
        (setq-local mode-line-process
                    (list (format " 公式%d/%d" done total)))))))

(defun kelsonz/org-preview--poll ()
  "定时检查 worker；全部结束后收尾。"
  (when kelsonz/org-preview--procs
    (cond
     ((> (- (float-time) kelsonz/org-preview--start)
         kelsonz/org-preview-timeout)
      (message "公式预览超时（%d 秒），已取消" kelsonz/org-preview-timeout)
      (kelsonz/org-preview--finish t))
     ((cl-every (lambda (proc) (not (process-live-p proc)))
                kelsonz/org-preview--procs)
      (kelsonz/org-preview--finish nil)))))

(defun kelsonz/org-preview--restore-mode-line (buf)
  (when (buffer-live-p buf)
    (with-current-buffer buf
      (let ((orig kelsonz/org-preview--orig-mode-line))
        (if (and orig (car orig))
            (setq-local mode-line-process (cdr orig))
          (kill-local-variable 'mode-line-process))))))

(defun kelsonz/org-preview--abort ()
  "清掉半启动/运行中的批次，不放置 overlay。"
  (when kelsonz/org-preview--timer
    (cancel-timer kelsonz/org-preview--timer))
  (dolist (proc kelsonz/org-preview--procs)
    (when (process-live-p proc) (delete-process proc)))
  (dolist (file kelsonz/org-preview--data-files)
    (ignore-errors (delete-file file)))
  (dolist (errbuf kelsonz/org-preview--errbufs)
    (when (buffer-live-p errbuf) (kill-buffer errbuf)))
  (when (buffer-live-p kelsonz/org-preview--buffer)
    (kelsonz/org-preview--restore-mode-line kelsonz/org-preview--buffer))
  (setq kelsonz/org-preview--buffer nil
        kelsonz/org-preview--region nil
        kelsonz/org-preview--whole-buffer nil
        kelsonz/org-preview--tasks nil
        kelsonz/org-preview--procs nil
        kelsonz/org-preview--errbufs nil
        kelsonz/org-preview--data-files nil
        kelsonz/org-preview--timer nil
        kelsonz/org-preview--total 0
        kelsonz/org-preview--done 0
        kelsonz/org-preview--failed 0
        kelsonz/org-preview--failures nil
        kelsonz/org-preview--orig-mode-line nil))

(defun kelsonz/org-preview--finish (&optional cancelled)
  "结束当前批次；CANCELLED 时不做放置。"
  (when kelsonz/org-preview--timer
    (cancel-timer kelsonz/org-preview--timer)
    (setq kelsonz/org-preview--timer nil))
  (let* ((buf kelsonz/org-preview--buffer)
         (tasks kelsonz/org-preview--tasks)
         (region kelsonz/org-preview--region)
         (whole kelsonz/org-preview--whole-buffer)
         (elapsed (- (float-time) kelsonz/org-preview--start))
         (installed 0))
    (dolist (proc kelsonz/org-preview--procs)
      (when (process-live-p proc) (delete-process proc)))
    (dolist (file kelsonz/org-preview--data-files)
      (ignore-errors (delete-file file)))
    (dolist (errbuf kelsonz/org-preview--errbufs)
      (when (buffer-live-p errbuf) (kill-buffer errbuf)))
    (when (buffer-live-p buf)
      (kelsonz/org-preview--restore-mode-line buf))
    (when (and (not cancelled) (buffer-live-p buf) tasks)
      (when (eq (buffer-local-value 'major-mode buf) 'org-mode)
        (condition-case err
            (with-current-buffer buf
              (let ((kelsonz/org-preview--inhibit t))
                (save-restriction
                  (widen)
                  (if whole
                      (org--latex-preview-region (point-min) (point-max))
                    (org--latex-preview-region
                     (max (point-min) (car region))
                     (min (point-max) (cdr region)))))))
          (error (message "公式预览放置失败：%s" err))))
      ;; 放置过程中 org 会把仍缺的图同步补上，所以完成后再统计
      (setq installed
            (seq-count (lambda (task)
                         (file-exists-p (plist-get task :outfile)))
                       tasks)))
    (setq kelsonz/org-preview--buffer nil
          kelsonz/org-preview--region nil
          kelsonz/org-preview--whole-buffer nil
          kelsonz/org-preview--tasks nil
          kelsonz/org-preview--procs nil
          kelsonz/org-preview--errbufs nil
          kelsonz/org-preview--data-files nil
          kelsonz/org-preview--total 0
          kelsonz/org-preview--done 0
          kelsonz/org-preview--failed 0
          kelsonz/org-preview--failures nil
          kelsonz/org-preview--orig-mode-line nil)
    (cond
     (cancelled (message "公式预览已取消"))
     (t (message "公式预览：%d 张就绪%s，用时 %.1fs"
                 installed
                 (if (< installed (length tasks))
                     (format "（%d 张回退串行）" (- (length tasks) installed))
                   "")
                 elapsed)))
    (kelsonz/org-preview--next)))

;;; ---------------------------------------------------------------------
;;; 队列与入口
;;; ---------------------------------------------------------------------

(defun kelsonz/org-preview--next ()
  "启动队列里的下一个请求。"
  (let (entry)
    (while (and (null entry) kelsonz/org-preview--queue)
      (setq entry (pop kelsonz/org-preview--queue))
      (unless (and (buffer-live-p (car entry))
                   (eq (buffer-local-value 'major-mode (car entry)) 'org-mode))
        (setq entry nil)))
    (when entry
      (with-current-buffer (car entry)
        (let ((tasks (kelsonz/org-preview--collect (nth 1 entry) (nth 2 entry))))
          (cond
           ((and (>= (length tasks) kelsonz/org-preview-threshold)
                 (kelsonz/org-preview--supported-p))
            (setq kelsonz/org-preview--region (list (nth 1 entry) (nth 2 entry))
                  kelsonz/org-preview--whole-buffer
                  (and (= (point-min) (nth 1 entry))
                       (= (point-max) (nth 2 entry))))
            (condition-case err
                (kelsonz/org-preview--dispatch (current-buffer) tasks)
              (error (message "公式预览排队启动失败：%s" err))))
           (t
            (let ((kelsonz/org-preview--inhibit t))
              (org--latex-preview-region (nth 1 entry) (nth 2 entry))))))))))

(defun kelsonz/org-preview--around (fn beg end)
  "接管 `org--latex-preview-region'：缺图多时改为后台批量渲染。"
  ;; 先让 init-latex 的锚点逻辑按当前字高更新 :scale，否则批量会用旧
  ;; scale 渲染、放置时 hash 全不命中，反而整篇回退串行。
  (when (fboundp 'kelsonz/latex-preview--prepare)
    (kelsonz/latex-preview--prepare))
  (if (or kelsonz/org-preview--inhibit
          (not kelsonz/org-preview-async)
          (not (kelsonz/org-preview--supported-p)))
      (funcall fn beg end)
    (let ((tasks (condition-case nil
                     (kelsonz/org-preview--collect beg end)
                   (error nil))))
      (cond
       ((null tasks) (funcall fn beg end))
       ((< (length tasks) kelsonz/org-preview-threshold)
        (funcall fn beg end))
       ((and kelsonz/org-preview--procs
             (eq kelsonz/org-preview--buffer (current-buffer)))
        ;; 同一 buffer 已经在后台渲染，等它完成即可
        nil)
       (kelsonz/org-preview--procs
        (push (list (current-buffer) beg end) kelsonz/org-preview--queue)
        (message "公式预览：已排队，等当前批次完成…")
        nil)
       (t
        (setq kelsonz/org-preview--region (list beg end)
              kelsonz/org-preview--whole-buffer
              (and (= (point-min) beg) (= (point-max) end)))
        (condition-case nil
            (kelsonz/org-preview--dispatch (current-buffer) tasks)
          (error (kelsonz/org-preview--abort)
                 (funcall fn beg end)))
        nil)))))

;;;###autoload
(defun kelsonz/org-preview-fast ()
  "立即用后台批量方式渲染当前 buffer 缺失的公式预览。"
  (interactive)
  (unless (kelsonz/org-preview--supported-p)
    (user-error "当前配置不支持批量预览（需要图形界面 + dvisvgm）"))
  (when kelsonz/org-preview--procs
    (user-error "已有预览批次在运行"))
  (let ((tasks (kelsonz/org-preview--collect (point-min) (point-max))))
    (if (null tasks)
        (message "公式均已缓存")
      (setq kelsonz/org-preview--region (list (point-min) (point-max))
            kelsonz/org-preview--whole-buffer t)
      (kelsonz/org-preview--dispatch (current-buffer) tasks)
      (message "开始后台渲染 %d 张公式…" (length tasks)))))

;;;###autoload
(defun kelsonz/org-preview-cancel ()
  "取消正在进行的后台公式渲染。"
  (interactive)
  (if (null kelsonz/org-preview--procs)
      (message "没有正在运行的公式渲染")
    (kelsonz/org-preview--finish t)))

;;; ---------------------------------------------------------------------
;;; 装载
;;; ---------------------------------------------------------------------

(with-eval-after-load 'org
  (unless (advice-member-p #'kelsonz/org-preview--around
                           'org--latex-preview-region)
    (advice-add 'org--latex-preview-region :around
                #'kelsonz/org-preview--around)))

(provide 'kelsonz-org-preview)
;;; kelsonz-org-preview.el ends here
