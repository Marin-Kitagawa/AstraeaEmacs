;;; init.example.el --- Astraea user configuration template -*- lexical-binding: t; -*-
;;
;; This file was seeded to ~/.astraea.d/init.el.  Everything Astraea offers
;; is configured from here — the framework itself stays untouched, so
;; upgrades never clobber your setup (spacemacs/astronvim philosophy).

;; ── 1. Modal style ────────────────────────────────────────────────────────
;; 'evil (vim), 'meow, or 'hybrid (evil + native Emacs insert bindings).
;; Switch any time with M-x astraea/set-modal-style
(setq astraea-modal-style 'evil)

;; ── 2. Backends ───────────────────────────────────────────────────────────
(setq astraea-lsp-backend 'eglot          ; or 'lsp-mode
      astraea-completion-backend 'corfu   ; or 'company
      astraea-theme 'ef-summer            ; pastel pink — also: sakura,
                                          ; pink-bliss-uwu, moe-light,
                                          ; cherry-blossom, catppuccin…
      astraea-dashboard-enabled t
      astraea-startup-benchmark t)        ; print startup time when ready

;; ── 2b. Languages ─────────────────────────────────────────────────────────
;; Only these are queued at startup; every other registry language stays
;; available — uncomment a symbol here or run M-x astraea/lang-enable.
;; `all' enables all ~84 (slow: ~220 package orders).
(setq astraea-lang-default-enabled
      '(python typescript javascript json yaml toml markdown bash
        c-c++ java go rust csharp html css))

;; ── 2c. Glass and opacity ─────────────────────────────────────────────────
;; Layered frosted panels over any theme; on Windows real whole-window
;; opacity via the Win32 API (SPC T o cycles it).
(setq astraea-glass-enabled t
      astraea-frame-alpha 242)          ; 255 = opaque, 225 = quite glassy

;; ── 3. Leader key ─────────────────────────────────────────────────────────
(setq astraea-leader-key "SPC"
      astraea-localleader-key ",")

;; ── 4. Enable layers ──────────────────────────────────────────────────────
;; File layers ship in layers/:
(astraea/enable-layer '+tools/git)
(astraea/enable-layer '+lang/emacs-lisp)
(astraea/enable-layer '+lang/python)
(astraea/enable-layer '+tools/docker)
(astraea/enable-layer '+readers/rss-epub)
(astraea/enable-layer '+tools/raku-regex)   ; Raku regex for search/replace
(astraea/enable-layer '+lang/asciidoc)      ; AsciiDoc / Asciidoctor (adoc-mode)

;; Inline layers are declared right here:
(astraea-layer! +personal/writeroom
  :packages (writeroom-mode)
  :init (elpaca writeroom-mode)
  :config
  (progn
    (setq writeroom-width 100)
    (define-key global-map [?\s-\d] #'writeroom-mode)))

;; ── 5. Personal keybinds ──────────────────────────────────────────────────
(astraea/leader-def
 "f p" #'(lambda () (interactive) (find-file "~/.astraea.d/init.el")))

(setq astraea-font "FiraCode Nerd Font"
      astraea-font-size 12)

;; ── 6. Opt-in integrations ────────────────────────────────────────────────
;; (setq astraea-copilot-enabled t)            ; needs copilot-language-server (npm)
;; (setq astraea-discord-presence-enabled t)   ; Discord rich presence (elcord)
;; (setq astraea-wakatime-enabled t)           ; needs wakatime-cli on PATH

;; ── 6b. Eye-candy effects ─────────────────────────────────────────────────
;; Smooth scroll (ultra-scroll), a beacon light at point, pulsar pulses,
;; nav-flash, and mode-line pets (nyan-cat / poke-line).  Flip them live
;; with `SPC t e'; turn the whole group off here instead:
;; (setq astraea-effects-enabled nil)

;; ── 7. Anything else — plain Emacs Lisp ───────────────────────────────────
;; Handy appearance commands:
;;   M-x astraea/set-theme         live theme switch with completion
;;   M-x astraea/catppuccin-flavor latte / frappe / macchiato / mocha
;;   M-x astraea/cycle-frame-alpha cycle frame transparency
;;   M-x astraea/upgrade-packages  upgrade all elpaca packages
;;   M-x astraea/reload-user-config  re-evaluate this file
;; (setq org-cite-global-bibliography '("~/my-real-zotero.bib"))

;;; Bootstrap finishes here — keep this line LAST:
(astraea/init)
;;; init.example.el ends here
