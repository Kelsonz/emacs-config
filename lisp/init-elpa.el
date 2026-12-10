;;; init-elpa.el --- Package manager setup -*- lexical-binding: t; -*-

;;; Commentary:
;; Package archives, use-package configuration, and auto-update.
;; Emacs 30+ 已内置 use-package，无需手动安装。

;;; Code:

;; 镜像源
(setq package-archives
      '(("melpa" . "https://mirrors.ustc.edu.cn/elpa/melpa/")
        ("gnu"   . "https://mirrors.ustc.edu.cn/elpa/gnu/")))

;; 注册已安装的 ELPA 包（early-init.el 禁用了自动初始化）
(package-initialize)

;; use-package 配置（Emacs 30 内置，启动时自动加载）
(eval-and-compile
  (setq use-package-always-ensure t
        use-package-always-defer t
        use-package-always-demand nil
        use-package-expand-minimally t
        use-package-verbose nil))

(use-package hydra)

(use-package use-package-hydra
  :demand t)        ; 立即加载以注册 :hydra 关键字（自带 require hydra）

(use-package auto-package-update
  :demand t
  :custom
  (auto-package-update-interval 14)
  (auto-package-update-prompt-before-update t)
  (auto-package-update-hide-results t)
  :config
  (setq auto-package-update-delete-old-versions t)
  (auto-package-update-at-time "09:00"))

(provide 'init-elpa)
;;; init-elpa.el ends here
