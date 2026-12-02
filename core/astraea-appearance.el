;;; astraea-appearance.el --- Live theme & frame appearance tools -*- lexical-binding: t; -*-
;;
;; Interactive appearance commands: switch themes with live completion,
;; pick a Catppuccin flavor, cycle frame transparency.  All of them respect
;; Astraea's tab-bar restyling (`astraea/ui//apply-tab-bar-faces').

(declare-function astraea/ui//apply-tab-bar-faces "astraea-ui" t)

;; ── Theme switching ──────────────────────────────────────────────────────
(defun astraea/set-theme (theme)
  "Switch to THEME (completion over every installed theme) and remember it.
Disables all currently enabled themes first, so switches are clean."
  (interactive
   (list (intern (completing-read "Theme: "
                                  (mapcar #'symbol-name
                                          (custom-available-themes))
                                  nil t nil nil
                                  (symbol-name astraea-theme)))))
  (mapc #'disable-theme custom-enabled-themes)
  (load-theme theme t)
  (setq astraea-theme theme)
  (when (fboundp 'astraea/ui//apply-tab-bar-faces)
    (astraea/ui//apply-tab-bar-faces))
  (message "Astraea: theme set to %s (add (setq astraea-theme '%s) to your
init to keep it across sessions)" theme theme))

(defun astraea/catppuccin-flavor (flavor)
  "Switch the Catppuccin theme to FLAVOR (latte/frappe/macchiato/mocha)."
  (interactive
   (list (intern (completing-read "Catppuccin flavor: "
                                  '("latte" "frappe" "macchiato" "mocha")
                                  nil t nil nil "mocha"))))
  (unless (fboundp 'catppuccin-reload)
    (user-error "Catppuccin theme is not installed/loaded"))
  (setq catppuccin-flavor flavor
        astraea-theme 'catppuccin)
  (catppuccin-reload)
  (when (fboundp 'astraea/ui//apply-tab-bar-faces)
    (astraea/ui//apply-tab-bar-faces))
  (message "Astraea: catppuccin %s" flavor))

;; ── Frame transparency (cute pastel glass effect) ────────────────────────
;; Emacs' `alpha' frame parameter is a no-op on w32 and `alpha-background'
;; is not implemented there either, so on Windows we reach through the
;; Win32 layered-window API (bin/win32-alpha.ps1).  On X11/pgtk the normal
;; frame parameter still works.

(defun astraea/win32-alpha-available-p (&optional frame)
  "Return non-nil when FRAME can be made translucent via Win32."
  (and (eq system-type 'windows-nt)
       (display-graphic-p frame)
       (frame-parameter frame 'window-id)
       t))

(defun astraea/win32-set-alpha (alpha &optional frame)
  "Set FRAME opacity to ALPHA (0-255) through the Win32 API."
  (interactive "nOpacity (0-255): ")
  (let* ((frame (or frame (selected-frame)))
         (hwnd (frame-parameter frame 'window-id))
         (script (expand-file-name "bin/win32-alpha.ps1" user-emacs-directory))
         (out (with-temp-buffer
                (call-process "powershell.exe" nil t nil
                              "-NoProfile" "-ExecutionPolicy" "Bypass"
                              "-File" script
                              "-Hwnd" (format "%s" hwnd)
                              "-Alpha" (number-to-string alpha))
                (string-trim (buffer-string)))))
    (unless (string-match-p "ok alpha=" out)
      (user-error "Astraea: could not set window opacity: %s" out))
    (setq astraea-frame-alpha alpha)
    alpha))

(defun astraea--reapply-frame-alpha (frame)
  "Apply `astraea-frame-alpha' to FRAME when it is not fully opaque."
  (when (and (numberp astraea-frame-alpha)
             (< astraea-frame-alpha 255)
             (astraea/win32-alpha-available-p frame))
    (ignore-errors (astraea/win32-set-alpha astraea-frame-alpha frame))))
(add-hook 'after-make-frame-functions #'astraea--reapply-frame-alpha)
;; Apply the default once the frame is idle: spawning PowerShell during
;; startup would add latency to the very thing Astraea is optimising.
(add-hook 'astraea-after-init-hook
          (lambda ()
            (when (and (numberp astraea-frame-alpha)
                       (< astraea-frame-alpha 255))
              (run-with-idle-timer 1.0 nil #'astraea--reapply-frame-alpha
                                   (selected-frame)))))

(defun astraea/cycle-frame-alpha ()
  "Cycle frame transparency: opaque → 96% → 92% → 88% → opaque."
  (interactive)
  (if (astraea/win32-alpha-available-p)
      (let* ((steps '(255 245 235 225))
             (current (or astraea-frame-alpha 255))
             (idx (or (seq-position steps current) 0))
             (next (nth (mod (1+ idx) (length steps)) steps)))
        (astraea/win32-set-alpha next)
        (message "Frame opacity: %d/255" next))
    (let* ((current (frame-parameter nil 'alpha))
           (alpha (cond ((numberp current) current)
                        ((consp current) (car current))
                        (t 100)))
           (next (pcase alpha
                   (100 95)
                   (95 90)
                   (90 85)
                   (_ 100))))
      (set-frame-parameter nil 'alpha next)
      (modify-frame-parameters nil `((alpha . ,next)))
      (setq astraea-frame-alpha next)
      (message "Frame alpha: %d" next))))

(provide 'astraea-appearance)
;;; astraea-appearance.el ends here
