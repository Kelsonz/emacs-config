;;; init-kbd.el --- This is my kbd settings.  -*- lexical-binding: t; -*-
;;; Commentary:

;;; Code:
(when (eq system-type 'darwin)
  (setq mac-command-modifier 'meta)   ; 设置 Command 键为 Meta
  (setq mac-option-modifier 'super)   ; 设置 Option (Alt) 键为 Super (推荐)
  (setq mac-control-modifier 'control) ; 保持 Control 键为 Control
  (setq mac-function-modifier 'hyper)  ; 设置 Fn 键为 Hyper (可选)
  (setq mac-right-command-modifier 'left) ; 禁用右 Command 键，避免误触 (可选)
)

(use-package emacs
  :ensure nil
  :config (defalias 'yes-or-no-p 'y-or-n-p))

;; global keybind
(global-set-key (kbd "<escape>") 'keyboard-escape-quit)
(global-set-key (kbd "C-M-j") 'consult-buffer)

;; General
(use-package general
  :after evil
  :config
  (general-create-definer kelsonz/leader-keys
    :keymaps '(normal insert visual emacs)
    :prefix "SPC"
    :global-prefix "C-SPC")

  (kelsonz/leader-keys
   "o" '(:ignore t :which-key "toggles")
   "ot" '(consult-theme :which-key "choose theme")
   "oi" '(org-toggle-inline-images :which-key "toggle inline images"))

  (kelsonz/leader-keys
   "t" '(:ignore t :which-key "text / display")
   "tc" '(kelsonz/org-clean-refresh :which-key "redraw clean org"))
  )

(use-package evil
  :init
  (setq evil-want-integration t)
  (setq evil-want-keybinding nil)
  (setq evil-want-C-u-scroll t)
  (setq evil-want-C-i-jump nil)
  (setq evil-undo-system 'undo-tree)
  ;; 状态显示单字母缩写（配合彩带风格）
  (setq evil-normal-state-tag   "  N  ")
  (setq evil-insert-state-tag   "  I  ")
  (setq evil-visual-state-tag   "  V  ")
  (setq evil-replace-state-tag  "  R  ")
  (setq evil-motion-state-tag   "  M  ")
  (setq evil-emacs-state-tag    "  E  ")
  (evil-mode 1)
  :config
  (define-key evil-insert-state-map (kbd "C-g") 'evil-normal-state)
  (define-key evil-insert-state-map (kbd "C-h") 'evil-delete-backward-char-and-join)

  ;; Use visual line motions even outside of visual-line-mode buffers
  (evil-global-set-key 'motion "j" 'evil-next-visual-line)
  (evil-global-set-key 'motion "k" 'evil-previous-visual-line)

  ;; evil-*-visual-line 在某些长折行段落里会误报 beginning-of-buffer /
  ;; end-of-buffer（vertical-motion 返回 0，光标不动），此时退化成
  ;; 按逻辑行移动，保证 j/k 永远能走。
  (defun kelsonz/evil-previous-visual-line-fallback (orig &rest args)
    "evil-previous-visual-line 的兜底：失败时按逻辑行上移。"
    (condition-case nil
        (apply orig args)
      (beginning-of-buffer
       (condition-case nil (previous-line) (error nil)))))

  (defun kelsonz/evil-next-visual-line-fallback (orig &rest args)
    "evil-next-visual-line 的兜底：失败时按逻辑行下移。"
    (condition-case nil
        (apply orig args)
      (end-of-buffer
       (condition-case nil (next-line) (error nil)))))

  (advice-add 'evil-previous-visual-line :around
              #'kelsonz/evil-previous-visual-line-fallback)
  (advice-add 'evil-next-visual-line :around
              #'kelsonz/evil-next-visual-line-fallback)

  (evil-set-initial-state 'messages-buffer-mode 'normal)
  (evil-set-initial-state 'org-agenda-mode 'normal)

  ;; org-agenda 按键绑定
  (evil-define-key 'normal org-agenda-mode-map
    "t" 'org-agenda-todo
    "A" 'org-agenda-archive
    "q" 'org-agenda-quit
    "r" 'org-agenda-redo
    "v" 'org-agenda-view-mode-dispatch
    "[[" 'org-agenda-earlier
    "]]" 'org-agenda-later
    "." 'org-agenda-goto-today
    "a" 'org-agenda-add-note
    "C" 'org-agenda-capture
    "I" 'org-agenda-clock-in
    "O" 'org-agenda-clock-out))

(use-package evil-collection
  :after evil
  :config
  ;; 只给实际用到的 mode 启用 evil 键位，避免全量加载。
  ;; 需要更多 mode 时在此列表追加对应 collection 名。
  (evil-collection-init
   '(dired ibuffer magit help vterm term eshell info
     diff-mode ediff compile package-menu proced)))

(defhydra hydra-text-scale (:timeout 4)
  "scale text"
  ("j" text-scale-increase "in")
  ("k" text-scale-decrease "out")
  ("f" nil "finished" :exit t)
  )

;; leader-keys 的后续定义统一放进 with-eval-after-load，避免依赖
;; "evil 先于此处加载" 的隐式顺序（general 的 :after evil 才定义该函数）。
(with-eval-after-load 'general
  (kelsonz/leader-keys
    "os" '(hydra-text-scale/body :which-key "scale text")
  "oe" '(eval-last-sexp :which-key "eval last sexp")
  "oc" '(lambda () (interactive)
          (find-file (expand-file-name "init.el" user-emacs-directory))
          :which-key "open config")
  "or" '(org-tree-slide-mode :which-key "presentation")
)

(with-eval-after-load 'general
(kelsonz/leader-keys
   "f" '(:ignore t :which-key "files / roam")
   "ff" '(kelsonz/roam-find :which-key "find node")
   "fi" '(org-roam-node-insert :which-key "insert node")
   "fd" '(kelsonz/open-today-daily :which-key "today diary")
   "fj" '(org-roam-dailies-capture-today :which-key "capture in today")
   "fg" '(kelsonz/search-notes :which-key "grep notes")
   "fn" '(find-file :which-key "find file")
   "fr" '(consult-recent-file :which-key "recent files")
   "fs" '(consult-org-roam-search :which-key "search roam")
   "fo" '(consult-org-heading :which-key "outline search")
   "ft" '(org-roam-tag-add :which-key "tags")
)

(kelsonz/leader-keys
   "a" '(org-agenda :which-key "org agenda"))

(kelsonz/leader-keys
   "c" '(org-capture :which-key "org capture")
)

(kelsonz/leader-keys
   "w" '(:ignore t :which-key "Windows and frame")
   ;; 分屏：- 横向，左右并排、新窗口在右；\ 纵向，上下叠放、新窗口在下。
   ;; 新窗口显示当前 buffer 并接管光标。
   "w-" '(split-window-right :which-key "split horizontally (right)")
   "w\\" '(split-window-below :which-key "split vertically (below)")
   "wo" '(delete-other-windows :which-key "Only keep current Windows")
)

(kelsonz/leader-keys
   "p" '(:ignore t :which-key "project")
   "pf" '(project-find-file :which-key "find file")
   "pg" '(project-find-regexp :which-key "find regexp")
   "pb" '(project-switch-to-buffer :which-key "switch buffer")
   "pp" '(project-switch-project :which-key "switch project"))))

;; winner-mode - 窗口布局撤销
(winner-mode 1)
(define-prefix-command 'my-windows-key-map)
(keymap-set 'my-windows-key-map "u" 'winner-undo)
(keymap-set 'my-windows-key-map "r" 'winner-redo)
(keymap-global-set "C-c w" 'my-windows-key-map)

;; ibuffer 替代 list-buffers
(keymap-global-set "<remap> <list-buffers>" #'ibuffer)

(provide 'init-kbd)
;;; init-kbd.el ends here
