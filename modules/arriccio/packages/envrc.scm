;;; modules/arriccio/packages/envrc.scm — fragments for direnv, as packages.
;;;
;;; A fragment is what a language or a platform wants said in a project's environment: a
;;; variable, a `layout`. It is a file in direnv's language, in envrc/, and a package installs
;;; it in etc/envrc.d/ of a profile.
;;;
;;; A fragment is only that. It does not bring the tools it speaks of, nor what reads it
;;; (direnv-profile): putting those together is a manifest's business, (arriccio manifests).

(define-module (arriccio packages envrc)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix build-system copy)
  #:export (go-envrc
            racket-envrc))

(define %fragments
  (local-file "envrc" "envrc-fragments" #:recursive? #t))

(define (envrc-fragment concern)
  "The package that installs the fragment envrc/CONCERN."
  (package
    (name (string-append concern "-envrc"))
    (version "0")
    (source %fragments)
    (build-system copy-build-system)
    (arguments
     (list #:install-plan
           (list 'quote (list (list concern "etc/envrc.d/")))))
    (home-page "https://github.com/avit-io/arriccio")
    (synopsis (string-append "What direnv should say in a project that uses " concern))
    (description (string-append "A fragment for direnv, installed in
@file{etc/envrc.d}: the variables a project that uses " concern " wants."))
    (license #f)))

(define go-envrc (envrc-fragment "go"))
(define racket-envrc (envrc-fragment "racket"))
