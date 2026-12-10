;;; kelsonz-org-clean.el --- Clean, modern Org presentation  -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; 本 minor mode 做两件事：
;;
;; 1. 技术性 #+ 元数据（STARTUP / OPTIONS / LATEX_* / EXPORT_* 等）整行隐藏；
;;    #+TITLE / #+FILETAGS 只留内容。
;;
;; 2. 属性抽屉（:PROPERTIES: … :END:）始终折叠成「⚙ + K:V 卡片」：
;;
;;        ⚙  CLOCK_SOURCE: …   CLOCK_ARCHIVED: …
;;
;;    只展示对人有意义的属性（ID 这类纯内部 ID 跳过）；没有任何可见属性
;;    的抽屉整块隐藏。
;;
;;    实现用 overlay 而不是 text property：font-lock 每次 redisplay 都会
;;    重写 text property，状态很难保持稳定。一个 overlay 盖住整块（含
;;    :END:），不会出现「只折叠半截」的残状态。
;;
;; 不做展开/切换：原始抽屉文本用 `C-c C-q`/`org-fold` 之类的方式看，
;; 这里只负责把它压成一眼能读的卡片。

;;; Code:

(require 'org)
(require 'rx)
(require 'subr-x)

(defgroup kelsonz/org-clean nil
  "Org 元数据降噪。"
  :group 'org
  :prefix "kelsonz/org-clean-")

(defface kelsonz/org-clean-drawer
  '((t :inherit org-drawer :height 0.95))
  "折叠后的属性抽屉标记。颜色由主题的 org-drawer 决定。"
  :group 'kelsonz/org-clean)

(defface kelsonz/org-clean-property-card
  '((t :inherit org-modern-label))
  "属性抽屉里 K:V 卡片的 face。颜色/边框由主题提供。")

;;; ── 匹配规则 ─────────────────────────────────────────────────

(defconst kelsonz/org-clean--props-regexp
  (rx line-start (* (any " \t")) ":PROPERTIES:" (* (any " \t")) line-end)
  "属性抽屉起始行。")

(defconst kelsonz/org-clean--drawer-end-regexp
  (rx line-start (* (any " \t")) ":END:" (* (any " \t")) line-end)
  "抽屉结束行。")

(defconst kelsonz/org-clean--metadata-regexp
  (rx line-start
      (* (any " \t"))
      "#+"
      (or "STARTUP" "OPTIONS" "PROPERTY" "SETUPFILE" "INCLUDE"
          "MACRO" "TODO" "TYPST" "LATEX_HEADER" "LATEX_COMPILER"
          "HTML_HEAD" "HTML_HEAD_EXTRA" "DOWNLOADED" "DATE" "AUTHOR"
          "EMAIL" "LANGUAGE" "KEYWORDS" "DESCRIPTION"
          (seq "EXPORT_" (+ (any "A-Z_"))))
      ":")
  "整行隐藏的技术性 #+ 元数据。")

(defconst kelsonz/org-clean--internal-props '("ID")
  "不在卡片里展示的内部属性（纯内部 ID，对人没意义）。")

;;; ── 抽屉内容 → 卡片串 ────────────────────────────────────────

(defun kelsonz/org-clean--properties (beg end)
  "从 BEG..END 的属性抽屉里读出 (KEY . VALUE) 列表，跳过内部属性。"
  (save-excursion
    (goto-char beg)
    (forward-line 1)
    (let ((search-invisible t) res)
      (while (and (< (point) end)
                  (not (looking-at-p "^[ \t]*:END:")))
        (when (looking-at "^[ \t]*:\\([A-Za-z0-9_]+\\):[ \t]*\\(.*\\)$")
          (let ((key (match-string 1))
                (value (string-trim (match-string 2))))
            (unless (member key kelsonz/org-clean--internal-props)
              (push (cons key value) res))))
        (forward-line 1))
      (nreverse res))))

(defun kelsonz/org-clean--card (key value)
  "生成一个 K:V 卡片字符串。"
  (propertize (format " %s: %s " key value)
              'face 'kelsonz/org-clean-property-card))

(defun kelsonz/org-clean--marker (beg end)
  "返回折叠标记字符串；返回 nil 表示整块隐藏（没有可见属性）。"
  (let ((props (kelsonz/org-clean--properties beg end)))
    (if (null props)
        nil
      (concat
       (propertize "⚙ " 'face 'kelsonz/org-clean-drawer)
       (mapconcat (lambda (kv) (kelsonz/org-clean--card (car kv) (cdr kv)))
                  props " ")))))

;;; ── 属性抽屉 overlay ────────────────────────────────────────

(defvar-local kelsonz/org-clean--drawer-overlays nil
  "当前 buffer 里属性抽屉折叠用的 overlay。")

(defun kelsonz/org-clean--clear-drawer-overlays ()
  "删掉当前 buffer 里所有抽屉 overlay（扫描全 buffer，清孤儿）。"
  (dolist (ov (overlays-in (point-min) (point-max)))
    (when (overlay-get ov 'kelsonz-org-clean-drawer)
      (delete-overlay ov)))
  (setq kelsonz/org-clean--drawer-overlays nil))

(defun kelsonz/org-clean--refresh-drawer-overlays (&rest _)
  "重建当前 buffer 里所有属性抽屉的折叠 overlay（始终显示卡片）。"
  (kelsonz/org-clean--clear-drawer-overlays)
  (when (derived-mode-p 'org-mode)
    (save-excursion
      (let ((search-invisible t))
        (goto-char (point-min))
        (while (re-search-forward kelsonz/org-clean--props-regexp nil t)
          (let* ((beg (match-beginning 0))
                 (end (save-excursion
                        (goto-char (line-end-position))
                        (when (re-search-forward
                               kelsonz/org-clean--drawer-end-regexp nil t)
                          (line-end-position)))))
            (when (and end (> end beg))
              (let* ((ov (make-overlay beg end))
                     (marker (kelsonz/org-clean--marker beg end)))
                (overlay-put ov 'kelsonz-org-clean-drawer t)
                (overlay-put ov 'evaporate t)
                (if (null marker)
                    ;; 只有内部 ID：整块隐藏
                    (overlay-put ov 'invisible t)
                  (overlay-put ov 'display marker))
                (push ov kelsonz/org-clean--drawer-overlays)))))))))

;;; ── 技术性 #+ 行：font-lock 隐藏 ────────────────────────────

(defconst kelsonz/org-clean--metadata-keyword
  `((,kelsonz/org-clean--metadata-regexp
     (0 (kelsonz/org-clean--hide-metadata-line-at-match))))
  "隐藏技术性 #+ 行的 font-lock 规则。")

(defun kelsonz/org-clean--hide-metadata-line-at-match ()
  "把当前匹配到的技术性 #+ 行整行隐藏（含换行）。"
  (let ((beg (match-beginning 0))
        (end (min (1+ (line-end-position)) (point-max))))
    (with-silent-modifications
      (add-text-properties
       beg end
       '(invisible t
         kelsonz-org-clean t)))))

(defun kelsonz/org-clean--clear-metadata ()
  "移除本 mode 在 #+ 行上加过的属性。"
  (let ((pos (point-min)))
    (while (< pos (point-max))
      (let ((next (next-single-property-change
                   pos 'kelsonz-org-clean nil (point-max))))
        (when (get-text-property pos 'kelsonz-org-clean)
          (with-silent-modifications
            (remove-text-properties
             pos next
             '(invisible nil kelsonz-org-clean nil))))
        (setq pos (or next (point-max)))))))

(defun kelsonz/org-clean-refresh ()
  "重新隐藏 #+ 元数据，并重建所有属性抽屉的卡片。"
  (interactive)
  (when (bound-and-true-p kelsonz/org-clean-mode)
    (kelsonz/org-clean--clear-metadata)
    (kelsonz/org-clean--clear-drawer-overlays)
    (font-lock-flush)
    (font-lock-ensure)
    (kelsonz/org-clean--refresh-drawer-overlays)))

;;; ── 编辑后立即重建 overlay ─────────────────────────────────

(defvar-local kelsonz/org-clean--dirty nil
  "after-change 里只打标记，真正的重建放到 post-command。")

(defun kelsonz/org-clean--mark-dirty (&rest _)
  "标记需要重建抽屉 overlay。"
  (setq kelsonz/org-clean--dirty t))

(defun kelsonz/org-clean--refresh-if-dirty (&rest _)
  "命令结束后重建抽屉 overlay。"
  (when (and kelsonz/org-clean--dirty
             (derived-mode-p 'org-mode))
    (setq kelsonz/org-clean--dirty nil)
    (ignore-errors (kelsonz/org-clean--refresh-drawer-overlays))))

(defun kelsonz/org-clean--on-cycle (&rest _)
  "org-cycle 之后重建抽屉 overlay。"
  (when (derived-mode-p 'org-mode)
    (kelsonz/org-clean--refresh-drawer-overlays)))

;;; ── Minor mode ──────────────────────────────────────────────

;;;###autoload
(define-minor-mode kelsonz/org-clean-mode
  "把 Org 的元数据收进背景里。
属性抽屉始终折叠成「⚙ + K:V 卡片」，技术性 #+ 行整行隐藏。"
  :lighter " Clean"
  :group 'kelsonz/org-clean
  (if kelsonz/org-clean-mode
      (progn
        (font-lock-add-keywords nil kelsonz/org-clean--metadata-keyword 'append)
        (font-lock-flush)
        (font-lock-ensure)
        (kelsonz/org-clean--refresh-drawer-overlays)
        (add-hook 'after-change-functions #'kelsonz/org-clean--mark-dirty nil t)
        (add-hook 'post-command-hook #'kelsonz/org-clean--refresh-if-dirty nil t)
        (add-hook 'org-cycle-hook #'kelsonz/org-clean--on-cycle nil t))
    (remove-hook 'after-change-functions #'kelsonz/org-clean--mark-dirty t)
    (remove-hook 'post-command-hook #'kelsonz/org-clean--refresh-if-dirty t)
    (remove-hook 'org-cycle-hook #'kelsonz/org-clean--on-cycle t)
    (font-lock-remove-keywords nil kelsonz/org-clean--metadata-keyword)
    (kelsonz/org-clean--clear-metadata)
    (kelsonz/org-clean--clear-drawer-overlays)
    (font-lock-flush)
    (font-lock-ensure)))

(add-hook 'org-mode-hook #'kelsonz/org-clean-mode)

(provide 'kelsonz-org-clean)

;;; kelsonz-org-clean.el ends here
