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
    (setq magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1
          magit-save-repository-buffers 'dontask)
    (global-diff-hl-mode 1)
    (add-hook 'magit-post-refresh-hook #'diff-hl-magit-post-refresh)
    (require 'etags)
    (require 'forge nil t)          ; keep the new Magit PR/issue integration
    (magit-todos-mode 1)
    (remove-hook 'after-init-hook #'magit-version)
    (magit-version nil nil t))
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
