;;; kelsonz-phosphor-light-theme.el --- A calm, eye-friendly light theme  -*- lexical-binding: t; -*-

;; Author: kelsonzfu
;; URL: https://github.com/kelsonzfu/emacs.d
;; Version: 1.1.0
;; Package-Requires: ((emacs "28.1"))
;; Keywords: faces, themes

;;; Commentary:

;; A calm, muted light theme inspired by frosted CRT terminals.
;; Low saturation colors for extended coding sessions.

;;; Code:

(require 'kelsonz-theme-base)

(deftheme kelsonz-phosphor-light
  "A calm, eye-friendly light theme — frosted CRT warmth.")

(kelsonz--theme-faces
 '(:theme kelsonz-phosphor-light
   ;; ── Base ── 干净温暖
   :bg       "#F5F1EB"    ;; 米白（温暖但不脏，像优质棉纸）
   :bg-alt   "#EBE6DD"    ;; 浅暖灰
   :bg-hl    "#E2DCD2"    ;; 高亮行
   :fg       "#4C4638"    ;; 暖深棕（文字色，比纯黑温暖）
   :fg-alt   "#6E6858"    ;; 中暖灰
   :fg-dim   "#9C9484"    ;; 浅暖灰（注释）

   ;; ── Accent Colors ── 适度饱和、自然和谐
   :green    "#6B916B"    ;; 森林绿（主色，自然舒适）
   :orange   "#B8864E"    ;; 暖琥珀（次色，温暖明亮）
   :blue     "#5C86A0"    ;; 湖蓝（第三色，冷静清澈）
   ;; 语义色（有足够饱和度但不刺眼）
   :red      "#C06050"    ;; 陶红
   :yellow   "#B89840"    ;; 暗金
   :cyan     "#508888"    ;; 深青
   :magenta  "#906888"    ;; 暗玫瑰

   ;; ── Mode Line ──
   :ml-bg    "#E6E0D6"
   :ml-fg    "#4C4638"
   :ml-bg-i  "#EBE6DD"
   :ml-fg-i  "#9C9484"

   ;; ── Evil States ──
   :evil-n   "#5C86A0"    ;; Normal — 湖蓝
   :evil-i   "#6B916B"    ;; Insert — 森林绿
   :evil-v   "#B8864E"    ;; Visual — 暖琥珀
   :evil-r   "#C06050"    ;; Replace — 陶红
   :evil-m   "#906888"    ;; Motion — 暗玫瑰
   :evil-e   "#508888"    ;; Emacs — 深青

   ;; ── Terminal (ansi) ──
   :ansi-black          "#4C4638"
   :ansi-red            "#C06050"
   :ansi-green          "#6B916B"
   :ansi-yellow         "#B89840"
   :ansi-blue           "#5C86A0"
   :ansi-magenta        "#906888"
   :ansi-cyan           "#508888"
   :ansi-white          "#F5F1EB"
   :ansi-bright-black   "#6E6858"
   :ansi-bright-red     "#D07868"
   :ansi-bright-green   "#80A880"
   :ansi-bright-yellow  "#C8A858"
   :ansi-bright-blue    "#7098B0"
   :ansi-bright-magenta "#A880A0"
   :ansi-bright-cyan    "#68A0A0"
   :ansi-bright-white   "#FAF7F2"

   ;; ── Derived ──
   :on-accent   "#1A1610"    ;; 实心状态标签上的文字色（比正文更深）
   :border      "#D8D2C8"
   :cursor-fg   "#4C4638"
   :region-bg   "#D8E2D8"    ;; 淡绿（选区）
   :match-bg    "#F0E8D0"    ;; 淡琥珀（匹配）
   :paren-match "#5C86A0"

   ;; ── 硬编码派生色 ──
   :agenda-done-fg   "#807A6A"
   :emph-bold-bg     "#F0E4E2"
   :diff-added-bg    "#E4EDE4"
   :diff-removed-bg  "#EDE4E2"))

;;;###autoload
(and load-file-name
     (add-to-list 'custom-theme-load-path
                  (file-name-as-directory (file-name-directory load-file-name))))

(provide-theme 'kelsonz-phosphor-light)
(provide 'kelsonz-phosphor-light-theme)

;;; kelsonz-phosphor-light-theme.el ends here
