;;; init-development.el --- Development tools settings -*- lexical-binding: t; -*-

;;; Commentary:
;; Flycheck, crux, undo-tree, benchmark-init, helpful, elisp-demos,
;; and other development-related packages.

;;; Code:

;; Grammar check
(use-package flycheck
  :ensure t
  :config
  ;; 信息换行
  (setq truncate-lines nil)
  :hook
  ;; 编程模式下启用
  (prog-mode . flycheck-mode)
  )

(use-package restart-emacs)

(use-package tiny
  :ensure t
  )

(use-package undo-tree
  :ensure t
  :init (global-undo-tree-mode)
  :after hydra
  :bind ("C-x C-h u" . hydra-undo-tree/body)
  :hydra (hydra-undo-tree (:hint nil)
  "
  _p_: undo  _n_: redo _s_: save _l_: load   "
  ("p"   undo-tree-undo)
  ("n"   undo-tree-redo)
  ("s"   undo-tree-save-history)
  ("l"   undo-tree-load-history)
  ("u"   undo-tree-visualize "visualize" :color blue)
  ("q"   nil "quit" :color blue)))
;; bookmark 等自动生成的文件不需要 undo-tree 历史追踪
(add-hook 'find-file-hook
          (defun kelsonz/disable-undo-tree-for-bookmark ()
            (when (and buffer-file-name
                       (string-match-p "bookmark" buffer-file-name))
              (undo-tree-mode -1))))

;; amx 已移除：与 Vertico 排序方向冲突（amx 把常用命令放末尾，ido 惯例；
;; Vertico 把首项显示在最上面，导致顺序反转）。Emacs 28+ 原生 M-x
;; 已通过 display-sort-function 内置 frecency 排序，无需 amx。

(use-package crux
  :bind (("C-a" . crux-move-beginning-of-line)
   ("C-c ^" . crux-top-join-line)
   ("C-x ," . crux-find-user-init-file)
   ("C-S-d" . crux-duplicate-current-line-or-region)
   ("C-S-k" . crux-smart-kill-line)
   ("C-c r" . crux-rename-file-and-buffer)
  ))

(use-package drag-stuff
  :bind (("<M-up>" . drag-stuff-up)
   ("<M-down>" . drag-stuff-down))
  )

(use-package hungry-delete
  :bind (("C-c <C-backspace>" . hungry-delete-backward)
         ("C-c DEL" . hungry-delete-forward)))

;; Settings for which-key - suggest next key（Emacs 30 内置）
(use-package which-key
  :ensure nil
  :hook (after-init . which-key-mode)
  :config
  (setq which-key-idle-delay 1))

;; benchmark-init — 已禁用：生产环境关闭，需排查启动耗时再临时开启。
;; 开启方式：M-x benchmark-init/activate，或取消下面注释。
;; (use-package benchmark-init
;;   :init (benchmark-init/activate)
;;   :hook (after-init . benchmark-init/deactivate))

;; window manager
(use-package ace-window
  :bind ("M-o" . ace-window))

(use-package pangu-spacing
  :ensure t
  :custom
  ;; t = 真正往 buffer 写入空格，保存文件时落盘；overlay 的视觉分隔同时保留。
  ;; 注意：上游把 separator 拼成了 separtor，写成正确拼写会静默失效。
  ;; 想不等保存、立刻给当前 buffer 补空格：M-x pangu-spacing-space-current-buffer。
  (pangu-spacing-real-insert-separtor t)
  :hook
  ((after-init . global-pangu-spacing-mode)))

(use-package helpful
  :bind
  ([remap describe-function] . helpful-callable)
  ([remap describe-command] . helpful-command)
  ([remap describe-variable] . helpful-variable)
  ([remap describe-key] . helpful-key)
  )

(use-package evil-nerd-commenter
  :bind ("M-/" . evilnc-comment-or-uncomment-lines))

(use-package rainbow-delimiters
  :hook (prog-mode . rainbow-delimiters-mode))

;; Minions - hide minor modes in modeline
(use-package minions
  :demand t
  :config (minions-mode 1))

;; ── Header-line breadcrumb ─────────────────────────────────────────────
;; 在 header-line 显示当前 org 标题路径。父级淡色、当前标题黛蓝加粗；
;; 路径过长时从左侧省略父级，保证当前标题始终可见。

(defface kelsonz/breadcrumb-parent
  '((t :inherit default))
  "Breadcrumb parent heading — colors from theme.")

(defface kelsonz/breadcrumb-current
  '((t :inherit default))
  "Breadcrumb current heading — colors from theme.")

(defface kelsonz/breadcrumb-sep
  '((t :inherit default))
  "Breadcrumb separator — colors from theme.")

(defface kelsonz/breadcrumb-root
  '((t :inherit default))
  "Breadcrumb document-title fallback — colors from theme.")

(defvar-local kelsonz/breadcrumb--cache nil
  "Cache for `kelsonz/header-full-outline-path'.")

(defun kelsonz/breadcrumb--clean-title (title)
  "Strip properties and link markup from TITLE."
  (let* ((plain (org-no-properties (or title "")))
         (linked (or (ignore-errors (org-link-display-format plain)) plain)))
    (string-trim (org-no-properties linked))))

(defun kelsonz/breadcrumb--heading-text ()
  "Return the current heading text without tags, TODO, or priority."
  (let ((text (kelsonz/breadcrumb--clean-title
               (org-get-heading t t t t))))
    (if (string= text "") "(untitled)" text)))

(defun kelsonz/breadcrumb--path ()
  "Return (TEXT . POS) for each heading from root to current."
  (condition-case nil
      (save-excursion
        (org-back-to-heading t)
        (let ((path (list (cons (kelsonz/breadcrumb--heading-text) (point)))))
          (while (org-up-heading-safe)
            (push (cons (kelsonz/breadcrumb--heading-text) (point)) path))
          path))
    (error nil)))

(defun kelsonz/breadcrumb--assemble (items omitted)
  "Render ITEMS as a breadcrumb.  OMITTED means left parents were dropped."
  (let* ((sep (propertize "  ›  " 'face 'kelsonz/breadcrumb-sep))
         (n (length items))
         (i 0))
    (concat
     (propertize "  " 'face 'kelsonz/breadcrumb-sep)
     (when omitted (propertize "…  ›  " 'face 'kelsonz/breadcrumb-sep))
     (mapconcat
      (lambda (item)
        (let ((face (if (= i (1- n))
                        'kelsonz/breadcrumb-current
                      'kelsonz/breadcrumb-parent))
              (text (car item)))
          (setq i (1+ i))
          (propertize text 'face face 'help-echo text)))
      items sep))))

(defun kelsonz/breadcrumb--fit (items width)
  "Render ITEMS within WIDTH columns, keeping the current heading visible."
  (let* ((current (car (last items)))
         (parents (butlast items))
         (omitted nil)
         (str (kelsonz/breadcrumb--assemble items nil)))
    (while (and parents (> (string-width str) width))
      (setq parents (cdr parents)
            omitted t
            str (kelsonz/breadcrumb--assemble
                 (append parents (list current)) omitted)))
    (if (<= (string-width str) width)
        str
      ;; 当前标题本身也太长：只截断标题末尾，让开头仍可辨认
      (let* ((base (kelsonz/breadcrumb--assemble
                    (append parents (list (cons "" (cdr current)))) omitted))
             (avail (- width (string-width base)))
             (title (truncate-string-to-width
                     (car current) (max 1 avail) nil nil "…")))
        (kelsonz/breadcrumb--assemble
         (append parents (list (cons title (cdr current)))) omitted)))))

(defun kelsonz/breadcrumb--fallback (width)
  "Show the document title or file name when point is outside a heading."
  (let* ((raw (or (ignore-errors (org-get-title))
                  (and buffer-file-name
                       (file-name-sans-extension
                        (file-name-nondirectory buffer-file-name)))
                  "Org"))
         (title (kelsonz/breadcrumb--clean-title raw))
         (title (if (string= title "") "Org" title))
         (text (truncate-string-to-width title (max 1 (- width 2)) nil nil "…")))
    (concat (propertize "  " 'face 'kelsonz/breadcrumb-sep)
            (propertize text 'face 'kelsonz/breadcrumb-root 'help-echo title))))

(defun kelsonz/header-full-outline-path (&optional reserve no-fallback)
  "Return the org heading breadcrumb for the header line.
Parents are muted, the current heading is emphasized, and long paths are
trimmed from the left so the current heading stays visible.
RESERVE is the number of columns to leave free on the right for the
task stats ribbon.  When NO-FALLBACK is non-nil, return an empty string
instead of the file title/date when point is outside a heading."
  (when (derived-mode-p 'org-mode)
    (let* ((reserve (or reserve 0))
           (width (max 20 (- (window-width) 2 reserve)))
           (key (list (point) (buffer-chars-modified-tick)
                      width reserve no-fallback (point-min) (point-max))))
      (if (equal key (car kelsonz/breadcrumb--cache))
          (cdr kelsonz/breadcrumb--cache)
        (let ((result
               (save-excursion
                 (condition-case nil
                     (if-let* ((items (kelsonz/breadcrumb--path)))
                         (kelsonz/breadcrumb--fit items width)
                       (unless no-fallback
                         (kelsonz/breadcrumb--fallback width)))
                   (error (unless no-fallback
                            (kelsonz/breadcrumb--fallback width)))))))
          (setq kelsonz/breadcrumb--cache (cons key result))
          result)))))

(defface kelsonz/org-progress-incomplete
  '((t :foreground "#B8860B" :weight bold))
  "面包屑进度：未全部完成。")

(defface kelsonz/org-progress-complete
  '((t :foreground "#4A7326" :weight bold))
  "面包屑进度：全部完成。")

(defun kelsonz/org-progress-string ()
  "当前 subtree 的 checkbox 进度，如 \"[2/3]\"；没有 checkbox 时返回 nil。"
  (when (derived-mode-p 'org-mode)
    (save-excursion
      (ignore-errors
        (org-back-to-heading t)
        (let ((beg (point))
              (end (save-excursion (org-end-of-subtree t t) (point)))
              (total 0)
              (done 0))
          (save-restriction
            (narrow-to-region beg end)
            (goto-char (point-min))
            (while (re-search-forward
                    "^[ \t]*\\(?:[-+*]\\|[0-9]+[.)]\\)[ \t]+\\[\\([ Xx-]\\)\\]"
                    nil t)
              (setq total (1+ total))
              (when (member (match-string 1) '("X" "x"))
                (setq done (1+ done)))))
          (when (> total 0)
            (propertize (format "[%d/%d]" done total)
                        'face (if (= done total)
                                  'kelsonz/org-progress-complete
                                'kelsonz/org-progress-incomplete))))))))

(defun kelsonz/org-header-line ()
  "Compose the Org breadcrumb（显示在 tab-line，即最上面一行）。
daily note 右侧加 task 统计；其余 Org buffer 只显示面包屑。
面包屑后面再跟当前子树里 checkbox 的进度，如 [2/3]。"
  (let* ((daily (and (fboundp 'kelsonz/org-daily-buffer-p)
                     (kelsonz/org-daily-buffer-p)))
         (base (if (fboundp 'kelsonz/org-today-header-line)
                   (kelsonz/org-today-header-line)
                 (kelsonz/header-full-outline-path)))
         ;; daily note 的进度由 kelsonz/org-today-header-line 负责插入
         (prog (unless daily (kelsonz/org-progress-string))))
    (if prog
        (concat base (propertize (format "  %s" prog)
                                 'face 'kelsonz/breadcrumb-sep))
      base)))

(defun kelsonz/org-clock-header-line-p ()
  "当前是否处于 clock-in 状态（给 header-line 判断用）。"
  (and (fboundp 'kelsonz/org-clock-header-line)
       (kelsonz/org-clock-header-line)))

(defun kelsonz/org-header-line-apply ()
  "面包屑放 tab-line（上面一行）；clock-in 时钟放 header-line（下面一行）。
不在 clock 时 header-line 设为 nil，完全隐藏、不占高度。"
  (tab-line-mode 1)
  (unless (memq 'kelsonz/org-tab-line
                (alist-get 'tab-line face-remapping-alist))
    (face-remap-add-relative 'tab-line 'kelsonz/org-tab-line))
  (setq-local tab-line-format '(:eval (kelsonz/org-header-line)))
  (setq-local header-line-format
              (when (kelsonz/org-clock-header-line-p)
                '(:eval (kelsonz/org-clock-header-line)))))

(add-hook 'org-mode-hook #'kelsonz/org-header-line-apply)

;; elisp-demos - 帮助文档附带代码示例
(use-package elisp-demos
  :after helpful
  :config
  (advice-add 'helpful-update :after #'elisp-demos-advice-helpful-update))

;; Magit — Emacs 的 Git 前端
(use-package magit
  :commands (magit-status magit-log magit-blame)
  :bind ("C-x g" . magit-status)
  :config
  (setq magit-display-buffer-function
        #'magit-display-buffer-same-window-except-diff-v1))

(provide 'init-development)

;;; init-development.el ends here
