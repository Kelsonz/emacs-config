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
;; 默认走 USTC 镜像；海外网络可以改成 melpa.org / elpa.gnu.org。

;;; Code:

(setq package-archives
      '(("melpa" . "https://mirrors.ustc.edu.cn/elpa/melpa/")
        ("gnu"   . "https://mirrors.ustc.edu.cn/elpa/gnu/")))

(package-initialize)
(package-refresh-contents)

(message "ELPA 索引已刷新；现在正常启动 Emacs 即可安装缺失的包。")

;;; bootstrap.el ends here
