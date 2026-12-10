;;; kelsonz-auto-save.el --- 空闲时自动保存文件  -*- lexical-binding: t; -*-

;;; Commentary:

;; 和 Emacs 自带的 auto-save 不同：自带机制写的是 `#file#` 临时文件，
;; 这里在空闲一小段时间后直接把修改过的 buffer 写回原文件，避免崩溃或
;; 误关 Emacs 丢掉未保存的改动。
;;
;; 用法：
;;
;;   (require 'kelsonz-auto-save)
;;   (setq kelsonz/auto-save-silent t)
;;   (kelsonz/auto-save-enable)
;;
;; 只处理有文件名、已修改、非只读、非 TRAMP 的 buffer；可以通过
;; `kelsonz/auto-save-disable-predicates' 再排除（谓词在当前 buffer 里求值）。

;;; Code:

(require 'cl-lib)
(require 'subr-x)

(defgroup kelsonz/auto-save nil
  "空闲时自动保存文件。"
  :group 'convenience
  :prefix "kelsonz/auto-save-")

(defcustom kelsonz/auto-save-idle 1.0
  "空闲多少秒后触发一次自动保存。"
  :type 'number
  :group 'kelsonz/auto-save)

(defcustom kelsonz/auto-save-silent t
  "非 nil 时保存时不显示 “Wrote …” 之类的消息。"
  :type 'boolean
  :group 'kelsonz/auto-save)

(defcustom kelsonz/auto-save-delete-trailing-whitespace nil
  "非 nil 时，保存前先删除行尾空白。
光标所在的那一行会跳过：那是正在输入的行，把它的行尾空格删掉会让
刚敲下的空格凭空消失。"
  :type 'boolean
  :group 'kelsonz/auto-save)

(defcustom kelsonz/auto-save-disable-predicates nil
  "一组谓词函数；任一在当前 buffer 返回非 nil 时跳过该 buffer。"
  :type '(repeat function)
  :group 'kelsonz/auto-save)

(defvar kelsonz/auto-save--timer nil
  "自动保存使用的 idle timer。")

(defun kelsonz/auto-save--eligible-p ()
  "当前 buffer 是否应该自动保存。"
  (and (buffer-file-name)
       (buffer-modified-p)
       (not buffer-read-only)
       (not (minibufferp))
       (not (file-remote-p (buffer-file-name)))
       (cl-notany (lambda (pred) (ignore-errors (funcall pred)))
                  kelsonz/auto-save-disable-predicates)))

(defun kelsonz/auto-save--delete-trailing-whitespace ()
  "删除各行行尾空白，但跳过光标所在行。
光标所在行是正在输入的那行，不能动；否则你刚敲下的行尾空格会在
空闲保存时凭空消失（和 `delete-trailing-whitespace' 全 buffer 处理的
区别就在这里）。"
  (let ((line-begin (line-beginning-position))
        (line-end (line-end-position)))
    (save-excursion
      ;; 光标行之前的部分（含上一行的行尾）
      (when (< (point-min) line-begin)
        (save-restriction
          (narrow-to-region (point-min) (1- line-begin))
          (delete-trailing-whitespace)))
      ;; 光标行之后的部分，从下一行开头算起，整行跳过
      (when (< line-end (point-max))
        (save-restriction
          (narrow-to-region (1+ line-end) (point-max))
          (delete-trailing-whitespace))))))

(defun kelsonz/auto-save--save-one ()
  "保存当前 buffer（若符合条件）。"
  (when (kelsonz/auto-save--eligible-p)
    (when kelsonz/auto-save-delete-trailing-whitespace
      (ignore-errors (kelsonz/auto-save--delete-trailing-whitespace)))
    (let ((save-silently kelsonz/auto-save-silent))
      (condition-case err
          (save-buffer)
        (error
         (message "自动保存 %s 失败：%s"
                  (buffer-name) (error-message-string err)))))))

(defun kelsonz/auto-save--tick ()
  "idle timer 回调：保存所有符合条件的 buffer。"
  (unless (or (active-minibuffer-window) (input-pending-p))
    (dolist (buf (buffer-list))
      (when (buffer-live-p buf)
        (with-current-buffer buf
          (kelsonz/auto-save--save-one))))))

;;;###autoload
(defun kelsonz/auto-save-enable ()
  "启用空闲自动保存。"
  (interactive)
  (kelsonz/auto-save-disable)
  (setq kelsonz/auto-save--timer
        (run-with-idle-timer kelsonz/auto-save-idle t #'kelsonz/auto-save--tick))
  kelsonz/auto-save--timer)

(defun kelsonz/auto-save-disable ()
  "关闭空闲自动保存。"
  (interactive)
  (when (timerp kelsonz/auto-save--timer)
    (cancel-timer kelsonz/auto-save--timer))
  (setq kelsonz/auto-save--timer nil))

(defun kelsonz/auto-save-enabled-p ()
  "空闲自动保存是否已启用。"
  (timerp kelsonz/auto-save--timer))

(provide 'kelsonz-auto-save)
;;; kelsonz-auto-save.el ends here
