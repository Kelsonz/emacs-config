;;; doctor.el --- 命令行环境检查  -*- lexical-binding: t; -*-

;;; Commentary:

;; 用法（仓库根目录）：
;;   make doctor
;; 或：
;;   emacs -Q --batch -l scripts/doctor.el

;;; Code:

(let* ((root (expand-file-name
              ".." (file-name-directory (or load-file-name buffer-file-name))))
       (module (expand-file-name "lisp/kelsonz-doctor.el" root)))
  (load module nil t)
  (kelsonz/doctor-batch))

;;; doctor.el ends here
