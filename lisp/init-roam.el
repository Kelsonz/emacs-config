;;; init-roam.el --- Org-roam configuration  -*- lexical-binding: t; -*-

;;; Commentary:

;;; Code:

;; 这两个路径在启动时就要能算出来（打开今日日记要用），所以先放在
;; 顶层，不依赖 org-roam 是否已经加载。org-roam 自己的 defcustom
;; 会保留这里的值。
(setq org-roam-directory (file-truename
                         (expand-file-name "roam" kelsonz/notes-directory))
      org-roam-dailies-directory "journal/")

;; Capture 分类表：键 / 目录 / 显示名。增删分类只改这里。
(defvar my/roam-categories
  '(("c" "cpp"     "C++")
    ("p" "python"  "Python")
    ("a" "algo"    "算法与数据结构")
    ("s" "sys"     "计算机系统")
    ("t" "tool"    "工具链")
    ("m" "math"    "数学")
    ("i" "ai"      "AI")
    ("l" "life"    "生活")
    ("w" "meta"    "元工作流")
    ("d" "default" "收件箱"))
  "org-roam capture 分类表。")

(defun my/roam-capture-templates ()
  "由 `my/roam-categories' 生成 org-roam capture 模板。
default 作为收件箱不写 filetags，其余分类自动打上同名的 tag。"
  (mapcar
   (lambda (cat)
     (let ((key   (nth 0 cat))
           (dir   (nth 1 cat))
           (label (nth 2 cat)))
       (list key label 'plain "%?"
             :if-new (list 'file+head
                           (format "%s/%%<%%Y%%m%%d%%H%%M%%S>-${slug}.org" dir)
                           (if (equal dir "default")
                               "#+title: ${title}\n"
                             (format "#+title: ${title}\n#+filetags: :%s:\n" dir)))
             :unnarrowed t)))
   my/roam-categories))

(use-package org-roam
  :ensure t
  :after org
  :commands (org-roam-tag-add)
  :custom
  (org-roam-capture-default-template "d")

  :config
  (setq org-roam-capture-templates (my/roam-capture-templates))
  (setq org-roam-dailies-capture-templates
  '(("d" "default" entry "* 〔%<%I:%M %p>〕 %?"
     :if-new (file+head "%<%Y-%m-%d>.org" "#+title: %<%Y-%m-%d>\n"))))

  ;; 候选行的显示（分类色标、内联 tags、右对齐时间、点状引导线）
  ;; 由 kelsonz-roam-picker.el 接手，不再用字符串模板。
  ;; 分类 = 笔记文件所在的目录名，见 kelsonz-roam-picker.el。
  :bind
  (("C-c n l" . org-roam-buffer-toggle)
   ("C-c n f" . org-roam-node-find)
   ("C-c n i" . org-roam-node-insert)
   ("C-c n I" . org-roam-node-insert-immediate)
   ("C-c n j" . org-roam-dailies-capture-today)
   ("C-c n v" . org-roam-dailies-goto-today)
   ("C-c n g" . org-roam-dailies-goto-date))

  :config
  (require 'org-roam-dailies)
  ;; 笔记目录不存在时（例如刚 clone 配置还没改路径）不要报错
  (when (file-directory-p org-roam-directory)
    (org-roam-db-autosync-mode)))

(use-package consult-org-roam
  :after org-roam
  :init
  (require 'consult-org-roam)
  ;; 搜索时包含内容（不仅仅是标题）
  (setq consult-org-roam-search-sort 'default))

;; roamimg: 链接缩写 —— 展开为 roam 图片目录绝对路径（跨机器用户名无关）
(with-eval-after-load 'org
  (add-to-list 'org-link-abbrev-alist
               (cons "roamimg"
                     (expand-file-name "roam/img/" kelsonz/notes-directory))))

;; 快速生成 node，不显示 buffer
(defun org-roam-node-insert-immediate (arg &rest args)
  (interactive "P")
  (let ((args (cons arg args))
        (org-roam-capture-templates (list (append (car org-roam-capture-templates)
                                                  '(:immediate-finish t)))))
    (apply #'org-roam-node-insert args)))

;; SPC ff 的候选列表样式：分类色标 / 内联 tags / 右对齐时间 / 点状引导线。
;; 定义 kelsonz/roam-find 命令、org-roam-node-type 分类方法，并接管
;; org-roam-node-display-template。放在最后 require，确保 org-roam 的
;; :config（capture 模板等）先完成。
(require 'kelsonz-roam-picker)

;; 今日日记入口 + daily note header-line 的全局 task 统计。
(require 'kelsonz-org-today)

;; clock-in：header-line 时钟显示 + 今日日记标题联动。
;; 延后到 org 加载后再加载：kelsonz-org-clock 依赖 org-clock/org-id，
;; 不能在这里把整个 org 拉起来。
(with-eval-after-load 'org
  (require 'kelsonz-org-clock))

(provide 'init-roam)
;;; init-roam.el ends here
