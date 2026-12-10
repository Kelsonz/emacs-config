;;; kelsonz-org-mret.el --- 规避 Org 9.8 中 M-RET 的死循环  -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; 现象：嵌套列表里把光标放在「条目正文行」（不是 `1.` 那一行）上按 M-RET，
;; Emacs 会 100% CPU 卡死；C-g 能中断，但正文里从光标到条目末尾的那段
;; 文字已经被吃掉。普通 `emacs -Q` 四行就能复现：
;;
;;     1. abc
;;        1. def
;;        ghi        ← 光标放这一行行尾按 M-RET
;;        jklmn
;;
;; 原因（Org 9.8.7，未打任何配置补丁）：
;;
;;   M-RET → `org-insert-item' → `org-list-insert-item'
;;         → `org-list-write-struct' → `org-list-struct-apply-struct'
;;
;; `org-M-RET-may-split-line' 允许在 item 内分行时，`org-list-insert-item' 会把
;; 「从 point 到条目末尾」的整段文字 `delete-and-extract-region' 出来塞进新
;; 条目。这个删除发生在列表结构算好之后，结构里后面的条目结束位置于是仍然
;; 指向删除前的位置，甚至会越过 `point-max'。接下来
;;
;;     (while (< (point) down) ... (forward-line))
;;
;; 逐行算缩进，而 `forward-line' 在 buffer 末尾不会前进，`(point)' 永远到不了
;; `down'，于是死循环。实测卡住时 `point-max' = 38，结构里算出的 `down' = 46。
;;
;; 上游 2022 年就报过（Org 9.5），2024 年又报（9.7.6），至今没修：
;;   https://list.orgmode.org/v3up5d$oc4$1@ciao.gmane.io/
;;   https://list.orgmode.org/orgmode/87y1681jpd.fsf@localhost/t.atom
;; 邮件里已经指出「需要检查 forward-line 是否返回 0」，但 main 分支还没改。
;;
;; 规避办法：只在「光标在条目正文行」时 let 绑定 `org-M-RET-may-split-line'
;; 为 nil。于是 M-RET 不再搬动正文，只是在该条目之后追加一个同级空条目——
;; 这本来就是 M-RET 的语义（在当前条目后插入），而且不删除任何文字，结构也
;; 不会越过 buffer 末尾。在真正的条目行（`1. xxx'）中间按 M-RET 仍然照旧把
;; 后半段切成新条目，行为完全不变。
;;
;; 等上游修了 `org-list-struct-apply-struct' 的循环，把
;; `kelsonz/org-mret-guard' 置 nil 即可恢复原样。

;;; Code:

(require 'org)

(defgroup kelsonz/org-mret nil
  "规避 Org 在条目正文行上 M-RET 的死循环。"
  :group 'org
  :prefix "kelsonz/org-mret-")

(defcustom kelsonz/org-mret-guard t
  "非 nil 时，M-RET 在条目正文行上不再切分正文。
这是对 Org 9.8 死循环的规避，详见本文件 Commentary。"
  :type 'boolean)

(defun kelsonz/org-mret--in-body-p ()
  "Point 是否在条目内部、但不在条目符号所在行。"
  (and (derived-mode-p 'org-mode)
       (org-in-item-p)
       (not (org-at-item-p))))

(defun kelsonz/org-mret--no-split-in-body (orig &rest args)
  "Call ORIG, disabling item splitting when point is in item body text.
正文行上的切分会让 `org-list-insert-item' 删掉一段正文，并留下一个越过
`point-max' 的列表结构，随后 `org-list-struct-apply-struct' 的
`forward-line' 循环永不结束。"
  (if (and kelsonz/org-mret-guard (kelsonz/org-mret--in-body-p))
      (let ((org-M-RET-may-split-line nil))
        (apply orig args))
    (apply orig args)))

(unless (advice-member-p #'kelsonz/org-mret--no-split-in-body 'org-insert-item)
  (advice-add 'org-insert-item :around #'kelsonz/org-mret--no-split-in-body))

(provide 'kelsonz-org-mret)

;;; kelsonz-org-mret.el ends here
