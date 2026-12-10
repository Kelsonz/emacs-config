;;; init-elpa.el --- Package manager setup -*- lexical-binding: t; -*-

;;; Commentary:
;; Package archives, use-package configuration, and auto-update.
;; Emacs 30+ 已内置 use-package，无需手动安装。

;;; Code:

;; 镜像源：统一交给 kelsonz-elpa-sources 管理。
;; `M-x kelsonz/select-package-archive' 可在官方源与国内常见镜像间切换，
;; 选择会保存到 var/elpa-mirror.el，下次启动自动沿用。
(require 'kelsonz-elpa-sources)
(kelsonz/elpa-load-saved-mirror)
(kelsonz/elpa-apply-mirror)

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
