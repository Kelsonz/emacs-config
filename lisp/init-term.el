;;; init-term.el --- Terminal settings  -*- lexical-binding: t; -*-

;;; Commentary:

;;; Code:

(use-package term
  :ensure nil
  :commands term
  :config
  (setq explicit-shell-file-name (or (executable-find "zsh") shell-file-name))
  (setq term-prompt-regexp "^[^#$%>\n]*[#$%>] *"))

(use-package eterm-256color
  :hook (term-mode . eterm-256color-mode))

(use-package vterm
  :commands vterm
  :config
  (setq vterm-max-scrollback 10000))

;; 空闲自动保存：直接写回原文件（不是 Emacs 自带的 #file# 临时文件）
(require 'kelsonz-auto-save)
(setq kelsonz/auto-save-silent t
      kelsonz/auto-save-delete-trailing-whitespace t
      kelsonz/auto-save-disable-predicates
      (list (lambda ()
              (and (buffer-file-name)
                   (string-suffix-p ".gpg" (buffer-file-name) t)))))
(kelsonz/auto-save-enable)

(provide 'init-term)
;;; init-term.el ends here
