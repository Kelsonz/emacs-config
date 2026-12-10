;;; check.el --- 静态检查所有 .el 的括号/读取错误  -*- lexical-binding: t; -*-

;;; Commentary:

;; 用法（仓库根目录）：
;;   emacs -Q --batch -l scripts/check.el
;; 或：
;;   make check

;;; Code:

(let* ((root (expand-file-name
              ".." (file-name-directory (or load-file-name buffer-file-name))))
       (files (directory-files-recursively root "\\.el\\'"))
       (failed 0)
       (checked 0))
  (dolist (f files)
    (unless (string-match-p "/\\(?:\\.git\\|elpa\\|eln-cache\\|var\\)/" f)
      (setq checked (1+ checked))
      (condition-case err
          (with-temp-buffer
            (insert-file-contents f)
            (goto-char (point-min))
            (while t (read (current-buffer))))
        (end-of-file nil)
        (error
         (setq failed (1+ failed))
         (message "FAIL %s: %S" f err)))))
  (message "check: %d files, %d failed" checked failed)
  (kill-emacs (if (zerop failed) 0 1)))

;;; check.el ends here
