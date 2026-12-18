;;; tayama-theme.el --- tema monocromático oscuro (tinta + crema)  -*- lexical-binding: t; -*-

(deftheme tayama "Monocromático oscuro, plano, sin cajas ni relieve.")

(let ((bg     "#161614")
      (bg-alt "#1e1e1b")
      (bg-hi  "#2a2a26")
      (line   "#4a4943")
      (fg-dim "#8e8b80")
      (fg     "#e9e4d4")
      (fg-hi  "#f5f1e4")
      (red    "#c9695c")
      (green  "#8c9a76")
      (yellow "#c4b184")
      (blue   "#7f929e")
      (magenta "#9c8797")
      (cyan   "#7f9c98"))

  (custom-theme-set-faces
   'tayama
   `(default ((t (:background ,bg :foreground ,fg))))
   `(cursor ((t (:background ,fg))))
   `(fringe ((t (:background ,bg :foreground ,fg-dim))))
   `(region ((t (:background ,fg :foreground ,bg :extend t))))
   `(highlight ((t (:background ,bg-hi))))
   `(hl-line ((t (:background ,bg-alt :extend t))))
   `(shadow ((t (:foreground ,fg-dim))))
   `(secondary-selection ((t (:background ,bg-hi))))
   `(vertical-border ((t (:foreground ,line))))
   `(window-divider ((t (:foreground ,line))))
   `(window-divider-first-pixel ((t (:foreground ,line))))
   `(window-divider-last-pixel ((t (:foreground ,line))))
   `(minibuffer-prompt ((t (:foreground ,fg-hi :weight bold))))
   `(link ((t (:foreground ,fg-hi :underline t))))
   `(link-visited ((t (:foreground ,fg-dim :underline t))))
   `(match ((t (:background ,fg :foreground ,bg))))
   `(escape-glyph ((t (:foreground ,fg-dim))))
   `(trailing-whitespace ((t (:background ,line))))

   ;; Mode-line / header-line / tabs: planos, sin caja
   `(mode-line ((t (:background ,bg-alt :foreground ,fg :box nil :overline ,line))))
   `(mode-line-inactive ((t (:background ,bg :foreground ,fg-dim :box nil :overline ,line))))
   `(mode-line-buffer-id ((t (:foreground ,fg-hi :weight bold))))
   `(mode-line-emphasis ((t (:foreground ,fg-hi :weight bold))))
   `(mode-line-highlight ((t (:background ,bg-hi :box nil))))
   `(header-line ((t (:background ,bg-alt :foreground ,fg :box nil))))
   `(tab-bar ((t (:background ,bg :foreground ,fg-dim :box nil))))
   `(tab-bar-tab ((t (:background ,fg :foreground ,bg :box nil))))
   `(tab-bar-tab-inactive ((t (:background ,bg-alt :foreground ,fg-dim :box nil))))
   `(tab-line ((t (:background ,bg :foreground ,fg-dim :box nil))))

   ;; Números de línea
   `(line-number ((t (:background ,bg :foreground ,line))))
   `(line-number-current-line ((t (:background ,bg-alt :foreground ,fg-hi))))

   ;; Búsqueda y paréntesis
   `(isearch ((t (:background ,fg :foreground ,bg :weight bold))))
   `(isearch-fail ((t (:background ,red :foreground ,bg))))
   `(lazy-highlight ((t (:background ,line :foreground ,fg-hi))))
   `(show-paren-match ((t (:background ,fg :foreground ,bg :weight bold))))
   `(show-paren-mismatch ((t (:background ,red :foreground ,bg))))

   ;; Mensajes de estado
   `(error ((t (:foreground ,red :weight bold))))
   `(warning ((t (:foreground ,yellow :weight bold))))
   `(success ((t (:foreground ,green :weight bold))))

   ;; Font-lock: casi monocromo, jerarquía por peso/cursiva
   `(font-lock-keyword-face ((t (:foreground ,fg-hi :weight bold))))
   `(font-lock-function-name-face ((t (:foreground ,fg-hi))))
   `(font-lock-variable-name-face ((t (:foreground ,fg))))
   `(font-lock-type-face ((t (:foreground ,fg :slant italic))))
   `(font-lock-builtin-face ((t (:foreground ,fg-hi :slant italic))))
   `(font-lock-constant-face ((t (:foreground ,cyan))))
   `(font-lock-string-face ((t (:foreground ,yellow))))
   `(font-lock-comment-face ((t (:foreground ,fg-dim :slant italic))))
   `(font-lock-comment-delimiter-face ((t (:foreground ,line :slant italic))))
   `(font-lock-doc-face ((t (:foreground ,fg-dim :slant italic))))
   `(font-lock-preprocessor-face ((t (:foreground ,fg-dim))))
   `(font-lock-warning-face ((t (:foreground ,red :weight bold))))
   `(font-lock-negation-char-face ((t (:foreground ,red))))
   `(font-lock-regexp-grouping-construct ((t (:foreground ,magenta))))
   `(font-lock-regexp-grouping-backslash ((t (:foreground ,blue))))

   ;; Completado / minibuffer
   `(completions-common-part ((t (:foreground ,fg-hi :weight bold))))
   `(completions-first-difference ((t (:foreground ,fg))))
   `(completions-annotations ((t (:foreground ,fg-dim))))

   ;; Dired
   `(dired-directory ((t (:foreground ,fg-hi :weight bold))))
   `(dired-header ((t (:foreground ,fg-hi :weight bold))))
   `(dired-symlink ((t (:foreground ,cyan))))
   `(dired-marked ((t (:foreground ,yellow :weight bold))))

   ;; Org (agenda y notas)
   `(org-level-1 ((t (:foreground ,fg-hi :weight bold :height 1.2))))
   `(org-level-2 ((t (:foreground ,fg-hi :weight bold :height 1.1))))
   `(org-level-3 ((t (:foreground ,fg :weight bold))))
   `(org-level-4 ((t (:foreground ,fg :slant italic))))
   `(org-level-5 ((t (:foreground ,fg-dim))))
   `(org-level-6 ((t (:foreground ,fg-dim))))
   `(org-level-7 ((t (:foreground ,fg-dim))))
   `(org-level-8 ((t (:foreground ,fg-dim))))
   `(org-todo ((t (:foreground ,red :weight bold))))
   `(org-done ((t (:foreground ,green :weight bold))))
   `(org-date ((t (:foreground ,cyan :underline t))))
   `(org-link ((t (:foreground ,fg-hi :underline t))))
   `(org-code ((t (:foreground ,yellow))))
   `(org-verbatim ((t (:foreground ,cyan))))
   `(org-block ((t (:background ,bg-alt :extend t))))
   `(org-block-begin-line ((t (:foreground ,fg-dim :background ,bg-alt :extend t))))
   `(org-block-end-line ((t (:foreground ,fg-dim :background ,bg-alt :extend t))))
   `(org-table ((t (:foreground ,fg))))
   `(org-meta-line ((t (:foreground ,fg-dim))))
   `(org-document-title ((t (:foreground ,fg-hi :weight bold :height 1.3))))
   `(org-agenda-date ((t (:foreground ,fg-hi :weight bold))))
   `(org-agenda-date-today ((t (:foreground ,bg :background ,fg :weight bold))))
   `(org-scheduled ((t (:foreground ,fg))))
   `(org-scheduled-today ((t (:foreground ,fg-hi :weight bold))))
   `(org-upcoming-deadline ((t (:foreground ,yellow))))

   ;; Diffs y Magit
   `(diff-added ((t (:foreground ,green))))
   `(diff-removed ((t (:foreground ,red))))
   `(diff-changed ((t (:foreground ,yellow))))
   `(magit-section-heading ((t (:foreground ,fg-hi :weight bold))))
   `(magit-section-highlight ((t (:background ,bg-alt))))
   `(magit-branch-local ((t (:foreground ,cyan))))
   `(magit-branch-remote ((t (:foreground ,green))))))

;; Que `load-theme' encuentre el archivo aunque se cargue desde otra ruta
(when load-file-name
  (add-to-list 'custom-theme-load-path
               (file-name-as-directory (file-name-directory load-file-name))))

(provide-theme 'tayama)
;;; tayama-theme.el ends here
