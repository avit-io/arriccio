;;; modules/arriccio/packages/direnv.scm — what reads a profile's fragments.
;;;
;;; direnv-profile is the reader: a program, envrc-fragments, that tells direnv how to read
;;; the fragments a profile holds. Being the one who reads ENVRC_PATH, it is the one who
;;; declares it, as Emacs declares EMACSLOADPATH: a profile that holds fragments and this
;;; package has the variable set.
;;;
;;; It lives in the project's profile, next to the fragments, so that nothing of it needs
;;; installing in a home. What hosts direnv only has to know two names, `guix` and
;;; `envrc-fragments`, to offer a project one line:
;;;
;;;   use_profile() {
;;;     use guix -m "${1:-manifest.scm}"
;;;     if has envrc-fragments; then eval "$(envrc-fragments)"; fi
;;;   }
;;;
;;; It says nothing of which fragments exist: those are (arriccio packages envrc).

(define-module (arriccio packages direnv)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix search-paths)
  #:use-module (guix build-system copy)
  #:export (direnv-profile))

(define direnv-profile
  (package
    (name "direnv-profile")
    (version "0")
    (source (local-file "direnv" "direnv-profile-source" #:recursive? #t))
    (build-system copy-build-system)
    (arguments
     (list #:install-plan ''(("envrc-fragments" "bin/"))))
    (native-search-paths
     (list (search-path-specification
            (variable "ENVRC_PATH")
            (files '("etc/envrc.d")))))
    (home-page "https://github.com/avit-io/arriccio")
    (synopsis "Let direnv read the fragments of a Guix profile")
    (description "@command{envrc-fragments} prints, for direnv to evaluate, what it
takes to read the fragments that the packages of a profile installed in
@file{etc/envrc.d}.")
    (license #f)))
