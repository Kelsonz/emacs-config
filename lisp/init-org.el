;;; init-org.el --- My setting for org-mode  -*- lexical-binding: t; -*-


;;; Commentary:

;;; Code:

;; ── Semantic Color System ──
;; 具体颜色由主题基座（kelsonz/agenda-*）按调色板提供；
;; 这里只声明 face 存在，避免把 iOS 系统色写死在 init-org 里。

(defface kelsonz/agenda-doing
  '((t :inherit default))
  "DOING status — color from theme.")

(defface kelsonz/agenda-next
  '((t :inherit default))
  "NEXT status — color from theme.")

(defface kelsonz/agenda-todo
  '((t :inherit default))
  "TODO status — color from theme.")

(defface kelsonz/agenda-done
  '((t :inherit default))
  "DONE status — color from theme.")

(defface kelsonz/agenda-cancel
  '((t :inherit default))
  "CANCEL status — color from theme.")

(defface kelsonz/agenda-current-line
  '((t :inherit default))
  "Agenda current-line highlight — colors from theme.")

(defface kelsonz/agenda-region
  '((t :inherit default))
  "Agenda region selection — colors from theme.")

;; agenda 自定义区块标题（Next / Active / Backlog ...）
(defface kelsonz/agenda-header-doing
  '((t :inherit default))
  "Agenda section header — Active.")

(defface kelsonz/agenda-header-next
  '((t :inherit default))
  "Agenda section header — Next.")

(defface kelsonz/agenda-header-todo
  '((t :inherit default))
  "Agenda section header — Backlog / Waiting.")

(defface kelsonz/agenda-header-done
  '((t :inherit default))
  "Agenda section header — Completed.")

(defface kelsonz/agenda-header-stuck
  '((t :inherit default))
  "Agenda section header — Stuck.")

;; ── org-modern 状态标签 ──
;; org-modern 会把状态关键词渲染成小标签；这里给每个状态一个带底色的
;; face，避免只剩 0.8 倍高的彩色文字、在标题里不够醒目。
;; 实际颜色由主题基座按调色板提供。

(defface kelsonz/todo-doing-label
  '((t :inherit default))
  "Label face for DOING in org-modern.")

(defface kelsonz/todo-next-label
  '((t :inherit default))
  "Label face for NEXT in org-modern.")

(defface kelsonz/todo-todo-label
  '((t :inherit default))
  "Label face for TODO in org-modern.")

(defface kelsonz/todo-done-label
  '((t :inherit default))
  "Label face for DONE in org-modern.")

(defface kelsonz/todo-cancel-label
  '((t :inherit default))
  "Label face for CANCEL in org-modern.")

;; ── Emphasis faces ──
;; 具体颜色/背景由主题基座（kelsonz-theme-base）的 kelsonz/org-emph-* 提供，
;; 这里只声明继承关系，避免把调色板写死在 init-org 里。

(defface kelsonz/org-emph-bold
  '((t :inherit bold))
  "Face for *bold* emphasis in org-mode.")

(defface kelsonz/org-emph-italic
  '((t :inherit italic))
  "Face for /italic/ emphasis in org-mode.")

(defface kelsonz/org-emph-underline
  '((t :inherit underline))
  "Face for _underline_ emphasis in org-mode.")

(defface kelsonz/org-emph-strike-through
  '((t :strike-through t))
  "Face for +strike-through+ emphasis in org-mode.")

(defface kelsonz/org-checked-item
  '((t :inherit default))
  "Checked Org list item text.
Actual colors (dim foreground + region fill) come from the theme base."
  :group 'org)

;; ── Font Configuration ──
;;
;; Org 里有三层字体可以分开设置：
;;
;;   1. 文档标题   #+title        -> `org-document-title'
;;   2. 章节标题   * Heading      -> `org-level-1' ~ `org-level-8'
;;   3. 正文                      -> `default'
;;
;; 默认：文档标题和章节标题的英文用 Gentium Plus（SIL 的衬线字体），
;; 正文英文和代码/表格都用 JetBrains Mono；文档标题和章节标题的中文
;; 用字酷堂匡山楷书，正文中文仍用全局 STKaiti。

(defcustom kelsonz/org-title-font "Gentium Plus"
  "Org 文档标题（#+title）的英文字体族。
默认 Gentium Plus；nil 表示退回 `kelsonz/font-proportional'（Georgia）。
只影响文档标题，不影响章节标题和正文。"
  :type '(choice (const :tag "自动回退 Georgia" nil) string)
  :group 'org)

(defcustom kelsonz/org-heading-font "Gentium Plus"
  "Org 章节标题（* / ** / ...）的英文字体族。
默认 Gentium Plus；nil 表示退回 `kelsonz/font-mono'（iA Writer Duo）。
只影响章节标题，不影响文档标题和正文。"
  :type '(choice (const :tag "自动回退 iA Writer Duo" nil) string)
  :group 'org)

(defcustom kelsonz/org-title-cjk-font "字酷堂匡山楷书 简"
  "Org 文档标题和章节标题专用的中文字体。
只作用于 `#+title' 与 `* / ** / ...' 标题；正文中文仍走全局 STKaiti。"
  :type 'string
  :group 'org)

(defcustom kelsonz/org-title-letter-spacing 2
  "Org 文档标题字符之间额外增加的间距（像素）。
默认 2px；设为 0 则关闭。"
  :type 'integer
  :group 'org)

(defcustom kelsonz/org-body-font "JetBrains Mono"
  "Org 正文的英文字体族。
默认 JetBrains Mono；nil 表示跟随全局 `default'（iA Writer Duo）。
中文正文不受影响，仍然走全局 STKaiti。"
  :type '(choice (const :tag "跟随 default" nil) string)
  :group 'org)

(defface kelsonz/org-body
  '((t :inherit default))
  "Org 正文的字体占位 face，只在 `kelsonz/org-body-font' 非空时 remap。"
  :group 'org)

(defun kelsonz/org-title-family ()
  "返回当前应给 Org 文档标题使用的字体族。"
  (or kelsonz/org-title-font
      (and (boundp 'kelsonz/font-proportional)
           kelsonz/font-proportional)
      "Georgia"))

(defun kelsonz/org-heading-family ()
  "返回当前应给 Org 章节标题使用的字体族。"
  (or kelsonz/org-heading-font
      (and (boundp 'kelsonz/font-mono)
           kelsonz/font-mono)
      "iMWritingDuo Nerd Font"))

(defcustom kelsonz/org-title-cjk-height-ratio 1.25
  "文档标题的中文字号相对英文字号的比例。
Gentium Plus 的 ascender/descender 比字酷堂楷体的字面高，1.25 是实测
让 `#+title' 中英文视觉同高的比例；可按喜好微调。"
  :type 'number
  :group 'org)

(defcustom kelsonz/org-heading-cjk-height-ratio 1.20
  "章节标题的中文字号相对英文字号的比例。
章节标题的 Gentium Plus 有 ascender/descender，1.20 是实测让中文和
英文视觉同高的比例；可按喜好微调。"
  :type 'number
  :group 'org)

(defconst kelsonz/org-heading-faces
  '(org-level-1 org-level-2 org-level-3 org-level-4
    org-level-5 org-level-6 org-level-7 org-level-8)
  "需要单独套中文字体的章节标题 face。")

(defun kelsonz/org--face-size (face)
  "返回 FACE 的字号（pt）。`face-attribute' 的 :height 是 1/10 pt。"
  (let ((height (face-attribute face :height nil 'default)))
    (if (numberp height)
        (/ height 10.0)
      20.0)))

(defun kelsonz/org--cjk-size-for-face (face ratio)
  "返回 FACE 下应该使用的楷体字号，让中文和英文视觉同高。
RATIO 是该类标题的中文/英文字号比例。"
  (max 8 (round (* (kelsonz/org--face-size face) ratio))))

(defun kelsonz/org--make-fontset (kind ascii-family cjk-size)
  "创建 KIND 用的 fontset：ASCII 用 ASCII-FAMILY，Han 用字酷堂 CJK-SIZE。
KIND 是 \"title\" 或 \"heading\"，只用于生成唯一名字。"
  (when (and (display-graphic-p)
             (fboundp 'new-fontset))
    (let* ((ascii-hash (format "%x" (logand #xffffffff (sxhash-equal ascii-family))))
           (cjk-hash (format "%x" (logand #xffffffff (sxhash-equal kelsonz/org-title-cjk-font))))
           (name (format
                  "-*-Fontset-medium-r-normal-*-*-*-*-*-*-*-fontset-kelsonz-%s-%d-%s-%s-*"
                  kind cjk-size ascii-hash cjk-hash)))
      (if (query-fontset name)
          name
        (condition-case nil
            (progn
              (require 'fontset)
              (new-fontset
               name
               (list (list 'ascii ascii-family)
                     (list 'han (font-spec
                                 :family kelsonz/org-title-cjk-font
                                 :registry "iso10646-1"
                                 :size cjk-size))
                     (list 'kana (font-spec
                                  :family kelsonz/org-title-cjk-font
                                  :registry "iso10646-1"
                                  :size cjk-size))))
              name)
          (error nil))))))

(defun kelsonz/org-apply-heading-fonts ()
  "把文档标题和章节标题的字体族、中文楷体分别同步到各自的 defcustom。
主题切换后也调用一次，避免主题重新定义 face 时把设置清回 default。

标题和章节标题的英文用各自的比例/等宽字体；中文用字酷堂楷体，并按
对应的中文比例计算字号，让同一行里中英文视觉同高。"
  (when (featurep 'org)
    (let* ((title-family (kelsonz/org-title-family))
           (title-fontset (kelsonz/org--make-fontset
                           "title" title-family
                           (kelsonz/org--cjk-size-for-face 'org-document-title
                                                         kelsonz/org-title-cjk-height-ratio))))
      (set-face-attribute 'org-document-title nil :family title-family)
      (when title-fontset
        (condition-case nil
            (set-face-attribute 'org-document-title nil :fontset title-fontset)
          (error nil))))
    (let ((heading-family (kelsonz/org-heading-family)))
      (dolist (face kelsonz/org-heading-faces)
        (let ((fontset (kelsonz/org--make-fontset
                        "heading" heading-family
                        (kelsonz/org--cjk-size-for-face face
                                                         kelsonz/org-heading-cjk-height-ratio))))
          (set-face-attribute face nil :family heading-family)
          (when fontset
            (condition-case nil
                (set-face-attribute face nil :fontset fontset)
              (error nil))))))))

(defun kelsonz/org-apply-body-font ()
  "如果 `kelsonz/org-body-font' 非空，把它作为当前 Org buffer 的正文字体。
只 remap 当前 buffer 的 default；标题有显式 family，不受影响。"
  (when (and kelsonz/org-body-font (display-graphic-p))
    (set-face-attribute 'kelsonz/org-body nil
                        :family kelsonz/org-body-font)
    (unless (memq 'kelsonz/org-body
                  (alist-get 'default face-remapping-alist))
      (face-remap-add-relative 'default 'kelsonz/org-body))))

(defun kelsonz/org-title-track (beg end)
  "给 BEG..END 的文档标题字符之间加一点字距。
只改 display 属性，不改 buffer 内容、导出或搜索。"
  (when (and kelsonz/org-title-letter-spacing
             (> kelsonz/org-title-letter-spacing 0))
    (save-excursion
      (goto-char beg)
      (while (< (point) end)
        (let* ((ch (char-after))
               (face (get-text-property (point) 'face)))
          (unless (eq ch ?\s)
            (put-text-property
             (point) (1+ (point)) 'display
             (list (propertize (char-to-string ch) 'face face)
                   (list 'space :width kelsonz/org-title-letter-spacing)))))
        (forward-char 1)))))

(defun kelsonz/org-table-family ()
  "返回表格正文使用的等宽字体族。"
  (or (and (boundp 'kelsonz/font-code) kelsonz/font-code)
      "JetBrains Mono"))

(defun kelsonz/org-apply-table-font ()
  "让表格用等宽字体，但不要继承 fixed-pitch 的 :height。
`org-table' 如果继承 fixed-pitch，固定行高会让 org-modern 的横线
无法收窄，下面多出一整行空白。"
  (when (featurep 'org)
    (set-face-attribute 'org-table nil
                        :inherit nil
                        :family (kelsonz/org-table-family))))

(defun kelsonz/org-font-setup ()
  ;; Replace list hyphen with dot
  (font-lock-add-keywords 'org-mode
                          '(("^ *\\([-]\\) "
                             (0 (prog1 () (compose-region (match-beginning 1) (match-end 1) "•"))))))

  ;; 只固定等宽字体；前景/背景交给主题，避免把主题颜色覆盖成灰色。
  (set-face-attribute 'org-block nil    :foreground 'unspecified :inherit 'fixed-pitch)
  (kelsonz/org-apply-table-font)
  (set-face-attribute 'org-formula nil  :inherit 'fixed-pitch)
  (set-face-attribute 'org-code nil     :inherit 'fixed-pitch)
  (set-face-attribute 'org-verbatim nil :inherit 'fixed-pitch)
  (set-face-attribute 'org-special-keyword nil :inherit 'fixed-pitch)
  (set-face-attribute 'org-meta-line nil :inherit 'fixed-pitch)
  (set-face-attribute 'org-checkbox nil  :inherit 'fixed-pitch)
  (set-face-attribute 'line-number nil :inherit 'fixed-pitch)
  (set-face-attribute 'line-number-current-line nil :inherit 'fixed-pitch)
  (kelsonz/org-apply-heading-fonts)
  ;; 文档标题的字距：用 display 属性在字符之间加 thin space。
  (font-lock-add-keywords
   'org-mode
   '(("^#\\+[Tt][Ii][Tt][Ll][Ee]:[ \t]*\\(.+\\)$"
      (1 (kelsonz/org-title-track (match-beginning 1) (match-end 1)))))
   'append))

;; ── 复选框列表辅助 ──
;; 1. 中文输入法下，在列表项开头按 "[" "]" 得到的是全角【】，Org 不认这种
;;    括号、无法识别为复选框。这里在 org-mode 的 post-self-insert-hook 里，
;;    一旦发现列表符号之后紧跟一对全角空括号【】（含中间的空格），就自动
;;    替换成半角的 [ ]。
;; 2. 已勾选（[X]）的列表项，正文用删除线 + 弱化前景色标出。

(defcustom kelsonz/org-cjk-checkbox-fix t
  "非 nil 时，把列表项开头的全角【】自动改成 Org 复选框 [ ]。"
  :type 'boolean
  :group 'org)

(defun kelsonz/org-fix-cjk-checkbox-on-insert ()
  "把列表项开头刚输入的全角【】替换为半角 [ ]。

仅当光标前是刚输入的全角右括号 】，且从列表符号之后到光标之间
只有【、空白和】时（即紧跟在列表符号后的一对空括号）才替换。"
  (when (and kelsonz/org-cjk-checkbox-fix
             (eq (char-before) #x3011)          ; 】
             (derived-mode-p 'org-mode))
    (let ((body (save-excursion
                  (beginning-of-line)
                  (and (looking-at (org-item-beginning-re))
                       (match-end 0)))))
      (when body
        (let ((close (1- (point)))              ; 刚输入的 】位置
              (converted nil))
          (save-excursion
            (goto-char body)
            (when (eq (char-after) #x3010)      ; 【
              (forward-char 1)
              (skip-chars-forward " \t")
              (when (and (= (point) close)
                         (eq (char-after) #x3011))
                (delete-region body (1+ close))
                (goto-char body)
                (insert "[ ]")
                (setq converted t))))
          ;; 替换成功后把光标放到 [ ] 之后，直接接着输入正文；
          ;; 未替换则保持原位置（save-excursion 已恢复）。
          (when converted
            (goto-char (+ body 3))))))))

;; 已勾选条目的样式改用 overlay：font-lock 的多行 region 在 org-cycle
;; 之后会失效，导致正文效果丢失。
(defvar-local kelsonz/org--checked-overlays nil
  "当前 buffer 里已勾选条目的样式 overlay。")

(defun kelsonz/org--clear-checked-overlays ()
  "删掉当前 buffer 里所有已勾选条目的样式 overlay。"
  (dolist (ov kelsonz/org--checked-overlays)
    (delete-overlay ov))
  (setq kelsonz/org--checked-overlays nil))

(defun kelsonz/org--refresh-checked-overlays (&rest _)
  "重建当前 buffer 里已勾选条目的样式 overlay。"
  (kelsonz/org--clear-checked-overlays)
  (when (derived-mode-p 'org-mode)
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward
              "^[ \t]*\\(?:[-+]\\|\\(?:[0-9]+\\|[A-Za-z]\\)[.)]\\)[ \t]+\\(?:\\[@\\(?:start:\\)?[0-9]+\\][ \t]*\\)?\\[X\\]"
              nil t)
        (let ((beg (line-beginning-position)))
          (goto-char beg)
          (let ((end (if (ignore-errors (org-end-of-item) t)
                         (point)
                       (line-end-position))))
            (let ((ov (make-overlay beg end)))
              (overlay-put ov 'face 'kelsonz/org-checked-item)
              (push ov kelsonz/org--checked-overlays))))))))

(add-hook 'org-mode-hook #'kelsonz/org--refresh-checked-overlays)
(add-hook 'org-cycle-hook
          (lambda (_state) (kelsonz/org--refresh-checked-overlays)))

;; 勾选 / 取消勾选、或正文改动后，overlay 需要重建：
;; - org-toggle-checkbox 之后立即重建（覆盖 C-c C-c 勾选的场景）
;; - 其它编辑用 idle 计时器延迟重建（避免每个按键都扫一遍 buffer）
(defvar-local kelsonz/org--checked-dirty nil
  "after-change 里只打标记，真正的重建放到 post-command。
直接在 after-change 里跑 org-list / org-element 会在 buffer 修改中途
改动结构，触发 org-list-write-struct 错误。")

(defun kelsonz/org--mark-checked-dirty (&rest _)
  "标记需要重建已勾选 overlay。"
  (setq kelsonz/org--checked-dirty t))

(defun kelsonz/org--refresh-checked-if-dirty (&rest _)
  "命令结束后，如果 buffer 改动过就重建 overlay，并顺手补齐标题的 [/] cookie。"
  (when (and kelsonz/org--checked-dirty
             (derived-mode-p 'org-mode))
    (setq kelsonz/org--checked-dirty nil)
    (ignore-errors (kelsonz/org--refresh-checked-overlays))))

(add-hook 'org-mode-hook
          (lambda ()
            (add-hook 'after-change-functions
                      #'kelsonz/org--mark-checked-dirty nil t)
            (add-hook 'post-command-hook
                      #'kelsonz/org--refresh-checked-if-dirty nil t)))
(with-eval-after-load 'org
  (advice-add 'org-toggle-checkbox :after
              #'kelsonz/org--refresh-checked-overlays))

(add-hook 'org-mode-hook
          (lambda ()
            ;; 用 t（追加）让复选框转换在 autopair/skip 之后执行，避免
            ;; 把 auto-pair 补出的多余闭符号留在行尾。
            (add-hook 'post-self-insert-hook
                      #'kelsonz/org-fix-cjk-checkbox-on-insert t 'local)))

;; ── 全角成对符号：JetBrains 式智能括号 ──
;; 1. 输入开符号（【「『《〈（［｛〔〖〘〚）时，自动补全对应闭符号并把
;;    光标放到中间（auto-pair）。
;; 2. 光标已在【】中间时再输闭符号：跳过它而不是再插一个。
;; 3. 在【|】这种空成对符号中间按退格：把两边一起删掉。
;; 4. 若闭符号已存在（输入法自带配对/已手输），不重复补全。
;; 引号（" " ' '）交给输入法自己的开/闭切换，不在这里配对。
(defconst kelsonz/pairs
  '((?【 . ?】) (?「 . ?」) (?『 . ?』) (?《 . ?》) (?〈 . ?〉)
    (?（ . ?）) (?［ . ?］) (?｛ . ?｝) (?〔 . ?〕) (?〖 . ?〗)
    (?〘 . ?〙) (?〚 . ?〛))
  "全角成对符号的 (开 . 闭) 映射。增删符号只改这里。")

(defconst kelsonz/closing-brackets (mapcar #'cdr kelsonz/pairs)
  "所有闭符号（供跳过逻辑使用）。")

(defun kelsonz/autopair-insert ()
  "输入全角开符号时补全闭符号，并把光标放到中间。"
  (let* ((open (char-before))
         (close (cdr (assq open kelsonz/pairs))))
    (when (and close
               (not (eq (char-after) close)))   ; 已有闭符号则不重复补全
      (save-excursion (insert close)))))

(defun kelsonz/skip-closing-bracket ()
  "刚输入全角闭符号且光标处已有同符号时，跳过它而不是再插一个。"
  (when (and (memq (char-before) kelsonz/closing-brackets)
             (eq (char-before) (char-after)))
    (delete-char -1)          ; 删掉刚插入的闭合符
    (forward-char 1)))        ; 跳过已存在的闭合符

(defun kelsonz/delete-backward-pair (arg &optional _killflag)
  "在空成对符号【|】中间退格时，把两边一起删掉。"
  (when (and (or (null arg) (eq arg 1))
             (> (point) (point-min))
             (< (point) (point-max)))
    (let ((open (char-before))
          (close (char-after)))
      (when (and open close (eq (cdr (assq open kelsonz/pairs)) close))
        (delete-region (1- (point)) (1+ (point)))
        t))))

(add-hook 'post-self-insert-hook #'kelsonz/autopair-insert)
(add-hook 'post-self-insert-hook #'kelsonz/skip-closing-bracket)
(unless (advice-member-p #'kelsonz/delete-backward-pair 'delete-backward-char)
  (advice-add 'delete-backward-char :before-until #'kelsonz/delete-backward-pair))

;; ── 标题行首进入插入模式：光标落到星号之后 ──
;; 行首按 i 停在 * 前面时，输入会把标题行破坏成普通文本。这里在
;; Evil 插入模式入口把光标移到 `* ` 之后（标题正文起点）。
(defun kelsonz/org-insert-in-heading ()
  "进入 Evil 插入模式时，若光标在 org 标题的星号区域内，移到标题正文开头。"
  (when (derived-mode-p 'org-mode)
    (let ((orig (point))
          (target
           (save-excursion
             (goto-char (line-beginning-position))
             (when (looking-at "\\*+ ")
               (match-end 0)))))
      (when (and target (<= orig target))
        (goto-char target)))))

(with-eval-after-load 'evil
  (add-hook 'evil-insert-state-entry-hook #'kelsonz/org-insert-in-heading))

;; ── A 在标题行：稳定落到行尾 ──
;; evil-org 对标题行用 `org-end-of-line'；而它在 `visual-line-mode' 下会先
;; `beginning-of-visual-line'、`end-of-visual-line' 又没生效，于是 `A' 把
;; 光标放回行首、插到 * 前面。这里对标题行直接 `end-of-line' 再 append。
(declare-function evil-append "evil" (count &optional vcount))
(defun kelsonz/org-append-line-fix (orig &rest args)
  "让 `A' 在 org 标题行稳定落到行尾（不回到 * 前面）。"
  (if (and (derived-mode-p 'org-mode)
           (org-at-heading-p))
      (progn
        (end-of-line)
        (evil-append (or (car args) 1)))
    (apply orig args)))

(with-eval-after-load 'evil-org
  (unless (advice-member-p #'kelsonz/org-append-line-fix
                           'evil-org-append-line)
    (advice-add 'evil-org-append-line :around
                #'kelsonz/org-append-line-fix)))

;; ── I 在标题行：稳定落到标题正文开头 ──
;; `evil-org-insert-line' / `evil-insert-line' 也依赖 `org-beginning-of-line'，
;; 在 visual-line-mode 与 `org-special-ctrl-a/e' 不同取值下会落到不一致的
;; 位置（有时在 * 前、有时夹在首字中间）。这里对标题行直接定位到 * 之后。
(declare-function evil-insert "evil" (count &optional vcount))
(defun kelsonz/org-insert-line-fix (orig &rest args)
  "让 `I' 在 org 标题行稳定落到标题正文开头（* 之后）。"
  (if (and (derived-mode-p 'org-mode)
           (org-at-heading-p))
      (let ((start (save-excursion
                     (goto-char (line-beginning-position))
                     (when (looking-at "\\*+[ \t]+")
                       (match-end 0)))))
        (goto-char (or start (line-beginning-position)))
        (evil-insert (or (car args) 1)))
    (apply orig args)))

(with-eval-after-load 'evil
  (unless (advice-member-p #'kelsonz/org-insert-line-fix 'evil-insert-line)
    (advice-add 'evil-insert-line :around #'kelsonz/org-insert-line-fix)))
(with-eval-after-load 'evil-org
  (unless (advice-member-p #'kelsonz/org-insert-line-fix 'evil-org-insert-line)
    (advice-add 'evil-org-insert-line :around #'kelsonz/org-insert-line-fix)))

;; ── 退出插入模式时：把误插到标题 * 之前的文字搬回 * 之后 ──
;; 真实按键路径下，在标题行按 i/I 偶尔会把光标落到 * 之前，输入的文字
;; 就插到了 * 前面（如把 "* 解决" 变成 "adsf* 解决"）。这里在退出插入
;; 模式时检测：若本次插入是从标题行开始的、且当前行在 * 前多了文字，就
;; 把这些文字整体搬到 * 之后（标题正文开头）。
(defvar-local kelsonz/org--insert-on-heading nil
  "本次进入插入模式时是否在 org 标题行。")

(defun kelsonz/org--record-heading-insert ()
  "进入插入模式时记录当前是否为 org 标题行。"
  (setq kelsonz/org--insert-on-heading
        (and (derived-mode-p 'org-mode)
             (save-excursion
               (goto-char (line-beginning-position))
               (looking-at "\\*+ ")))))

(defun kelsonz/org--fix-heading-insert ()
  "退出插入模式时，把误插到标题 * 之前的文字搬到 * 之后。"
  (when (and kelsonz/org--insert-on-heading
             (derived-mode-p 'org-mode))
    (setq kelsonz/org--insert-on-heading nil)
    (save-excursion
      (let ((bol (line-beginning-position)))
        (goto-char bol)
        (when (re-search-forward "\\*+ " (line-end-position) t)
          (let* ((stars-beg (match-beginning 0))
                 (stars-end (match-end 0))
                 (prefix (buffer-substring-no-properties bol stars-beg)))
            (when (and (> stars-beg bol)
                       (not (string-match-p "\\*" prefix)))
              (delete-region bol stars-beg)
              (goto-char (- stars-end (- stars-beg bol)))
              (insert prefix))))))))

(with-eval-after-load 'evil
  (add-hook 'evil-insert-state-entry-hook #'kelsonz/org--record-heading-insert)
  (add-hook 'evil-insert-state-exit-hook #'kelsonz/org--fix-heading-insert))

(defun kelsonz/org-mode-setup ()
  ;; 正文默认仍是等宽字体；只有用户设置 `kelsonz/org-body-font' 时才 remap。
  (kelsonz/org-apply-body-font)
  (visual-line-mode 1))

;; 主题切换会重新定义 org-level-*，这里把标题字体再补回去。
(add-hook 'enable-theme-functions
          (lambda (&rest _)
            (kelsonz/org-apply-heading-fonts)
            (kelsonz/org-apply-table-font)))
;; 初始化完成后按「最终」的 face 高度重建一次标题 fontset。
;; 否则如果 apply 发生在主题生效前，fontset 会按默认字号（20）建出来，
;; 标题里的中文就会比英文小一圈。
(add-hook 'window-setup-hook #'kelsonz/org-apply-heading-fonts)

(use-package org
  :ensure nil
  :commands (org-capture org-agenda)
  ;; 只保留日常会用到的链接模块。Org 默认会自动加载 ol-gnus / ol-eww /
  ;; ol-docview 等，第一次打开 .org 时会连带拉起 Gnus、EWW、doc-view，
  ;; 是启动变慢的主要原因；这些链接类型在日记里基本用不到。
  :init (setq org-modules '(ol-info ol-doi))
  :hook (org-mode . kelsonz/org-mode-setup)
  :config
  (setq org-return-follows-link t
        org-mouse-1-follows-link t
        org-hide-emphasis-markers t
        ;; 文档打开时展开正文；属性抽屉 / LOGBOOK 由下面的
        ;; kelsonz-org-clean 折成一个齿轮。
        org-startup-folded 'nofold
        ;; 抽屉交给 kelsonz-org-clean 画成齿轮；不让 Org 再叠一层
        ;; 折叠 overlay，否则齿轮后面会多出 Org 的 “...” 省略号。
        org-cycle-hide-drawer-startup nil
        org-ellipsis "  …")
  (setq org-emphasis-alist
        '(("*" kelsonz/org-emph-bold)
          ("/" kelsonz/org-emph-italic)
          ("_" kelsonz/org-emph-underline)
          ("=" org-verbatim verbatim)
          ("~" org-code verbatim)
          ("+" kelsonz/org-emph-strike-through)))
  (setq org-link-descriptive t)

  ;; 美观的大纲导航：C-c C-j 显示树视图，用 n/p 移动，回车跳转
  (setq org-goto-interface 'outline)
  (setq org-goto-auto-isearch nil)
  (setq org-goto-max-level 5)

  (setq org-agenda-span 'day)
  ;; 批量标记用更明显的实心箭头（标记本身继承 TODO face，会显示成琥珀色块）
  (setq org-agenda-bulk-mark-char "›")
  (setq org-agenda-start-with-log-mode nil)
  (setq org-agenda-sorting-strategy
        '((agenda user-defined-up todo-state-up habit-down time-up priority-down)
          (todo user-defined-up todo-state-up priority-down)
          (tags user-defined-up todo-state-up priority-down)
          (search user-defined-up priority-down)))

  ;; ── Clocked-in items always sort first ──
  (defun kelsonz/clock-heading-pos (marker)
    "Get the heading position for the entry at MARKER."
    (when (and (markerp marker)
               (marker-buffer marker))
      (with-current-buffer (marker-buffer marker)
        (save-excursion
          (goto-char (marker-position marker))
          (ignore-errors (org-back-to-heading t))
          (point)))))

  (defun kelsonz/org-cmp-clocking (a b)
    "Sort currently clocked-in entry before all others."
    (ignore-errors
      (let* ((ma (get-text-property 0 'org-marker a))
             (mb (get-text-property 0 'org-marker b))
             (clock-pos (kelsonz/clock-heading-pos org-clock-marker)))
        (when (and ma mb clock-pos)
          (let ((a-clock (equal (kelsonz/clock-heading-pos ma) clock-pos))
                (b-clock (equal (kelsonz/clock-heading-pos mb) clock-pos)))
            (cond ((and a-clock (not b-clock)) -1)
                  ((and b-clock (not a-clock)) +1)
                  (t nil)))))))
  (setq org-agenda-cmp-user-defined #'kelsonz/org-cmp-clocking)

  ;; Re-sort agenda after clock-in so the clocked item moves to top
  (defun kelsonz/agenda-resort-after-clock-in (&rest _)
    (ignore-errors
      (when (derived-mode-p 'org-agenda-mode)
        (org-agenda-redo))))
  (advice-add 'org-agenda-clock-in :after #'kelsonz/agenda-resort-after-clock-in)
  (setq org-todo-keyword-faces
        '(("DOING"  . kelsonz/agenda-doing)
          ("NEXT"   . kelsonz/agenda-next)
          ("TODO"   . kelsonz/agenda-todo)
          ("DONE"   . kelsonz/agenda-done)
          ("CANCEL" . kelsonz/agenda-cancel)))
  (setq org-log-done 'time)
  (setq org-log-into-drawer t)
  (setq org-agenda-files
        (let ((list-file (expand-file-name ".agenda_files" kelsonz/notes-directory)))
          (cond
           ((file-exists-p list-file) list-file)
           ;; 清单缺失时退回已知的 org 文件，全部不存在就留空
           (t (seq-filter #'file-exists-p
                          (list (expand-file-name "capture/Task.org" kelsonz/notes-directory)
                                (expand-file-name "Journal.org" kelsonz/notes-directory)))))))

  (defun kelsonz/header (text face)
    "Apple-style section header: leading newline for breathing room."
    (propertize (concat "\n" text) 'face face))

  (setq org-agenda-custom-commands
   '(("d" "Dashboard"
     ((agenda "" ((org-deadline-warning-days 7)))
      (todo "NEXT"
        ((org-agenda-overriding-header
          (kelsonz/header "Next" 'kelsonz/agenda-header-next))))
      (todo "DOING"
        ((org-agenda-overriding-header
          (kelsonz/header "Active" 'kelsonz/agenda-header-doing))))))

    ("n" "Next Tasks"
     ((todo "NEXT"
        ((org-agenda-overriding-header
          (kelsonz/header "Next" 'kelsonz/agenda-header-next))))))

    ("c" "By Context"
     ((tags-todo "@computer"
       ((org-agenda-overriding-header "Computer")))
      (tags-todo "@home"
       ((org-agenda-overriding-header "Home")))
      (tags-todo "@office"
       ((org-agenda-overriding-header "Office")))
      (tags-todo "@phone"
       ((org-agenda-overriding-header "Phone")))
      (tags-todo "@errands"
       ((org-agenda-overriding-header "Errands")))
      (tags-todo "@anywhere"
       ((org-agenda-overriding-header "Anywhere")))))

    ("r" "Weekly Review"
     ((todo "DOING"
       ((org-agenda-overriding-header
         (kelsonz/header "Active" 'kelsonz/agenda-header-doing))))
      (stuck ""
       ((org-agenda-overriding-header
         (kelsonz/header "Stuck" 'kelsonz/agenda-header-stuck))))
      (todo "NEXT"
       ((org-agenda-overriding-header
         (kelsonz/header "Available" 'kelsonz/agenda-header-next))))
      (agenda ""
       ((org-agenda-overriding-header "Upcoming Deadlines & Schedule")
        (org-agenda-span 'week)
        (org-deadline-warning-days 14)))
      (todo "TODO"
       ((org-agenda-overriding-header
         (kelsonz/header "Backlog" 'kelsonz/agenda-header-todo))))
      (todo "DONE"
       ((org-agenda-overriding-header
         (kelsonz/header "Completed" 'kelsonz/agenda-header-done))
        (org-agenda-skip-timestamp-if-done t)))
      (tags-todo "@waiting"
       ((org-agenda-overriding-header
         (kelsonz/header "Waiting" 'kelsonz/agenda-header-todo))))))

))

  (setq org-archive-location
        (concat (expand-file-name "archive/static.org" kelsonz/notes-directory) "::datetree")) ; 占位，实际由下面动态决定

  ;; 归档时自动按当天日期计算路径
  (defun kelsonz/org-set-daily-archive-location (&rest _)
    (let* ((time (current-time))
           (dir (expand-file-name
                 (format "archive/%s/%s"
                         (format-time-string "%Y" time)
                         (format-time-string "%m" time))
                 kelsonz/notes-directory))
           (file (expand-file-name
                  (format "archive-%s-%s.org"
                          (format-time-string "%m" time)
                          (format-time-string "%d" time))
                  dir)))
      (setq org-archive-location (concat file "::datetree"))))
  (advice-add 'org-archive-subtree :before #'kelsonz/org-set-daily-archive-location)
  (setq org-default-notes-file (expand-file-name "capture/Task.org" kelsonz/notes-directory))

  (defun kelsonz/org-capture-date ()
    "Active date-only timestamp: <2026-06-01 Mon>."
    (format "<%s>" (format-time-string "%Y-%m-%d %a")))

  (defun kelsonz/org-capture-time ()
    "Time-only: HH:MM."
    (format-time-string "%H:%M"))

  (let ((notes kelsonz/notes-directory))
    (setq org-capture-templates
      `(("f" "Task List" entry (file+headline ,(expand-file-name "capture/Task.org" notes) "Inbox")
         "* TODO  %?\n\n:PROPERTIES:\n:CREATETIME: %(kelsonz/org-capture-date)\n:TIMESTAMP: %(kelsonz/org-capture-time)\n:PROJECT: Emacs-org\n:END:\n%i\n" :empty-lines 1
   )
      ("j" "Journal Entries")
      ("jj" "Journal" entry
       (file+olp+datetree ,(expand-file-name "Journal.org" notes))
       "\n* Journal :journal:\n\n:PROPERTIES:\n:CREATETIME: %(kelsonz/org-capture-date)\n:TIMESTAMP: %(kelsonz/org-capture-time)\n:END:\n\n%?\n\n"
       :clock-in :clock-resume
       :empty-lines 1)
      ("jm" "Meeting" entry
       (file+olp+datetree ,(expand-file-name "Journal.org" notes))
       "* Meetings :meetings:\n\n:PROPERTIES:\n:CREATETIME: %(kelsonz/org-capture-date)\n:TIMESTAMP: %(kelsonz/org-capture-time)\n:END:\n\n%?\n\n"
       :clock-in :clock-resume
       :empty-lines 1)
      ("e" "Errata" entry
       (file+headline (lambda ()
                        (concat (file-truename
                                 (expand-file-name "roam/learn-with-AI/errata/errata_" notes))
                                (completing-read "科目: " '("CXX" "SYS" "ALGO" "MATH" "TOOL" "PERF" "GPU"))
                                ".org"))
                      "错题")
       "* [%(format-time-string \"%Y-%m-%d\")] %^{标题}\n- 现象：%^{现象}\n- 根因：%^{根因}\n- 教训：%^{教训}"
       :empty-lines 1)
      )))
  ;; ! 表示留下时间戳，@表示留下备注
  ;; X/Y X 进入动作，Y退出动作
  ;; agenda buffer 里 org-todo-keywords-1 默认为 nil, 导致 todo-state-up 回退到字母序
  ;; org-done-keywords-for-agenda 不为 nil 时, org-cmp-todo-state 会把 DONE 硬编码排最前
  (add-hook 'org-agenda-mode-hook
            (lambda ()
              (setq-local org-todo-keywords-1
                          '("DOING" "NEXT" "TODO" "DONE" "CANCEL"))
              (setq-local org-done-keywords-for-agenda nil)
              (setq-local line-spacing 0.1)
              (display-line-numbers-mode -1)
              ;; 不让 org-modern-agenda 把 agenda 关键词缩成 0.8 倍小标签；
              ;; agenda 用自己的一套整块状态标签（org-todo-keyword-faces）。
              (setq-local org-modern-todo nil)
              ;; agenda 专属的当前行 / 选区：保留标签自身的颜色
              (face-remap-add-relative 'hl-line 'kelsonz/agenda-current-line)
              (face-remap-add-relative 'region 'kelsonz/agenda-region)))

  ;; GTD context tags for location/context-based action filtering
  (setq org-tag-alist
        '(("@computer" . ?c)
          ("@home"     . ?h)
          ("@office"   . ?o)
          ("@phone"    . ?p)
          ("@errands"  . ?e)
          ("@anywhere" . ?a)
          ("@read"     . ?r)
          ("@waiting"  . ?w)
          ;; 归档标记标签；带显式快捷键，保证在 fast tag selection 里出现
          ("archived" . ?A)))
  (setq org-use-tag-inheritance nil)
  ;; 归档标签的渲染
  (setq org-tag-faces
        '(("archived" . kelsonz/tag-archived)))

  ;; Effort estimates for GTD
  (setq org-global-properties
        '(("Effort_ALL" . "0:05 0:10 0:15 0:30 0:45 1:00 2:00 3:00 4:00")))
  (setq org-columns-default-format
        "%50ITEM(Task) %6Effort(Effort){:} %6CLOCKSUM %8TODO(State)")

  ;; Stuck project detection for weekly review
  (setq org-stuck-projects
        '("+LEVEL=1/-DONE-CANCEL" ("NEXT" "DOING") nil ""))

  (setq org-todo-keywords
  '((sequence "DOING(g)" "NEXT(n)" "TODO(t)" "|" "DONE(d!)" "CANCEL(c)")))

  ;; clock-in 自动切到 DOING
  (setq org-clock-in-switch-to-state "DOING")
  ;; archive 时自动切到 DONE（CANCEL 维持不变）
  (defun kelsonz/org-archive-set-done (&rest _)
    (unless (string= (org-get-todo-state) "CANCEL")
      (org-todo "DONE")))
  (advice-add 'org-archive-subtree :before #'kelsonz/org-archive-set-done)
  ;; 笔记根目录（org-capture/agenda/refile 等相对路径的基准）。
  (setq org-directory (file-truename kelsonz/notes-directory))
  ;; refile 目标：真实任务文件 capture/Task.org 的顶层标题（* Inbox）。
  ;; 注意：org-refile 不会相对 org-directory 解析文件名（它直接把
  ;; 文件名交给 find-file），所以这里必须展开成绝对路径，否则会按
  ;; 当前 buffer 的 default-directory 解析、找不到文件。
  (setq org-refile-targets
        `((,(expand-file-name "capture/Task.org" org-directory) :maxlevel . 1)))
  ;; Save Org buffers after refiling!
  (advice-add 'org-refile :after 'org-save-all-org-buffers)

  ;; 必须所有步骤都完成之后，才能将 TODO->DONE
  (setq org-enforce-todo-dependencies t)
  (setq org-enforce-todo-checkbox-dependencies t)
  (define-key global-map (kbd "C-c j")
        (lambda () (interactive) (org-capture nil "jj")))
  (kelsonz/org-font-setup)

  ;; ── Inline Image Display ──
  (when (display-images-p)
    ;; 自动显示 inline images（效果同 #+STARTUP: inlineimages）
    (setq org-startup-with-inline-images t)
    ;; 图片宽度上限 600px，原图更小则不拉伸
    (setq org-image-actual-width '(600))
    ;; 额外保护上限（Emacs 27+）
    (when (boundp 'org-image-max-width)
      (setq org-image-max-width 600))

    ;; 窗口大小变化后延迟刷新图片，使图片自适应新宽度
    (defvar kelsonz/org-inline-refresh-timer nil
      "Idle timer for debounced inline-image refresh.")
    (defun kelsonz/org-refresh-inline-after-resize (_frame)
      "Refresh Org inline images after window resize, debounced."
      (when kelsonz/org-inline-refresh-timer
        (cancel-timer kelsonz/org-inline-refresh-timer))
      (setq kelsonz/org-inline-refresh-timer
            (run-with-idle-timer 0.3 nil
              (lambda ()
                (dolist (win (window-list))
                  (with-current-buffer (window-buffer win)
                    (when (derived-mode-p 'org-mode)
                      (org-link-preview-refresh))))
                (setq kelsonz/org-inline-refresh-timer nil)))))
    (add-hook 'window-size-change-functions
              #'kelsonz/org-refresh-inline-after-resize))
)

(use-package org-modern
  :hook ((org-mode . org-modern-mode)
         (org-agenda-finalize-hook . org-modern-agenda))
  :custom
  ;; 不用圆点/折叠星号做层级标记，标题只靠字号、字重和颜色区分。
  (org-modern-star nil)
  ;; 折叠指示器 (folded . expanded) — car 折叠时显示，cdr 展开时显示
  (org-modern-fold-stars
   '(("◉" . "◉")
     ("○" . "○")
     ("●" . "●")
     ("○" . "○")
     ("●" . "●")
     ("○" . "○")
     ("●" . "●")))
  ;; 星号全部隐藏。注意这里用的是 invisible 属性，Org 9.8 会把它当成
  ;; 折叠，导致 C-RET 报 before first headline；下面的
  ;; `kelsonz/org-invisible-p-ignore-org-modern' 就是为此放行的。
  (org-modern-hide-stars t)
  ;; 表格美化
  (org-modern-table t)
  ;; 标签美化（圆角背景）
  (org-modern-tag t)
  ;; 优先级美化
  (org-modern-priority t)
  ;; 复选框美化（使用默认替换符号）
  ;; 进度条宽度（字符数），nil 禁用
  (org-modern-progress 12)
  ;; 时间戳美化
  (org-modern-timestamp t)
  ;; 块关键字美化（隐藏 #+begin_ 和 #+end_ 前缀）
  (org-modern-block-name t)
  ;; #+ 元数据只保留值：TITLE 显示成文档标题，FILETAGS 显示成标签胶囊。
  ;; 其余技术性行（STARTUP / OPTIONS / LATEX_* ...）由 kelsonz-org-clean
  ;; 整行收起，正文里不会再出现一排 #+。
  (org-modern-keyword
   '(("title"    . "")
     ("subtitle" . "")
     ("filetags" . "")
     ("name"     . "")
     ("caption"  . "")
     ("results"  . "")
     ;; 其余 #+KEY: 只收掉 #+，值保留；技术性整行由 clean mode 收起。
     (t . t)))
  ;; 水平线美化
  (org-modern-horizontal-rule t)
  ;; TODO 关键字美化
  (org-modern-todo t)
  ;; 列表符号（key 必须是字符）
  (org-modern-list
   '((?- . "•")
     (?+ . "‣")
     (?* . "◦")))
  ;; org-modern 默认把所有 TODO 渲染成同一种反色标签；
  ;; 用专属 label face 保留语义色并加底色，既分得清又足够醒目。
  (org-modern-todo-faces
   '(("DOING"  . kelsonz/todo-doing-label)
     ("NEXT"   . kelsonz/todo-next-label)
     ("TODO"   . kelsonz/todo-todo-label)
     ("DONE"   . kelsonz/todo-done-label)
     ("CANCEL" . kelsonz/todo-cancel-label))))

;; ── org-modern 隐藏星号后，Org 认不出标题 ──
;; `org-modern-hide-stars' 设成 t 时，org-modern 给标题行开头的 "* "
;; 前缀加 `(invisible org-modern)' 文本属性。Org 9.8 的
;; `org-at-heading-p' 在严格模式（`org-back-to-heading' 正是这么调它）
;; 会把这种行当成“不可见的标题”跳过，回退分支又因 `org-invisible-p'
;; 返回非 nil 而放弃，最后报：
;;   Before first headline at position N in buffer xxx.org
;; C-RET（`org-insert-heading-respect-content'）于是失效。
;; 让 `org-invisible-p' 只对 org-modern 的装饰性 invisible 返回 nil；
;; org-fold / outline 的折叠不受影响（它们的属性值不是这个符号）。
(defun kelsonz/org-invisible-p-ignore-org-modern (orig &optional pos folding-only)
  "Ignore org-modern's cosmetic `invisible' text property.
Only the `org-modern' value of the property is treated as visible;
real folding specs are handled by ORIG as usual."
  (let ((pos (or pos (point))))
    (if (eq (get-char-property pos 'invisible) 'org-modern)
        nil
      (funcall orig pos folding-only))))

(with-eval-after-load 'org
  (advice-add 'org-invisible-p :around
              #'kelsonz/org-invisible-p-ignore-org-modern))

;; outline-1~8 定义在主题基座 kelsonz-theme-base 中，所有主题共用。

(use-package org-appear
  :hook (org-mode . org-appear-mode)
  :config
  (setq org-appear-autolinks t
        org-appear-autoemphasis t
        org-appear-autosubmarkers t))

(use-package evil-org
  :after org
  :hook (org-mode . evil-org-mode)
  :config
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys)
  ;; 覆盖 evil-org-agenda 的设置：恢复 normal 初始 state
  (evil-set-initial-state 'org-agenda-mode 'normal)
  ;; 在 motion state 下也将 A 绑定为 archive（而非 evil-org 默认的 append-agenda）
  (evil-define-key 'motion org-agenda-mode-map
    "A" 'org-agenda-archive))

(defun kelsonz/org-mode-visual-fill ()
  (setq visual-fill-column-width 100
        visual-fill-column-center-text t)
  (visual-fill-column-mode 1))

(use-package visual-fill-column
  :hook (org-mode . kelsonz/org-mode-visual-fill))

(with-eval-after-load 'org
  (org-babel-do-load-languages
      'org-babel-load-languages
      '((emacs-lisp . t)
      (python . t)))

  (push '("conf-unix" . conf-unix) org-src-lang-modes)
  )

(with-eval-after-load 'org
  ;; This is needed as of Org 9.2
  (require 'org-tempo)

  (add-to-list 'org-structure-template-alist '("sh" . "src shell"))
  (add-to-list 'org-structure-template-alist '("el" . "src emacs-lisp"))
  (add-to-list 'org-structure-template-alist '("py" . "src python"))
  (add-to-list 'org-structure-template-alist '("cpp" . "src cpp"))
  (add-to-list 'org-structure-template-alist '("cmake" . "src cmake")))

;; ── 全角《触发 org-tempo：自动转 < 并在展开后切英文输入法 ──
;; 中文输入法下按 "<" 得到的是全角《，而 org-tempo 只认半角 <key。
;; 这里在展开前把行首的《KEY 自动转成半角 <KEY（仅当 KEY 是已定义模板，
;; 避免误改正文里的中文书名号）；展开成功后把输入法切回英文。
(declare-function sis-set-english "sis" ())
(defvar org-structure-template-alist)
(defvar org-tempo-keywords-alist)

(defun kelsonz/org--fullwidth-tempo-key ()
  "若光标前是行首的《KEY 且 KEY 是已定义模板，返回 KEY，否则 nil。"
  (let* ((bol (line-beginning-position))
         (text (buffer-substring-no-properties bol (point))))
    (when (string-match "\\`[ \t]*《\\([[:word:]]+\\)\\'" text)
      (let ((key (match-string 1 text)))
        (when (or (assoc key org-structure-template-alist)
                  (assoc key org-tempo-keywords-alist))
          key)))))

(defun kelsonz/org-switch-input-to-english ()
  "把输入法切到英文（依赖 sis；不可用时静默跳过）。"
  (when (fboundp 'sis-set-english)
    (condition-case nil
        (sis-set-english)
      (error nil))))

(defun kelsonz/org-tempo-expand-around (orig)
  "Around-advice for `org-tempo-complete-tag'。
先把行首的全角《KEY 转成半角 <KEY，展开成功后切到英文输入法。"
  (when (kelsonz/org--fullwidth-tempo-key)
    ;; 清掉 auto-pair 自动补的 》（模板展开不需要闭合符）
    (when (eq (char-after) ?》)
      (delete-char 1))
    (save-excursion
      (goto-char (line-beginning-position))
      (when (search-forward "《" (point-max) t)
        (delete-char -1)
        (insert "<"))))
  (let ((expanded (funcall orig)))
    (when expanded
      (kelsonz/org-switch-input-to-english))
    expanded))

(with-eval-after-load 'org-tempo
  (unless (advice-member-p #'kelsonz/org-tempo-expand-around
                           'org-tempo-complete-tag)
    (advice-add 'org-tempo-complete-tag :around
                #'kelsonz/org-tempo-expand-around)))

(add-hook 'org-mode-hook
    (lambda()
      (setq truncate-lines nil)
      (setq word-wrap t)))

;; macOS GUI Emacs sometimes receives S-TAB as <backtab>
(with-eval-after-load 'evil
  (add-hook 'org-mode-hook
            (lambda ()
              (evil-define-key 'normal 'local
                (kbd "<backtab>") #'org-shifttab)
              (evil-define-key 'insert 'local
                (kbd "<backtab>") #'org-shifttab))))


;; ── org-download ──
(use-package org-download
  :hook (org-mode . org-download-enable)
  :config
  ;; 图片保存到 org 文件同目录下的 images/ 子目录
  (setq org-download-image-dir "images"
        org-download-heading-lvl nil
        org-download-timestamp "%Y%m%d-")
  ;; macOS 上使用 screencapture 交互式截图
  (setq org-download-screenshot-method
        (cond ((eq system-type 'darwin)
               "screencapture -i %s")
              ((executable-find "gnome-screenshot")
               "gnome-screenshot -a -f %s")
              ((executable-find "import")
               "import %s")
              (t "screenshot %s"))))

;; ── org-tree-slide ──
(use-package org-tree-slide
  :config
  (setq org-tree-slide-slide-in-effect t
        org-tree-slide-header-offset 2
        org-tree-slide-skip-outline-level 2
        org-tree-slide-content-margin-top 2)
  ;; 自定义幻灯片导航键（Evil 兼容）
  (define-key org-tree-slide-mode-map (kbd "C-j") #'org-tree-slide-move-next-tree)
  (define-key org-tree-slide-mode-map (kbd "C-k") #'org-tree-slide-move-previous-tree)
  (define-key org-tree-slide-mode-map (kbd "q") #'org-tree-slide-mode)
  ;; 确保 org-tree-slide 的导航键在 Evil 模式下可用
  (evil-make-overriding-map org-tree-slide-mode-map 'normal)
  (evil-make-overriding-map org-tree-slide-mode-map 'visual)
  ;; 进入幻灯片模式时的 hook
  (add-hook 'org-tree-slide-mode-after-narrow-hook
            (lambda ()
              (org-link-preview-region)
              (text-scale-increase 2)
              (evil-normalize-keymaps)))
  ;; 退出幻灯片模式时的 hook
  (add-hook 'org-tree-slide-mode-before-stop-hook
            (lambda ()
              (text-scale-increase 0))))

;; ── 插入带当前时间的标题（Topic 下的日/时间树） ──

(defcustom kelsonz/org-time-heading-format "%H:%M:%S"
  "`kelsonz/org-insert-time-heading' 插入时间所用的 `format-time-string' 格式。
默认精确到秒，避免同一分钟内重复调用产生相同的标题。"
  :type 'string
  :group 'org)

(defcustom kelsonz/org-time-heading-blank-lines 1
  "插入时间标题后，在标题下方留出的空行数。
光标会停在最后一行空行上，并进入 Insert state（Evil buffer 中）。"
  :type 'integer
  :group 'org)

(defcustom kelsonz/org-time-heading-statistics-cookie "[/]"
  "追加到日标题和时间标题末尾的统计 cookie。
设为 \"[%]\" 可显示百分比；设为 nil 则不添加。
日标题会自动汇总其子树中的复选框。"
  :type '(choice (const :tag "不添加" nil) (string :tag "Cookie"))
  :group 'org)

(defcustom kelsonz/org-time-tree-day-format "%Y-%m-%d %A"
  "日标题的 `format-time-string' 格式。"
  :type 'string
  :group 'org)

(defvar kelsonz/org-time-last-topic nil
  "上一次选择的 Topic 名称，作为下一次的默认值。")

(defvar kelsonz/org-time-topic-history nil
  "`kelsonz/org-insert-time-heading' 的 Topic 选择历史。")

(defun kelsonz/org-time-tree--headings ()
  "返回当前文档全部标题的 (LEVEL TEXT POSITION) 列表，按文档顺序。"
  (let (entries)
    (save-excursion
      (save-restriction
        (widen)
        (org-map-entries
         (lambda ()
           (push (list (org-outline-level)
                       (substring-no-properties (or (org-get-heading t t t t) ""))
                       (point))
                 entries))
         nil nil)))
    (nreverse entries)))

(defun kelsonz/org-time-tree--day-heading-p (text)
  "Return non-nil if TEXT is a day heading like 2026-12-03."
  (string-match-p "\\`[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}\\(?:\\s-\\|\\'\\)" text))

(defun kelsonz/org-time-tree--text-match-p (text target)
  "Return non-nil if TEXT is TARGET, or TARGET followed by a space."
  (or (string= text target)
      (string-prefix-p (concat target " ") text)))

(defun kelsonz/org-time-tree--topic-name (text)
  "Return TEXT with a trailing statistics cookie removed."
  (string-trim
   (replace-regexp-in-string
    "\\s-*\\(?:\\[[0-9]*/[0-9]*\\]\\|\\[[0-9]*%\\]\\)\\s-*\\'"
    "" text)))

(defun kelsonz/org-time-tree--within-p (parent-pos child-pos)
  "Return non-nil if CHILD-POS is inside the subtree at PARENT-POS."
  (save-excursion
    (goto-char parent-pos)
    (let ((end (save-excursion
                 (org-end-of-subtree t t)
                 (point))))
      (and (> child-pos parent-pos)
           (< child-pos end)))))

(defun kelsonz/org-time-tree--find-level (entries text level &optional parent-pos)
  "Find a heading matching TEXT at LEVEL in ENTRIES.
When PARENT-POS is non-nil, only headings within its subtree are accepted.
Return the heading position or nil."
  (catch 'found
    (dolist (entry entries)
      (when (and (= (nth 0 entry) level)
                 (kelsonz/org-time-tree--text-match-p (nth 1 entry) text)
                 (or (null parent-pos)
                     (kelsonz/org-time-tree--within-p parent-pos (nth 2 entry))))
        (throw 'found (nth 2 entry))))
    nil))

(defun kelsonz/org-time-tree--find-topic (entries topic)
  "Return the position of the level-1 heading named TOPIC, or nil."
  (catch 'found
    (dolist (entry entries)
      (when (and (= (nth 0 entry) 1)
                 (string= (kelsonz/org-time-tree--topic-name (nth 1 entry))
                          topic))
        (throw 'found (nth 2 entry))))
    nil))

(defun kelsonz/org-time-tree--topics (entries)
  "Return non-empty level-1 heading texts in document order."
  (let (topics)
    (dolist (entry entries)
      (when (= (nth 0 entry) 1)
        (let ((name (kelsonz/org-time-tree--topic-name (nth 1 entry))))
          (unless (string-empty-p name)
            (push name topics)))))
    (delete-dups (nreverse topics))))

(defun kelsonz/org-time-tree--current-topic (entries)
  "Return the level-1 heading containing point, or nil."
  (let (current)
    (dolist (entry entries)
      (when (and (= (nth 0 entry) 1)
                 (<= (nth 2 entry) (point)))
        (let ((name (kelsonz/org-time-tree--topic-name (nth 1 entry))))
          (unless (string-empty-p name)
            (setq current name)))))
    current))

(defun kelsonz/org-time-tree--read-topic (entries)
  "Read a Topic name, allowing a new one."
  (let* ((topics (kelsonz/org-time-tree--topics entries))
         (default (or (kelsonz/org-time-tree--current-topic entries)
                      (and kelsonz/org-time-last-topic
                           (member kelsonz/org-time-last-topic topics)
                           kelsonz/org-time-last-topic)
                      (car topics)
                      kelsonz/org-time-last-topic))
         (topic (completing-read "Topic（选择或输入新名称）: "
                                 topics nil nil nil
                                 'kelsonz/org-time-topic-history
                                 default)))
    (while (string-empty-p (string-trim topic))
      (setq topic (completing-read "Topic（选择或输入新名称）: "
                                   topics nil nil nil
                                   'kelsonz/org-time-topic-history
                                   default)))
    (string-trim topic)))

(defun kelsonz/org-time-tree--append-heading (level text)
  "Append a new heading LEVEL/TEXT at the end of the buffer.
Return the position at the beginning of the new heading."
  (goto-char (point-max))
  (unless (bolp)
    (insert "\n"))
  (let ((pos (point)))
    (insert (make-string level ?*) " " text "\n")
    pos))

(defun kelsonz/org-time-tree--append-child (parent level text)
  "Append a heading LEVEL/TEXT at the end of PARENT's subtree.
PARENT is a heading position.  Return the new heading position."
  (goto-char parent)
  (org-end-of-subtree t t)
  (unless (bolp)
    (insert "\n"))
  (let ((pos (point)))
    (insert (make-string level ?*) " " text "\n")
    pos))

(defun kelsonz/org-time-tree--with-cookie (text)
  "Append the configured statistics cookie to TEXT."
  (if kelsonz/org-time-heading-statistics-cookie
      (concat text " " kelsonz/org-time-heading-statistics-cookie)
    text))

(defun kelsonz/org-time-tree--ensure-cookie (pos)
  "Ensure the heading at POS has a statistics cookie."
  (when kelsonz/org-time-heading-statistics-cookie
    (save-excursion
      (goto-char pos)
      (let ((line (buffer-substring-no-properties
                   (line-beginning-position) (line-end-position))))
        (unless (string-match-p
                 "\\(?:\\[[0-9]*/[0-9]*\\]\\|\\[[0-9]*%\\]\\)\\s-*\\'"
                 line)
          (goto-char (line-end-position))
          (insert " " kelsonz/org-time-heading-statistics-cookie))))))

(declare-function org-element-map "org-element"
                  (data types fun &optional info first-match no-recursion with-self))
(declare-function org-element-parse-buffer "org-element"
                  (&optional granularity visible-only))

(defun kelsonz/org-time-tree--count-checkboxes (pos)
  "Return (DONE . TOTAL) for checkboxes in the subtree at POS."
  (save-excursion
    (goto-char pos)
    (let ((beg (point))
          (end (save-excursion (org-end-of-subtree t t) (point))))
      (save-restriction
        (narrow-to-region beg end)
        (let ((done 0) (total 0))
          (org-element-map (org-element-parse-buffer) 'item
            (lambda (item)
              (when (org-element-property :checkbox item)
                (setq total (1+ total))
                (when (eq (org-element-property :checkbox item) 'on)
                  (setq done (1+ done))))))
          (cons done total))))))

(defun kelsonz/org-time-tree--update-cookie-at (pos)
  "Recalculate the statistics cookie on the heading at POS.
The count covers all checkboxes in its subtree, including child headings."
  (save-excursion
    (goto-char pos)
    (let ((line-end (line-end-position)))
      (when (re-search-forward
             "\\(\\[[0-9]*%\\]\\|\\[[0-9]*/[0-9]*\\]\\)" line-end t)
        (let* ((beg (match-beginning 0))
               (end (match-end 0))
               (cookie (match-string 0))
               (percent (string-match-p "%" cookie))
               (counts (kelsonz/org-time-tree--count-checkboxes pos))
               (done (car counts))
               (total (cdr counts))
               (new (if percent
                        (format "[%d%%]" (floor (* 100.0 done) (max 1 total)))
                      (format "[%d/%d]" done total))))
          (goto-char beg)
          (delete-region beg end)
          (insert new))))))

(defun kelsonz/org-time-tree--refresh-parent-cookies (&rest _)
  "Recalculate the current entry and its day heading from checkboxes.
This makes a day cookie aggregate the checkboxes of all its time entries,
which Org does not do by itself."
  (save-excursion
    (let ((headline (org-element-lineage (org-element-at-point) 'headline t))
          (targets nil)
          (day-index nil)
          (index 0))
      (while headline
        (let* ((pos (org-element-property :begin headline))
               (text (save-excursion
                       (goto-char pos)
                       (substring-no-properties
                        (or (org-get-heading t t t t) "")))))
          (push (list pos text) targets)
          (when (and (null day-index)
                     (kelsonz/org-time-tree--day-heading-p text))
            (setq day-index index)))
        (setq headline (org-element-lineage headline 'headline))
        (setq index (1+ index)))
      (when day-index
        (setq targets (nreverse targets))
        (let ((index 0))
          (dolist (target targets)
            ;; 更新当前条目到 day；如果 topic 自己带了 cookie，也一并更新。
            (when (<= index (1+ day-index))
              (kelsonz/org-time-tree--update-cookie-at (nth 0 target)))
            (setq index (1+ index))))))))

(defun kelsonz/org-insert-time-heading (&optional topic)
  "在某个一级 Topic 下插入今天的日标题和时间标题。

结构固定为：

  * Topic
  ** 2026-12-03 Thursday [/]
  *** 15:12:45 [/]

调用时用补全列表选择 Topic；输入一个不存在的名称就会在文档末尾
新建这个一级标题。已有当天的日标题时直接复用，时间节点追加到该日
子树的末尾。日标题和时间标题都会带统计 cookie，日标题会自动汇总
其子树里的复选框。

插入后在时间标题下方留出空行，光标停在空行上；在 Evil buffer 中
同时进入 Insert state，可以直接输入内容。"
  (interactive)
  (unless (derived-mode-p 'org-mode)
    (user-error "只能在 Org buffer 中使用"))
  (widen)
  (let* ((now (current-time))
         (entries (kelsonz/org-time-tree--headings))
         (topic (kelsonz/org-time-tree--topic-name
                 (or topic
                     (kelsonz/org-time-tree--read-topic entries)))))
    (when (string-empty-p topic)
      (user-error "Topic 不能为空"))
    (setq kelsonz/org-time-last-topic topic)
    (let* ((topic-pos (or (kelsonz/org-time-tree--find-topic entries topic)
                          (kelsonz/org-time-tree--append-heading 1 topic)))
           (day (format-time-string "%Y-%m-%d" now))
           (day-pos (or (kelsonz/org-time-tree--find-level
                         entries day 2 topic-pos)
                        (kelsonz/org-time-tree--append-child
                         topic-pos 2
                         (kelsonz/org-time-tree--with-cookie
                          (format-time-string
                           kelsonz/org-time-tree-day-format now))))))
      (kelsonz/org-time-tree--ensure-cookie day-pos)
      (goto-char (kelsonz/org-time-tree--append-child
                  day-pos 3
                  (kelsonz/org-time-tree--with-cookie
                   (format-time-string kelsonz/org-time-heading-format now))))
      (end-of-line)
      (when (> kelsonz/org-time-heading-blank-lines 0)
        (insert (make-string kelsonz/org-time-heading-blank-lines ?\n)))
      (when (bound-and-true-p evil-local-mode)
        (evil-insert-state)))))

(with-eval-after-load 'org
  (define-key org-mode-map (kbd "C-c t") #'kelsonz/org-insert-time-heading)
  ;; Org 的 checkbox cookie 只统计本节；这里让 day 标题汇总子标题中的
  ;; 复选框。两条路径：勾选复选框、对 cookie 按 C-c C-c。
  (add-hook 'org-checkbox-statistics-hook
            #'kelsonz/org-time-tree--refresh-parent-cookies)
  (unless (advice-member-p #'kelsonz/org-time-tree--refresh-parent-cookies
                           'org-update-statistics-cookies)
    (advice-add 'org-update-statistics-cookies :after
                #'kelsonz/org-time-tree--refresh-parent-cookies)))

;; ── 笔记目录全文搜索（基于 ripgrep） ──
(defun kelsonz/search-notes (&optional arg)
  "Search all files under `kelsonz/notes-search-directory' with ripgrep.
With prefix ARG, prompt for directory instead."
  (interactive "P")
  (consult-ripgrep (if arg (read-directory-name "Search in: ")
                     (expand-file-name kelsonz/notes-search-directory))))

;; ── org-modern 表格横线：去掉横线下的空白行 ──
;; 根因有两层：
;; 1. `org-table' 如果继承 fixed-pitch，固定行高会让横线无法收窄；
;;    上面已经改成只继承字体族、不继承高度。
;; 2. org-modern 在横线行上用的 display space 仍带默认高度；org-indent
;;    的 line-prefix 也会撑住行高。这里分别补 1px 高度。
(defun kelsonz/org-modern-table-fix-separator (orig &rest args)
  "收窄 org-modern 表格横线所在行，消除横线下的空白行。"
  (let ((beg (match-beginning 0))
        (end (match-end 0)))
    (prog1 (apply orig args)
      (save-match-data
        (save-excursion
          (when (and beg end)
            (goto-char beg)
            (when (re-search-forward "^[ \t]*|-" end t)
              (let ((p (line-beginning-position))
                    (e (line-end-position)))
                (while (< p e)
                  (let ((disp (get-text-property p 'display)))
                    (when (and (consp disp)
                               (eq (car disp) 'space)
                               (not (plist-member (cdr disp) :height)))
                      (put-text-property p (1+ p) 'display
                                         (append disp '(:height (1))))))
                  (setq p (1+ p)))))))))))

(with-eval-after-load 'org-modern
  (advice-add 'org-modern--table :around
              #'kelsonz/org-modern-table-fix-separator))

(defvar org-indent--text-line-prefixes)
(declare-function org-indent--compute-prefixes "org-indent" ())

(defun kelsonz/org-indent-fix-prefix-height (&rest _)
  "把 org-indent 的文本行前缀改成 1px 高的 display space。"
  (let ((prefixes org-indent--text-line-prefixes))
    (dotimes (i (length prefixes))
      (let* ((space-str (aref prefixes i))
             (space-length (length space-str)))
        (when (> space-length 0)
          (aset prefixes i
                (org-add-props
                    space-str nil
                  'display (list 'space
                                 :width space-length
                                 :height '(1)))))))))

(with-eval-after-load 'org-indent
  (advice-add 'org-indent--compute-prefixes :after
              #'kelsonz/org-indent-fix-prefix-height)
  (when (bound-and-true-p org-indent-mode)
    (org-indent--compute-prefixes)))

;; ── Org 元数据降噪 ──
;; 延迟到 org 真正加载后再挂 mode，避免启动时为了一个 hook 把 org 拉起来。
(with-eval-after-load 'org
  (require 'kelsonz-org-clean))

;; ── M-RET 在条目正文行上的死循环 ──
;; Org 9.8 的列表结构 bug（emacs -Q 可复现），见 kelsonz-org-mret.el。
(with-eval-after-load 'org
  (require 'kelsonz-org-mret))

(provide 'init-org)
;;; init-org.el ends here
