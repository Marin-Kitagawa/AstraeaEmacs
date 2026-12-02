;;; astraea-org.el --- scimax-grade org: notes, citations, LaTeX, notebooks -*- lexical-binding: t; -*-
;;
;; The scimax layer: everything needed for scientific computing and
;; publishing inside org-mode.
;;   scimax notebooks / ob-ipython → jupyter + org-babel
;;   scimax citations             → citar + biblio (org-cite native)
;;   scimax LaTeX                 → cdlatex + auctex + org-latex preview
;;   scimax org enhancements      → org-modern, org-appear, valign, ox-pandoc
;;   roam-style zettelkasten      → org-roam (optional, heavy: defers)

;; ── Org base ─────────────────────────────────────────────────────────────
;; Emacs 30+ ships a recent built-in Org — installing a second Org via a
;; package manager triggers repeating "Org version mismatch" warnings.
;; We therefore do NOT queue `org' as an elpaca order; just configure it.
(make-directory (expand-file-name "org/agenda/" astraea-user-directory) t)
(with-eval-after-load 'org
  (setq org-ellipsis " ▾"
        org-hide-emphasis-markers t        ; with org-appear, they come back on cursor
        org-src-fontify-natively t
        org-src-tab-acts-natively t
        org-edit-src-content-indentation 0
        org-confirm-babel-evaluate nil     ; trust your own notebooks
        org-agenda-files (list (expand-file-name "org/agenda/" astraea-user-directory))
        org-latex-compiler "xelatex"
        org-preview-latex-default-process 'dvisvgm))

;; ── Modern looks ────────────────────────────────────────────────────────
(elpaca org-modern
  (add-hook 'org-mode-hook #'org-modern-mode))
(elpaca org-appear
  (add-hook 'org-mode-hook #'org-appear-mode))
(elpaca valign
  (add-hook 'org-mode-hook #'valign-mode))

;; ── Literate notebooks (ob-ipython / scimax equivalent) ────────────────
;; Declare the babel languages without loading every backend at startup.
;; Org requires ob-LANG on demand the first time a block of that language
;; is executed, so `jupyter' (and its zmq/websocket stack) no longer costs
;; a second of boot time.  The package still needs an order so that it is
;; installed and on `load-path' when that first block runs.
(elpaca jupyter)
(setq org-babel-load-languages
      '((python . t) (jupyter . t) (emacs-lisp . t) (shell . t) (sql . t)))
(setq org-babel-default-header-args:jupyter-python
      '((:session . "py") (:kernel . "python3") (:async . "yes")))

;; ── Citations: citar (scimax bibliography stack) ───────────────────────
(elpaca citar
  (setq citar-bibliography '("~/Zotero/library.bib")
        citar-library-paths '("~/Zotero/storage/")
        citar-notes-paths '("~/org/notes/")
        org-cite-global-bibliography (list "~/Zotero/library.bib")
        citar-at-point-function 'citar-dwim))
(elpaca citar-org-roam)
(elpaca biblio)                       ; crossref/arxiv/pubmed search

;; ── LaTeX editing (scimax/CDLaTeX) ─────────────────────────────────────
(elpaca cdlatex
  (add-hook 'org-mode-hook #'turn-on-org-cdlatex))
(elpaca auctex
  (setq TeX-auto-save t
        TeX-parse-self t
        TeX-save-query nil))

;; ── Org roam (optional zettelkasten) ───────────────────────────────────
;; The roam database and capture templates are only needed once you
;; actually open roam.  Keep the directory variable eager (it is cheap) and
;; load the rest on first use; the autoloaded commands still work.
(elpaca org-roam
  (setq org-roam-directory (expand-file-name "org/roam/" astraea-user-directory))
  (make-directory org-roam-directory t)
  (with-eval-after-load 'org-roam
    (setq org-roam-completion-everywhere t
          org-roam-capture-templates
          '(("d" "default" plain
             "%?"
             :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org" "#+title: ${title}\n")
             :unnarrowed t)))
    (org-roam-db-autosync-mode 1)))

;; ── Export & publishing ────────────────────────────────────────────────
(elpaca ox-pandoc)                    ; every output format pandoc supports
(elpaca htmlize)                      ; syntax-colored code in exports
(elpaca ox-hugo)                      ; static-site publishing

;; ── Org keybinds (leader) ──────────────────────────────────────────────
(defun astraea//org-keybinds ()
  (astraea/leader-def
   "n r" #'org-roam-node-find          ; notes
   "n R" #'org-roam-buffer-toggle
   "n c" #'citar-open                  ; citations
   "n a" #'org-agenda
   "n t" #'org-todo-list
   "n n" #'org-capture
   "n p" #'org-jupyter-start           ; notebook session
   "n x" #'org-export-dispatch))

(defun astraea/org-jupyter-start ()
  "Start a jupyter-python babel session for the current org file."
  (interactive)
  (require 'jupyter)
  (jupyter-run-repl "python3")
  (jupyter-connect-repl (jupyter-get-repl-buffer-name "python3" "py")))

(provide 'astraea-org)
;;; astraea-org.el ends here
