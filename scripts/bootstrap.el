;;; bootstrap.el --- 首次安装依赖索引  -*- lexical-binding: t; -*-

;;; Commentary:

;; 首次 clone 后运行一次：
;;
;;   emacs -Q --batch -l scripts/bootstrap.el
;;   # 或 make bootstrap
;;
;; 作用只是刷新 ELPA 索引；随后正常启动 Emacs 时，use-package 的
;; `:ensure' 会按 `lisp/init-*.el' 的声明安装缺失的包。
;;
;; 默认走 USTC 镜像；用 `M-x kelsonz/select-package-archive' 选过的源
;; 会在 var/elpa-mirror.el 里，这里读取同一份选择（与 init.el 一致）。

;;; Code:

(let* ((root (expand-file-name
              ".." (file-name-directory (or load-file-name buffer-file-name))))
       (sources (expand-file-name "lisp/kelsonz-elpa-sources.el" root)))
  (if (file-readable-p sources)
      (progn
        (load sources nil t)
        (setq kelsonz/elpa-mirror-file (expand-file-name "var/elpa-mirror.el" root))
        (kelsonz/elpa-load-saved-mirror)
        (kelsonz/elpa-apply-mirror))
    ;; 兜底：源文件缺失（例如只拷贝了 scripts/）时仍用 USTC。
    (setq package-archives
          '(("gnu"    . "https://mirrors.ustc.edu.cn/elpa/gnu/")
            ("nongnu" . "https://mirrors.ustc.edu.cn/elpa/nongnu/")
            ("melpa"  . "https://mirrors.ustc.edu.cn/elpa/melpa/"))))
  (package-initialize)
  (package-refresh-contents))

(message "ELPA 索引已刷新；现在正常启动 Emacs 即可安装缺失的包。")

;;; bootstrap.el ends here
