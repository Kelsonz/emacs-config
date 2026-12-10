;;; kelsonz-elpa-sources.el --- 选择 ELPA 源（官方 / 国内镜像） -*- lexical-binding: t; -*-

;;; Commentary:

;; 官方源与国内常用镜像的统一入口：
;;   - `kelsonz/elpa-mirror' 决定 `package-archives' 用哪一组地址；
;;   - `M-x kelsonz/select-package-archive' 交互切换，立即生效，并写入
;;     var/elpa-mirror.el（已在 .gitignore 里），下次启动自动沿用；
;;   - 引导脚本 scripts/bootstrap.el 复用本文件的定义，改源只改一处。
;;
;; 默认是 USTC 镜像（国内网络最省事）；海外网络建议切到 official。

;;; Code:

(require 'package)

(defconst kelsonz/elpa--sources
  '((official
     :label "官方源：elpa.gnu.org / elpa.nongnu.org / melpa.org"
     :archives (("gnu"    . "https://elpa.gnu.org/packages/")
                ("nongnu" . "https://elpa.nongnu.org/nongnu/")
                ("melpa"  . "https://melpa.org/packages/")))
    (tuna
     :label "清华 TUNA：mirrors.tuna.tsinghua.edu.cn"
     :archives (("gnu"    . "https://mirrors.tuna.tsinghua.edu.cn/elpa/gnu/")
                ("nongnu" . "https://mirrors.tuna.tsinghua.edu.cn/elpa/nongnu/")
                ("melpa"  . "https://mirrors.tuna.tsinghua.edu.cn/elpa/melpa/")))
    (ustc
     :label "中科大 USTC：mirrors.ustc.edu.cn"
     :archives (("gnu"    . "https://mirrors.ustc.edu.cn/elpa/gnu/")
                ("nongnu" . "https://mirrors.ustc.edu.cn/elpa/nongnu/")
                ("melpa"  . "https://mirrors.ustc.edu.cn/elpa/melpa/")))
    (nju
     :label "南京大学 NJU：mirrors.nju.edu.cn"
     :archives (("gnu"    . "https://mirrors.nju.edu.cn/elpa/gnu/")
                ("nongnu" . "https://mirrors.nju.edu.cn/elpa/nongnu/")
                ("melpa"  . "https://mirrors.nju.edu.cn/elpa/melpa/")))
    (sjtug
     :label "上海交大 SJTUG：mirrors.sjtug.sjtu.edu.cn"
     :archives (("gnu"    . "https://mirrors.sjtug.sjtu.edu.cn/emacs-elpa/gnu/")
                ("nongnu" . "https://mirrors.sjtug.sjtu.edu.cn/emacs-elpa/nongnu/")
                ("melpa"  . "https://mirrors.sjtug.sjtu.edu.cn/emacs-elpa/melpa/")))
    (tencent
     :label "腾讯云：mirrors.cloud.tencent.com"
     :archives (("gnu"    . "https://mirrors.cloud.tencent.com/elpa/gnu/")
                ("nongnu" . "https://mirrors.cloud.tencent.com/elpa/nongnu/")
                ("melpa"  . "https://mirrors.cloud.tencent.com/elpa/melpa/")))
    (aliyun
     :label "阿里云：mirrors.aliyun.com"
     :archives (("gnu"    . "https://mirrors.aliyun.com/elpa/gnu/")
                ("nongnu" . "https://mirrors.aliyun.com/elpa/nongnu/")
                ("melpa"  . "https://mirrors.aliyun.com/elpa/melpa/"))))
  "可选的 ELPA 源，每项为 (KEY :label 说明 :archives 地址表)。")

(defvar kelsonz/elpa-mirror-file
  (expand-file-name "var/elpa-mirror.el" user-emacs-directory)
  "保存所选 ELPA 源的文件（位于 var/，不纳入版本管理）。")

(defcustom kelsonz/elpa-mirror 'ustc
  "默认 ELPA 源，见 `kelsonz/elpa--sources'。
用 `M-x kelsonz/select-package-archive' 切换后会写入
`kelsonz/elpa-mirror-file'，下次启动自动沿用。"
  :type '(choice (const official) (const tuna) (const ustc) (const nju)
                 (const sjtug) (const tencent) (const aliyun))
  :group 'kelsonz)

(defun kelsonz/elpa-source-keys ()
  "返回所有可选 ELPA 源的 key。"
  (mapcar #'car kelsonz/elpa--sources))

(defun kelsonz/elpa-source-label (key)
  "返回 KEY 对应的中文说明；KEY 不存在时返回 nil。"
  (plist-get (alist-get key kelsonz/elpa--sources) :label))

(defun kelsonz/elpa-archives-for (key)
  "返回 KEY 对应的 `package-archives' 值。
未知的 KEY 会报 `user-error'，并列出可选项。"
  (let ((archives (plist-get (alist-get key kelsonz/elpa--sources) :archives)))
    (unless archives
      (user-error "未知的 ELPA 源：%s（可选：%s）"
                  key
                  (mapconcat #'symbol-name (kelsonz/elpa-source-keys) " ")))
    (copy-tree archives)))

(defun kelsonz/elpa-apply-mirror (&optional key)
  "把 `package-archives' 切到 KEY（默认为 `kelsonz/elpa-mirror'）。"
  (interactive)
  (let ((source-key (or key kelsonz/elpa-mirror)))
    (setq package-archives (kelsonz/elpa-archives-for source-key))
    (when (called-interactively-p 'interactive)
      (message "ELPA 源：%s" (kelsonz/elpa-source-label source-key)))
    package-archives))

(defun kelsonz/elpa-load-saved-mirror ()
  "若 `kelsonz/elpa-mirror-file' 存在，读取其中保存的源。
文件损坏或源名已不存在时忽略，沿用默认值。"
  (when (file-readable-p kelsonz/elpa-mirror-file)
    (ignore-errors (load kelsonz/elpa-mirror-file nil t))
    (unless (alist-get kelsonz/elpa-mirror kelsonz/elpa--sources)
      (setq kelsonz/elpa-mirror 'ustc))))

(defun kelsonz/elpa-save-mirror (key)
  "把 KEY 写入 `kelsonz/elpa-mirror-file'，供下次启动读取。"
  (let ((dir (file-name-directory kelsonz/elpa-mirror-file)))
    (unless (file-directory-p dir)
      (make-directory dir t))
    (with-temp-file kelsonz/elpa-mirror-file
      (insert ";;; -*- lexical-binding: t; -*-\n"
              ";; 由 `kelsonz/select-package-archive' 写入，勿手改。\n"
              (format "(setq kelsonz/elpa-mirror '%s)\n" key))))
  key)

(defun kelsonz/select-package-archive ()
  "交互选择 ELPA 源，立即生效并写入本机配置文件。
可选官方源，以及清华 TUNA、中科大 USTC、南京大学 NJU、
上海交大 SJTUG、腾讯云、阿里云等国内镜像。"
  (interactive)
  (let* ((choices (mapcar (lambda (key)
                            (cons (kelsonz/elpa-source-label key) key))
                          (kelsonz/elpa-source-keys)))
         (label (completing-read "ELPA 源: " choices nil t))
         (key (cdr (assoc label choices))))
    (setq kelsonz/elpa-mirror key)
    (kelsonz/elpa-apply-mirror key)
    (kelsonz/elpa-save-mirror key)
    (message "ELPA 源已切换为 %s，并保存到 %s"
             (kelsonz/elpa-source-label key)
             kelsonz/elpa-mirror-file)
    (when (y-or-n-p "从新源刷新包索引？")
      (package-refresh-contents)
      (message "包索引已刷新（%s）。" (kelsonz/elpa-source-label key)))
    key))

(provide 'kelsonz-elpa-sources)
;;; kelsonz-elpa-sources.el ends here
