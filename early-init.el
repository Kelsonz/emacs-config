;;; early-init.el --- Early initialization -*- lexical-binding: t -*-

;; 禁用 package.el 在 init.el 之前自动加载
(setq package-enable-at-startup nil)

;; 禁用 UI 元素（避免闪烁）
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars . nil) default-frame-alist)

;; ── Doom 核心优化：启动期间禁用 file-name-handler-alist ──
(defvar kelsonz--file-name-handler-alist file-name-handler-alist)
(setq file-name-handler-alist nil)
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq file-name-handler-alist
                  kelsonz--file-name-handler-alist)))

;; 启动时最大化 GC 阈值（避免启动期间 GC）
(setq gc-cons-threshold most-positive-fixnum)
(setq gc-cons-percentage 0.6)

;; 启动完成后恢复合理的 GC 设置
(add-hook 'emacs-startup-hook
  (lambda ()
    (setq gc-cons-threshold 16777216    ; 16MB
          gc-cons-percentage 0.1)))

;; ── macOS 27:修正 libgccjit 推算出的无效部署目标 ──
;; libgccjit 按「Darwin 主版本 - 9」反推 macOS 版本号(Darwin 27 -> 18.0),
;; 但 macOS 编号从 15 直接跳到 26,17~25 从未存在,Apple clang 21 会直接拒绝:
;;   clang: error: invalid version number in '-mmacosx-version-min=18.0'
;; 导致 native-comp 全部失败(libgccjit.so: error: error invoking gcc driver)。
;; 显式给出真实版本号后,libgccjit 会优先采用它而不是自己推算。
(when (eq system-type 'darwin)
  (let ((os-version (string-trim
                     (or (ignore-errors
                           (shell-command-to-string "sw_vers -productVersion"))
                         ""))))
    (setenv "MACOSX_DEPLOYMENT_TARGET"
            (if (string-match-p "\\`[0-9]+\\.[0-9]+" os-version)
                os-version
              "15.0"))))

;; 防止 package.el 修改 init.el
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))

(provide 'early-init)
;;; early-init.el ends here
