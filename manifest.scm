;;; manifest.scm — what it takes to work on arriccio itself.
;;;
;;; A project says which tools it wants in a manifest, and `guix shell -m manifest.scm` gives
;;; them. With direnv (.envrc) they are there on entering the directory, in the shell and in
;;; Emacs. Any project does the same: these two files, with its own names.

(specifications->manifest
 '("make" "git" "guile"))
