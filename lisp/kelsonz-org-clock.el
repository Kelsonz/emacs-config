;;; kelsonz-org-clock.el --- Clock-in 显示与今日日记联动  -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; clock-in 时做两件事：
;;
;; 1. 信息显示：不占用 modeline，而是在 header-line（面包屑位置）显示
;;    「DOING  entry 信息  剩余 0:12:34」。clock-out 后恢复正常面包屑。
;;
;; 2. 日记联动：clock-in 时在今日 daily note 末尾创建一条带 :clocked: tag
;;    和 :CLOCK_SOURCE: 属性的标题，供写笔记。条目在 agenda 里归档后，
;;    该标题会被标记 :CLOCK_ARCHIVED:、加 :archived: tag、变暗并自动折叠。

;;; Code:

(require 'org-clock)
(require 'org-id)
(require 'subr-x)
(require 'kelsonz-org-today)

;;; ── Faces ────────────────────────────────────────────────────

(defface kelsonz/clock-state
  '((t :inherit header-line :weight bold))
  "header-line 里 clock-in 状态的 face。")

(defface kelsonz/clock-heading
  '((t :inherit header-line :weight bold))
  "header-line 里 clock-in 条目标题的 face。")

(defface kelsonz/clock-countdown
  '((t :inherit header-line :weight bold))
  "header-line 里 clock-in 倒计时的 face。")

(defface kelsonz/clock-overrun
  '((t :inherit header-line :weight bold))
  "header-line 里 clock-in 超时的 face。")

(defface kelsonz/org-archived-heading
  '((t :inherit org-level-1 :extend t))
  "今日日记里已归档标题的 face（标题字号 + 变暗 + 区域填充）。")

(defface kelsonz/org-archived-body
  '((t :inherit default :extend t))
  "今日日记里已归档标题的正文 face（正文字号 + 变暗 + 区域填充）。")

;;; ── 1. header-line 时钟 ─────────────────────────────────────

;; 默认 modeline 里的 clock 显示整个关掉，信息改到 header-line。
(setq org-clock-clocked-in-display nil)

(defvar kelsonz/org-clock--timer nil
  "clock-in 期间每秒刷新 header-line 的计时器。")

(defun kelsonz/org-clock--elapsed-seconds ()
  "当前 clock 已进行的秒数；未 clock-in 返回 nil。"
  (when (org-clocking-p)
    (let ((start (or org-clock-start-time (current-time))))
      (max 0 (floor (float-time (time-since start)))))))

(defun kelsonz/org-clock--effort-seconds ()
  "当前 clock 条目的 effort（秒）；没有 effort 返回 nil。"
  (when org-clock-effort
    (ignore-errors
      (round (* 60 (org-duration-to-minutes org-clock-effort))))))

(defun kelsonz/org-clock--format-seconds (secs)
  "把 SECS（可为负）格式化为 H:MM:SS。"
  (let* ((neg (< secs 0))
         (s (abs secs))
         (h (/ s 3600))
         (m (/ (% s 3600) 60))
         (ss (% s 60)))
    (format "%s%d:%02d:%02d" (if neg "-" "") h m ss)))

(defun kelsonz/org-clock--state ()
  "当前 clock 条目的 TODO 状态。"
  (when (and (markerp org-clock-marker)
             (marker-buffer org-clock-marker))
    (with-current-buffer (marker-buffer org-clock-marker)
      (save-excursion
        (goto-char org-clock-marker)
        (ignore-errors (org-get-todo-state))))))

(defun kelsonz/org-clock-header-line ()
  "clock-in 时返回 header-line 的时钟字符串；否则返回 nil。
格式：倒计时（圆角框在前）+ TODO 状态 + 条目标题。"
  (when (org-clocking-p)
    (let* ((elapsed (or (kelsonz/org-clock--elapsed-seconds) 0))
           (effort (kelsonz/org-clock--effort-seconds))
           (overrun (and effort (> elapsed effort)))
           (shown (cond ((and effort overrun) (- elapsed effort))
                        (effort (- effort elapsed))
                        (t elapsed)))
           (state (kelsonz/org-clock--state))
           (heading (or org-clock-heading "")))
      (concat
       " "
       (propertize (format " %s " (kelsonz/org-clock--format-seconds shown))
                   'face (if overrun
                             'kelsonz/clock-overrun
                           'kelsonz/clock-countdown))
       "  "
       (when (and state (not (string-empty-p state)))
         (concat (propertize state 'face 'kelsonz/clock-state) "  "))
       (propertize heading 'face 'kelsonz/clock-heading)
       " "))))

(defun kelsonz/org-clock--refresh-header ()
  "强制刷新当前窗口的 header-line。"
  (let ((win (selected-window)))
    (when (window-live-p win)
      (with-current-buffer (window-buffer win)
        (force-mode-line-update)))))

(defun kelsonz/org-clock--update-all-headers ()
  "按当前 clock 状态刷新所有 org buffer 的 tab-line / header-line。
clock-in 时 header-line 显示时钟，clock-out 后 header-line 隐藏（nil）、
面包屑回到 tab-line。"
  (dolist (buf (buffer-list))
    (with-current-buffer buf
      (when (and (derived-mode-p 'org-mode)
                 (fboundp 'kelsonz/org-header-line-apply))
        (kelsonz/org-header-line-apply)))))

(defun kelsonz/org-clock--tick ()
  "每秒刷新一次 header-line 里的倒计时。"
  (kelsonz/org-clock--refresh-header))

(defun kelsonz/org-clock--start-timer (&rest _)
  "clock-in 后启动每秒刷新的计时器。"
  (kelsonz/org-clock--stop-timer)
  (setq kelsonz/org-clock--timer
        (run-with-timer 1 1 #'kelsonz/org-clock--tick))
  (kelsonz/org-clock--update-all-headers)
  (kelsonz/org-clock--refresh-header))

(defun kelsonz/org-clock--stop-timer (&rest _)
  "clock-out / cancel 后停掉计时器并恢复面包屑。"
  (when kelsonz/org-clock--timer
    (cancel-timer kelsonz/org-clock--timer)
    (setq kelsonz/org-clock--timer nil))
  (kelsonz/org-clock--update-all-headers)
  (kelsonz/org-clock--refresh-header))

(add-hook 'org-clock-in-hook #'kelsonz/org-clock--start-timer)
(add-hook 'org-clock-out-hook #'kelsonz/org-clock--stop-timer)
(add-hook 'org-clock-cancel-hook #'kelsonz/org-clock--stop-timer)

;;; ── 2. clock-in 在今日日记创建对应标题 ─────────────────────

(defcustom kelsonz/org-clock-journal t
  "非 nil 时，clock-in 会在今日 daily note 创建一条对应标题。"
  :type 'boolean
  :group 'org)

(defcustom kelsonz/org-clock-journal-tag "clocked"
  "自动创建的日记标题带这个 tag，用来和手写内容区分。"
  :type 'string
  :group 'org)

(defun kelsonz/org-clock--clean-title (title)
  "去掉 TITLE 里的属性和链接标记。"
  (let ((plain (org-no-properties (or title ""))))
    (string-trim (or (ignore-errors (org-link-display-format plain)) plain))))

(defun kelsonz/org-clock--source ()
  "返回当前 clock 条目的 (ID . TITLE)；失败返回 nil。
ID 不存在时会创建一个，方便日记标题通过属性链回来。"
  (when (and (markerp org-clock-marker)
             (marker-buffer org-clock-marker))
    (with-current-buffer (marker-buffer org-clock-marker)
      (save-excursion
        (goto-char org-clock-marker)
        (ignore-errors
          (org-back-to-heading t)
          (cons (org-id-get-create)
                (kelsonz/org-clock--clean-title
                 (org-get-heading t t t t))))))))

(defun kelsonz/org-clock--journal-pos (id)
  "在今日日记里找 :CLOCK_SOURCE: = ID 的标题，返回标题的 point 或 nil。"
  (let ((file (ignore-errors (kelsonz/today-daily-file))))
    (when (and file (file-exists-p file))
      (with-current-buffer (find-file-noselect file)
        (org-with-wide-buffer
         (save-excursion
           (goto-char (point-min))
           (when (and id
                      (re-search-forward
                       (format "^[ \t]*:CLOCK_SOURCE:[ \t]+%s[ \t]*$"
                               (regexp-quote id))
                       nil t))
             (ignore-errors (org-back-to-heading t))
             (point))))))))

(defun kelsonz/org-clock--append-journal-heading (id title)
  "在今日日记末尾追加 ID / TITLE 对应的标题，并保存。"
  (let ((file (kelsonz/--ensure-daily-file (kelsonz/today-daily-file))))
    (with-current-buffer (find-file-noselect file)
      (org-with-wide-buffer
       (goto-char (point-max))
       (unless (bolp) (insert "\n"))
       (unless (bobp)
         (unless (looking-back "\n\n" 2)
           (insert "\n")))
       (insert (format "* %s :%s:\n" title kelsonz/org-clock-journal-tag))
       (insert ":PROPERTIES:\n")
       (insert (format ":CLOCK_SOURCE: %s\n" id))
       (insert ":END:\n")
       (save-buffer)))))

(defun kelsonz/org-clock--touch-journal (&rest _)
  "clock-in 后在今日日记里确保有一条对应标题。"
  (when (and kelsonz/org-clock-journal
             (not (kelsonz/org-daily-buffer-p)))
    (condition-case err
        (let* ((source (kelsonz/org-clock--source))
               (id (car-safe source))
               (title (cdr-safe source)))
          (when (and id title (not (string-empty-p title))
                     (not (kelsonz/org-clock--find-journal-heading id)))
            (kelsonz/org-clock--append-journal-heading id title)))
      (error
       (message "clock-in 日记联动失败：%s" (error-message-string err))))))

(add-hook 'org-clock-in-hook #'kelsonz/org-clock--touch-journal)

;;; ── 3. 归档后标记今日日记标题 ────────────────────────────────

(defvar kelsonz/org-clock--archiving-id nil
  "归档前捕获的条目 ID。")

(defvar kelsonz/org-clock--archiving-location nil
  "归档前捕获的归档位置（已展开 %s 的绝对路径::标题）。")

(defun kelsonz/org-clock--capture-archiving-id (&rest _)
  "归档前记录当前条目的 ID 与归档位置。"
  (setq kelsonz/org-clock--archiving-id
        (ignore-errors (org-id-get))
        kelsonz/org-clock--archiving-location
        (let ((loc (and (boundp 'org-archive-location) org-archive-location)))
          (when (and (stringp loc) (string-match-p "%s" loc))
            (setq loc (format loc
                              (file-name-sans-extension
                               (or (buffer-file-name) "")))))
          loc)))

(defun kelsonz/org-clock--fold-subtree ()
  "折叠当前子树（兼容 org 9.6+ 的函数名）。"
  (cond ((fboundp 'org-fold-hide-subtree) (org-fold-hide-subtree))
        ((fboundp 'org-hide-subtree) (org-hide-subtree))))

(defun kelsonz/org-clock--journal-body (id)
  "返回今日日记里 ID 对应标题的正文（不含属性抽屉）。"
  (when-let* ((pos (kelsonz/org-clock--journal-pos id)))
    (with-current-buffer (find-file-noselect (kelsonz/today-daily-file))
      (org-with-wide-buffer
       (save-excursion
         (goto-char pos)
         (org-back-to-heading t)
         (org-end-of-meta-data)
         (let ((beg (point))
               (end (save-excursion (org-end-of-subtree t) (point))))
           (when (< beg end)
             (string-trim (buffer-substring-no-properties beg end)))))))))

(defun kelsonz/org-clock--archive-file (&optional loc)
  "返回 LOC（默认 `org-archive-location'）指向的归档文件绝对路径。"
  (let ((loc (or loc (and (boundp 'org-archive-location) org-archive-location))))
    (when (and (stringp loc) (not (string-empty-p loc)))
      (let ((file (car (split-string loc "::"))))
        (when (and (stringp file) (not (string-empty-p file)))
          (expand-file-name file))))))

(defun kelsonz/org-clock--find-archived-entry (id file)
  "在归档文件 FILE 里按 :ID: = ID 找归档条目，返回位置或 nil。"
  (with-current-buffer (find-file-noselect file)
    (org-with-wide-buffer
     (save-excursion
       (goto-char (point-min))
       (when (and id
                  (re-search-forward
                   (format "^[ \t]*:ID:[ \t]+%s[ \t]*$" (regexp-quote id))
                   nil t))
         (ignore-errors (org-back-to-heading t))
         (point))))))

(defun kelsonz/org-clock--copy-journal-to-archive (id &optional loc)
  "把今日日记里 ID 对应标题的正文复制到归档条目下。LOC 为归档位置。"
  (let ((body (kelsonz/org-clock--journal-body id))
        (file (kelsonz/org-clock--archive-file loc)))
    (when (and body (not (string-empty-p body))
               file (file-exists-p file))
      (when-let* ((pos (kelsonz/org-clock--find-archived-entry id file)))
        (with-current-buffer (find-file-noselect file)
          (org-with-wide-buffer
           (save-excursion
             (goto-char pos)
             (org-end-of-subtree t)
             (insert "\n** 日记记录\n\n" body "\n")
             (save-buffer))))))))

(defun kelsonz/org-clock--mark-journal-archived (id)
  "把今日日记里 :CLOCK_SOURCE: = ID 的标题标记为已归档、变暗并折叠。"
  (let ((file (ignore-errors (kelsonz/today-daily-file))))
    (when (and file (file-exists-p file))
      (with-current-buffer (find-file-noselect file)
        (org-with-wide-buffer
         (when-let* ((pos (kelsonz/org-clock--journal-pos id)))
           (save-excursion
             (goto-char pos)
             (org-set-property "CLOCK_ARCHIVED"
                               (format-time-string "%Y-%m-%d %H:%M"))
             (let ((tags (org-get-tags nil t)))
               (unless (member "archived" tags)
                 (org-set-tags (cons "archived" tags))))
             (goto-char pos)
             (kelsonz/org-clock--fold-subtree))
           (kelsonz/org-clock--refresh-archived-overlays)
           (save-buffer)))))))

(defun kelsonz/org-clock--mark-archived (&rest _)
  "归档完成后：把日记正文复制到归档条目，并把日记标题标记为归档。"
  (when kelsonz/org-clock--archiving-id
    (let ((id kelsonz/org-clock--archiving-id)
          (loc kelsonz/org-clock--archiving-location))
      (setq kelsonz/org-clock--archiving-id nil
            kelsonz/org-clock--archiving-location nil)
      (condition-case err
          (progn
            (kelsonz/org-clock--copy-journal-to-archive id loc)
            (kelsonz/org-clock--mark-journal-archived id))
        (error
         (message "归档同步今日日记失败：%s" (error-message-string err)))))))

(with-eval-after-load 'org
  (advice-add 'org-archive-subtree :before
              #'kelsonz/org-clock--capture-archiving-id)
  (advice-add 'org-archive-subtree :after
              #'kelsonz/org-clock--mark-archived))

;;; ── 4. 已归档标题 / 正文的渲染（overlay） ──────────────────
;;
;; font-lock 的多行 matcher 在分块 fontify 时不可靠（子树后半段会漏染），
;; 所以改用 overlay：打开 buffer 时给每棵 :archived: 子树铺两层 face。
;; 标题行用标题字号的 face，正文用正文字号的 face（不会把正文放大）。

(defvar-local kelsonz/org-clock--archived-overlays nil
  "当前 buffer 里用于归档样式的 overlay 列表。")

(defun kelsonz/org-clock--clear-archived-overlays ()
  "删掉当前 buffer 里所有归档样式 overlay。"
  (dolist (ov kelsonz/org-clock--archived-overlays)
    (delete-overlay ov))
  (setq kelsonz/org-clock--archived-overlays nil))

(defun kelsonz/org-clock--refresh-archived-overlays (&rest _)
  "重建当前 buffer 里 :archived: 标题的样式 overlay。"
  (kelsonz/org-clock--clear-archived-overlays)
  (when (derived-mode-p 'org-mode)
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward "^\\*+ .*:archived:" nil t)
        (let* ((hbeg (line-beginning-position))
               (hend (line-end-position))
               (elem (ignore-errors (org-element-at-point)))
               (send (and elem (eq (org-element-type elem) 'headline)
                          (org-element-property :end elem))))
          (let ((ov (make-overlay hbeg hend)))
            (overlay-put ov 'face 'kelsonz/org-archived-heading)
            (push ov kelsonz/org-clock--archived-overlays))
          (when (and send (> send (1+ hend)))
            (let ((ov (make-overlay (1+ hend) (1- send))))
              (overlay-put ov 'face 'kelsonz/org-archived-body)
              (push ov kelsonz/org-clock--archived-overlays)))
          (when send (goto-char send)))))))

(defun kelsonz/org-clock--refresh-archived-delayed ()
  "延迟刷新归档 overlay，避免在 org-mode-hook 里同步做太重的事。"
  (let ((buf (current-buffer)))
    (run-with-idle-timer
     0.15 nil
     (lambda ()
       (when (buffer-live-p buf)
         (with-current-buffer buf
           (when (derived-mode-p 'org-mode)
             (kelsonz/org-clock--refresh-archived-overlays))))))))

(add-hook 'org-mode-hook #'kelsonz/org-clock--refresh-archived-delayed)
;; TAB 折叠/展开会重排子树，overlay 端点可能失效，cycle 后重建一次。
(add-hook 'org-cycle-hook
          (lambda (_state) (kelsonz/org-clock--refresh-archived-overlays)))

;; 编辑后延迟重建归档 overlay（TAB 折叠、改动正文、改 tag 都会影响范围）
(defvar-local kelsonz/org-clock--archived-dirty nil
  "after-change 里只打标记，真正的重建放到 post-command。")

(defun kelsonz/org-clock--mark-archived-dirty (&rest _)
  "标记需要重建归档 overlay。"
  (setq kelsonz/org-clock--archived-dirty t))

(defun kelsonz/org-clock--refresh-archived-if-dirty (&rest _)
  "命令结束后，如果 buffer 改动过就重建归档 overlay。"
  (when (and kelsonz/org-clock--archived-dirty
             (derived-mode-p 'org-mode))
    (setq kelsonz/org-clock--archived-dirty nil)
    (ignore-errors (kelsonz/org-clock--refresh-archived-overlays))))

(with-eval-after-load 'org
  (add-hook 'org-mode-hook
            (lambda ()
              (add-hook 'after-change-functions
                        #'kelsonz/org-clock--mark-archived-dirty nil t)
              (add-hook 'post-command-hook
                        #'kelsonz/org-clock--refresh-archived-if-dirty nil t))))


;;; ── 6. 打开 buffer 时默认折叠已归档标题 ────────────────────

(defun kelsonz/org-clock--fold-archived-headings ()
  "折叠当前 buffer 里所有带 :archived: tag 的标题。"
  (when (derived-mode-p 'org-mode)
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward "^\\*+ .*:archived:" nil t)
        (goto-char (line-beginning-position))
        (ignore-errors (kelsonz/org-clock--fold-subtree))
        (forward-line 1)))))

(defun kelsonz/org-clock--fold-archived-on-open ()
  "打开 org buffer 后延迟折叠已归档标题。
折叠是 buffer 状态、不写盘，所以每次打开都重做一遍。"
  (let ((buf (current-buffer)))
    (run-with-idle-timer
     0.1 nil
     (lambda ()
       (when (buffer-live-p buf)
         (with-current-buffer buf
           (when (derived-mode-p 'org-mode)
             (kelsonz/org-clock--fold-archived-headings))))))))

(add-hook 'org-mode-hook #'kelsonz/org-clock--fold-archived-on-open)

;;; ── 取消归档：把 entry 恢复回原来的位置 ─────────────────────

(defun kelsonz/org-clock--all-org-files ()
  "可能包含日记/归档标题的 org 文件列表。"
  (delete-dups
   (append
    (ignore-errors (org-agenda-files))
    (ignore-errors (org-roam-list-files))
    (ignore-errors
      (directory-files-recursively
       (expand-file-name org-roam-dailies-directory org-roam-directory)
       "\\.org\\'")))))

(defun kelsonz/org-clock--find-journal-heading (id)
  "在所有 org 文件里找 :CLOCK_SOURCE: 为 ID 的标题。
返回 (FILE . POS)，找不到返回 nil。"
  (let (res)
    (dolist (f (kelsonz/org-clock--all-org-files))
      (unless res
        (when (file-readable-p f)
          (with-current-buffer (find-file-noselect f)
            (save-excursion
              (goto-char (point-min))
              (let ((search-invisible t))
                (when (re-search-forward
                       (format "^[ \t]*:CLOCK_SOURCE:[ \t]+%s[ \t]*$"
                               (regexp-quote id))
                       nil t)
                  (org-back-to-heading t)
                  (setq res (cons f (point))))))))))
    res))

(defun kelsonz/org-clock--unmark-journal (id)
  "把日记里 :CLOCK_SOURCE: 为 ID 的镜像标题取消归档标记。"
  (let ((target (kelsonz/org-clock--find-journal-heading id)))
    (when target
      (with-current-buffer (find-file-noselect (car target))
        (goto-char (cdr target))
        (org-back-to-heading t)
        (ignore-errors (org-toggle-tag "archived" 'off))
        (ignore-errors (org-entry-delete nil "CLOCK_ARCHIVED"))
        (ignore-errors (org-fold-show-subtree))
        (ignore-errors (kelsonz/org-clock--refresh-archived-overlays))
        (save-buffer)))))

;;;###autoload
(defun kelsonz/org-clock-unarchive-entry ()
  "把归档文件里当前 entry 恢复回原来的位置。

用 org 自己的归档信息定位：
- :ARCHIVE_FILE:   原文件
- :ARCHIVE_OLPATH: 原文件里的标题路径

处理内容：
- 去掉 :ARCHIVE_*: 属性、归档时加的 ** 日记记录 子树
- 把 entry 插回原文件对应标题下，删掉归档副本
- 如果日记里有对应镜像标题（:CLOCK_SOURCE:），一并取消归档标记
- 光标跳到恢复后的 entry"
  (interactive)
  (let* ((archive-buf (current-buffer))
         (orig-file (or (org-entry-get nil "ARCHIVE_FILE")
                        (user-error "当前 entry 没有 :ARCHIVE_FILE:，不是 org-archive 产生的归档")))
         (olpath (org-entry-get nil "ARCHIVE_OLPATH"))
         (id (org-entry-get nil "ID"))
         (subtree (save-excursion
                    (org-back-to-heading t)
                    (let ((beg (point)))
                      (org-end-of-subtree t t)
                      (buffer-substring-no-properties beg (point)))))
         ;; 去掉 ARCHIVE_* 属性和 ** 日记记录
         (clean
          (with-temp-buffer
            (insert subtree)
            (org-mode)
            (goto-char (point-min))
            (while (re-search-forward "^[ \t]*:ARCHIVE_[A-Z_]+:[ \t]*.*\n" nil t)
              (replace-match ""))
            (goto-char (point-min))
            (when (re-search-forward "^\\*+ 日记记录[ \t]*$" nil t)
              (let ((b (match-beginning 0)))
                (org-end-of-subtree t t)
                (delete-region b (point))))
            (buffer-string)))
         (heading (car (split-string clean "\n"))))
    ;; 1) 从归档文件删掉副本
    (with-current-buffer archive-buf
      (org-back-to-heading t)
      (let ((beg (point)))
        (org-end-of-subtree t t)
        (delete-region beg (point)))
      (save-buffer))
    ;; 2) 插回原文件
    (let ((f (expand-file-name orig-file)))
      (with-current-buffer (find-file-noselect f)
        (goto-char (point-min))
        (let ((pos (if (and olpath
                            (re-search-forward
                             (concat "^\\*+ " (regexp-quote olpath) "[ \t]*$") nil t))
                       (progn (org-end-of-subtree t t) (point))
                     (point-max))))
          (goto-char pos)
          (unless (bolp) (insert "\n"))
          (insert clean)
          (unless (bolp) (insert "\n")))
        (save-buffer))
      ;; 3) 光标跳过去
      (pop-to-buffer (find-file-noselect f))
      (goto-char (point-min))
      (when (re-search-forward (concat "^\\*+ " (regexp-quote (string-trim heading))) nil t)
        (goto-char (match-beginning 0))
        (ignore-errors (org-fold-show-subtree))
        (recenter)))
    ;; 4) 日记镜像标题取消归档标记
    (when id
      (ignore-errors (kelsonz/org-clock--unmark-journal id)))
    (message "已取消归档 -> %s" (file-name-nondirectory (expand-file-name orig-file)))))

(provide 'kelsonz-org-clock)

;;; kelsonz-org-clock.el ends here
