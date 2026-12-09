;;; kelsonz-org-mret-test.el --- Tests for the M-RET hang guard  -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; Run from the repository root:
;;
;;   emacs -Q --batch -l tests/kelsonz-org-mret-test.el
;;
;; 覆盖：条目正文行上不再切分正文（死循环的根因）、正文与子列表不被搬动、
;; 条目行上的正常切分完全不变、guard 关掉后恢复 Org 原行为。

;;; Code:

(require 'ert)

(defconst kelsonz/test-root
  (file-name-directory
   (directory-file-name
    (file-name-directory (or load-file-name buffer-file-name))))
  "Repository root.")

(add-to-list 'load-path (expand-file-name "lisp" kelsonz/test-root))

(require 'org)
(require 'kelsonz-org-mret)

(defun kelsonz/test-mret (text anchor &optional guard)
  "Insert TEXT in a temp Org buffer, press M-RET right after ANCHOR.
Return the resulting buffer string.  GUARD is `off' to disable
`kelsonz/org-mret-guard' for the duration."
  (with-temp-buffer
    (insert text)
    (org-mode)
    (goto-char (point-min))
    (search-forward anchor)
    (let ((kelsonz/org-mret-guard (not (eq guard 'off))))
      (org-meta-return))
    (buffer-string)))

;;; ── 正文行：不切分、不搬动 ──────────────────────────────────

(ert-deftest kelsonz/org-mret-body-line-keeps-text ()
  "嵌套列表正文中段按 M-RET：只追加新条目，正文一个字都不少。
这就是以前会 100% CPU 卡死的那种形状。"
  (should (equal (kelsonz/test-mret "1. abc\n   1. def\n   ghi\n   jklmn\n" "ghi")
                 "1. abc\n   1. def\n   ghi\n   jklmn\n2. \n")))

(ert-deftest kelsonz/org-mret-body-before-sublist ()
  "正文行在子列表之前时，子列表留在原条目下，新条目追加在列表末尾。"
  (should (equal (kelsonz/test-mret "1. abc\n   ghi\n   1. def\n" "ghi")
                 "1. abc\n   ghi\n   1. def\n2. \n")))

(ert-deftest kelsonz/org-mret-unordered-body-line ()
  "无序列表、带复选框的列表同样只追加同级条目。"
  (should (equal (kelsonz/test-mret "- abc\n  - def\n  ghi\n  jklmn\n" "ghi")
                 "- abc\n  - def\n  ghi\n  jklmn\n- \n"))
  (should (equal (kelsonz/test-mret "- [ ] abc\n  1. def\n  ghi\n  jklmn\n" "ghi")
                 "- [ ] abc\n  1. def\n  ghi\n  jklmn\n- \n")))

(ert-deftest kelsonz/org-mret-body-line-disables-split ()
  "正文行上调用 `org-insert-item' 时，`org-M-RET-may-split-line' 被绑成 nil。"
  (let ((captured 'unset)
        (org-M-RET-may-split-line t))
    (catch 'done
      (cl-letf (((symbol-function 'org-list-insert-item)
                 (lambda (&rest _)
                   (setq captured org-M-RET-may-split-line)
                   (throw 'done nil))))
        (kelsonz/test-mret "1. abc\n   ghi\n   1. def\n" "ghi")))
    (should (eq captured nil))))

;;; ── 条目行：行为必须和原版一致 ──────────────────────────────

(ert-deftest kelsonz/org-mret-item-line-still-splits ()
  "在条目行中间按 M-RET 仍然把后半段切成新条目。"
  (let ((text "1. abcd\n2. efgh\n"))
    (should (string-match-p "2\\. cd"
                            (kelsonz/test-mret text "ab")))
    (should (equal (kelsonz/test-mret text "ab")
                   (kelsonz/test-mret text "ab" 'off)))))

(ert-deftest kelsonz/org-mret-item-line-bullet-end ()
  "在条目行行尾按 M-RET 也与原版一致（追加空条目并顺延编号）。"
  (let ((text "1. abcd\n2. efgh\n"))
    (should (equal (kelsonz/test-mret text "abcd")
                   (kelsonz/test-mret text "abcd" 'off)))))

;;; ── guard 可关闭 ────────────────────────────────────────────

(ert-deftest kelsonz/org-mret-guard-can-be-disabled ()
  "guard 关掉后恢复 Org 原行为：正文行也会被切分（子列表跟着搬家）。"
  (let ((text "1. abc\n   ghi\n   1. def\n"))
    (should (equal (kelsonz/test-mret text "ghi" 'off)
                   "1. abc\n   ghi\n2. \n   1. def\n"))
    (should-not (equal (kelsonz/test-mret text "ghi" 'off)
                       (kelsonz/test-mret text "ghi")))))

(provide 'kelsonz-org-mret-test)

;;;###autoload
(ert-run-tests-batch-and-exit)

;;; kelsonz-org-mret-test.el ends here
