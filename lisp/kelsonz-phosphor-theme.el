;;; kelsonz-phosphor-theme.el --- A classic hacker terminal theme  -*- lexical-binding: t; -*-

;; Author: kelsonzfu
;; URL: https://github.com/kelsonzfu/emacs.d
;; Version: 1.1.0
;; Package-Requires: ((emacs "28.1"))
;; Keywords: faces, themes

;;; Commentary:

;; A dark hacker theme inspired by classic CRT phosphor terminals.
;; Soft green and amber glow on deep charcoal — easy on the eyes.

;;; Code:

(require 'kelsonz-theme-base)

(deftheme kelsonz-phosphor
  "A classic hacker terminal theme — phosphor glow in the dark.")

(kelsonz--theme-faces
 '(:theme kelsonz-phosphor
   ;; ── Base ── 极深但不纯黑，带微绿调
   :bg       "#1A1E1A"    ;; 深炭黑（带极微弱绿调，像 CRT 关机后的屏幕）
   :bg-alt   "#222622"    ;; 稍亮
   :bg-hl    "#2A2E2A"    ;; 高亮行
   :fg       "#B8C4B8"    ;; 柔和灰绿（文字，带微弱绿调，不刺眼）
   :fg-alt   "#8A968A"    ;; 中灰绿
   :fg-dim   "#5A665A"    ;; 暗灰绿（注释）

   ;; ── Accent Colors ── 荧光粉色调，克制
   :green    "#6AAA6A"    ;; 荧光绿（主色！像 P1 荧光粉）
   :orange   "#C4A46A"    ;; 琥珀色（次色，像 P3 荧光粉）
   :blue     "#6A8AAA"    ;; 柔和蓝（第三色）
   ;; 语义色（柔和不刺眼）
   :red      "#C47A7A"    ;; 柔和红
   :yellow   "#B8B06A"    ;; 柔和黄
   :cyan     "#6AA0A0"    ;; 柔和青
   :magenta  "#9A7A9A"    ;; 柔和紫

   ;; ── Mode Line ──
   :ml-bg    "#222622"
   :ml-fg    "#B8C4B8"
   :ml-bg-i  "#1A1E1A"
   :ml-fg-i  "#5A665A"

   ;; ── Evil States ──
   :evil-n   "#6A8AAA"    ;; Normal — 柔和蓝
   :evil-i   "#6AAA6A"    ;; Insert — 荧光绿
   :evil-v   "#C4A46A"    ;; Visual — 琥珀
   :evil-r   "#C47A7A"    ;; Replace — 柔和红
   :evil-m   "#9A7A9A"    ;; Motion — 柔和紫
   :evil-e   "#6AA0A0"    ;; Emacs — 柔和青

   ;; ── Terminal (ansi) ── 经典终端色调
   :ansi-black          "#1A1E1A"
   :ansi-red            "#C47A7A"
   :ansi-green          "#6AAA6A"
   :ansi-yellow         "#B8B06A"
   :ansi-blue           "#6A8AAA"
   :ansi-magenta        "#9A7A9A"
   :ansi-cyan           "#6AA0A0"
   :ansi-white          "#B8C4B8"
   :ansi-bright-black   "#3A3E3A"
   :ansi-bright-red     "#D49090"
   :ansi-bright-green   "#80C080"
   :ansi-bright-yellow  "#D0C880"
   :ansi-bright-blue    "#80A0C0"
   :ansi-bright-magenta "#B090B0"
   :ansi-bright-cyan    "#80B8B8"
   :ansi-bright-white   "#D0DCD0"

   ;; ── Derived ──
   :on-accent   "#1A1E1A"    ;; 实心状态标签上的文字色（深色底）
   :border      "#2E322E"
   :cursor-fg   "#6AAA6A"    ;; 光标用荧光绿！
   :region-bg   "#2A3A2A"    ;; 深绿（选区）
   :match-bg    "#3A3420"    ;; 深琥珀（匹配）
   :paren-match "#6AAA6A"

   ;; ── 硬编码派生色 ──
   :agenda-done-fg   "#4A564A"
   :emph-bold-bg     "#2E1E1E"
   :diff-added-bg    "#1E2E1E"
   :diff-removed-bg  "#2E1E1E"))

;;;###autoload
(and load-file-name
     (add-to-list 'custom-theme-load-path
                  (file-name-as-directory (file-name-directory load-file-name))))

(provide-theme 'kelsonz-phosphor)
(provide 'kelsonz-phosphor-theme)

;;; kelsonz-phosphor-theme.el ends here
