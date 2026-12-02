;;; astraea-ui.el --- Dashboard, modeline, themes, tree, notifications -*- lexical-binding: t; -*-
;;
;; AstroNvim-grade UI, translated to Emacs:
;;   alpha-nvim        → dashboard.el
;;   noice/notify      → via +posframe which-key & transient menus
;;   neo-tree          → treemacs (SPC e tree via dirvish/dired also)
;;   bufferline        → mood-line + tab-bar workspaces
;;   indent guides     → indent-bars
;;   web-devicons      → nerd-icons
;;   UFO folding       → treesit-fold
;;   flash.nvim        → avy
;;   snacks smooth UI  → pixel-scroll-precision + ultra-scroll

;; ── Launch detection: were files given on the command line? ──────────────
(defun astraea/ui//command-line-files-p ()
  "Return non-nil when Emacs was invoked with files to visit.
Inspects `command-line-args', which is still populated while the
init files load.  Option names that take a separate value argument
are skipped so that `-l FILE' or `--eval FORM' are not mistaken for
file arguments."
  (when (boundp 'command-line-args)
    (let ((args (cdr command-line-args))
          (value-opts '("-f" "--funcall" "-l" "--load" "--insert" "--kill"
                        "-L" "--directory" "--eval" "--execute"
                        "--find-file" "--visit" "--file" "--script"
                        "--scripteval" "--dump-file" "--seccomp"
                        "-T" "--name" "-name" "-title" "--title"
                        "-fg" "--foreground-color" "-bg" "--background-color"
                        "-color" "--reverse-video" "-reverse"
                        "-geometry" "--geometry" "-xrm"))
          (skip nil) (files nil) (end nil))
      (while args
        (let ((arg (pop args)))
          (cond
           (skip (setq skip nil))
           (end (setq files t))
           ((equal arg "--") (setq end t))
           ((member arg value-opts) (setq skip t))
           ((string-match-p "\\`--[^=]+=" arg) nil)
           ((string-prefix-p "-" arg) nil)
           (t (setq files t)))))
      files)))

(defvar astraea/ui--launched-with-files (astraea/ui//command-line-files-p)
  "Non-nil when Emacs was started with files to visit on the command line.")

;; ── Icons ─────────────────────────────────────────────────────────────────
(elpaca nerd-icons)
(elpaca nerd-icons-corfu)

;; ── Dashboard (alpha-nvim equivalent) ────────────────────────────────────
(elpaca dashboard
  (when astraea-dashboard-enabled
    (let ((banner (if (and astraea-dashboard-banner
                           (not (file-name-absolute-p astraea-dashboard-banner)))
                      (expand-file-name astraea-dashboard-banner user-emacs-directory)
                    astraea-dashboard-banner)))
      (setq dashboard-items '((recents . 10) (projects . 8) (bookmarks . 5) (agenda . 5))
            dashboard-startup-banner (if (and banner (file-exists-p banner)) banner 'logo)
            dashboard-banner-logo-title "✦  A S T R A E A  ✦"
            dashboard-center-content t
            dashboard-vertically-center-content t
            dashboard-set-heading-icons t
            dashboard-set-file-icons t
            dashboard-display-icons-p #'icons-displayable-p
            dashboard-footer-messages
            '("✨ balanced parens, serene mind ✨"
              "🌙 SPC to explore — which-key shows the way"
              "🌟 M-x astraea/set-modal-style to switch evil ⇄ meow anytime"))
      (when (fboundp 'nerd-icons-codicon)
        (setq dashboard-footer-icon
              (nerd-icons-codicon "nf-cod-sparkle" :height 1.2 :face 'nerd-icons-pink))))
    ;; Show the dashboard on launch (skip in batch: no frame to display it).
    ;; When files were given on the command line, Emacs displays those itself;
    ;; forcing `initial-buffer-choice' here would open the dashboard *and* the
    ;; file in a split frame (see the display logic in lisp/startup.el).
    (unless (or noninteractive astraea/ui--launched-with-files)
      (setq initial-buffer-choice
            (lambda ()
              (or (get-buffer dashboard-buffer-name)
                  (get-buffer "*scratch*"))))
      (dashboard-setup-startup-hook))))

;; ── Modeline: mood-line (light, cute, zero doom) ──────────────────────
(elpaca mood-line
  (setq mood-line-show-eol-style t
        mood-line-show-indent-style t)
  (when (fboundp 'mood-line-format-text-packed)
    (setq mood-line-format (mood-line-format-text-packed)))
  (mood-line-mode 1))

;; ── Tab bar: one tab per open file (bufferline) ──────────────────────────
(when (display-graphic-p)
  (require 'tab-bar)
  (tab-bar-mode 1)
  (setq tab-bar-show 0                ; always visible so file tabs are seen
        tab-bar-close-button-show nil
        tab-bar-new-tab-to 'right))

(defcustom astraea-buffer-tabs-enabled t
  "When non-nil, visiting a file gives it its own tab in the tab bar.
Each tab is named after its buffer, so tabs stay dedicated to a single
file: opening a file selects its tab, killing the buffer closes the tab."
  :type 'boolean
  :group 'tab-bar)

(defun astraea/buffer-tabs--index (buffer)
  "Return the 0-based index of the tab named after BUFFER, or nil."
  (when (fboundp 'tab-bar--tab-index-by-name)
    (tab-bar--tab-index-by-name (buffer-name buffer))))

(defun astraea/buffer-tabs--file-buffer-p (buffer)
  "Return non-nil if BUFFER visits a real file (ignores internal buffers)."
  (and (bufferp buffer)
       (buffer-live-p buffer)
       (buffer-file-name buffer)
       (not (string-prefix-p " " (buffer-name buffer)))))

(defun astraea/buffer-tabs--show (buffer)
  "Show BUFFER in its own tab, creating or reusing that tab.
Returns the window displaying BUFFER."
  (let ((index (astraea/buffer-tabs--index buffer)))
    (if index
        (progn
          (unless (eql index (tab-bar--current-tab-index))
            (tab-bar-select-tab (1+ index)))
          (or (get-buffer-window buffer (selected-frame))
              (selected-window)))
      (let ((tab-bar-new-tab-choice t))
        (tab-bar-new-tab)
        (delete-other-windows)
        (switch-to-buffer buffer))
      (tab-bar-rename-tab (buffer-name buffer))
      (or (get-buffer-window buffer (selected-frame))
          (selected-window)))))

(defun astraea/buffer-tabs--display (buffer alist)
  "`display-buffer' action: route file buffers into their own tab.
Non-file buffers (dired, help, …) still use the same window."
  (if (and astraea-buffer-tabs-enabled
           (astraea/buffer-tabs--file-buffer-p buffer))
      (astraea/buffer-tabs--show buffer)
    (display-buffer-same-window buffer alist)))

(defun astraea/buffer-tabs--find-file (orig &rest args)
  "Run `find-file' with file buffers opening in their own tab."
  (if (and astraea-buffer-tabs-enabled (display-graphic-p))
      (let ((display-buffer-overriding-action
             (list 'astraea/buffer-tabs--display)))
        (apply orig args))
    (apply orig args)))

(defun astraea/buffer-tabs--kill ()
  "Close the tab belonging to the buffer being killed."
  (when (and astraea-buffer-tabs-enabled
             (astraea/buffer-tabs--index (current-buffer)))
    (ignore-errors
      (tab-bar-close-tab-by-name (buffer-name)))))

(when (display-graphic-p)
  (advice-add 'find-file :around #'astraea/buffer-tabs--find-file)
  (add-hook 'kill-buffer-hook #'astraea/buffer-tabs--kill))

;; ── File tree (neo-tree equivalent) ──────────────────────────────────────
(elpaca treemacs
  (setq treemacs-follow-after-init t
        treemacs-width 34
        treemacs-is-never-other-window t))
(elpaca treemacs-evil)
(elpaca treemacs-projectile)
;; Load the icons when Dired is actually used instead of at startup.
(elpaca treemacs-icons-dired
  (add-hook 'dired-mode-hook #'treemacs-icons-dired-mode))

;; ── Popup management (toggleterm/floating-window equivalent) ────────────
(elpaca (popper :depth nil)             ; full clone: see +tools/git note
  (setq popper-reference-buffers
        '("\\*Messages\\*"
          "\\*Warnings\\*"
          "\\*Compil\\*"
          "\\*Async Shell Command\\*"
          "\\*Flymake diagnostics.*\\*"
          "\\*eldoc.*\\*"
          help-mode
          helpful-mode
          occur-mode
          grep-mode
          xref--xref-buffer-mode))
  ;; Enable the modes at idle: popups cannot appear before the first
  ;; frame, and loading popper eagerly costs startup time for nothing.
  (run-with-idle-timer 1 nil
                       (lambda ()
                         (require 'popper nil t)
                         (when (fboundp 'popper-mode) (popper-mode 1))
                         (when (fboundp 'popper-echo-mode)
                           (popper-echo-mode 1)))))

;; ── Themes: beautiful, feminine, cute — no doom, ever ────────────────
(elpaca catppuccin-theme)             ; pastel mocha/frappé (theme: catppuccin)
(elpaca kanagawa-themes)              ; wave-art fallback (theme: kanagawa)
(elpaca ef-themes)                    ; Protesilaos collection — ef-summer,
                                      ; ef-rosa, ef-cyprus, ef-elea… (GNU ELPA)
(elpaca moe-theme)                    ; cheerful, bubbly
(elpaca sakura-theme)                 ; soft cherry blossom
(elpaca cherry-blossom-theme)         ; sakura pink
(elpaca pink-bliss-uwu-theme)         ; unapologetically pink uwu
(elpaca pastelmac-theme)              ; pastel macOS
(elpaca bubbleberry-theme)            ; juicy purple
(elpaca lavender-theme)               ; gentle lavender
(elpaca kaolin-themes)                ; soft pastel set (kaolin-* variants)
(elpaca indent-bars)
(elpaca treesit-fold)       ; UFO equivalent on Emacs 30+ treesit
(elpaca electric-operator)

;; ── tab-bar theming: match the active dark theme ────────────────────────
(defun astraea/ui//apply-tab-bar-faces ()
  "Style the tab-bar to match the active theme.
Derives colors from the `default' face so any theme stays consistent."
  (let* ((bg (face-attribute 'default :background nil 'default))
         (fg (face-attribute 'default :foreground nil 'default))
         (dim (face-attribute 'font-lock-comment-face :foreground nil 'default)))
    (set-face-attribute 'tab-bar nil :background bg :foreground fg :height 0.95)
    (set-face-attribute 'tab-bar-tab nil
                        :background bg :foreground fg
                        :weight 'bold
                        :box `(:line-width 3 :color ,bg :style nil))
    (set-face-attribute 'tab-bar-tab-inactive nil
                        :background bg :foreground dim
                        :box `(:line-width 3 :color ,bg :style nil))
    (set-face-attribute 'tab-line nil :background bg :foreground fg)))

;; ── glass pass: layered, frosted panels from the theme's own colors ─────
(defun astraea--mix (a b amount)
  "Mix color A toward color B by AMOUNT (0 means A, 1 means B)."
  (let ((ca (color-values a))
        (cb (color-values b))
        (f (- 1.0 amount)))
    (color-rgb-to-hex
     (/ (+ (* (nth 0 ca) f) (* (nth 0 cb) amount)) 65535.0)
     (/ (+ (* (nth 1 ca) f) (* (nth 1 cb) amount)) 65535.0)
     (/ (+ (* (nth 2 ca) f) (* (nth 2 cb) amount)) 65535.0)
     2)))

(defun astraea/ui//glass-faces ()
  "Give the frame a subtle frosted-glass depth using only theme colors.
Emacs cannot do per-pixel transparency on Windows, so instead of real
translucency this layers softly tinted panels, seams and highlights on
top of the background: the effect reads as glass without hurting text
contrast or the theme's identity."
  (when astraea-glass-enabled
    (let* ((dark (eq (frame-parameter nil 'background-mode) 'dark))
           (bg (face-attribute 'default :background nil 'default))
           (fg (face-attribute 'default :foreground nil 'default))
           (toward (if dark "#ffffff" "#000000"))
           (veil (lambda (n) (astraea--mix bg toward n))))
      (set-face-attribute 'fringe nil
                          :background bg :foreground (funcall veil 0.22))
      (set-face-attribute 'vertical-border nil :foreground (funcall veil 0.12))
      (set-face-attribute 'window-divider nil :foreground (funcall veil 0.14))
      (set-face-attribute 'window-divider-first-pixel nil :foreground bg)
      (set-face-attribute 'window-divider-last-pixel nil :foreground bg)
      (set-face-attribute 'mode-line nil
                          :background (funcall veil 0.10) :foreground fg
                          :box nil :height 1.05)
      (set-face-attribute 'mode-line-inactive nil
                          :background (funcall veil 0.05)
                          :foreground (astraea--mix fg bg 0.45)
                          :box nil :height 1.0)
      (set-face-attribute 'header-line nil
                          :background bg :foreground (funcall veil 0.5) :box nil)
      (set-face-attribute 'tab-line nil :background bg)
      (set-face-attribute 'tab-bar nil :background bg)
      (set-face-attribute 'tab-bar-tab nil
                          :background (funcall veil 0.10) :foreground fg :box nil)
      (set-face-attribute 'tab-bar-tab-inactive nil
                          :background bg
                          :foreground (astraea--mix fg bg 0.45) :box nil)
      (set-face-attribute 'hl-line nil
                          :background (funcall veil 0.07) :extend t)
      (set-face-attribute 'line-number nil
                          :background bg :foreground (astraea--mix fg bg 0.55))
      (set-face-attribute 'line-number-current-line nil
                          :background (funcall veil 0.07)
                          :foreground (astraea--mix fg bg 0.3) :weight 'bold)
      (set-face-attribute 'show-paren-match nil
                          :background (funcall veil 0.16) :foreground fg)
      (set-face-attribute 'secondary-selection nil
                          :background (funcall veil 0.10))
      (set-face-attribute 'isearch nil
                          :background (funcall veil 0.28) :foreground fg)
      (set-face-attribute 'lazy-highlight nil :background (funcall veil 0.18))
      (set-face-attribute 'match nil :background (funcall veil 0.22))
      (set-face-attribute 'shadow nil :foreground (astraea--mix fg bg 0.45))
      (when (facep 'spacious-padding-frame-line-face)
        (set-face-attribute 'spacious-padding-frame-line-face nil
                            :background (funcall veil 0.04))))))


;; restyle automatically whenever a theme is (re)loaded
(advice-add 'load-theme :after
            (lambda (&rest _)
              (astraea/ui//apply-tab-bar-faces)
              (ignore-errors (astraea/ui//glass-faces))))

(defun astraea/ui//finish ()
  "Final UI pass, after all packages are loaded."
  (ignore-errors (load-theme astraea-theme t))
  (when (fboundp 'astraea//bind-core-keys)
    (astraea//bind-core-keys)
    (astraea/layers--run-config))
  (astraea/ui//apply-tab-bar-faces)
  (ignore-errors (astraea/ui//glass-faces)))

;; convenient tree toggle bound to leader
(defun astraea/toggle-file-tree ()
  "Toggle treemacs; fall back to dired."
  (interactive)
  (if (fboundp 'treemacs)
      (treemacs-select-window)
    (dired default-directory)))

;; ── Fullscreen cycling: normal → maximized → fullboth → normal ────────
(defun astraea/cycle-fullscreen ()
  "Cycle the frame state: normal → maximized → fullscreen → normal."
  (interactive)
  (pcase (frame-parameter nil 'fullscreen)
    ('fullboth (set-frame-parameter nil 'fullscreen nil))
    ((or 'maximized 'fullwidth) (set-frame-parameter nil 'fullscreen 'fullboth))
    (_ (set-frame-parameter nil 'fullscreen 'maximized))))
(global-set-key (kbd "<f11>") #'astraea/cycle-fullscreen)

;; ── Eye-candy effects: smooth scroll, cursor glow, mode-line pets ────────
;; Neovim-flavoured flourish, Emacs edition.  Flip individual effects from
;; the effects transient (SPC t e) or with their SPC T toggles; disable the
;; whole group with (setq astraea-effects-enabled nil).

;; `nav-flash' ships only a function plus recommended hooks and no mode of
;; its own, so wrap it in one to give it an honest toggle.
(defvar astraea/nav-flash-hooks
  '(imenu-after-jump-hook
    xref-after-jump-hook
    xref-after-return-hook
    evil-jump-hook
    consult-after-jump-hook
    next-error-hook)
  "Hooks on which `astraea/nav-flash-mode' flashes the landing line.")

(define-minor-mode astraea/nav-flash-mode
  "Flash the line point lands on after a navigation command."
  :global t
  :group 'astraea
  (if astraea/nav-flash-mode
      (dolist (hook astraea/nav-flash-hooks)
        (add-hook hook #'nav-flash-show))
    (dolist (hook astraea/nav-flash-hooks)
      (remove-hook hook #'nav-flash-show))))

(when astraea-effects-enabled
  ;; ultra-scroll — fast, jump-free pixel scrolling (jdtsmith).  Replaces
  ;; `pixel-scroll-precision' with a version that also scrolls past images.
  (elpaca ultra-scroll
    (setq ultra-scroll-hide-cursor t        ; hide point while scrolling
          ultra-scroll-push-mark t          ; remember where you started
          ultra-scroll-preserve-column t)   ; keep the column position
    (ultra-scroll-mode 1))

  ;; beacon — a soft light beam shines at point on scroll / jump.
  (elpaca beacon
    (setq beacon-color "#ff8fc7"            ; sakura pink
          beacon-size 44
          beacon-blink-delay 0.25
          beacon-blink-when-window-scrolls t
          beacon-blink-when-window-changes t
          beacon-blink-when-buffer-changes t
          beacon-blink-when-point-moves-vertically 10
          beacon-push-mark nil)             ; ultra-scroll already pushes
    ;; `beacon-dont-blink-commands' isn't autoloaded, so append only after
    ;; `beacon' is loaded (triggered below by `beacon-mode').
    (with-eval-after-load 'beacon
      (dolist (cmd '(next-line previous-line forward-line
                     scroll-up-command scroll-down-command
                     evil-next-line evil-previous-line
                     evil-scroll-down evil-scroll-up mwheel-scroll))
        (add-to-list 'beacon-dont-blink-commands cmd)))
    (beacon-mode 1))

  ;; pulsar — pulse the line/region after jumps, edits, undo, window moves.
  ;; Off by default (beacon already lights up jumps); enable with `SPC T p'.
  (elpaca pulsar
    (setq pulsar-face 'pulsar-magenta
          pulsar-region-face 'pulsar-yellow
          pulsar-highlight-face 'pulsar-cyan
          pulsar-delay 0.055
          pulsar-iterations 5
          pulsar-pulse-on-window-change t))

  ;; nav-flash — a quick flash of the line you land on after a jump.
  ;; Off by default; enable with `SPC T f'.
  (elpaca nav-flash
    (setq nav-flash-delay 0.5))

  ;; nyan-mode — the cat runs across your mode line (cute, forever).
  (elpaca nyan-mode
    (setq nyan-animate-nyancat t
          nyan-wavy-trail t
          nyan-bar-length 18)
    (nyan-mode 1))

  ;; poke-line — a tiny Pokemon strolls along the mode line.  Off by
  ;; default: it shares nyan's mode-line slot.
  (elpaca poke-line
    (setq poke-line-pokemon "pikachu"
          poke-line-bar-length 18)))

;; `mood-line' replaces the whole mode line, so `nyan-mode' and `poke-line'
;; (which append to the stock `mode-line-position') would never show.  Expose
;; them as mood-line segments instead, rendered only while each mode is on.
(when astraea-effects-enabled
  (with-eval-after-load 'mood-line
    (setq mood-line-format
          (list (append (car mood-line-format)
                        (list '(when (bound-and-true-p nyan-mode) (nyan-create)) "  "
                              '(when (bound-and-true-p poke-line-global-mode)
                                 (poke-line-create))
                              "  "))
                (cadr mood-line-format)))))

(provide 'astraea-ui)
;;; astraea-ui.el ends here
