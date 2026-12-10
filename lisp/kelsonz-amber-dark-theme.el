;;; kelsonz-amber-dark-theme.el --- A clean, modern dark theme  -*- lexical-binding: t; -*-

;; Author: kelsonzfu
;; URL: https://github.com/kelsonzfu/emacs.d
;; Version: 1.1.0
;; Package-Requires: ((emacs "28.1"))
;; Keywords: faces, themes

;;; Commentary:

;; A clean, modern dark theme for Emacs.
;; Deep slate base with bright, saturated accent colors.
;; Inspired by Linear, Vercel, and modern design systems.

;;; Code:

(require 'kelsonz-theme-base)

(deftheme kelsonz-amber-dark
  "A clean, modern dark theme — deep slate with bright accents.")

(kelsonz--theme-faces
 '(:theme kelsonz-amber-dark
   ;; ── Base ── 深蓝灰、冷静
   :bg       "#0F172A"    ;; 深蓝灰（Slate 900）
   :bg-alt   "#1E293B"    ;; 稍亮（Slate 800）
   :bg-hl    "#334155"    ;; 高亮行（Slate 700）
   :fg       "#E2E8F0"    ;; 浅灰蓝（Slate 200）
   :fg-alt   "#94A3B8"    ;; 中灰蓝（Slate 400）
   :fg-dim   "#64748B"    ;; 暗灰蓝（Slate 500）

   ;; ── Accent Colors ── 明亮、饱和
   :red      "#F87171"    ;; 柔和红
   :orange   "#FBBF24"    ;; 明亮黄
   :yellow   "#FDE68A"    ;; 淡金
   :green    "#34D399"    ;; 翡翠绿
   :cyan     "#22D3EE"    ;; 明亮青
   :blue     "#60A5FA"    ;; 天蓝
   :magenta  "#A78BFA"    ;; 紫罗兰

   ;; ── Mode Line ──
   :ml-bg    "#1E293B"
   :ml-fg    "#E2E8F0"
   :ml-bg-i  "#0F172A"
   :ml-fg-i  "#64748B"

   ;; ── Evil States ──
   :evil-n   "#60A5FA"    ;; Normal — 天蓝
   :evil-i   "#34D399"    ;; Insert — 翡翠绿
   :evil-v   "#FBBF24"    ;; Visual — 明亮黄
   :evil-r   "#F87171"    ;; Replace — 柔和红
   :evil-m   "#A78BFA"    ;; Motion — 紫罗兰
   :evil-e   "#22D3EE"    ;; Emacs — 明亮青

   ;; ── Terminal (ansi) ──
   :ansi-black          "#0F172A"
   :ansi-red            "#F87171"
   :ansi-green          "#34D399"
   :ansi-yellow         "#FDE68A"
   :ansi-blue           "#60A5FA"
   :ansi-magenta        "#A78BFA"
   :ansi-cyan           "#22D3EE"
   :ansi-white          "#E2E8F0"
   :ansi-bright-black   "#334155"
   :ansi-bright-red     "#FCA5A5"
   :ansi-bright-green   "#6EE7B7"
   :ansi-bright-yellow  "#FEF3C7"
   :ansi-bright-blue    "#93C5FD"
   :ansi-bright-magenta "#C4B5FD"
   :ansi-bright-cyan    "#67E8F9"
   :ansi-bright-white   "#F8FAFC"

   ;; ── Derived ──
   :on-accent   "#0F172A"    ;; 实心状态标签上的文字色（深色底）
   :border      "#334155"
   :cursor-fg   "#E2E8F0"
   :region-bg   "#1E3A5F"    ;; 深蓝（选区）
   :match-bg    "#422006"    ;; 深棕（搜索匹配）
   :paren-match "#60A5FA"

   ;; ── 硬编码派生色 ──
   :agenda-done-fg   "#475569"
   :emph-bold-bg     "#2E1E1E"
   :diff-added-bg    "#064E3B"
   :diff-removed-bg  "#450A0A"))

;;;###autoload
(and load-file-name
     (add-to-list 'custom-theme-load-path
                  (file-name-as-directory (file-name-directory load-file-name))))

(provide-theme 'kelsonz-amber-dark)
(provide 'kelsonz-amber-dark-theme)

;;; kelsonz-amber-dark-theme.el ends here
