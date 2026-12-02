;;; astraea-ide.el --- LSP, formatting, debugging, treesitter, flymake -*- lexical-binding: t; -*-
;;
;; AstroNvim LSP stack, translated:
;;   nvim-lspconfig + mason   → eglot (built-in) or lsp-mode + lsp-pyright…
;;   conform.nvim             → apheleia (async, never blocks)
;;   nvim-dap + mason-dap     → dape
;;   none-ls diagnostics      → flymake + flymake-collection
;;   treesitter               → Emacs 30+ built-in treesit (no config needed)
;;   lsp_signature            → eldoc-box floating docs

;; ── Eglot (default: fast, zero-config, built-in) ─────────────────────────
(defvar astraea//eglot-hook '())
(when (eq astraea-lsp-backend 'eglot)
  (setq eglot-autoshutdown t
        eglot-events-buffer-size 0       ; perf: don't log everything
        eglot-sync-connect nil           ; never block opening files
        eglot-send-changes-idle-time 0.3
        eldoc-echo-area-use-multiline-p nil)
  (add-hook 'eglot-managed-mode-hook
            (lambda ()
              (eldoc-add-command 'corfu-insert)
              (setq-local eldoc-documentation-functions
                          (cons #'eglot-signature-eldoc-function
                                eldoc-documentation-functions))
              (flymake-mode 1))))

;; ── lsp-mode alternative (feature-rich backend) ─────────────────────────
(elpaca lsp-mode
  (when (eq astraea-lsp-backend 'lsp-mode)
    (setq lsp-keymap-prefix "C-c l"
          lsp-enable-symbol-highlighting t
          lsp-enable-which-key-integration t
          lsp-idle-delay 0.2
          lsp-headerline-breadcrumb-enable t
          read-process-output-max (* 1024 1024))))

;; ── Formatting: apheleia (conform.nvim equivalent) ──────────────────────
(elpaca apheleia
  (apheleia-global-mode 1)
  (setq apheleia-remote-always-use-remote nil))

;; ── Debugging: dape (nvim-dap equivalent) ───────────────────────────────
(elpaca dape)

;; ── Diagnostics (flymake is built into Emacs 30+) ───────────────────────
(setq flymake-no-changes-timeout 0.5
      flymake-start-on-flymake-mode t)
(elpaca flymake-collection)
(elpaca flymake-popon)                ; inline diagnostic popups (noice feel)

;; ── Eldoc floats (lsp_signature.nvim equivalent) ────────────────────────
(elpaca eldoc-box
  (add-hook 'eglot-managed-mode-hook #'eldoc-box-hover-mode t))

;; ── Treesitter major modes (treesitter.nvim equivalent) ─────────────────
;; Emacs 30+ ships treesit.  `major-mode-remap-alist' is keyed by the mode
;; named in `auto-mode-alist' (e.g. `python-mode'), NOT by the language
;; name, so the old table never actually remapped anything.  Each triple is
;; (FILE-MODE TS-MODE GRAMMAR); a remap is installed only when its grammar
;; is present, because activating a *-ts-mode without one signals an error.
(defvar astraea-treesit-remap
  '((python-mode      python-ts-mode      python)
    (js-mode          js-ts-mode          javascript)
    (javascript-mode  js-ts-mode          javascript)
    (js2-mode         js-ts-mode          javascript)
    (js-json-mode     json-ts-mode        json)
    (json-mode        json-ts-mode        json)
    (yaml-mode        yaml-ts-mode        yaml)
    (conf-toml-mode   toml-ts-mode        toml)
    (sh-mode          bash-ts-mode        bash)
    (html-mode        html-ts-mode        html)
    (mhtml-mode       html-ts-mode        html)
    (css-mode         css-ts-mode         css)
    (c-mode           c-ts-mode           c)
    (c++-mode         c++-ts-mode         cpp)
    (java-mode        java-ts-mode        java)
    (csharp-mode      csharp-ts-mode      c-sharp)
    (go-mode          go-ts-mode          go)
    (ruby-mode        ruby-ts-mode        ruby)
    (typescript-mode  typescript-ts-mode  typescript)
    (lua-mode         lua-ts-mode         lua)
    (php-mode         php-ts-mode         php)
    (elixir-mode      elixir-ts-mode      elixir)
    (dockerfile-mode  dockerfile-ts-mode  dockerfile)
    (markdown-mode    markdown-ts-mode    markdown))
  "FILE-MODE, TS-MODE and grammar triples for treesit remapping.")

(defun astraea/treesit-sync-remaps ()
  "Install remaps for every registered grammar that is available.
Call again after installing new grammars; unavailable grammars keep the
classic mode so files never fail to open.  An existing remap (for
example the user's `my/markdown-mode') is never overwritten."
  (interactive)
  (when (fboundp 'treesit-language-available-p)
    (dolist (triple astraea-treesit-remap)
      (let ((mode (nth 0 triple))
            (ts   (nth 1 triple))
            (lang (nth 2 triple)))
        (when (and (treesit-language-available-p lang t)
                   (not (assq mode major-mode-remap-alist))
                   ;; some built-in ts modes (notably markdown-ts-mode)
                   ;; are not autoloaded, so load them before remapping
                   (or (fboundp ts)
                       (condition-case nil (require ts nil t) (error nil))))
          (push (cons mode ts) major-mode-remap-alist))))))

(with-eval-after-load 'treesit
  (setq treesit-font-lock-level 4)     ; maximum highlighting
  (astraea/treesit-sync-remaps)
  ;; extensions Emacs does not associate by default
  (dolist (pair '(("\\.mjs\\'"  . js-mode)
                  ("\\.cjs\\'"  . js-mode)
                  ("\\.jsonl\\'" . js-json-mode)
                  ("\\.axaml\\'" . nxml-mode)))
    (add-to-list 'auto-mode-alist pair)))

(defun astraea/treesit-install-all ()
  "Install every treesit grammar and enable the new remaps.
Needs git and the zig cc shim; safe to re-run."
  (interactive)
  (when (fboundp 'astraea/lang-enable-all-registered)
    (dolist (lang (mapcar #'car astraea-treesit-grammar-urls))
      (condition-case err
          (treesit-install-language-grammar lang)
        (error (message "Astraea: grammar %s failed: %s"
                        lang (error-message-string err))))))
  ;; re-evaluate remaps now that new grammars exist
  (when (fboundp 'astraea/treesit-sync-remaps)
    (astraea/treesit-sync-remaps))
  (message "Astraea: treesit grammars installed and remaps refreshed."))

;; ── Project-wide search & replace (grug-far.nvim equivalent) ────────────
(elpaca wgrep)                         ; edit grep/ripgrep results in place
(defun astraea/project-replace ()
  "Project-wide search, then edit the results buffer with wgrep."
  (interactive)
  (consult-ripgrep (project-current t))
  (with-current-buffer "*xref*"
    (when (fboundp 'wgrep-change-to-wgrep-mode)
      (wgrep-change-to-wgrep-mode))))

(provide 'astraea-ide)
;;; astraea-ide.el ends here
