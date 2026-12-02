;;; astraea-layer-git.el --- Astraea layer: +tools/git -*- lexical-binding: t; -*-
;;
;; Layer file naming: layers/astraea-layer-NAME.el where NAME uses `+'
;; for categories.  Enable with (astraea/enable-layer '+tools/git).

(astraea-layer! +tools/git
  :packages (magit git-timemachine diff-hl magit-todos forge git-link)
  :init
  (progn
    (elpaca magit)
    (elpaca git-timemachine)
    (elpaca diff-hl)
    (elpaca magit-todos)
    ;; full clones: treeless clones of these repos can leave an empty
    ;; worktree on Windows, which makes elpaca fail to find their .el files
    (elpaca (forge :depth nil))     ; GitHub/GitLab PRs inside Magit
    (elpaca (git-link :depth nil))) ; copy shareable file/commit URLs
  :config
  (progn
    ;; Only the settings that must exist before Magit is first opened are
    ;; evaluated here.  Everything that pulls the Magit stack into memory is
    ;; deferred until Magit itself loads: loading it at startup used to cost
    ;; seconds on Windows for a feature nobody needs before `magit-status'.
    (setq magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1
          magit-save-repository-buffers 'dontask)
    ;; diff-hl is tiny and shows changes in every buffer, so it stays eager.
    (global-diff-hl-mode 1)
    (with-eval-after-load 'magit
      (add-hook 'magit-post-refresh-hook #'diff-hl-magit-post-refresh)
      (require 'etags)
      (require 'forge nil t)        ; `' in Magit: pull requests & issues
      (magit-todos-mode 1)
      (remove-hook 'after-init-hook #'magit-version)
      (magit-version nil nil t)))
  :keybinds
  (progn
    (astraea/leader-def
     "g g" #'magit-status
     "g s" #'magit-stage-file
     "g c" #'magit-commit-create
     "g p" #'magit-push
     "g l" #'magit-log-current
     "g d" #'magit-diff-unstaged
     "g y" #'git-link
     "g Y" #'git-link-commit
     "g F" #'forge-dispatch
     "g t" #'git-timemachine)
    (transient-append-suffix 'astraea/transient-git "t"
      '("T" "Todos" magit-todos-list))))

(provide 'astraea-layer-git)
;;; astraea-layer-git.el ends here
