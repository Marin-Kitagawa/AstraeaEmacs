;;; astraea-variables.el --- Global Astraea customization definitions -*- lexical-binding: t; -*-

(defgroup astraea nil
  "Astraea Emacs — the most feature-rich, most performant Emacs framework."
  :group 'emacs
  :prefix "astraea-"
  :link '(url-link :tag "Repository" "https://github.com/astraea-emacs/astraea"))

(defcustom astraea-user-directory (expand-file-name "~/.astraea.d/")
  "Directory holding user configuration and cached data."
  :type 'directory)

(defcustom astraea-modal-style 'evil
  "Which modal editing engine to activate.
Symbol `evil' (Vim, spacemacs-style), `meow' (modern modal), or
`hybrid' (evil + native Emacs insert-state bindings).  Switchable
at runtime with \\[astraea/set-modal-style]."
  :type '(radio (const :tag "Vim (evil)" evil)
                (const :tag "Meow" meow)
                (const :tag "Evil hybrid" hybrid)))

(defcustom astraea-modal-switchable t
  "When non-nil, install both evil and meow so styles can be
switched at runtime.  When nil, only `astraea-modal-style' is
installed (smaller footprint, faster startup)."
  :type 'boolean)

(defcustom astraea-leader-key "SPC"
  "Leader key, spacemacs/astronvim style."
  :type 'key)

(defcustom astraea-localleader-key ","
  "Local leader key for mode-specific keybinds."
  :type 'key)

(defcustom astraea-theme 'ef-summer
  "Default theme.  Cute/feminine picks: ef-summer (pastel pink),
ef-rosa, sakura, cherry-blossom, pink-bliss-uwu, pastelmac,
bubbleberry, lavender, moe-light, catppuccin.  Set to a symbol
loaded by `load-theme'.  Browse all with `ef-themes-select' or
`load-theme' + TAB."
  :type 'symbol)

(defcustom astraea-glass-enabled t
  "Layering/frosted-glass face pass over the active theme.
Emacs on Windows has no per-pixel alpha, so this uses tinted panels,
seams and highlights instead of real translucency.  Set to nil for the
theme's original flat faces."
  :type 'boolean)

(defcustom astraea-frame-alpha 242
  "Default opacity for graphical frames, 0-255 on Windows.
On Windows this is applied through the Win32 layered-window API
\(Emacs' own `alpha' frame parameter is ignored there) and 255 means
opaque.  On other systems it is used as a percentage."
  :type 'integer)

(defcustom astraea-dashboard-enabled t
  "Show an astronvim-style dashboard on startup."
  :type 'boolean)

(defcustom astraea-dashboard-banner "etc/banner.png"
  "Image file shown on the dashboard (spacemacs-style image banner).
Relative paths resolve against `user-emacs-directory'.  Set to any
PNG/JPG you like, or nil for the built-in ASCII logo."
  :type '(choice file (const nil)))

(defcustom astraea-startup-benchmark nil
  "Report startup time and slowest packages after init."
  :type 'boolean)

(defcustom astraea-lsp-backend 'eglot
  "LSP backend: `eglot' (built-in, light) or `lsp-mode' (heavier,
more features)."
  :type '(radio (const eglot) (const lsp-mode)))

(defcustom astraea-completion-backend 'corfu
  "In-buffer completion backend: `corfu' (fast, modern) or
`company'."
  :type '(radio (const corfu) (const company)))

(defcustom astraea-fun-enabled t
  "Enable the emoji & fun layer (emojify, built-in games, xkcd)."
  :type 'boolean)

(defcustom astraea-effects-enabled t
  "Enable the eye-candy effects (smooth scroll, cursor glow, pets).
This installs ultra-scroll (buttery pixel scrolling), beacon (a
light beam at point after jumps/scrolls), pulsar (pulse the line
or region after motions), nav-flash (flash the line you land on),
nyan-mode (a cat running across the mode line) and poke-line (a
Pokemon strolling along the mode line).

Each effect can be flipped at runtime from the effects transient
(\\[astraea/effects-transient], bound to `SPC t e') or as a toggle
under `SPC T'."
  :type 'boolean)

(defcustom astraea-wakatime-enabled nil
  "Enable WakaTime tracking (requires the `wakatime-cli' binary)."
  :type 'boolean)

(defcustom astraea-discord-presence-enabled nil
  "Enable Discord rich presence via elcord (presence.nvim equivalent)."
  :type 'boolean)

(defcustom astraea-copilot-enabled nil
  "Enable GitHub Copilot in programming buffers (requires
`copilot-language-server' from npm)."
  :type 'boolean)

(defcustom astraea-font nil
  "Default font, e.g. \"JetBrainsMono Nerd Font\" or \"Cascadia Code\".
When nil, the system default is kept.  See `astraea-font-size'."
  :type '(choice string (const nil)))

(defcustom astraea-font-size 12
  "Default font size in points (used with `astraea-font')."
  :type 'number)

(defcustom astraea-pre-init-hook nil
  "Run just before elpaca processes queues."
  :type 'hook)

(defcustom astraea-after-init-hook nil
  "Run after all packages are loaded and modal engine activated."
  :type 'hook)

(provide 'astraea-variables)
;;; astraea-variables.el ends here
