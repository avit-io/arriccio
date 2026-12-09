;;; modules/arriccio/packages/direnv.scm — what reads a profile's fragments.
;;;
;;; direnv-profile is the reader: `use profile`, a function for direnv's library. Being the
;;; one who reads ENVRC_PATH, it is the one who declares it, as Emacs declares EMACSLOADPATH:
;;; a profile that holds fragments and this package has the variable set.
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
     (list #:install-plan ''(("profile.sh" "share/direnv/lib/"))))
    (native-search-paths
     (list (search-path-specification
            (variable "ENVRC_PATH")
            (files '("etc/envrc.d")))))
    (home-page "https://github.com/avit-io/arriccio")
    (synopsis "Let direnv read the fragments of a Guix profile")
    (description "@code{use profile} for direnv: it enters the Guix profile of a
project, then reads the fragments that the packages of the profile installed in
@file{etc/envrc.d}.")
    (license #f)))
