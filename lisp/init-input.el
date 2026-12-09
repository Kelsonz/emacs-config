;;; init-input.el --- 输入法自动切换  -*- lexical-binding: t; -*-

;;; Commentary:
;; macOS 下根据 Evil 状态自动切换系统输入法：
;;   - 进入插入模式（minibuffer 除外）→ 中文
;;   - 离开插入模式（含 Esc → Normal）、minibuffer、C-c/C-x 等前缀 → 英文
;;
;; 依赖 macOS 命令行工具 macism：
;;   brew install laishulu/homebrew/macism
;;
;; 输入源 ID 的查看方法：切到目标输入法后运行 `macism'，输出的就是 ID。

;;; Code:

;; 从 Finder 启动的 GUI Emacs 可能拿不到 Homebrew 的 PATH。
(when (eq system-type 'darwin)
  (dolist (dir '("/opt/homebrew/bin" "/usr/local/bin"))
    (when (and (file-directory-p dir)
               (not (member dir exec-path)))
      (setq exec-path (append exec-path (list dir))))))

(defcustom kelsonz/input-source-english "com.apple.keylayout.ABC"
  "英文输入源的 ID。"
  :type 'string
  :group 'convenience)

(defcustom kelsonz/input-source-chinese "com.apple.inputmethod.SCIM.Shuangpin"
  "中文输入源的 ID（系统「简体中文 - 双拼」）。"
  :type 'string
  :group 'convenience)

(defvar kelsonz/input-source--pending nil
  "最新一次待切换到的输入源。")

(defvar kelsonz/input-source--process nil
  "正在执行的 macism 进程。")

(defvar kelsonz/input-source--executable-cache nil
  "macism 可执行文件路径缓存。")

(defvar kelsonz/input-source--last nil
  "最近一次请求切换到的输入源。")

(defun kelsonz/input-source--executable ()
  "返回 macism 的绝对路径，找不到时返回 nil。"
  (or kelsonz/input-source--executable-cache
      (setq kelsonz/input-source--executable-cache
            (or (executable-find "macism")
                (and (file-executable-p "/opt/homebrew/bin/macism")
                     "/opt/homebrew/bin/macism")
                (and (file-executable-p "/usr/local/bin/macism")
                     "/usr/local/bin/macism")))))

(defun kelsonz/input-source--pump ()
  "为最新的待切换输入源启动一个 macism 进程。"
  (unless (process-live-p kelsonz/input-source--process)
    (let ((source kelsonz/input-source--pending)
          (command (kelsonz/input-source--executable)))
      (setq kelsonz/input-source--pending nil)
      (when (and source command)
        (condition-case err
            (setq kelsonz/input-source--process
                  (make-process
                   :name "kelsonz-input-source"
                   :command (list command source)
                   :connection-type 'pipe
                   :noquery t
                   :sentinel #'kelsonz/input-source--sentinel))
          (error (message "切换输入法失败：%S" err)))))))

(defun kelsonz/input-source--sentinel (process _event)
  "PROCESS 退出后，继续处理最新的待切换请求。"
  (when (eq process kelsonz/input-source--process)
    (setq kelsonz/input-source--process nil)
    (when kelsonz/input-source--pending
      (kelsonz/input-source--pump))))

(defun kelsonz/input-source-set (source)
  "请求切换到输入源 SOURCE。

多个请求会串行执行、只保留最新一个。这样快速按 Esc 时，不会出现
中文切换进程晚于英文进程完成、最终停留在中文输入法的情况。"
  (when (and (eq system-type 'darwin) source)
    (setq kelsonz/input-source--last source
          kelsonz/input-source--pending source)
    (unless (process-live-p kelsonz/input-source--process)
      (kelsonz/input-source--pump))))

(defun kelsonz/input-source--query ()
  "启动 macism 查询当前输入源 ID。"
  (let ((command (kelsonz/input-source--executable)))
    (when command
      (with-temp-buffer
        (when (eq 0 (call-process command nil t nil))
          (string-trim (buffer-string)))))))

(defun kelsonz/input-source--get ()
  "返回当前输入源 ID。

优先使用最近一次切换请求（`kelsonz/input-source--last'），避免 sis
在每次 C-c/C-x 前缀时都启动一次 macism 查询而拖慢按键响应。"
  (or kelsonz/input-source--last
      (kelsonz/input-source--query)))

;; ── 进入插入模式时的输入法：代码/公式区域保持英文，正文切中文 ──
;; src 代码块、行内代码、LaTeX 行内/行间公式里，插入模式应保持英文；
;; 正文切中文；minibuffer 交给 sis 保持英文。
;; 若还想让代码文件 / `C-c '' 的 src 编辑缓冲也默认英文（prog-mode），
;; 把 `kelsonz/input-source-english-modes' 设成 '(prog-mode)。

(declare-function sis-global-respect-mode "sis" (&optional arg))
(declare-function sis-set-english "sis" ())
(declare-function sis-set-other "sis" ())
(declare-function sis-ism-lazyman-config "sis" (english-source other-source &optional ism-type))
(declare-function org-element-context "org-element" (&optional element))
(declare-function org-element-type "org-element" (element))

(defcustom kelsonz/input-source-english-modes
  '(comint-mode term-mode vterm-mode)
  "这些 major mode（及其派生）里进入插入模式时保持英文输入法。
默认覆盖 shell / 终端（comint / term / vterm）；Org 的代码块与公式区域
另由 org-element 判定。若想让代码文件（prog-mode）和 `C-c '' 的 src
编辑缓冲也保持英文，把 \\='prog-mode 加进来。"
  :type '(repeat symbol)
  :group 'convenience)

(defconst kelsonz/input-source-english-org-types
  '(src-block example-block latex-fragment latex-environment code verbatim)
  "Org 中这些元素类型范围内，进入插入模式时保持英文输入法。
覆盖代码块、示例块、行内代码（~code~ / =verbatim=）以及 LaTeX
行内/行间公式（$...$、$$...$$、\\(...\\)、\\[...\\] 与 latex 环境）。")

(defun kelsonz/input-source--org-english-context-p ()
  "当前光标是否位于 Org 的代码/公式区域内（用 org-element 判定）。"
  (and (derived-mode-p 'org-mode)
       (require 'org-element nil t)
       (condition-case nil
           (memq (org-element-type (org-element-context))
                 kelsonz/input-source-english-org-types)
         (error nil))))

(defun kelsonz/input-source--english-context-p ()
  "当前上下文是否应保持英文输入法。"
  (or (and kelsonz/input-source-english-modes
           (apply #'derived-mode-p kelsonz/input-source-english-modes))
      (kelsonz/input-source--org-english-context-p)))

(defvar-local kelsonz/cn-en--region nil
  "当前 buffer 是否处于中文正文里的临时英文区（输入英文触发）。")

(defun kelsonz/input-source-on-insert ()
  "进入 Evil 插入模式时切换输入法。
代码/公式/编程模式里保持英文；正文切中文；minibuffer 交给 sis 保持英文。"
  (unless (minibufferp)
    ;; 每次进入 insert 都重置临时英文区状态
    (setq kelsonz/cn-en--region nil)
    (if (kelsonz/input-source--english-context-p)
        (sis-set-english)
      (sis-set-other))))

;; ── 中文正文里的临时英文区（以「输入英文」为触发）──
;; 在 org 正文里输入英文字母 → 进入临时英文区（切英文、英文粘滞）；
;; 连续两个空格 → 结束并切回中文，并把多余的空格收成一个。
;; 与 sis-inline-mode 不同：不是按空格触发（有序列表正文开头本来就带空格，
;; 会误触发），而是检测到真的输入了英文字母才触发。
(defun kelsonz/cn-en--letter-p (ch)
  "CH 是否为 ASCII 英文字母。"
  (or (and (>= ch ?a) (<= ch ?z))
      (and (>= ch ?A) (<= ch ?Z))))

(defun kelsonz/cn-en--has-letter (text)
  "TEXT 中是否含 ASCII 英文字母。"
  (catch 'found
    (dolist (ch (string-to-list text))
      (when (kelsonz/cn-en--letter-p ch)
        (throw 'found t)))
    nil))

(defun kelsonz/cn-en--context-p ()
  "当前是否处于可进入临时英文区的中文正文上下文。"
  (and (derived-mode-p 'org-mode)
       (not (kelsonz/input-source--org-english-context-p))
       (fboundp 'sis-set-english)))

(defun kelsonz/cn-en--enter ()
  "进入临时英文区并切到英文输入法。"
  (unless kelsonz/cn-en--region
    (setq kelsonz/cn-en--region t)
    (when (fboundp 'sis-set-english)
      (sis-set-english))))

(defun kelsonz/cn-en--leave ()
  "退出临时英文区并切回中文输入法。"
  (when kelsonz/cn-en--region
    (setq kelsonz/cn-en--region nil)
    (when (fboundp 'sis-set-other)
      (sis-set-other))))

(defun kelsonz/cn-en-post-insert ()
  "post-self-insert：输入英文字母进入英文区；连续两个空格结束英文区。"
  (when (kelsonz/cn-en--context-p)
    (let ((ch (char-before)))
      (cond
       ;; 英文区里连续两个空格 → 结束、回中文、收掉多余空格
       ((and kelsonz/cn-en--region
             (eq ch ?\s)
             (eq (char-before (1- (point))) ?\s))
        (delete-char -1)
        (kelsonz/cn-en--leave))
       ;; 输入英文字母 → 进入英文区
       ((and (not kelsonz/cn-en--region)
             (kelsonz/cn-en--letter-p ch))
        (kelsonz/cn-en--enter))))))

(defun kelsonz/cn-en-after-change (beg end old-len)
  "after-change 钩子：IME 一次性提交英文时兜底触发英文区。"
  (when (and (= old-len 0)
             (< beg end)
             (not (memq this-command
                        '(org-cycle org-shifttab org-tempo-complete-tag
                          org-insert-structure-template yank
                          evil-paste-after evil-paste-before
                          ;; 新建条目/标题：这些命令本身不产生「正文英文」，
                          ;; 不该把输入法切成英文
                          evil-org-append-line
                          org-insert-item
                          org-insert-heading
                          org-insert-heading-respect-content
                          org-insert-todo-heading
                          org-insert-todo-heading-respect-content))))
    (when (and (kelsonz/cn-en--has-letter
                (buffer-substring-no-properties beg end))
               (kelsonz/cn-en--context-p))
      (kelsonz/cn-en--enter))))

(use-package sis
  :ensure t
  ;; macism 只有 macOS 有；其他平台不加载这套输入法联动
  :if (eq system-type 'darwin)
  :demand t
  :config
  (setq sis-english-source kelsonz/input-source-english
        sis-other-source kelsonz/input-source-chinese
        ;; 切换全部经过本文件的串行队列，无需轮询系统输入源。
        sis-auto-refresh-seconds nil
        ;; 保留 Evil Normal state 的 Esc（evil-force-normal-state）。
        sis-respect-evil-normal-escape nil)
  (sis-ism-lazyman-config sis-english-source sis-other-source 'macism)
  ;; 替换 sis 默认的并发 start-process，保证切换顺序。
  (setq sis-do-get #'kelsonz/input-source--get
        sis-do-set #'kelsonz/input-source-set)
  (sis-global-respect-mode t)
  (add-hook 'evil-insert-state-entry-hook
            #'kelsonz/input-source-on-insert)

  ;; 新建列表项/标题后，输入法应该保持中文（这些是结构操作，不是正文英文）
  (defun kelsonz/cn-en--after-structure-insert (&rest _)
    "新建条目后把临时英文区清掉、输入法切回中文。"
    (when (and (derived-mode-p 'org-mode)
               (not (kelsonz/input-source--org-english-context-p)))
      (setq kelsonz/cn-en--region nil)
      (when (fboundp 'sis-set-other)
        (sis-set-other))))

  (dolist (cmd '(evil-org-append-line
                 org-insert-item
                 org-insert-heading
                 org-insert-heading-respect-content
                 org-insert-todo-heading
                 org-insert-todo-heading-respect-content))
    (advice-add cmd :after #'kelsonz/cn-en--after-structure-insert))

  ;; ── 临时英文区：输入英文进入 / 双空格结束回中文 ──
  ;; 只在 org 正文启用；代码块/公式区输入源本就是英文，不会触发。
  (add-hook 'org-mode-hook
            (lambda ()
              (add-hook 'post-self-insert-hook
                        #'kelsonz/cn-en-post-insert t 'local)
              (add-hook 'after-change-functions
                        #'kelsonz/cn-en-after-change t 'local))))

(provide 'init-input)
;;; init-input.el ends here
