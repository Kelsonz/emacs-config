;;; kelsonz-elpa-sources-test.el --- Tests for the ELPA source picker  -*- lexical-binding: t; -*-

;;; Commentary:
;; Run from the repository root:
;;
;;   emacs -Q --batch -l tests/kelsonz-elpa-sources-test.el
;;
;; 覆盖：源表结构、官方/清华地址、未知源报错、应用后
;; `package-archives' 的取值、以及保存/读取本机选择。

;;; Code:

(require 'ert)
(require 'cl-lib)

(defconst kelsonz/elpa-test-root
  (file-name-directory
   (directory-file-name
    (file-name-directory (or load-file-name buffer-file-name))))
  "Repository root.")

(add-to-list 'load-path (expand-file-name "lisp" kelsonz/elpa-test-root))
(require 'kelsonz-elpa-sources)

(defun kelsonz/elpa-test-melpa-url (archives)
  "从 ARCHIVES 里取 melpa 的地址。"
  (alist-get "melpa" archives nil nil #'equal))

(ert-deftest kelsonz/elpa-sources-are-well-formed ()
  "每个源都有说明，且 gnU / nongnu / melpa 三项都是 https 目录地址。"
  (should (member 'official (kelsonz/elpa-source-keys)))
  (dolist (key (kelsonz/elpa-source-keys))
    (should (kelsonz/elpa-source-label key))
    (let ((archives (kelsonz/elpa-archives-for key)))
      (should (equal (mapcar #'car archives) '("gnu" "nongnu" "melpa")))
      (dolist (pair archives)
        (should (string-prefix-p "https://" (cdr pair)))
        (should (string-suffix-p "/" (cdr pair)))))))

(ert-deftest kelsonz/elpa-official-uses-upstream ()
  "官方源指向 elpa.gnu.org / elpa.nongnu.org / melpa.org。"
  (let ((archives (kelsonz/elpa-archives-for 'official)))
    (should (equal (alist-get "gnu" archives nil nil #'equal)
                   "https://elpa.gnu.org/packages/"))
    (should (equal (alist-get "nongnu" archives nil nil #'equal)
                   "https://elpa.nongnu.org/nongnu/"))
    (should (equal (kelsonz/elpa-test-melpa-url archives)
                   "https://melpa.org/packages/"))))

(ert-deftest kelsonz/elpa-china-mirrors-use-mirror-hosts ()
  "国内镜像都指向各自的镜像域名，而不是 melpa.org。"
  (dolist (key '(tuna ustc nju sjtug tencent aliyun))
    (let ((url (kelsonz/elpa-test-melpa-url
                (kelsonz/elpa-archives-for key))))
      (should (stringp url))
      (should (string-match-p "mirrors\\." url))
      (should-not (string-match-p "melpa\\.org" url)))))

(ert-deftest kelsonz/elpa-unknown-source-signals-error ()
  "未知源给出可读的报错，并列出可选项。"
  (should-error (kelsonz/elpa-archives-for 'no-such-source) :type 'user-error))

(ert-deftest kelsonz/elpa-apply-mirror-sets-package-archives ()
  "应用源后 `package-archives' 立即指向该镜像。"
  (let ((package-archives nil)
        (kelsonz/elpa-mirror 'ustc))
    (kelsonz/elpa-apply-mirror 'nju)
    (should (equal (kelsonz/elpa-test-melpa-url package-archives)
                   "https://mirrors.nju.edu.cn/elpa/melpa/"))
    ;; 不传参时回落到 `kelsonz/elpa-mirror'
    (kelsonz/elpa-apply-mirror)
    (should (equal (kelsonz/elpa-test-melpa-url package-archives)
                   "https://mirrors.ustc.edu.cn/elpa/melpa/"))))

(ert-deftest kelsonz/elpa-apply-returns-independent-copies ()
  "修改返回值不会污染源表，重复应用仍是原始地址。"
  (let ((package-archives nil)
        (copy (kelsonz/elpa-archives-for 'tuna)))
    (setcdr (assoc "gnu" copy) "https://example.com/")
    (kelsonz/elpa-apply-mirror 'tuna)
    (should (equal (alist-get "gnu" package-archives nil nil #'equal)
                   "https://mirrors.tuna.tsinghua.edu.cn/elpa/gnu/"))))

(ert-deftest kelsonz/elpa-save-and-load-roundtrip ()
  "保存的选择能读回来，并覆盖默认值。"
  (let ((kelsonz/elpa-mirror-file (make-temp-file "kelsonz-mirror-" nil ".el"))
        (kelsonz/elpa-mirror 'ustc))
    (unwind-protect
        (progn
          (kelsonz/elpa-save-mirror 'sjtug)
          (setq kelsonz/elpa-mirror 'ustc)
          (kelsonz/elpa-load-saved-mirror)
          (should (eq kelsonz/elpa-mirror 'sjtug)))
      (delete-file kelsonz/elpa-mirror-file))))

(provide 'kelsonz-elpa-sources-test)
;;; kelsonz-elpa-sources-test.el ends here

;;;###autoload
(ert-run-tests-batch-and-exit)
