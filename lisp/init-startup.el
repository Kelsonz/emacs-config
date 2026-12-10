;;; init-startup.el --- seetings for start-up  -*- lexical-binding: t; -*-

;;; Commentary:
;;; Code:

;; GC 阈值已在 early-init.el 统一管理，此处不再重复设置

(defun kelsonz/display-startup-time ()
  (message "Emacs loaded in %s with %d garbage collection."
     (format "%.2f seconds"
       (float-time
        (time-subtract after-init-time before-init-time)))
     gcs-done))
(add-hook 'emacs-startup-hook #'kelsonz/display-startup-time)

;; ── 个人目录（换机器 / 分享配置时只需要改这里）──
(defgroup kelsonz nil
  "Kelsonz 的个人配置。"
  :group 'convenience)

(defcustom kelsonz/notes-directory "~/org"
  "笔记根目录：org 文件、org-roam 库、capture、archive 都在它下面。"
  :type 'directory
  :group 'kelsonz)

(defcustom kelsonz/notes-search-directory "~/org"
  "全文搜索的根目录，通常比 `kelsonz/notes-directory' 高一层。"
  :type 'directory
  :group 'kelsonz)

;; 运行期目录先建好：recentf / 预览缓存 / auto-save 都写在 var/ 下。
(dolist (dir '("var" "var/auto-save" "var/ltximg"))
  (make-directory (expand-file-name dir user-emacs-directory) t))

;; 最近文件记录。
;; 顺序有讲究：no-littering 在 init-completion 才加载，它会把 recentf-save-file
;; 指到 var/recentf-save.el；而 recentf-mode 在这里就要启用并立刻读列表。
;; 必须先把保存路径定成同一个，否则启动时读的是默认的 ~/.emacs.d/recentf
;; （旧空表），退出时却写到 var/，最近列表每次启动都接不上。
(setq recentf-save-file (expand-file-name "var/recentf-save.el" user-emacs-directory)
      recentf-max-saved-items 100
      ;; Emacs 31 里没有 recentf-silent 这个变量（设了也是死的），
      ;; 安静保存用新开关 recentf-show-messages。
      recentf-show-messages nil)
;; 启用时会同步跑一次 recentf-cleanup（recentf-auto-cleanup 默认 'mode），
;; 它的进度用裸 message 打印；只把这次启动清理静音，别在 echo area 刷屏。
(let ((inhibit-message t)
      (message-log-max nil))
  (recentf-mode 1))

;; 选择文字，输入字符后删除原来的文字
(delete-selection-mode t)
;; 高亮当前行
(global-hl-line-mode t)

;; 括号配对：只做轻量高亮，关闭整段 expression 高亮，避免大片底色
(show-paren-mode 1)
(setopt show-paren-style 'parenthesis
        show-paren-delay 0.1)

;; 分屏分隔线：1px 暖灰，取代默认刺眼的竖线
(window-divider-mode 1)
(setopt window-divider-default-places 'right-only
        window-divider-default-right-width 1
        window-divider-default-bottom-width 1)

;; 非当前窗口不显示空心光标，画面更安静
(setq cursor-in-non-selected-windows nil)

;; 首屏 *scratch* 的问候（替代默认的说明文字）
(setq initial-scratch-message
      (concat ";; " (format-time-string "%Y-%m-%d") "\n;;\n;; 写点什么。\n\n"))

;; 不显示默认初始界面
(setq inhibit-startup-screen t)
;; UI 元素已在 early-init.el 的 default-frame-alist 禁用
;; 此处作为 backup（例如 no-window-system 运行）
(tool-bar-mode -1)
(tooltip-mode -1)
(when (fboundp 'horizontal-scroll-bar-mode)
  (horizontal-scroll-bar-mode -1))
(setq-default left-fringe-width 10 right-fringe-width 10)
(menu-bar-mode -1)
(setq visible-bell t)

;; 滚动优化
(setq scroll-conservatively 101
      scroll-margin 0
      scroll-preserve-screen-position t
      fast-but-imprecise-scrolling t)

;; 平滑滚动（Emacs 29+ 内置）
(when (fboundp 'pixel-scroll-precision-mode)
  (pixel-scroll-precision-mode 1))

;; Emacs 28+ 按键重复
(when (>= emacs-major-version 28)
  (repeat-mode 1))

;; dired 增强
(setopt dired-dwim-target t
        dired-auto-revert-buffer t)

;; Language
(set-language-environment "UTF-8")


;; coding system
(prefer-coding-system 'utf-8)
(set-default-coding-systems 'utf-8)
(set-terminal-coding-system 'utf-8)
(set-keyboard-coding-system 'utf-8)
(setq default-buffer-file-coding-system 'utf-8)

;; 统一使用空格缩进，避免混用 tab/space
(setq-default indent-tabs-mode nil)

;; ── Emacs 30+ 新特性 ──

;; doom-modeline 的默认布局已经包含项目名；再开 project-mode-line 会重复显示。
(setopt project-mode-line nil)

;; 复制缩进块时自动去缩进（Emacs 30 新增）
(kill-ring-deindent-mode 1)

;; 重名 buffer 消歧：在 buffer 名上加目录前缀（如 Task.org<capture>）
(setq uniquify-buffer-name-style 'forward)

;; Emacs server：让 emacsclient 秒开、复用当前实例
(require 'server)
(unless (server-running-p)
  (server-start))

(provide 'init-startup)

;;; init-startup.el ends here
