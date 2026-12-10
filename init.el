;;; init.el --- Menu of settings  -*- lexical-binding: t; -*-
;; Version: 0.1.0

;;; Commentary:


;;; Code:

;; 版本基线：本配置按 Emacs 31.1 编写，旧版本缺部分 API。
(when (version< emacs-version "31.1")
  (display-warning
   'kelsonz
   (format "本配置按 Emacs 31.1 编写，当前版本 %s；部分功能可能不可用。"
           emacs-version)
   :warning))

;; lisp
(add-to-list 'load-path
	     (expand-file-name(concat user-emacs-directory "lisp")))


(require 'init-startup)   ;; 启动优化：GC、编码、基础 UI 开关
;; 本机私有覆盖（已 gitignore）：笔记路径、字体等个人设置放这里。
(load (expand-file-name "lisp/local" user-emacs-directory) t)
(require 'kelsonz-doctor)  ;; 外部依赖检查：M-x kelsonz/doctor
(add-to-list 'custom-theme-load-path
             (expand-file-name "lisp" user-emacs-directory))
(require 'outline)
;; 主题：必须在其他 face 配置之前加载。
;; 暖纸主题与 iA Writer Duo / 楷体更搭；想回冷白风格可换成
;; kelsonz-amber-light（或 SPC o t 里随时切换）。
(load-theme 'kelsonz-paper-light t)
;; outline-1~8 已由 kelsonz-theme-base 按主题调色板统一定义，
;; 不再在此硬编码颜色（否则切到深色主题会不可读）。
(require 'init-elpa)      ;; 包管理器源、use-package 配置
(require 'init-completion)   ;; 补全：corfu, cape, yasnippet, highlight
(require 'init-navigation)  ;; 搜索与导航：vertico, consult, avy, embark
(require 'init-development)  ;; 开发工具：flycheck, crux, undo-tree, magit 等
(require 'init-term)      ;; 终端 emulator 和 auto-save
(require 'init-kbd)       ;; 按键绑定、Evil、Leader key
(require 'init-input)     ;; 输入法自动切换（macism）
(require 'init-latex)     ;; LaTeX 配置
(require 'init-org)       ;; Org mode 配置
(require 'init-roam)      ;; Org-roam
(require 'init-dashboard) ;; 启动页：问候、今日议程、待办、最近文件
(require 'init-ui)        ;; 界面美化：字体、modeline、透明度

;;; init.el ends here
