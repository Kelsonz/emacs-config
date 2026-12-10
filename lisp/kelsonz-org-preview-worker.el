;;; kelsonz-org-preview-worker.el --- 批量渲染 org 公式的独立 worker  -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; 由 `kelsonz-org-preview.el' 用 `emacs --batch -Q -l' 启动，不加载 org：
;; 只负责把一批公式塞进一个 LaTeX 文档（每个公式一页），一次 xelatex +
;; 一次 dvisvgm 出全部 SVG，再按目标文件名原子写回。
;;
;; 输入：环境变量 KORGPV_DATA 指向一个 plist 文件：
;;   (:preamble STRING :compile (CMD...) :convert (CMD...)
;;    :dpi N :scale-factor F :chunks ((:fg "r,g,b" :bg "r,g,b"
;;                                   :tasks ((VALUE OUTFILE)...))...))
;;
;; 输出：stdout 每行 "DONE N" 或 "FAIL PATH"。
;;;
;; 出错处理：xelatex 报错会破坏后面的 TeX 状态（比如没闭合的
;; `\begin{align*}'），所以一旦编译不干净，就按日志里第一个 "l.NNN"
;; 定位到第 N 张公式：它之前的页照常采用，它本人退回逐条渲染，剩下的
;; 重新组文档再跑。定位不了就整批退回逐条。

;;; Code:

(require 'cl-lib)
(require 'subr-x)

(defvar korgpv--data nil)

(defvar korgpv--keep (getenv "KORGPV_KEEP")
  "调试用：非 nil 时保留临时目录。")

(defvar korgpv--debug (getenv "KORGPV_DEBUG"))
(defvar korgpv--t0 (float-time))

(defun korgpv--emit (line)
  "向主进程输出一行进度。"
  (send-string-to-terminal
   (if korgpv--debug
       (format "[%6.2f] %s\n" (- (float-time) korgpv--t0) line)
     (concat line "\n"))))

(defun korgpv--read-data ()
  (with-temp-buffer
    (let ((coding-system-for-read 'utf-8-unix))
      (insert-file-contents (getenv "KORGPV_DATA")))
    (goto-char (point-min))
    (read (current-buffer))))

(defun korgpv--sh (commands specs logfile)
  "依次执行 COMMANDS，输出重定向到 LOGFILE。全部成功返回 t。"
  (let ((ok t))
    (dolist (command commands)
      (let* ((line (format-spec command specs))
             (full (format "%s > %s 2>&1"
                           line (shell-quote-argument logfile)))
             (code (call-process-shell-command full nil nil t)))
        (unless (eq code 0) (setq ok nil))))
    ok))

(defun korgpv--page-count (logfile)
  (when (file-exists-p logfile)
    (with-temp-buffer
      (let ((coding-system-for-read 'utf-8-unix))
        (insert-file-contents logfile))
      (goto-char (point-min))
      (when (re-search-forward "(\\([0-9]+\\) pages?, " nil t)
        (string-to-number (match-string 1))))))

(defun korgpv--first-error-line (logfile)
  (when (file-exists-p logfile)
    (with-temp-buffer
      (let ((coding-system-for-read 'utf-8-unix))
        (insert-file-contents logfile))
      (goto-char (point-min))
      (when (re-search-forward "^l\\.\\([0-9]+\\)" nil t)
        (string-to-number (match-string 1))))))

(defun korgpv--formula (value)
  "按 org 的规则把公式末尾的换行换成 `%'，避免吞掉后面的 `}'。"
  (if (string-suffix-p "\n" value)
      (concat (substring value 0 -1) "%")
    (concat value "%")))

(defun korgpv--write-tex (tex tasks chunk)
  "写入 TEX，返回每张公式在文件里的起始行号向量。"
  (let* ((n (length tasks))
         (starts (make-vector n 0))
         (preamble (plist-get korgpv--data :preamble))
         (fg (plist-get chunk :fg))
         (bg (plist-get chunk :bg))
         (i -1))
    (let ((coding-system-for-write 'utf-8-unix))
      (with-temp-file tex
        (insert preamble)
        (insert "\n\\begin{document}\n")
        (insert (format "\\definecolor{korgpvfg}{rgb}{%s}%%\n" fg))
        (when bg
          (insert (format "\\definecolor{korgpvbg}{rgb}{%s}%%\n\\pagecolor{korgpvbg}%%\n"
                          bg)))
        (dolist (task tasks)
          (setq i (1+ i))
          (insert "{\\color{korgpvfg}\n")
          (aset starts i (1+ (count-lines (point-min) (point))))
          (insert (korgpv--formula (car task)) "\n}\n")
          (when (< (1+ i) n)
            (insert "\\newpage\n")))
        (insert "\\end{document}\n")))
    starts))

(defun korgpv--files (dir)
  "返回 DIR 里 (页码 . 文件) 的列表。"
  (let (out)
    (dolist (file (directory-files dir t "\\`pv-[0-9]+\\.svg\\'"))
      (let ((name (file-name-nondirectory file)))
        (when (string-match "pv-0*\\([0-9]+\\)\\.svg\\'" name)
          (push (cons (string-to-number (match-string 1 name)) file) out))))
    (sort out (lambda (a b) (< (car a) (car b))))))

(defun korgpv--copy (from to)
  "原子地写 TO：先写 .part 再 rename。"
  (make-directory (file-name-directory to) t)
  (let ((part (concat to ".part")))
    (copy-file from part t)
    (rename-file part to t)))

(defun korgpv--install (files tasks from)
  "把 FILES 中第 FROM 页起的文件装到 TASKS 的目标路径。返回成功数。"
  (let ((i 0) (done 0))
    (dolist (task tasks)
      (let ((svg (cdr (assq (+ from i) files))))
        (if (and svg (file-exists-p svg))
            (condition-case err
                (progn
                  (korgpv--copy svg (cadr task))
                  (setq done (1+ done)))
              (error
               (korgpv--emit (format "FAIL %s (%s)" (cadr task) err))))
          (korgpv--emit (format "FAIL %s" (cadr task)))))
      (setq i (1+ i)))
    done))

(defun korgpv--line->task (starts line)
  "把 LaTeX 日志行号 LINE 映射到 STARTS 里的公式下标。"
  (when line
    (let (idx)
      (dotimes (i (length starts))
        (when (<= (aref starts i) line)
          (setq idx i)))
      idx)))

(defun korgpv--one-round (dir tasks chunk)
  "在 DIR 里编译一轮 TASKS，返回 :fatal / :ok / :pages / :bad / :files。"
  (let* ((tex (expand-file-name "pv.tex" dir))
         (log (expand-file-name "pv.log" dir))
         (xdv (expand-file-name "pv.xdv" dir))
         (pattern (expand-file-name "pv-%p.svg" dir))
         (n (length tasks))
         (starts (korgpv--write-tex tex tasks chunk))
         (dpi (plist-get korgpv--data :dpi))
         (sf (plist-get korgpv--data :scale-factor))
         (compile-specs (list (cons ?f (shell-quote-argument tex))
                              (cons ?F (shell-quote-argument (file-truename tex)))
                              (cons ?o (shell-quote-argument (file-name-directory tex)))
                              (cons ?b (shell-quote-argument (file-name-base tex)))
                              (cons ?O (shell-quote-argument xdv))))
         (ok (korgpv--sh (plist-get korgpv--data :compile)
                         compile-specs log)))
    (if (not (file-exists-p xdv))
        (list :fatal t)
      (let* ((pages (or (korgpv--page-count log) 0))
             (errline (korgpv--first-error-line log))
             (bad (korgpv--line->task starts errline))
             (to (min pages n))
             (convert (plist-get korgpv--data :convert))
             (convert (if (and (> to 0)
                               (not (string-match-p "--page" (car (last convert)))))
                          (append (butlast convert)
                                  (list (concat (car (last convert))
                                                (format " --page=1-%d" to))))
                        convert))
             (conv-specs (list (cons ?f (shell-quote-argument xdv))
                               (cons ?O (shell-quote-argument pattern))
                               (cons ?S (shell-quote-argument (format "%.6f" sf)))
                               (cons ?D (shell-quote-argument (format "%s" dpi)))))
             (conv-ok (and (> to 0)
                           (korgpv--sh convert conv-specs
                                       (expand-file-name "convert.log" dir)))))
        (list :ok (and ok conv-ok)
              :pages pages
              :bad bad
              :files (and (> to 0) (korgpv--files dir)))))))

(defun korgpv--single (task chunk)
  "逐条渲染 TASK。即使 xelatex 报错，只要出了图就采用（和 org 一致）。"
  (let ((dir (make-temp-file "korgpv-one-" t)))
    (unwind-protect
        (let* ((res (korgpv--one-round dir (list task) chunk))
               (files (plist-get res :files)))
          (if (and files (korgpv--install files (list task) 1))
              (korgpv--emit "DONE 1")
            (korgpv--emit (format "FAIL %s" (cadr task)))))
      (unless korgpv--keep (delete-directory dir t)))))

(defun korgpv--single-all (tasks chunk)
  (dolist (task tasks)
    (korgpv--single task chunk)))

(defun korgpv--render-range (tasks chunk)
  "渲染 TASKS；用「前缀可信 + 单个回退」的方式消解 TeX 错误级联。"
  (let ((remaining tasks)
        (round 0))
    (while remaining
      (setq round (1+ round))
      (if (> round 20)
          (progn
            (korgpv--single-all remaining chunk)
            (setq remaining nil))
        (let ((dir (make-temp-file "korgpv-" t)))
          (unwind-protect
              (let* ((res (korgpv--one-round dir remaining chunk))
                     (n (length remaining))
                     (files (plist-get res :files))
                     (pages (or (plist-get res :pages) 0))
                     (bad (plist-get res :bad)))
                (cond
                 ((plist-get res :fatal)
                  (korgpv--single-all remaining chunk)
                  (setq remaining nil))
                 ((and (plist-get res :ok)
                       (= pages n)
                       (= (length files) n))
                  (let ((done (korgpv--install files remaining 1)))
                    (korgpv--emit (format "DONE %d" done)))
                  (setq remaining nil))
                 ((and bad (< bad pages))
                  (when (> bad 0)
                    (let ((done (korgpv--install files
                                                 (seq-take remaining bad)
                                                 1)))
                      (korgpv--emit (format "DONE %d" done))))
                  (korgpv--single (nth bad remaining) chunk)
                  (setq remaining (nthcdr (1+ bad) remaining)))
                 (t
                  (korgpv--single-all remaining chunk)
                  (setq remaining nil))))
            (unless korgpv--keep (delete-directory dir t))))))))

(defun korgpv--render-chunk (chunk)
  "渲染一个 chunk；:single 非 nil 时逐条渲染。"
  (let ((tasks (plist-get chunk :tasks)))
    (if (plist-get chunk :single)
        (korgpv--single-all tasks chunk)
      (korgpv--render-range tasks chunk))))

(defun korgpv--main ()
  (setq korgpv--data (korgpv--read-data))
  (dolist (chunk (plist-get korgpv--data :chunks))
    (condition-case err
        (korgpv--render-chunk chunk)
      (error
       (korgpv--emit (format "FAIL chunk: %S" err)))))
  (kill-emacs 0))

(unless (getenv "KORGPV_NO_RUN")
  (condition-case err
      (korgpv--main)
    (error
     (korgpv--emit (format "FAIL worker: %S" err))
     (kill-emacs 1))))

;;; kelsonz-org-preview-worker.el ends here
