;;; kelsonz-amber-light-theme.el --- A clean, modern light theme  -*- lexical-binding: t; -*-

;; Author: kelsonzfu
;; URL: https://github.com/kelsonzfu/emacs.d
;; Version: 1.1.0
;; Package-Requires: ((emacs "28.1"))
;; Keywords: faces, themes

;;; Commentary:

;; A clean, modern light theme for Emacs.
;; Inspired by Linear, Vercel, and modern design systems.
;; Cool white base with refined accent colors.

;;; Code:

(require 'kelsonz-theme-base)

(deftheme kelsonz-amber-light
  "A clean, modern light theme — cool white with refined accents.")

(kelsonz--theme-faces
 '(:theme kelsonz-amber-light
   ;; ── Base ── 冷白、干净
   :bg       "#FAFBFC"    ;; 冷白（极微蓝调）
   :bg-alt   "#F0F2F5"    ;; 浅灰蓝（侧边栏、fringe）
   :bg-hl    "#E8EBF0"    ;; 高亮行
   :fg       "#1F2937"    ;; 深灰蓝（主文字，偏冷）
   :fg-alt   "#4B5563"    ;; 中灰（次要文字）
   :fg-dim   "#9CA3AF"    ;; 浅灰（注释、元数据）

   ;; ── Accent Colors ── 精致、现代
   :red      "#EF4444"    ;; 明亮红（error）
   :orange   "#F59E0B"    ;; 琥珀黄（warning）
   :yellow   "#EAB308"    ;; 金色（highlight）
   :green    "#10B981"    ;; 翡翠绿（success）
   :cyan     "#06B6D4"    ;; 青色（type/cyan）
   :blue     "#3B82F6"    ;; 明亮蓝（link/info）
   :magenta  "#8B5CF6"    ;; 紫罗兰（constant/accent）

   ;; ── Mode Line ──
   :ml-bg    "#F0F2F5"
   :ml-fg    "#1F2937"
   :ml-bg-i  "#F5F7FA"
   :ml-fg-i  "#9CA3AF"

   ;; ── Evil States ──
   :evil-n   "#3B82F6"    ;; Normal — 蓝
   :evil-i   "#10B981"    ;; Insert — 绿
   :evil-v   "#F59E0B"    ;; Visual — 黄
   :evil-r   "#EF4444"    ;; Replace — 红
   :evil-m   "#8B5CF6"    ;; Motion — 紫
   :evil-e   "#06B6D4"    ;; Emacs — 青

   ;; ── Terminal (ansi) ── 现代 Tailwind 风格
   :ansi-black          "#1F2937"
   :ansi-red            "#EF4444"
   :ansi-green          "#10B981"
   :ansi-yellow         "#EAB308"
   :ansi-blue           "#3B82F6"
   :ansi-magenta        "#8B5CF6"
   :ansi-cyan           "#06B6D4"
   :ansi-white          "#F9FAFB"
   :ansi-bright-black   "#4B5563"
   :ansi-bright-red     "#F87171"
   :ansi-bright-green   "#34D399"
   :ansi-bright-yellow  "#FBBF24"
   :ansi-bright-blue    "#60A5FA"
   :ansi-bright-magenta "#A78BFA"
   :ansi-bright-cyan    "#22D3EE"
   :ansi-bright-white   "#FFFFFF"

   ;; ── Derived ──
   :on-accent   "#111827"    ;; 冷白主题的强调色偏亮，实心标签用深墨色文字
   :border      "#E5E7EB"
   :cursor-fg   "#1F2937"
   :region-bg   "#DBEAFE"    ;; 选区（淡蓝）
   :match-bg    "#FEF3C7"    ;; 搜索匹配（淡黄）
   :paren-match "#3B82F6"

   ;; ── 硬编码派生色 ──
   :agenda-done-fg   "#6B7280"
   :emph-bold-bg     "#FDE8E4"
   :diff-added-bg    "#ECFDF5"
   :diff-removed-bg  "#FEF2F2"))

;;;###autoload
(and load-file-name
     (add-to-list 'custom-theme-load-path
                  (file-name-as-directory (file-name-directory load-file-name))))

(provide-theme 'kelsonz-amber-light)
(provide 'kelsonz-amber-light-theme)

;;; kelsonz-amber-light-theme.el ends here
