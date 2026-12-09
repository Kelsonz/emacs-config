;;; init-latex.el --- LaTeX configuration (org-mode 内置)  -*- lexical-binding: t; -*-

;;; Commentary:
;;; Code:

(require 'cl-lib)

;; cdlatex - 数学快捷输入（org-mode 内 $...$ 补全）
(use-package cdlatex
  :ensure t
  :hook (org-mode . org-cdlatex-mode))

;; org-fragtog - 光标进入显示源码，移出自动渲染
(use-package org-fragtog
  :ensure t
  :custom
  ;; 光标离开后等 0.2s 再渲染：默认 0.0 会在移动光标时反复跑 xelatex+dvisvgm
  (org-fragtog-preview-delay 0.2)
  :hook (org-mode . org-fragtog-mode))

;; LaTeX 预览与导出
(with-eval-after-load 'org
  ;; 中文 PDF 导出使用 xelatex
  (setq org-latex-compiler "xelatex")

  ;; 预览引擎：dvisvgm（SVG → Retina 下无锯齿）
  ;; 依赖 symlink: /opt/homebrew/Cellar/dvisvgm/3.6/share/texmf-dist → texlive
  ;; brew 升级 dvisvgm 后需重建: ln -sf /opt/homebrew/opt/texlive/share/texmf-dist /opt/homebrew/opt/dvisvgm/share/texmf-dist
  (setq org-preview-latex-default-process 'dvisvgm)


  ;; 用 xelatex + dvisvgm 支持中英文混编公式
  ;; 两个工具都在才覆盖 Org 默认的 dvisvgm 流程；缺失时保持 Org 原样，
  ;; 避免把不存在的 /opt/homebrew 路径写进命令数组（非 macOS 会直接失败）。
  (when-let* ((xelatex (executable-find "xelatex"))
              (dvisvgm (executable-find "dvisvgm")))
    (setq org-preview-latex-process-alist
          (delq (assoc 'dvisvgm org-preview-latex-process-alist)
                org-preview-latex-process-alist))
    (push `(dvisvgm
            :programs (,xelatex ,dvisvgm)
            :description "xdv > svg"
            :message "you need to install xelatex and dvisvgm"
            :image-input-type "xdv"
            :image-output-type "svg"
            :image-size-adjust (1.5 . 1.5)
            ;; 不用 -halt-on-error：笔记里难免有笔误，halt 会让整条公式
            ;; 直接失败、xdv 不生成；nonstopmode 至少还能出图（Org 默认行为）。
            :latex-compiler (,(format "%s -no-pdf -interaction nonstopmode -output-directory %%o %%f" xelatex))
            :image-converter (,(format "%s %%f --no-fonts --currentcolor --exact-bbox --scale=%%S --output=%%O" dvisvgm)))
          org-preview-latex-process-alist))

  ;; 预览缓存目录
  (setq org-preview-latex-image-directory
        (expand-file-name "ltximg/"
                          (bound-and-true-p no-littering-var-directory)))

  ;; ── CJK 中文公式支持（xeCJK，楷体）──
  (defvar kelsonz/latex-cjk-font
    (if (eq system-type 'darwin) "STKaiti" "Noto Serif CJK SC")
    "LaTeX 预览使用的中文字体；非 macOS 请改成系统已装的 CJK 字体。")
  (defvar kelsonz/latex-cjk-font-fallback
    (if (eq system-type 'darwin) "Songti SC" "Noto Serif CJK SC")
    "主字体不存在时的回退字体。")
  (unless (string-match "xeCJK" org-format-latex-header)
    (setq org-format-latex-header
          (replace-regexp-in-string
           "\\[PACKAGES\\]"
           (format "\\usepackage{amsmath}\n\\usepackage{xeCJK}\n\\xeCJKsetup{CJKmath=true}\n\\IfFontExistsTF{%s}{\\setCJKmainfont{%s}[AutoFakeBold=2]}{\\setCJKmainfont{%s}[AutoFakeBold=2]}\n[PACKAGES]"
                   kelsonz/latex-cjk-font kelsonz/latex-cjk-font kelsonz/latex-cjk-font-fallback)
           org-format-latex-header t t)))
  ;; ── 黑板报粗体 \mathbb{}（amssymb）──
  ;; amssymb 在 Org 默认包中仅限 pdflatex；xelatex 下需再次显式加入
  (unless (string-match "\\usepackage.*amssymb" org-format-latex-header)
    (setq org-format-latex-header
          (replace-regexp-in-string
           "\\[PACKAGES\\]"
           "\\usepackage{amssymb}\n[PACKAGES]"
           org-format-latex-header t t)))

  ;; 默认不渲染，需渲染的文件加 #+STARTUP: latexpreview
  (setq org-startup-with-latex-preview nil))

;; ── 导出：中间产物进 ./build/，中文用 ctex ──
;; `org-latex-output-directory' 在 Org 9.8 里不存在（之前的 "build" 是死代码）。
;; `.tex' 由 `org-export-output-file-name' 写在笔记旁，PDF 必须最终落回笔记旁
;; （`org-compile-file' 硬性要求），能隔离的只有 aux/log 这些中间产物。
(with-eval-after-load 'ox-latex
  ;; 中文 PDF 用 ctex + Fandol（随 TeX Live 分发，跨机器可移植）。
  ;; 注意 ctex 在 macOS 上默认用系统字体（STSong）；显式 fontset=fandol
  ;; 才能保证和机器无关。预览/导出共用 `org-latex-packages-alist'，
  ;; 所以导出专用包只能加在类头，否则会顶掉预览的 xeCJK/STKaiti。
  ;;
  ;; 导出侧还需要补 amssymb（\mathbb/\triangleq）、xcolor（\color）和
  ;; CJKmath（`$中文$`）——这三项预览 header 已有，Org 的导出默认包没有。
  (dolist (class '("article" "report" "book"))
    (let ((entry (assoc class org-latex-classes)))
      (when (and entry (not (string-match-p "ctex" (nth 1 entry))))
        (setf (nth 1 entry)
              (concat (nth 1 entry)
                      "\n\\usepackage[fontset=fandol]{ctex}"
                      "\n\\usepackage{amssymb}"
                      "\n\\usepackage{xcolor}"
                      "\n\\xeCJKsetup{CJKmath=true}")))))
  ;; 坏链接（比如换机后 org-roam DB 没同步）只标记，不要让整篇导出中止
  (setq org-export-with-broken-links 'mark)
  ;; 中间产物进 ./build/，PDF 必须写回 %O（`org-compile-file' 硬性要求）。
  ;; 用命令列表而不是函数：函数形式收到的是 shell-quote-argument 过的路径，
  ;; 多字节/空格会被逐字符反斜杠转义，自己反解容易出错；交给 shell 最稳。
  ;; 没有 latexmk 时保持 Org 默认导出命令，避免写死 /opt/homebrew 路径。
  (when-let* ((latexmk (executable-find "latexmk")))
    (let ((latexmk (shell-quote-argument latexmk)))
      (setq org-latex-pdf-process
            (list
             ;; 先清掉旧产物，否则本次编译失败时旧 PDF 会被误判为成功
             "mkdir -p build && rm -f %O build/%b.pdf"
             ;; 用 ';' 不用 '&&'：latexmk 有警告时返回码非 0，但 PDF 通常是好的
             (format "%s -xelatex -interaction=nonstopmode -outdir=build %%f ; cp build/%%b.pdf %%O"
                     latexmk))))))

;; ── 公式预览尺寸：直接控制渲染 :scale ──
;; 预览图大小最终只由 org-format-latex-options 的 :scale 决定（约 0.3~2 区间）。
;; org 内部还会乘 image-size-adjust(1.5)×显示器DPI/140，加上 Retina 对 SVG 的显示放大，
;; 所以这个数没有直观物理意义 —— 别去算，直接上/下调到和正文一样大即可。
;; 调好的值自动写入 var/latex-preview-scale.el，重启保留。
;; 之后正文字高变化（换字号/字体）时，锚点会按 frame-char-height 比例自动跟随。

(defvar kelsonz/latex-preview-scale 1.42)
(defvar kelsonz/latex-preview--anchor-scale nil)
(defvar kelsonz/latex-preview--anchor-charh nil)
(defvar kelsonz/latex-preview--save-file
  (expand-file-name "var/latex-preview-scale.el" user-emacs-directory))

(defun kelsonz/latex-preview--load-saved ()
  "读取上次存盘的 :scale。"
  (when (file-exists-p kelsonz/latex-preview--save-file)
    (load kelsonz/latex-preview--save-file nil t)))

(defun kelsonz/latex-preview--set-scale (s)
  (setq org-format-latex-options
        (plist-put (copy-sequence org-format-latex-options) :scale s)))

(defun kelsonz/latex-preview--save-scale (s)
  (with-temp-file kelsonz/latex-preview--save-file
    (insert ";;; -*- lexical-binding: t; -*-\n"
            (format "(setq kelsonz/latex-preview-scale %S)\n" s))))

(defun kelsonz/latex-preview--render-buffer ()
  "清空当前 buffer 公式预览并按当前 :scale 重渲染。"
  (org-clear-latex-preview (point-min) (point-max))
  (org--latex-preview-region (point-min) (point-max)))

(defun kelsonz/latex-preview--apply (s)
  "应用 :scale=S，存盘并整 buffer 重渲染。"
  (kelsonz/latex-preview--set-scale s)
  (kelsonz/latex-preview--save-scale s)
  (setq kelsonz/latex-preview--anchor-scale s
        kelsonz/latex-preview--anchor-charh (frame-char-height))
  (message "公式大小已设为 %.3f" s)
  (kelsonz/latex-preview--render-buffer))

(defun kelsonz/latex-preview-scale ()
  "直接输入公式预览的渲染 :scale 并整 buffer 重渲染。
越大越大（约 0.3~2 区间，无所谓单位）。"
  (interactive)
  (let ((cur (or (plist-get org-format-latex-options :scale)
                 kelsonz/latex-preview-scale)))
    (kelsonz/latex-preview--apply
     (read-number (format "公式大小（当前 %.3f）：" cur) cur))))

(defun kelsonz/latex-preview-scale-up ()
  "公式预览放大 ~15%，整 buffer 重渲染。反复按直到合适。"
  (interactive)
  (kelsonz/latex-preview--apply
   (* (or (plist-get org-format-latex-options :scale) 1.0) 1.15)))

(defun kelsonz/latex-preview-scale-down ()
  "公式预览缩小 ~15%，整 buffer 重渲染。"
  (interactive)
  (kelsonz/latex-preview--apply
   (* (or (plist-get org-format-latex-options :scale) 1.0) (/ 1.0 1.15))))

(defun kelsonz/latex-preview-clean-cache (&optional days)
  "Delete cached formula previews untouched for DAYS (default 30).
Org 9.8 没有自动清理机制，缓存会一直增长。"
  (interactive "P")
  (let* ((days (if days (prefix-numeric-value days) 30))
         (cutoff (time-subtract (current-time) (seconds-to-time (* days 86400))))
         (dir (expand-file-name org-preview-latex-image-directory))
         (n 0))
    (when (file-directory-p dir)
      (dolist (f (directory-files dir t "\\`org-ltximg_"))
        (let ((mtime (ignore-errors
                       (file-attribute-modification-time (file-attributes f)))))
          (when (and (file-regular-p f) mtime (time-less-p mtime cutoff))
            (when (ignore-errors (delete-file f) t)
              (setq n (1+ n)))))))
    (message "清理了 %d 个预览缓存（%d 天未使用）" n days)))

(defun kelsonz/latex-preview--prepare (&rest _)
  "渲染前保证 :scale 与当前正文字高成比例（锚点法）。"
  (when (and (display-graphic-p) (boundp 'org-format-latex-options))
    (let ((ch (frame-char-height)))
      (cond
       ((null kelsonz/latex-preview--anchor-scale)
        (setq kelsonz/latex-preview--anchor-scale
              (or (plist-get org-format-latex-options :scale) 1.0)
              kelsonz/latex-preview--anchor-charh ch))
       ((not (equal kelsonz/latex-preview--anchor-charh ch))
        ;; 正文字高变了：按比例跟随（同一显示器上 Retina 放大系数恒定，可线性外推）
        (let ((s1 (* kelsonz/latex-preview--anchor-scale
                     (/ (float ch) kelsonz/latex-preview--anchor-charh))))
          (kelsonz/latex-preview--set-scale s1)
          (kelsonz/latex-preview--save-scale s1)
          (setq kelsonz/latex-preview--anchor-scale s1
                kelsonz/latex-preview--anchor-charh ch)))))))

;; ── text-scale 跟随 ──
;; `text-scale-increase' 改的是 buffer 级 face remapping，`frame-char-height'
;; 不会变，上面的锚点法感知不到；而改 :scale 会让预览缓存 hash 失效、整篇重跑
;; LaTeX。这里直接给 overlay 的 image spec 加 :scale：瞬时生效，不动缓存。
(defun kelsonz/latex-preview--text-scale-factor ()
  "Current buffer's text-scale multiplier."
  (if (and (bound-and-true-p text-scale-mode)
           (not (zerop text-scale-mode-amount)))
      (expt text-scale-mode-step text-scale-mode-amount)
    1.0))

(defun kelsonz/latex-preview--rescale-region (beg end)
  "Apply current text-scale to formula overlays in [BEG END)."
  (let ((factor (kelsonz/latex-preview--text-scale-factor)))
    (dolist (ov (overlays-in beg end))
      (when (eq (overlay-get ov 'org-overlay-type) 'org-latex-overlay)
        (let ((spec (overlay-get ov 'display)))
          (when (and (consp spec) (eq (car spec) 'image))
            ;; image spec 形如 (image :type … )，首元素是占位符不是 plist key
            (overlay-put ov 'display
                         (cons 'image
                               (plist-put (copy-sequence (cdr spec))
                                          :scale factor)))))))))

(defun kelsonz/latex-preview--text-scale-update ()
  "Rescale formula previews after `text-scale-mode' changes."
  (when (derived-mode-p 'org-mode)
    (kelsonz/latex-preview--rescale-region (point-min) (point-max))))

(defun kelsonz/latex-preview--rescale-after-place (fn &rest args)
  "Apply current text-scale to the overlay just placed by FN.
ARGS are (link block-type BEG END …)."
  (apply fn args)
  (when (bound-and-true-p text-scale-mode)
    (kelsonz/latex-preview--rescale-region (nth 2 args) (nth 3 args))))

(add-hook 'text-scale-mode-hook #'kelsonz/latex-preview--text-scale-update)

;; ── 公式预览的并行/批量渲染 ──
;; 实现在 kelsonz-org-preview.el：缺图多时交给多个 emacs --batch 子进程，
;; 每个子进程一次 xelatex + 一次 dvisvgm 渲染一整批（一页一张），
;; 主进程只做 overlay 放置。见该文件头部注释。

;; 压制 org 自带的 “Creating LaTeX previews … done.”，进度由后台模块显示
(defun kelsonz/org-preview-silence-around (fn &optional arg)
  (let ((orig-message (symbol-function 'message)))
    (cl-letf (((symbol-function 'message)
               (lambda (fmt &rest a)
                 (unless (and (stringp fmt)
                              (string-prefix-p "Creating LaTeX previews" fmt))
                   (apply orig-message fmt a)))))
      (funcall fn arg))))

(kelsonz/latex-preview--load-saved)

;; 批量/后台渲染模块（自带 advice，接管 org--latex-preview-region）
(require 'kelsonz-org-preview)

(with-eval-after-load 'org
  (kelsonz/latex-preview--set-scale kelsonz/latex-preview-scale)
  ;; Org 的私有函数会随版本变动：缺了就跳过，别让整个 init 挂掉
  (when (fboundp 'org--latex-preview-region)
    (advice-add 'org--latex-preview-region :before #'kelsonz/latex-preview--prepare))
  (when (fboundp 'org-latex-preview)
    (advice-add 'org-latex-preview :around #'kelsonz/org-preview-silence-around))
  (when (fboundp 'org-place-formula-image)
    (advice-add 'org-place-formula-image :around #'kelsonz/latex-preview--rescale-after-place)))

(provide 'init-latex)
;;; init-latex.el ends here
