;;; early-init.el --- marco plano, sin barras ni adornos  -*- lexical-binding: t; -*-

(setq default-frame-alist
      '((menu-bar-lines . 0)
        (tool-bar-lines . 0)
        (vertical-scroll-bars . nil)
        (horizontal-scroll-bars . nil)
        (internal-border-width . 0)
        (background-color . "#161614")
        (foreground-color . "#e9e4d4")
        (font . "Iosevka Nerd Font Mono-12")))

(setq inhibit-startup-screen t
      frame-inhibit-implied-resize t
      use-dialog-box nil)

(provide 'early-init)
;;; early-init.el ends here
