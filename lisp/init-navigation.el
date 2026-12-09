;;; init-navigation.el --- Search and navigation settings -*- lexical-binding: t; -*-

;;; Commentary:
;; Vertico, Consult, Marginalia, Orderless, avy, and embark configurations.

;;; Code:

;; === Vertico: 垂直补全 UI ===
(use-package vertico
  :ensure t
  :init (vertico-mode)
  :config
  (require 'vertico-sort)
  (setq vertico-sort-function #'vertico-sort-history-length-alpha
        vertico-cycle t
        vertico-count 10))

;; M-x 排序：Emacs 30 的 M-x completion table 无 display-sort-function，
;; 回退到 vertico-sort-function (vertico-sort-history-length-alpha)，
;; 通过 extended-command-history 实现 frecency 排序。
;; extended-command-history 是 minibuffer history，savehist 自动持久化。

;; === Marginalia: 补全候选注释 ===
(use-package marginalia
  :ensure t
  :after vertico
  :init (marginalia-mode))

;; === Orderless: 无序匹配 ===
(use-package orderless
  :ensure t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles partial-completion))
                                   (org-roam-node (display-sort-function . identity)))))

;; === Consult: 增强搜索命令 ===
(use-package consult
  :ensure t
  :bind (("C-x b" . consult-buffer)
         ("C-c f" . consult-recent-file)
         ("C-c g" . consult-git-grep)
         ("M-y" . consult-yank-pop)
         ("C-s" . consult-line)
         ("M-g g" . consult-goto-line)
         ("M-g M-g" . consult-goto-line))
  :config
  (setq consult-narrow-key "<"))

;; === Embark: 上下文操作 ===
(use-package embark
  :ensure t
  :init
  ;; Optionally replace the key help with a completing-read interface
  (setq prefix-help-command #'embark-prefix-help-command)
  :config
  ;; Hide the mode line of the Embark live/completions buffers
  (add-to-list 'display-buffer-alist
               '("\\`\\*Embark Collect \\(Live\\|Completions\\)\\*"
                 nil
                 (window-parameters (mode-line-format . none))))
  :bind
  (("C-." . embark-act)         ;; pick some comfortable binding
   ("C-;" . embark-dwim)        ;; good alternative: M-.
   ("C-h B" . embark-bindings))) ;; alternative for `describe-bindings'

;; === Embark-Consult: 集成 ===
(use-package embark-consult
  :ensure t
  :after (embark consult)
  :hook (embark-collect-mode . consult-preview-at-point-mode))

;; === Avy ===
(global-set-key (kbd "C-j") nil)
(use-package avy
  :ensure t
  :config
  (defun avy-action-embark (pt)
    (unwind-protect
        (save-excursion
          (goto-char pt)
          (embark-act))
      (select-window
       (cdr (ring-ref avy-ring 0))))
    t)
  (setf (alist-get ?e avy-dispatch-alist) 'avy-action-embark)
  :bind ("C-j C-SPC" . avy-goto-char-timer)
  )

;; === Emacs 28+ 内置项目管理 ===
(use-package project
  :ensure nil
  :commands (project-find-file project-find-regexp
             project-switch-to-buffer project-switch-project)
  :config
  ;; 用 consult 替换 project-find-file 的默认补全
  (define-key project-prefix-map (kbd "f") #'project-find-file))

(provide 'init-navigation)

;;; init-navigation.el ends here
