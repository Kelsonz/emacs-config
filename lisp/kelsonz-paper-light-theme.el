;;; kelsonz-paper-light-theme.el --- Warm paper light theme  -*- lexical-binding: t; -*-

;; Author: kelsonzfu
;; URL: https://github.com/kelsonzfu/emacs.d
;; Version: 1.0.0
;; Package-Requires: ((emacs "28.1"))
;; Keywords: faces, themes

;;; Commentary:

;; A warm, paper-like light theme.
;;
;; 设计取向：
;; - 米白纸面背景 + 墨色文字，长时间阅读不刺眼；
;; - 低饱和的"文房"配色：赭石、黛蓝、橄榄、琥珀、梅子、青瓷；
;; - 所有前景色都按 WCAG 对比度挑选（正文 12:1+，强调色 5:1+），
;;   避免 Tailwind 500 系亮色在白底上"发虚"；
;; - 与 iA Writer Duo / 华文楷体 / Georgia 这类有书卷气的字体相配。
;;
;; 想换回冷白风格：M-x load-theme RET kelsonz-amber-light RET
;; 或在 init.el 里把 load-theme 改回 kelsonz-amber-light。

;;; Code:

(require 'kelsonz-theme-base)

(deftheme kelsonz-paper-light
  "Warm paper light theme — ivory paper, ink text, muted accents.")

(kelsonz--theme-faces
 '(:theme kelsonz-paper-light

   ;; ── Base ── 米白纸面，不用纯白
   :bg       "#FAF7F0"    ;; 象牙纸白
   :bg-alt   "#F2EDE3"    ;; 浅米灰（块、标签、fringe）
   :bg-hl    "#EAE3D5"    ;; 当前行 / 选区（暖沙）
   :fg       "#2B2620"    ;; 墨色（主文字）
   :fg-alt   "#5F574C"    ;; 次要文字
   :fg-dim   "#766D60"    ;; 注释 / 元数据（仍有 4.6:1）

   ;; ── Accents ── 低饱和、高可读性
   :red      "#A93F2C"    ;; 赭石（error / level-1）
   :orange   "#9A5B12"    ;; 琥珀（warning / keyword）
   :yellow   "#806000"    ;; 暗金（highlight）
   :green    "#4A7326"    ;; 橄榄（success / string）
   :cyan     "#1C6A72"    ;; 青瓷（type / builtin）
   :blue     "#2A5C8A"    ;; 黛蓝（link / function）
   :magenta  "#744A78"    ;; 梅子（constant / date）

   ;; ── Mode Line ──
   :ml-bg    "#EFE7D8"
   :ml-fg    "#2B2620"
   :ml-bg-i  "#F6F1E7"
   :ml-fg-i  "#918777"

   ;; ── Evil States ──
   :evil-n   "#2A5C8A"    ;; Normal — 黛蓝
   :evil-i   "#4A7326"    ;; Insert — 橄榄
   :evil-v   "#9A5B12"    ;; Visual — 琥珀
   :evil-r   "#A93F2C"    ;; Replace — 赭石
   :evil-m   "#744A78"    ;; Motion — 梅子
   :evil-e   "#1C6A72"    ;; Emacs — 青瓷

   ;; ── Terminal (ansi) ── 浅底终端也要能看清
   :ansi-black          "#2B2620"
   :ansi-red            "#A93F2C"
   :ansi-green          "#4A7326"
   :ansi-yellow         "#806000"
   :ansi-blue           "#2A5C8A"
   :ansi-magenta        "#744A78"
   :ansi-cyan           "#1C6A72"
   :ansi-white          "#6F665A"
   :ansi-bright-black   "#5F574C"
   :ansi-bright-red     "#C25037"
   :ansi-bright-green   "#5C8A2E"
   :ansi-bright-yellow  "#96700A"
   :ansi-bright-blue    "#3A72A6"
   :ansi-bright-magenta "#8C5C90"
   :ansi-bright-cyan    "#2A7F88"
   :ansi-bright-white   "#3F3931"

   ;; ── Derived ──
   :on-accent   "#FAF7F0"    ;; 实心状态标签（DOING/NEXT/TODO）上的文字色
   :border      "#DED5C4"
   :cursor-fg   "#2B2620"
   :region-bg   "#E8DDC8"    ;; 选区（暖沙）
   :match-bg    "#F6E2A8"    ;; 搜索匹配（蜜色）
   :paren-match "#2A5C8A"

   ;; ── 派生色 ──
   :agenda-done-fg   "#8A8175"
   :emph-bold-bg     "#F0E3CB"
   :diff-added-bg    "#EAF0DE"
   :diff-removed-bg  "#F7E2DA"))

;;;###autoload
(and load-file-name
     (add-to-list 'custom-theme-load-path
                  (file-name-as-directory (file-name-directory load-file-name))))

(provide-theme 'kelsonz-paper-light)
(provide 'kelsonz-paper-light-theme)

;;; kelsonz-paper-light-theme.el ends here
