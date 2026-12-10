;;; init-completion.el --- Completion settings -*- lexical-binding: t; -*-

;;; Commentary:
;; Corfu, Cape, yasnippet, and highlight packages.
;; Also includes shared infrastructure (no-littering) loaded first.

;;; Code:

;; Shared infrastructure: keep .emacs.d clean (loaded first)
;; :demand t 覆盖 use-package-always-defer t，确保 no-littering 立即加载
(use-package no-littering :demand t)

;; savehist: 必须在 no-littering 之后加载（savehist-file 路径依赖 no-littering）。
;; 显式设置 savehist-file 作为保底。
(setq savehist-file (no-littering-expand-var-file-name "savehist.el"))
(savehist-mode 1)
(setq savehist-additional-variables '(search-ring regexp-search-ring
                                       kill-ring file-name-history
                                       command-history))

;; save-place: 记住每个文件上次的光标位置（依赖 no-littering 设置路径）
(save-place-mode 1)

(setq auto-save-file-name-transforms
      `((".*" ,(no-littering-expand-var-file-name "auto-save/") t)))

;; 补全交互期间放大 GC 阈值，避免频繁 GC 卡顿
(add-hook 'minibuffer-setup-hook
          (lambda () (setq gc-cons-threshold most-positive-fixnum)))
(add-hook 'minibuffer-exit-hook
          (lambda () (setq gc-cons-threshold 16777216)))  ; 16MB，与 early-init.el 一致


;; === Corfu: 轻量补全 UI ===
(use-package corfu
  :ensure t
  :hook ((prog-mode . corfu-mode)
         (org-mode . corfu-mode)
         (eshell-mode . corfu-mode))
  :config
  (setq corfu-auto t
        corfu-auto-delay 0.2
        corfu-auto-prefix 1
        corfu-count 10
        corfu-preview-current nil
        corfu-preselect 'prompt
        corfu-cycle t)
  (corfu-popupinfo-mode 1))    ;; 补全时弹出文档信息

;; === Cape: Corfu 补全后端扩展 ===
(use-package cape
  :ensure t
  :init
  (add-to-list 'completion-at-point-functions #'cape-dabbrev)
  (add-to-list 'completion-at-point-functions #'cape-file)
  (add-to-list 'completion-at-point-functions #'cape-elisp-block))

(use-package yasnippet
  :diminish
  :init
  (add-hook 'after-init-hook 'yas-global-mode)

  :config
  ;; unbind <TAB> completion (avoid conflict with corfu/indent)
  (define-key yas-minor-mode-map [(tab)]        nil)
  (define-key yas-minor-mode-map (kbd "TAB")    nil)
  (define-key yas-minor-mode-map (kbd "<tab>")  nil)
  :bind
  (:map yas-minor-mode-map ("<backtab>" . yas-expand))
  ("C-x C-h y" . hydra-yasnippet/body)
  :hydra (hydra-yasnippet(:color blue :hint nil)
  "
              ^YASnippets^
--------------------------------------------
  Modes:    Load/Visit:    Actions:

 _g_lobal  _d_irectory    _i_nsert
 _m_inor   _f_ile         _t_ryout
 _e_xtra   _l_ist         _n_ew
         _a_ll
"
  ("d" yas-load-directory)
  ("e" yas-activate-extra-mode)
  ("i" yas-insert-snippet)
  ("f" yas-visit-snippet-file :color blue)
  ("n" yas-new-snippet)
  ("t" yas-tryout-snippet)
  ("l" yas-describe-tables)
  ("g" yas/global-mode)
  ("m" yas/minor-mode)
  ("a" yas-reload-all))
)

(use-package yasnippet-snippets
  :ensure t
  :after yasnippet
  )

;; Highlight ;;;;;;;;;;;;;;;;;;;;;;;;;;;
(use-package highlight-symbol
  :ensure t
  :hook (prog-mode . highlight-symbol-mode)
  :bind ("<f3>" . highlight-symbol))

(provide 'init-completion)

;;; init-completion.el ends here
