;;; kelsonz-theme-base.el --- Shared face definitions for kelsonz themes  -*- lexical-binding: t; -*-

;;; Commentary:
;; 所有 kelsonz-* 主题共享的 face 定义。每个主题文件只声明自己的调色板
;; (plist) 并调用 `kelsonz--theme-faces'。改动 face 只改这里一处。
;;
;; 已移除未安装包的 face：treemacs / company / ivy / org-brain。

;;; Code:

(require 'color)

(defun kelsonz--theme-faces (palette)
  "Apply all faces using PALETTE, a plist of color roles.
PALETTE must contain at least :theme (a symbol naming the theme)."
  (let* ((theme        (plist-get palette :theme))
        (bg            (plist-get palette :bg))
        (bg-alt        (plist-get palette :bg-alt))
        (bg-hl         (plist-get palette :bg-hl))
        (fg            (plist-get palette :fg))
        (fg-alt        (plist-get palette :fg-alt))
        (fg-dim        (plist-get palette :fg-dim))
        ;; 「删除区域」填充色：把 bg-alt 再提亮一点，避免整块太扎眼
        (deleted-bg    (or (ignore-errors (color-lighten-name bg-alt 4)) bg-alt))
        (on-accent     (or (plist-get palette :on-accent) fg))
        (red           (plist-get palette :red))
        (orange        (plist-get palette :orange))
        (yellow        (plist-get palette :yellow))
        (green         (plist-get palette :green))
        (cyan          (plist-get palette :cyan))
        (blue          (plist-get palette :blue))
        (magenta       (plist-get palette :magenta))
        (ml-bg         (plist-get palette :ml-bg))
        (ml-fg         (plist-get palette :ml-fg))
        (ml-bg-i       (plist-get palette :ml-bg-i))
        (ml-fg-i       (plist-get palette :ml-fg-i))
        (evil-n        (plist-get palette :evil-n))
        (evil-i        (plist-get palette :evil-i))
        (evil-v        (plist-get palette :evil-v))
        (evil-r        (plist-get palette :evil-r))
        (evil-m        (plist-get palette :evil-m))
        (evil-e        (plist-get palette :evil-e))
        (ansi-black          (plist-get palette :ansi-black))
        (ansi-red            (plist-get palette :ansi-red))
        (ansi-green          (plist-get palette :ansi-green))
        (ansi-yellow         (plist-get palette :ansi-yellow))
        (ansi-blue           (plist-get palette :ansi-blue))
        (ansi-magenta        (plist-get palette :ansi-magenta))
        (ansi-cyan           (plist-get palette :ansi-cyan))
        (ansi-white          (plist-get palette :ansi-white))
        (ansi-bright-black   (plist-get palette :ansi-bright-black))
        (ansi-bright-red     (plist-get palette :ansi-bright-red))
        (ansi-bright-green   (plist-get palette :ansi-bright-green))
        (ansi-bright-yellow  (plist-get palette :ansi-bright-yellow))
        (ansi-bright-blue    (plist-get palette :ansi-bright-blue))
        (ansi-bright-magenta (plist-get palette :ansi-bright-magenta))
        (ansi-bright-cyan    (plist-get palette :ansi-bright-cyan))
        (ansi-bright-white   (plist-get palette :ansi-bright-white))
        (border       (plist-get palette :border))
        (cursor-fg    (plist-get palette :cursor-fg))
        (region-bg    (plist-get palette :region-bg))
        (match-bg     (plist-get palette :match-bg))
        (paren-match  (plist-get palette :paren-match))
        (agenda-done-fg (plist-get palette :agenda-done-fg))
        (emph-bold-bg   (plist-get palette :emph-bold-bg))
        (diff-added-bg  (plist-get palette :diff-added-bg))
        (diff-removed-bg (plist-get palette :diff-removed-bg)))

    (custom-theme-set-faces
     theme

     ;; ═══════════════════════════════════════════
     ;; 4.1 基础 UI
     ;; ═══════════════════════════════════════════
     `(default                      ((t (:background ,bg :foreground ,fg))))
     `(hl-line                      ((t (:background ,bg-hl :extend t))))
     `(cursor                       ((t (:background ,cursor-fg))))
     `(region                       ((t (:background ,region-bg :extend t))))
     `(secondary-selection          ((t (:background ,bg-hl :foreground ,fg))))
     `(shadow                       ((t (:foreground ,fg-dim))))
     `(match                        ((t (:background ,match-bg :foreground ,fg))))
     `(trailing-whitespace          ((t (:background ,red))))
     `(show-paren-match             ((t (:foreground ,paren-match :background ,bg-hl :weight bold))))
     `(show-paren-mismatch          ((t (:foreground ,red :background ,diff-removed-bg :weight bold))))
     `(button                       ((t (:foreground ,blue :underline t))))
     `(link                         ((t (:foreground ,blue :underline t))))
     `(link-visited                 ((t (:foreground ,magenta :underline t))))
     `(error                        ((t (:foreground ,red :weight bold))))
     `(warning                      ((t (:foreground ,orange :weight bold))))
     `(success                      ((t (:foreground ,green :weight bold))))
     `(header-line              ((t (:background ,bg-alt :foreground ,fg-alt :underline (:color ,border :style line) :height 0.95))))
     `(header-line-highlight    ((t (:background ,bg-hl :foreground ,blue :underline (:color ,blue :style line) :height 0.95))))
     ;; header-line 面包屑：父级淡色 / 当前标题黛蓝加粗 / 分隔符浅灰
     `(kelsonz/breadcrumb-parent  ((t (:inherit header-line :foreground ,fg-alt))))
     `(kelsonz/breadcrumb-current ((t (:inherit header-line :foreground ,blue :weight bold :height 1.0))))
     `(kelsonz/breadcrumb-sep     ((t (:inherit header-line :foreground ,fg-dim))))
     `(kelsonz/breadcrumb-root    ((t (:inherit header-line :foreground ,fg-dim :slant italic))))
     ;; clock-in 时 header-line 时钟：状态 / 条目 / 倒计时 / 超时
     `(kelsonz/clock-state     ((t (:inherit header-line :foreground ,orange :weight bold))))
     `(kelsonz/clock-heading   ((t (:inherit header-line :foreground ,blue :weight bold))))
     `(kelsonz/clock-countdown
       ((t (:inherit header-line :foreground ,blue :background ,bg-alt
            :box (:line-width (2 . 2) :color ,blue) :weight bold))))
     `(kelsonz/clock-overrun
       ((t (:inherit header-line :foreground ,red :background ,bg-alt
            :box (:line-width (2 . 2) :color ,red) :weight bold))))
     ;; 面包屑所在的 tab-line：和 header-line 同底色
     `(kelsonz/org-tab-line ((t (:inherit header-line :underline nil))))
     ;; 状态标签与已归档标题：todo 琥珀 / done 绿色删除线 / archived 变灰
     `(kelsonz/tag-todo        ((t (:foreground ,orange :weight bold))))
     `(kelsonz/tag-done        ((t (:foreground ,green :weight bold :strike-through t))))
     `(kelsonz/tag-archived    ((t (:foreground ,fg-dim :strike-through t))))
     ;; 面包屑里的 checkbox 进度：未完成用琥珀色、全完成用绿色
     `(kelsonz/org-progress-incomplete
       ((t (:foreground ,orange :weight bold))))
     `(kelsonz/org-progress-complete
       ((t (:foreground ,green :weight bold))))
     `(kelsonz/org-archived-heading
       ((t (:inherit org-level-1 :foreground ,fg-dim
            :background ,deleted-bg :extend t))))
     `(kelsonz/org-archived-body
       ((t (:inherit default :foreground ,fg-dim
            :background ,deleted-bg :extend t))))
     ;; Daily note 的 task 统计带：五枚状态胶囊，没有「今日」或日期。
     ;; DOING/NEXT/TODO 用主题里的语义色做实心胶囊，DONE 用描边，
     ;; CANCEL 用弱化描边；计数为 0 时退回 header-line 的弱化色。
     `(kelsonz/org-today-header
       ((t (:inherit default :background ,bg :foreground ,fg-alt
            :underline nil :height 1.0))))
     `(kelsonz/org-today-doing
       ((t (:inherit header-line :foreground ,on-accent :background ,green
            :weight bold))))
     `(kelsonz/org-today-next
       ((t (:inherit header-line :foreground ,on-accent :background ,blue
            :weight bold))))
     `(kelsonz/org-today-todo
       ((t (:inherit header-line :foreground ,on-accent :background ,orange
            :weight bold))))
     `(kelsonz/org-today-cancel
       ((t (:inherit header-line :foreground ,fg-dim :background ,bg-alt
            :weight normal :box (:line-width 1 :color ,border)))))
     `(kelsonz/org-today-done
       ((t (:inherit header-line :foreground ,green :background ,diff-added-bg
            :weight bold :box (:line-width 1 :color ,green)))))
     `(kelsonz/org-today-zero
       ((t (:inherit header-line :foreground ,fg-dim :weight normal))))
     `(kelsonz/org-today-sep
       ((t (:inherit header-line :foreground ,border))))
     `(fringe                       ((t (:background ,bg))))

     ;; ═══════════════════════════════════════════
     ;; 4.2 Font-Lock 语法高亮
     ;; ═══════════════════════════════════════════
     `(font-lock-builtin-face              ((t (:foreground ,cyan :slant italic))))
     `(font-lock-comment-face              ((t (:foreground ,fg-dim :slant italic))))
     `(font-lock-comment-delimiter-face    ((t (:foreground ,fg-dim :slant italic))))
     `(font-lock-constant-face             ((t (:foreground ,magenta))))
     `(font-lock-doc-face                  ((t (:foreground ,fg-dim :slant italic))))
     `(font-lock-function-name-face        ((t (:foreground ,blue :weight bold))))
     `(font-lock-keyword-face              ((t (:foreground ,orange :weight bold))))
     `(font-lock-negation-char-face        ((t (:foreground ,red :weight bold))))
     `(font-lock-preprocessor-face         ((t (:foreground ,cyan))))
     `(font-lock-regexp-grouping-backslash ((t (:foreground ,orange :weight bold))))
     `(font-lock-regexp-grouping-construct ((t (:foreground ,orange :weight bold))))
     `(font-lock-string-face               ((t (:foreground ,green))))
     `(font-lock-type-face                 ((t (:foreground ,cyan))))
     `(font-lock-variable-name-face        ((t (:foreground ,fg))))
     `(font-lock-warning-face              ((t (:foreground ,red :weight bold))))

     ;; ═══════════════════════════════════════════
     ;; 4.3 Org-Mode
     ;; ═══════════════════════════════════════════
     `(org-level-1                  ((t (:foreground ,red :weight bold :height 1.4))))
     `(org-level-2                  ((t (:foreground ,blue :weight bold :height 1.2))))
     `(org-level-3                  ((t (:foreground ,green :weight bold :height 1.1))))
     `(org-level-4                  ((t (:foreground ,orange :weight bold))))
     `(org-level-5                  ((t (:foreground ,fg-alt :weight bold))))
     `(org-level-6                  ((t (:foreground ,fg-alt))))
     `(org-level-7                  ((t (:foreground ,fg-dim :weight bold))))
     `(org-level-8                  ((t (:foreground ,fg-dim))))
     ;; outline-*：org-level-* 的父 face，也供 outline-minor-mode / org-modern 使用。
     ;; 放在主题基座里，切换明暗主题时颜色才会跟着变。
     `(outline-1                    ((t (:foreground ,red :weight bold :height 1.4))))
     `(outline-2                    ((t (:foreground ,blue :weight bold :height 1.2))))
     `(outline-3                    ((t (:foreground ,green :weight bold :height 1.1))))
     `(outline-4                    ((t (:foreground ,orange :weight bold))))
     `(outline-5                    ((t (:foreground ,fg-alt :weight bold))))
     `(outline-6                    ((t (:foreground ,fg-alt))))
     `(outline-7                    ((t (:foreground ,fg-dim :weight bold))))
     `(outline-8                    ((t (:foreground ,fg-dim))))
     `(org-document-title           ((t (:foreground ,fg :weight bold :height 1.6))))
     `(org-document-info            ((t (:foreground ,fg-alt))))
     `(org-document-info-keyword    ((t (:foreground ,fg-dim))))
     `(org-code                     ((t (:foreground ,cyan :background ,bg-alt))))
     `(org-verbatim                 ((t (:foreground ,orange :background ,bg-alt))))
     `(org-link                     ((t (:foreground ,blue :underline t))))
     `(org-block                    ((t (:background ,bg-alt :foreground ,fg :extend t))))
     `(org-block-begin-line         ((t (:background ,bg-alt :foreground ,fg-dim :slant italic :extend t))))
     `(org-block-end-line           ((t (:background ,bg-alt :foreground ,fg-dim :slant italic :extend t))))
     `(org-quote                    ((t (:background ,bg-alt :foreground ,fg-alt :slant italic :extend t))))
     `(org-drawer                   ((t (:foreground ,fg-dim))))
     `(org-special-keyword          ((t (:foreground ,magenta))))
     `(org-meta-line                ((t (:foreground ,fg-dim :slant italic))))
     `(org-date                     ((t (:foreground ,magenta :underline t))))
     `(org-tag                      ((t (:foreground ,fg-dim))))
     `(org-priority                 ((t (:foreground ,red :weight bold))))
     `(org-table                    ((t (:foreground ,fg-alt))))
     `(org-table-header             ((t (:foreground ,fg :weight bold :background ,bg-alt))))
     `(org-formula                  ((t (:foreground ,red))))
     `(org-checkbox                 ((t (:foreground ,fg-alt))))
     `(org-checkbox-statistics-todo ((t (:foreground ,orange :weight bold))))
     `(org-checkbox-statistics-done ((t (:foreground ,green :weight bold))))
     `(org-list-dt                  ((t (:foreground ,fg-alt :weight bold))))
     ;; 已勾选（[X]）列表项的正文：弱化前景色 + 删除线。
     `(kelsonz/org-checked-item
       ((t (:foreground ,fg-dim :background ,deleted-bg :extend t))))
     `(org-ellipsis                 ((t (:foreground ,fg-dim))))
     `(org-footnote                 ((t (:foreground ,magenta :underline t))))
     `(org-todo                     ((t (:foreground ,red :weight bold))))
     `(org-done                     ((t (:foreground ,green :weight bold))))
     `(org-headline-done            ((t (:foreground ,agenda-done-fg))))
     `(org-archived                 ((t (:foreground ,fg-dim))))
     `(org-warning                  ((t (:foreground ,orange :weight bold))))
     `(org-scheduled                ((t (:foreground ,green))))
     `(org-scheduled-previously     ((t (:foreground ,red))))
     `(org-scheduled-today          ((t (:foreground ,green))))
     `(org-deadline-announce        ((t (:foreground ,red :weight bold))))

     ;; ═══════════════════════════════════════════
     ;; 4.3b Org Modern — 标签 / TODO / 日期 / 进度条
     ;; ═══════════════════════════════════════════
     ;; `org-modern-label` 只控制字号/字宽，按上游建议不在主题里覆盖。
     `(org-modern-symbol             ((t (:foreground ,fg-dim))))
     `(org-modern-tag                ((t (:inherit org-modern-label
                                         :foreground ,fg-alt :background ,bg-alt
                                         :box (:line-width 1 :color ,border)))))
     ;; 属性抽屉折叠后的 K:V 卡片（和 tag 同构，但底色略亮以便区分）
     `(kelsonz/org-clean-property-card
       ((t (:inherit org-modern-label
            :foreground ,fg-alt :background ,bg-hl
            :box (:line-width 1 :color ,border)))))
     `(org-modern-todo               ((t (:inherit org-modern-label
                                         :foreground ,bg :background ,red
                                         :weight bold :inverse-video nil))))
     `(org-modern-done               ((t (:inherit org-modern-label
                                         :foreground ,fg-dim :background ,bg-alt))))
     `(org-modern-priority           ((t (:inherit org-modern-label
                                         :foreground ,bg :background ,red
                                         :weight bold :inverse-video nil))))
     `(org-modern-date-active        ((t (:inherit org-modern-label
                                         :foreground ,blue :background ,bg-alt))))
     `(org-modern-time-active        ((t (:inherit org-modern-label
                                         :foreground ,bg :background ,blue
                                         :weight bold :distant-foreground ,bg))))
     `(org-modern-date-inactive      ((t (:inherit org-modern-label
                                         :foreground ,fg-dim :background ,bg-alt))))
     `(org-modern-time-inactive      ((t (:inherit org-modern-label
                                         :foreground ,fg-dim :background ,bg-hl))))
     `(org-modern-block-name         ((t (:foreground ,fg-dim :slant italic
                                         :height 0.8 :weight normal))))
     `(org-modern-progress-complete
       ((t (:foreground ,bg :background ,green :weight bold
            :box (:line-width 2 :color ,green)))))
     `(org-modern-progress-incomplete
       ((t (:foreground ,fg-alt :background ,bg-hl
            :box (:line-width 2 :color ,border)))))
     `(org-modern-horizontal-rule    ((t (:underline (:color ,border :style line)
                                         :extend t))))
     `(org-modern-internal-target    ((t (:inherit org-modern-done))))
     `(org-modern-radio-target       ((t (:inherit org-modern-done))))
     `(org-modern-habit              ((t (:foreground ,fg-dim))))

     ;; ═══════════════════════════════════════════
     ;; 4.4 Org Agenda — 标准 + 自定义
     ;; ═══════════════════════════════════════════
     `(org-agenda-structure          ((t (:foreground ,fg :weight bold :height 1.1))))
     `(org-agenda-date               ((t (:foreground ,blue))))
     `(org-agenda-date-today         ((t (:foreground ,orange :weight bold :underline t))))
     `(org-agenda-date-weekend       ((t (:foreground ,fg-alt))))
     `(org-agenda-date-weekend-today ((t (:foreground ,orange :weight bold :underline t))))
     `(org-agenda-done               ((t (:foreground ,agenda-done-fg))))
     `(org-agenda-category           ((t (:foreground ,fg-alt :weight bold))))
     `(org-upcoming-deadline         ((t (:foreground ,orange))))
     `(org-upcoming-distant-deadline ((t (:foreground ,fg-dim))))
     ;; clocking 是覆盖整行的 overlay；不要再改前景色，否则会压掉
     ;; DOING 的绿色标签文字。用青色下划线 + 加粗做标记。
     `(org-agenda-clocking           ((t (:overline (:color ,cyan :style line)
                                         :underline (:color ,cyan :style line)
                                         :weight bold :extend t))))
     `(org-agenda-current-time       ((t (:foreground ,blue :weight bold))))
     `(org-agenda-dimmed-todo-face   ((t (:foreground ,fg-dim))))
     `(org-agenda-filter-tags        ((t (:foreground ,blue :weight bold))))
     `(org-agenda-restriction-lock   ((t (:background ,bg-alt :foreground ,fg-alt))))

     ;; agenda 关键词：淡底 + 同色字 + 细边框。
     ;; 这样当前行高亮/区域选择盖掉标签底色时，文字仍是深色，不会发浅。
     `(kelsonz/agenda-doing          ((t (:foreground ,green :background ,diff-added-bg
                                         :weight bold :box (:line-width 1 :color ,green)))))
     `(kelsonz/agenda-next           ((t (:foreground ,blue :background ,bg-alt
                                         :weight bold :box (:line-width 1 :color ,blue)))))
     `(kelsonz/agenda-todo           ((t (:foreground ,orange :background ,match-bg
                                         :weight bold :box (:line-width 1 :color ,orange)))))
     `(kelsonz/agenda-done           ((t (:foreground ,fg :background ,diff-added-bg
                                         :weight bold :box (:line-width 1 :color ,green)))))
     `(kelsonz/agenda-cancel         ((t (:foreground ,fg-dim :background ,bg-alt
                                         :strike-through t :box (:line-width 1 :color ,border)))))
     `(kelsonz/agenda-today          ((t (:foreground ,orange :weight bold))))
     `(kelsonz/agenda-metadata       ((t (:foreground ,fg-dim))))
     `(kelsonz/agenda-header-doing   ((t (:foreground ,green :weight bold :height 1.05))))
     `(kelsonz/agenda-header-next    ((t (:foreground ,blue :weight bold :height 1.05))))
     `(kelsonz/agenda-header-todo    ((t (:foreground ,orange :weight bold :height 1.05))))
     `(kelsonz/agenda-header-done    ((t (:foreground ,fg-dim :weight bold :height 1.05))))
     `(kelsonz/agenda-header-stuck   ((t (:foreground ,red :weight bold :height 1.05))))
     `(kelsonz/agenda-clocking       ((t (:foreground ,yellow :weight bold))))
     `(kelsonz/agenda-structure      ((t (:foreground ,fg :weight bold))))
     `(kelsonz/agenda-category       ((t (:foreground ,cyan))))
     `(kelsonz/agenda-scheduled-today ((t (:foreground ,green))))
     `(kelsonz/agenda-deadline       ((t (:foreground ,red :weight bold))))

     ;; agenda 当前行 / 区域选择：只叠背景，保留 TODO/DONE 标签自己的颜色。
     ;; 当前行再加一条蓝色下划线，移动光标时更容易定位。
     `(kelsonz/agenda-current-line   ((t (:background ,bg-hl
                                         :underline (:color ,blue :style line) :extend t))))
     `(kelsonz/agenda-region         ((t (:background ,region-bg :extend t))))

     ;; org-modern 状态标签：实心/描边，避免缩小成不显眼的彩色文字。
     ;; DOING/NEXT/TODO 用实心色块，DONE/CANCEL 用描边，层级更清楚。
     `(kelsonz/todo-doing-label      ((t (:inherit org-modern-label
                                         :foreground ,on-accent :background ,green :weight bold))))
     `(kelsonz/todo-next-label       ((t (:inherit org-modern-label
                                         :foreground ,on-accent :background ,blue :weight bold))))
     `(kelsonz/todo-todo-label       ((t (:inherit org-modern-label
                                         :foreground ,on-accent :background ,orange :weight bold))))
     `(kelsonz/todo-done-label       ((t (:inherit org-modern-label
                                         :foreground ,fg :background ,diff-added-bg
                                         :weight bold :box (:line-width 1 :color ,green)))))
     `(kelsonz/todo-cancel-label     ((t (:inherit org-modern-label
                                         :foreground ,fg-dim :background ,bg-alt
                                         :strike-through t :box (:line-width 1 :color ,border)))))

     ;; ═══════════════════════════════════════════
     ;; 4.5 Doom-Modeline
     ;; ═══════════════════════════════════════════
     `(doom-modeline-evil-normal-state   ((t (:foreground ,evil-n :weight bold))))
     `(doom-modeline-evil-insert-state   ((t (:foreground ,evil-i :weight bold))))
     `(doom-modeline-evil-visual-state   ((t (:foreground ,evil-v :weight bold))))
     `(doom-modeline-evil-replace-state  ((t (:foreground ,evil-r :weight bold))))
     `(doom-modeline-evil-motion-state   ((t (:foreground ,evil-m :weight bold))))
     `(doom-modeline-evil-emacs-state    ((t (:foreground ,evil-e :weight bold))))
     `(doom-modeline-bar                 ((t (:background ,blue))))
     `(doom-modeline-bar-inactive        ((t (:background ,fg-dim))))
     `(doom-modeline-buffer-file         ((t (:foreground ,fg :weight bold))))
     `(doom-modeline-buffer-path         ((t (:foreground ,fg-alt))))
     `(doom-modeline-buffer-modified     ((t (:foreground ,red :weight bold))))
     `(doom-modeline-buffer-major-mode   ((t (:foreground ,fg-alt))))
     `(doom-modeline-project-dir         ((t (:foreground ,fg-alt :weight bold))))
     `(doom-modeline-project-name        ((t (:foreground ,fg))))
     `(doom-modeline-info                ((t (:foreground ,blue))))
     `(doom-modeline-warning             ((t (:foreground ,orange :weight bold))))
     `(doom-modeline-urgent              ((t (:foreground ,red :weight bold))))
     `(doom-modeline-debug               ((t (:foreground ,fg-dim))))
     `(doom-modeline-vcs-default         ((t (:foreground ,green))))
     `(doom-modeline-time                ((t (:foreground ,fg-alt))))

     ;; ═══════════════════════════════════════════
     ;; 4.6 Modeline
     ;; ═══════════════════════════════════════════
     `(mode-line                  ((t (:background ,ml-bg :foreground ,ml-fg :overline ,border))))
     `(mode-line-inactive         ((t (:background ,ml-bg-i :foreground ,ml-fg-i :overline ,border))))
     `(mode-line-buffer-id        ((t (:foreground ,fg :weight bold))))
     `(mode-line-emphasis         ((t (:foreground ,blue :weight bold))))
     `(mode-line-highlight        ((t (:background ,bg-hl :foreground ,fg))))
     `(vertical-border            ((t (:foreground ,border))))
     `(window-divider             ((t (:foreground ,border))))
     `(window-divider-first-pixel ((t (:background ,border))))
     `(window-divider-last-pixel  ((t (:background ,border))))

     ;; ═══════════════════════════════════════════
     ;; 4.7 补全框架（vertico / corfu / marginalia）
     ;; ═══════════════════════════════════════════
     `(vertico-current            ((t (:background ,bg-hl :foreground ,fg :weight bold))))
     `(vertico-group-title        ((t (:foreground ,fg-dim :weight bold))))
     `(vertico-group-separator    ((t (:foreground ,fg-dim :underline ,border))))
     `(vertico-multiline          ((t (:foreground ,fg-dim))))

     `(corfu-default              ((t (:background ,bg-alt :foreground ,fg))))
     `(corfu-current              ((t (:background ,bg-hl :foreground ,fg :weight bold))))
     `(corfu-bar                  ((t (:background ,blue))))
     `(corfu-border               ((t (:background ,border))))
     `(corfu-annotations          ((t (:foreground ,fg-dim))))
     `(corfu-deprecated           ((t (:foreground ,fg-dim :strike-through t))))

     `(marginalia-documentation   ((t (:foreground ,fg-dim))))
     `(marginalia-size            ((t (:foreground ,fg-alt))))
     `(marginalia-mode            ((t (:foreground ,fg-alt))))
     `(marginalia-key             ((t (:foreground ,blue :weight bold))))
     `(marginalia-type            ((t (:foreground ,fg-dim))))
     `(marginalia-char            ((t (:foreground ,magenta))))
     `(marginalia-lighter         ((t (:foreground ,fg-dim))))
     `(marginalia-value           ((t (:foreground ,fg-alt))))
     `(marginalia-null            ((t (:foreground ,fg-dim))))
     `(marginalia-true            ((t (:foreground ,green))))
     `(marginalia-on              ((t (:foreground ,green))))
     `(marginalia-off             ((t (:foreground ,red))))

     ;; 输入过滤时，命中部分的着色（Emacs 默认是刺眼的 blue3）
     `(completions-common-part    ((t (:foreground ,blue))))
     `(completions-first-difference ((t (:foreground ,orange :weight bold))))

     `(minibuffer-prompt          ((t (:foreground ,blue :weight bold))))

     ;; ═══════════════════════════════════════════
     ;; 4.8 行号
     ;; ═══════════════════════════════════════════
     `(line-number                ((t (:background ,bg :foreground ,fg-dim))))
     `(line-number-current-line   ((t (:background ,bg-hl :foreground ,fg :weight bold))))

     ;; ═══════════════════════════════════════════
     ;; 4.9 终端 ANSI
     ;; ═══════════════════════════════════════════
     `(ansi-color-black           ((t (:foreground ,ansi-black :background ,ansi-black))))
     `(ansi-color-red             ((t (:foreground ,ansi-red :background ,ansi-red))))
     `(ansi-color-green           ((t (:foreground ,ansi-green :background ,ansi-green))))
     `(ansi-color-yellow          ((t (:foreground ,ansi-yellow :background ,ansi-yellow))))
     `(ansi-color-blue            ((t (:foreground ,ansi-blue :background ,ansi-blue))))
     `(ansi-color-magenta         ((t (:foreground ,ansi-magenta :background ,ansi-magenta))))
     `(ansi-color-cyan            ((t (:foreground ,ansi-cyan :background ,ansi-cyan))))
     `(ansi-color-white           ((t (:foreground ,ansi-white :background ,ansi-white))))
     `(ansi-color-bright-black    ((t (:foreground ,ansi-bright-black :background ,ansi-bright-black))))
     `(ansi-color-bright-red      ((t (:foreground ,ansi-bright-red :background ,ansi-bright-red))))
     `(ansi-color-bright-green    ((t (:foreground ,ansi-bright-green :background ,ansi-bright-green))))
     `(ansi-color-bright-yellow   ((t (:foreground ,ansi-bright-yellow :background ,ansi-bright-yellow))))
     `(ansi-color-bright-blue     ((t (:foreground ,ansi-bright-blue :background ,ansi-bright-blue))))
     `(ansi-color-bright-magenta  ((t (:foreground ,ansi-bright-magenta :background ,ansi-bright-magenta))))
     `(ansi-color-bright-cyan     ((t (:foreground ,ansi-bright-cyan :background ,ansi-bright-cyan))))
     `(ansi-color-bright-white    ((t (:foreground ,ansi-bright-white :background ,ansi-bright-white))))

     ;; term / vterm 使用独立的 term-color-* face（vterm-color-* 继承它们）
     `(term-color-black          ((t (:foreground ,ansi-black :background ,ansi-black))))
     `(term-color-red            ((t (:foreground ,ansi-red :background ,ansi-red))))
     `(term-color-green          ((t (:foreground ,ansi-green :background ,ansi-green))))
     `(term-color-yellow         ((t (:foreground ,ansi-yellow :background ,ansi-yellow))))
     `(term-color-blue           ((t (:foreground ,ansi-blue :background ,ansi-blue))))
     `(term-color-magenta        ((t (:foreground ,ansi-magenta :background ,ansi-magenta))))
     `(term-color-cyan           ((t (:foreground ,ansi-cyan :background ,ansi-cyan))))
     `(term-color-white          ((t (:foreground ,ansi-white :background ,ansi-white))))
     `(term-color-bright-black   ((t (:foreground ,ansi-bright-black :background ,ansi-bright-black))))
     `(term-color-bright-red     ((t (:foreground ,ansi-bright-red :background ,ansi-bright-red))))
     `(term-color-bright-green   ((t (:foreground ,ansi-bright-green :background ,ansi-bright-green))))
     `(term-color-bright-yellow  ((t (:foreground ,ansi-bright-yellow :background ,ansi-bright-yellow))))
     `(term-color-bright-blue    ((t (:foreground ,ansi-bright-blue :background ,ansi-bright-blue))))
     `(term-color-bright-magenta ((t (:foreground ,ansi-bright-magenta :background ,ansi-bright-magenta))))
     `(term-color-bright-cyan    ((t (:foreground ,ansi-bright-cyan :background ,ansi-bright-cyan))))
     `(term-color-bright-white   ((t (:foreground ,ansi-bright-white :background ,ansi-bright-white))))

     ;; ═══════════════════════════════════════════
     ;; 4.10 开发工具
     ;; ═══════════════════════════════════════════
     `(flycheck-error             ((t (:underline (:style wave :color ,red)))))
     `(flycheck-warning           ((t (:underline (:style wave :color ,orange)))))
     `(flycheck-info              ((t (:underline (:style wave :color ,blue)))))
     `(flycheck-fringe-error      ((t (:foreground ,red :weight bold))))
     `(flycheck-fringe-warning    ((t (:foreground ,orange :weight bold))))
     `(flycheck-fringe-info       ((t (:foreground ,blue :weight bold))))

     `(rainbow-delimiters-depth-1-face ((t (:foreground ,blue))))
     `(rainbow-delimiters-depth-2-face ((t (:foreground ,green))))
     `(rainbow-delimiters-depth-3-face ((t (:foreground ,magenta))))
     `(rainbow-delimiters-depth-4-face ((t (:foreground ,orange))))
     `(rainbow-delimiters-depth-5-face ((t (:foreground ,cyan))))
     `(rainbow-delimiters-depth-6-face ((t (:foreground ,red))))
     `(rainbow-delimiters-depth-7-face ((t (:foreground ,yellow))))
     `(rainbow-delimiters-depth-8-face ((t (:foreground ,blue :slant italic))))
     `(rainbow-delimiters-depth-9-face ((t (:foreground ,green :slant italic))))

     `(highlight-symbol-face      ((t (:background ,bg-hl :foreground ,fg))))

     `(evil-ex-substitute-matches    ((t (:background ,bg-hl :foreground ,red :underline t))))
     `(evil-ex-substitute-replacement ((t (:background ,bg-hl :foreground ,green :underline t))))

     ;; ═══════════════════════════════════════════
     ;; 4.11 AUCTeX / LaTeX + cdlatex
     ;; ═══════════════════════════════════════════
     `(font-latex-bold-face                ((t (:foreground ,fg :weight bold))))
     `(font-latex-italic-face              ((t (:foreground ,fg :slant italic))))
     `(font-latex-math-face                ((t (:foreground ,cyan))))
     `(font-latex-sedate-face              ((t (:foreground ,fg-dim))))
     `(font-latex-script-char-face         ((t (:foreground ,magenta))))
     `(font-latex-sectioning-0-face        ((t (:foreground ,red :weight bold :height 1.3))))
     `(font-latex-sectioning-1-face        ((t (:foreground ,blue :weight bold :height 1.2))))
     `(font-latex-sectioning-2-face        ((t (:foreground ,green :weight bold :height 1.1))))
     `(font-latex-sectioning-3-face        ((t (:foreground ,orange :weight bold))))
     `(font-latex-sectioning-4-face        ((t (:foreground ,magenta :weight bold))))
     `(font-latex-sectioning-5-face        ((t (:foreground ,fg-alt :weight bold))))
     `(font-latex-warning-face             ((t (:foreground ,red :weight bold))))
     `(font-latex-doctex-documentation-face ((t (:foreground ,fg-dim :slant italic))))
     `(tex-math-face                       ((t (:foreground ,cyan))))
     `(tex-verbatim-face                   ((t (:foreground ,orange))))
     `(cdlatex-math-symbol-face            ((t (:foreground ,cyan :weight bold))))
     `(cdlatex-math-modify-face            ((t (:foreground ,magenta :slant italic))))

     ;; ═══════════════════════════════════════════
     ;; 4.12 Org-Roam
     ;; ═══════════════════════════════════════════
     `(org-roam-node-title       ((t (:foreground ,fg :weight bold))))
     `(org-roam-link             ((t (:foreground ,blue :underline t))))
     `(org-roam-link-current     ((t (:foreground ,magenta :underline t))))

     ;; SPC ff 笔记选择器（kelsonz-roam-picker.el）
     ;; 左侧分类色标：低饱和文房色，和暖纸主题同一套调色板。
     `(kelsonz/roam-cat-cpp     ((t (:foreground ,red     :weight medium))))
     `(kelsonz/roam-cat-python  ((t (:foreground ,green   :weight medium))))
     `(kelsonz/roam-cat-algo    ((t (:foreground ,yellow  :weight medium))))
     `(kelsonz/roam-cat-sys     ((t (:foreground ,cyan    :weight medium))))
     `(kelsonz/roam-cat-tool    ((t (:foreground ,orange  :weight medium))))
     `(kelsonz/roam-cat-math    ((t (:foreground ,blue    :weight medium))))
     `(kelsonz/roam-cat-ai      ((t (:foreground ,magenta :weight medium))))
     `(kelsonz/roam-cat-study   ((t (:foreground ,magenta :weight medium))))
     `(kelsonz/roam-cat-life    ((t (:foreground ,green   :weight medium))))
     `(kelsonz/roam-cat-meta    ((t (:foreground ,fg-alt  :weight medium))))
     `(kelsonz/roam-cat-default ((t (:foreground ,fg-dim  :weight medium))))
     `(kelsonz/roam-cat-journal ((t (:foreground ,fg-alt  :weight medium))))
     `(kelsonz/roam-cat-daily   ((t (:foreground ,yellow  :weight medium))))
     `(kelsonz/roam-cat-errata  ((t (:foreground ,red     :weight medium))))
     `(kelsonz/roam-cat-other   ((t (:foreground ,fg-alt  :weight medium))))
     ;; 右侧元信息：tags、修改时间、引导线
     `(kelsonz/roam-tag         ((t (:foreground ,fg-dim))))
     `(kelsonz/roam-time        ((t (:foreground ,fg-dim))))
     `(kelsonz/roam-sep         ((t (:foreground ,border))))
     ;; 日记候选行的相对日标记：today 用正文色加粗，yesterday 弱化
     `(kelsonz/roam-day-today     ((t (:foreground ,fg     :weight bold))))
     `(kelsonz/roam-day-yesterday ((t (:foreground ,fg-dim))))

     ;; ═══════════════════════════════════════════
     ;; 4.13 Spacious-Padding
     ;; ═══════════════════════════════════════════
     `(spacious-padding-face     ((t (:background ,bg))))

     ;; ═══════════════════════════════════════════
     ;; 4.14 Logos
     ;; ═══════════════════════════════════════════
     `(logos-outline-1           ((t (:foreground ,red :weight bold :height 1.3))))
     `(logos-outline-2           ((t (:foreground ,blue :weight bold :height 1.2))))
     `(logos-outline-3           ((t (:foreground ,green :weight bold :height 1.1))))
     `(logos-outline-4           ((t (:foreground ,orange :weight bold))))

     ;; ═══════════════════════════════════════════
     ;; 强调 Face
     ;; ═══════════════════════════════════════════
     `(kelsonz/org-emph-bold          ((t (:inherit bold :foreground ,fg :background ,emph-bold-bg))))
     `(kelsonz/org-emph-italic        ((t (:inherit italic :foreground ,magenta))))
     `(kelsonz/org-emph-underline     ((t (:underline (:style wave :color ,blue) :foreground ,blue))))
     `(kelsonz/org-emph-strike-through ((t (:strike-through ,red :foreground ,fg-dim))))

     ;; ═══════════════════════════════════════════
     ;; 4.15 其他常用 Face
     ;; ═══════════════════════════════════════════
     `(isearch                    ((t (:background ,match-bg :foreground ,fg :weight bold))))
     `(isearch-fail               ((t (:background ,bg :foreground ,red))))
     `(lazy-highlight             ((t (:background ,bg-hl))))
     `(tooltip                    ((t (:background ,bg-alt :foreground ,fg))))
     `(popup-tip-face             ((t (:background ,bg-alt :foreground ,fg))))

     `(compilation-info           ((t (:foreground ,green :weight bold))))
     `(compilation-warning        ((t (:foreground ,orange :weight bold))))
     `(compilation-error          ((t (:foreground ,red :weight bold))))

     `(diff-added                 ((t (:background ,diff-added-bg :foreground ,green))))
     `(diff-removed               ((t (:background ,diff-removed-bg :foreground ,red))))
     `(diff-context               ((t (:foreground ,fg-alt))))
     `(diff-header                ((t (:background ,bg-alt :foreground ,fg :weight bold))))
     `(diff-hunk-header           ((t (:background ,bg-hl :foreground ,magenta :weight bold))))

     `(magit-header-line          ((t (:foreground ,fg :weight bold))))
     `(magit-section-heading      ((t (:foreground ,blue :weight bold))))
     `(magit-section-child-count  ((t (:foreground ,fg-dim))))
     `(magit-section-highlight    ((t (:background ,bg-hl :extend t))))
     `(magit-dimmed               ((t (:foreground ,fg-dim))))
     `(magit-hash                 ((t (:foreground ,fg-dim))))
     `(magit-tag                  ((t (:foreground ,orange))))
     `(magit-branch-local         ((t (:foreground ,green))))
     `(magit-branch-remote        ((t (:foreground ,cyan))))
     `(magit-branch-remote-head   ((t (:foreground ,cyan :weight bold))))
     `(magit-branch-upstream      ((t (:foreground ,fg-dim))))
     `(magit-log-author           ((t (:foreground ,blue))))
     `(magit-log-date             ((t (:foreground ,fg-dim))))
     `(magit-log-graph            ((t (:foreground ,fg-dim))))
     `(magit-diff-added           ((t (:foreground ,green :background ,diff-added-bg :extend t))))
     `(magit-diff-added-highlight ((t (:foreground ,green :background ,bg-hl :extend t))))
     `(magit-diff-removed         ((t (:foreground ,red :background ,diff-removed-bg :extend t))))
     `(magit-diff-removed-highlight ((t (:foreground ,red :background ,bg-hl :extend t))))
     `(magit-diff-context         ((t (:foreground ,fg-alt))))
     `(magit-diff-context-highlight ((t (:foreground ,fg :background ,bg-hl :extend t))))
     `(magit-diff-hunk-heading    ((t (:foreground ,fg-alt :background ,bg-alt :extend t))))
     `(magit-diff-hunk-heading-highlight ((t (:foreground ,fg :background ,bg-hl :extend t))))
     `(magit-diff-lines-heading   ((t (:foreground ,magenta :weight bold))))
     `(magit-diffstat-added       ((t (:foreground ,green))))
     `(magit-diffstat-removed     ((t (:foreground ,red))))
     `(magit-process-ok           ((t (:foreground ,green :weight bold))))
     `(magit-process-ng           ((t (:foreground ,red :weight bold))))
     `(magit-blame-heading        ((t (:foreground ,fg-alt :background ,bg-alt :extend t))))
     `(magit-sequence-head        ((t (:foreground ,blue))))
     `(magit-sequence-part        ((t (:foreground ,orange))))
     `(magit-sequence-stop        ((t (:foreground ,red))))
     `(magit-cherry-equivalent    ((t (:foreground ,magenta))))
     `(magit-cherry-unmatched     ((t (:foreground ,cyan))))

     `(dired-directory            ((t (:foreground ,blue :weight bold))))
     `(dired-header               ((t (:foreground ,fg :weight bold))))
     `(dired-marked               ((t (:foreground ,orange :weight bold))))
     `(dired-symlink              ((t (:foreground ,cyan))))
     `(dired-flagged              ((t (:foreground ,red :weight bold))))
     `(dired-ignored              ((t (:foreground ,fg-dim))))
     `(dired-mark                 ((t (:foreground ,magenta))))
     `(dired-perm-write           ((t (:foreground ,red))))
     `(dired-warning              ((t (:foreground ,orange :weight bold))))
     `(dired-broken-symlink       ((t (:foreground ,red :background ,diff-removed-bg))))

     `(which-key-command-description-face ((t (:foreground ,fg))))
     `(which-key-key-face         ((t (:foreground ,blue :weight bold))))
     `(which-key-separator-face   ((t (:foreground ,fg-dim))))
     `(which-key-group-description-face ((t (:foreground ,magenta :weight bold))))
     `(which-key-special-key-face ((t (:foreground ,red :weight bold))))

     `(helpful-heading            ((t (:foreground ,fg :weight bold :height 1.2))))

     `(sh-heredoc                 ((t (:foreground ,green :slant italic))))

     `(tab-bar                    ((t (:background ,bg-alt :foreground ,fg))))
     `(tab-bar-tab                ((t (:background ,bg :foreground ,fg :weight bold))))
     `(tab-bar-tab-inactive       ((t (:background ,bg-alt :foreground ,fg-dim))))
     `(tab-line                   ((t (:background ,bg-alt :foreground ,fg)))))))

(provide 'kelsonz-theme-base)
;;; kelsonz-theme-base.el ends here
