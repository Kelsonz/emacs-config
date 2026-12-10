;;; kelsonz-doctor.el --- 外部依赖检查  -*- lexical-binding: t; -*-

;;; Commentary:

;; 检查 Emacs 版本、SQLite、外部命令、TeX 宏包和字体，并说明缺失时
;; 哪些功能不可用。只读，不修改任何东西。
;;
;; 交互：M-x kelsonz/doctor
;; 命令行：make doctor（等价于 emacs -Q --batch -l scripts/doctor.el）
;;
;; 启动时会汇总一次「启动必需项」的缺失情况；可用
;; `kelsonz/doctor-warn-on-startup' 关掉。

;;; Code:

(require 'cl-lib)
(require 'seq)
(require 'subr-x)

(defgroup kelsonz/doctor nil
  "外部依赖检查。"
  :group 'convenience
  :prefix "kelsonz/doctor-")

(defcustom kelsonz/doctor-warn-on-startup t
  "非 nil 时，启动后汇总提示缺失的启动必需外部程序。"
  :type 'boolean
  :group 'kelsonz/doctor)

(defconst kelsonz/doctor--commands
  '((:label "ripgrep (rg)" :command "rg"
     :feature "笔记全文搜索（SPC f g）"
     :install "brew install ripgrep" :startup t)
    (:label "xelatex" :command "xelatex"
     :feature "LaTeX 公式预览与导出"
     :install "安装 MacTeX，或 BasicTeX + tlmgr install xetex" :startup t)
    (:label "dvisvgm" :command "dvisvgm"
     :feature "LaTeX 公式预览（SVG）"
     :install "tlmgr install dvisvgm" :startup t)
    (:label "latexmk" :command "latexmk"
     :feature "LaTeX PDF 导出"
     :install "tlmgr install latexmk" :startup nil)
    (:label "macism" :command "macism" :platform darwin
     :feature "输入法随 Evil 状态切换"
     :install "brew install laishulu/homebrew/macism" :startup t)
    (:label "cmake" :command "cmake"
     :feature "vterm 模块编译"
     :install "brew install cmake" :startup nil)
    (:label "libtool" :command "libtool"
     :feature "vterm 模块编译"
     :install "brew install libtool" :startup nil)
    (:label "git" :command "git"
     :feature "Magit"
     :install "安装 Git" :startup nil)
    (:label "zsh" :command "zsh"
     :feature "term 的默认 shell"
     :install "安装 zsh，或改 init-term 里的 shell" :startup nil))
  "外部命令检查表。")

(defconst kelsonz/doctor--fonts
  '(("iMWritingDuo Nerd Font" . "正文等宽")
    ("iMWritingMono Nerd Font Mono" . "doom-modeline 图标")
    ("JetBrains Mono" . "代码 / 表格 / 公式")
    ("Georgia" . "比例字体")
    ("STKaiti" . "中文正文与 Org 标题")
    ("字酷堂匡山楷书 简" . "mode-line 中文")
    ("Gentium Plus" . "Org 标题英文"))
  "字体检查表：(字体族 . 用途)。")

(defconst kelsonz/doctor--tex-files
  '(("ctex.sty" . "中文 PDF 导出（ctex）")
    ("xeCJK.sty" . "公式里的中文（xeCJK）")
    ("amssymb.sty" . "\\mathbb 等数学符号")
    ("FandolSong-Regular.otf" . "ctex 的可移植中文字体"))
  "TeX 宏包 / 字体文件检查表。")

(defun kelsonz/doctor--entry (group label ok feature install &optional startup)
  "构造一条检查结果。"
  (list :group group :label label :ok ok
        :feature feature :install install :startup startup))

(defun kelsonz/doctor--darwin-only-p (spec)
  "SPEC 是否适用于当前平台。"
  (or (not (eq (plist-get spec :platform) 'darwin))
      (eq system-type 'darwin)))

(defun kelsonz/doctor--collect (&optional quick)
  "收集检查结果。
QUICK 为 nil 时额外检查 TeX 宏包和字体。"
  (let (results)
    (push (kelsonz/doctor--entry
           'core (format "Emacs %s" emacs-version)
           (not (version< emacs-version "31.1"))
           "整个配置（要求 Emacs 31.1+）"
           "升级 Emacs 到 31.1 或更高" t)
          results)
    (push (kelsonz/doctor--entry
           'core "SQLite"
           (and (fboundp 'sqlite-available-p) (sqlite-available-p))
           "org-roam 数据库"
           "使用带 SQLite 的 Emacs 构建" t)
          results)
    (dolist (spec kelsonz/doctor--commands)
      (when (kelsonz/doctor--darwin-only-p spec)
        (push (kelsonz/doctor--entry
               'command (plist-get spec :label)
               (and (executable-find (plist-get spec :command)) t)
               (plist-get spec :feature)
               (plist-get spec :install)
               (plist-get spec :startup))
              results)))
    (unless quick
      (let ((kpse (executable-find "kpsewhich")))
        (if (not kpse)
            (push (kelsonz/doctor--entry
                   'tex "TeX 宏包检查" 'unknown
                   "LaTeX 预览 / 导出"
                   "安装 TeX Live 后可用 kpsewhich 检测" nil)
                  results)
          (dolist (cell kelsonz/doctor--tex-files)
            (push (kelsonz/doctor--entry
                   'tex (car cell)
                   (eq 0 (call-process kpse nil nil nil (car cell)))
                   (cdr cell)
                   "用 tlmgr install 安装对应宏包" nil)
                  results)))))
    (unless quick
      (if (not (display-graphic-p))
          (push (kelsonz/doctor--entry
                 'font "字体检查" 'unknown "界面字体"
                 "在图形界面下运行 M-x kelsonz/doctor" nil)
                results)
        (dolist (cell kelsonz/doctor--fonts)
          (push (kelsonz/doctor--entry
                 'font (car cell)
                 (and (find-font (font-spec :family (car cell))) t)
                 (cdr cell)
                 "安装对应字体" nil)
                results))))
    (nreverse results)))

(defun kelsonz/doctor--mark (ok)
  "把 OK 渲染成状态符号。"
  (cond ((eq ok 'unknown) "?")
        (ok "✓")
        (t "✗")))

(defun kelsonz/doctor--group-title (group)
  "返回分组标题。"
  (pcase group
    ('core "核心")
    ('command "外部命令")
    ('tex "TeX 宏包")
    ('font "字体")
    (_ (symbol-name group))))

(defun kelsonz/doctor-report (&optional results)
  "返回环境检查的纯文本报告。"
  (let ((results (or results (kelsonz/doctor--collect))))
    (with-output-to-string
      (princ "kelsonz 配置环境检查\n")
      (princ (format "系统：%s / Emacs %s\n\n"
                     system-configuration emacs-version))
      (dolist (group '(core command tex font))
        (let ((items (seq-filter (lambda (r) (eq (plist-get r :group) group))
                                 results)))
          (when items
            (princ (format "【%s】\n" (kelsonz/doctor--group-title group)))
            (dolist (r items)
              (let ((ok (plist-get r :ok)))
                (princ (format "  %s %-30s %s\n"
                               (kelsonz/doctor--mark ok)
                               (plist-get r :label)
                               (cond ((eq ok 'unknown) "无法检测")
                                     (ok "")
                                     (t (format "缺少 → %s；安装：%s"
                                                (plist-get r :feature)
                                                (plist-get r :install))))))))
            (princ "\n"))))
      (let ((missing (seq-filter (lambda (r) (null (plist-get r :ok))) results)))
        (princ (format "共 %d 项，缺少 %d 项。\n"
                       (length results) (length missing)))
        (when missing
          (princ "缺失项只会禁用对应功能，Emacs 仍可启动。\n"))))))

;;;###autoload
(defun kelsonz/doctor ()
  "检查外部依赖并显示报告。"
  (interactive)
  (let ((buf (get-buffer-create "*kelsonz-doctor*")))
    (with-current-buffer buf
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert (kelsonz/doctor-report))
        (goto-char (point-min)))
      (special-mode))
    (pop-to-buffer buf)))

(defun kelsonz/doctor-batch ()
  "在 batch 模式下打印报告；核心项缺失时退出码为 1。"
  (let ((results (kelsonz/doctor--collect)))
    (princ (kelsonz/doctor-report results))
    (let ((hard (seq-filter
                 (lambda (r) (and (eq (plist-get r :group) 'core)
                                  (null (plist-get r :ok))))
                 results)))
      (kill-emacs (if hard 1 0)))))

(defun kelsonz/doctor--startup-check ()
  "启动时汇总缺失的启动必需项。"
  (when kelsonz/doctor-warn-on-startup
    (let* ((results (kelsonz/doctor--collect t))
           (missing (seq-filter
                     (lambda (r) (and (plist-get r :startup)
                                      (null (plist-get r :ok))))
                     results)))
      (when missing
        (display-warning
         'kelsonz-doctor
         (format "缺少外部程序：%s。相关功能不可用，详见 M-x kelsonz/doctor。"
                 (string-join
                  (mapcar (lambda (r) (plist-get r :label)) missing)
                  "、"))
         :warning)))))

(add-hook 'emacs-startup-hook #'kelsonz/doctor--startup-check)

(provide 'kelsonz-doctor)
;;; kelsonz-doctor.el ends here
