;;; init.el --- configuración mínima con el tema Tayama  -*- lexical-binding: t; -*-

;; Si ya tienes un init.el propio, deja solo estas líneas en el tuyo.
(add-to-list 'custom-theme-load-path
             (file-name-directory (or load-file-name buffer-file-name)))
(load-theme 'tayama t)

;; UI plana y minimalista
(menu-bar-mode -1)
(when (fboundp 'tool-bar-mode) (tool-bar-mode -1))
(when (fboundp 'scroll-bar-mode) (scroll-bar-mode -1))
(fringe-mode 0)
(blink-cursor-mode -1)
(setq-default cursor-type 'box
              indicate-empty-lines nil
              cursor-in-non-selected-windows nil)
(setq ring-bell-function #'ignore
      use-short-answers t
      display-line-numbers-type 'relative)

(global-hl-line-mode 1)
(column-number-mode 1)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)

;; Mode-line sin caja ni relieve
(set-face-attribute 'mode-line nil :box nil)
(set-face-attribute 'mode-line-inactive nil :box nil)

(provide 'init)
;;; init.el ends here
