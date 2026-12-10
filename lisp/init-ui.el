;;; init-ui.el -- UI setting  -*- lexical-binding: t; -*-

;;; Commentary:
;;; Code:

;; 行间距，增加可读性
(setq-default line-spacing 2)

(defvar kelsonz/default-font-size 200)
(defvar kelsonz/default-variable-font-size 200)
(defvar kelsonz/frame-transparency '(90 . 90))

;; Set frame transparency
(set-frame-parameter (selected-frame) 'alpha kelsonz/frame-transparency)
(add-to-list 'default-frame-alist `(alpha . ,kelsonz/frame-transparency))
(set-frame-parameter (selected-frame) 'fullscreen 'maximized)
(add-to-list 'default-frame-alist `(fullscreen .  maximized))

;; doom-modeline 通过 nerd-icons 渲染图标。nerd-icons 默认的
;; "Symbols Nerd Font Mono" 本机没有安装，图标会变成方框；
;; 指向已安装的 iA Writer Mono Nerd Font 补丁版即可。
(setq nerd-icons-font-family
      (if (eq system-type 'darwin)
          "iMWritingMono Nerd Font Mono"
        "Symbols Nerd Font Mono"))

(use-package doom-modeline
  :init (doom-modeline-mode 1)
  :custom
  (doom-modeline-height 40)
  (doom-modeline-bar-width 3)
  (doom-modeline-buffer-file-name-style 'file-name)
  (doom-modeline-icon t)
  (doom-modeline-major-mode-icon t)
  (doom-modeline-major-mode-color-icon t)
  (doom-modeline-buffer-state-icon t)
  (doom-modeline-buffer-modification-icon t)
  (doom-modeline-minor-modes nil)
  (doom-modeline-enable-word-count t)
  (doom-modeline-continuous-word-count-modes '(markdown-mode org-mode rst-mode latex-mode text-mode))
  (doom-modeline-checker-simple-format t)
  (doom-modeline-time t)
  (doom-modeline-time-icon t)
  (doom-modeline-battery t)
  (doom-modeline-battery-icon t)
  (doom-modeline-column-zero-based nil)
  (doom-modeline-indent-info t)
  (doom-modeline-total-line t)
  (doom-modeline-vcs-max-length 20)
  ;; Evil 状态显示英文文本而非图标
  (doom-modeline-modal-icon nil))

;; pulse-line - 滚动/切换窗口时闪烁当前位置
(defun pulse-line (&rest _)
  (pulse-momentary-highlight-one-line (point)))
(dolist (command '(scroll-up-command scroll-down-command
                   recenter-top-bottom other-window))
  (advice-add command :after #'pulse-line))

;; 默认自动换行，不截断
(setq-default truncate-lines nil)

;; Line number
(column-number-mode)
(global-display-line-numbers-mode t)

(defun kelsonz/disable-line-numbers ()
  "Disable display-line-numbers in the current buffer."
  (display-line-numbers-mode -1))

(dolist (hook '(org-mode-hook
                term-mode-hook
                shell-mode-hook
                treemacs-mode-hook
                eshell-mode-hook))
  (add-hook hook #'kelsonz/disable-line-numbers))

;; Font
(defvar kelsonz/font-mono "iMWritingDuo Nerd Font"
  "正文默认英文字体（iA Writer Duo，有书卷气的等宽字体）。")
(defvar kelsonz/font-code "JetBrains Mono"
  "代码、表格、公式等等宽场景使用的字体。")
(defvar kelsonz/font-proportional "Georgia"
  "比例英文字体。")
(defvar kelsonz/font-cjk "STKaiti"
  "中文字体（华文楷体），正统楷体，结构方正严谨。")
(defvar kelsonz/cjk-font-size-ratio 1.12
  "CJK 字体相对于英文字体的大小比例。
1.0 = 等大。楷体笔画细，需放大 12% 才能与等宽英文视觉平衡。")

(defun kelsonz/cjk-size ()
  "根据英文基础字号计算 CJK 字体的 pt 尺寸。"
  (/ (* kelsonz/default-font-size kelsonz/cjk-font-size-ratio) 10.0))

(set-face-attribute 'default nil
        :family kelsonz/font-mono
        :height kelsonz/default-font-size)
(set-face-attribute 'fixed-pitch nil
        :font kelsonz/font-code
        :height kelsonz/default-font-size)
(set-face-attribute 'variable-pitch nil
        :font kelsonz/font-proportional
        :height kelsonz/default-variable-font-size
        :weight 'regular)

;; CJK 字体
(when (display-graphic-p)
  (let ((cjk-size (kelsonz/cjk-size)))
    (set-fontset-font t 'han (font-spec :family kelsonz/font-cjk :size cjk-size))
    (set-fontset-font t 'han (font-spec :family kelsonz/font-cjk :size cjk-size :weight 'medium) nil 'bold)
    (set-fontset-font t 'han (font-spec :family kelsonz/font-cjk :size cjk-size :weight 'medium) nil 'medium)
    (set-fontset-font t 'kana (font-spec :family kelsonz/font-cjk :size cjk-size))
    (set-fontset-font t 'cjk-misc (font-spec :family kelsonz/font-cjk :size cjk-size))
    ;; iA Writer Duo 不含 ◉ ○ ● ‣ ◦ 等符号，macOS 下显式回退到 Apple Symbols，
    ;; 保证 org-modern 的折叠星号 / 列表符号大小与基线一致；其他平台走默认回退。
    (when (eq system-type 'darwin)
      (set-fontset-font t 'symbol (font-spec :family "Apple Symbols") nil 'append)
      ;; 笔记里的 emoji 走系统彩色字体，避免和正文抢字形
      (set-fontset-font t 'emoji (font-spec :family "Apple Color Emoji") nil 'prepend))))

;; Mode line 的中文使用字酷堂；ASCII 仍保持 iA Writer Duo。
;; macOS 下全局 han fontset 会覆盖 face 的 :family，所以这里同样走
;; face 的 :fontset 属性。
(defun kelsonz/modeline-fontset ()
  "返回 mode line 使用的 fontset：ASCII iA Writer Duo，Han 字酷堂。"
  (when (and (display-graphic-p) (fboundp 'new-fontset))
    (require 'fontset)
    (let* ((cjk (or (bound-and-true-p kelsonz/org-title-cjk-font)
                    "字酷堂匡山楷书 简"))
           (height (face-attribute 'mode-line :height nil 'default))
           (size (if (numberp height) (round (/ height 10.0)) 20))
           (name (format
                  "-*-Fontset-medium-r-normal-*-*-*-*-*-*-*-fontset-kelsonz-modeline-%d-*"
                  size)))
      (unless (query-fontset name)
        (condition-case nil
            (new-fontset name
                         (list (list 'ascii kelsonz/font-mono)
                               (list 'han (font-spec
                                           :family cjk
                                           :registry "iso10646-1"
                                           :size size))))
          (error nil)))
      (query-fontset name))))

(defun kelsonz/apply-modeline-font ()
  "给 mode line 的当前/非当前状态应用中文 fontset。"
  (when-let* ((fontset (kelsonz/modeline-fontset)))
    (dolist (face '(mode-line mode-line-active mode-line-inactive))
      (when (facep face)
        (condition-case nil
            (set-face-attribute face nil :fontset fontset)
          (error nil))))))

(kelsonz/apply-modeline-font)
(add-hook 'enable-theme-functions
          (lambda (&rest _) (kelsonz/apply-modeline-font)))

;; 窗口间距留白，界面更透气
(use-package spacious-padding
  :demand t
  :config (spacious-padding-mode 1))

;; 页面级导航（C-c p 前后翻页，C-c f 切换焦点模式）
(use-package logos
  ;; C-c f 已被 consult-recent-file 占用，焦点模式改到 C-c L
  :bind (("C-c p" . logos-forward-page)
         ("C-c P" . logos-backward-page)
         ("C-c L" . logos-focus-mode)))


;; olivetti 已移除 — 用户已有 visual-fill-column 实现居中排版


(provide 'init-ui)
;;; init-ui.el ends here.
