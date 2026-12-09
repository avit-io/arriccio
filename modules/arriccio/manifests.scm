;;; modules/arriccio/manifests.scm — a project's concerns: what goes together.
;;;
;;; A concern is a relation, and Guix's word for "these things go together" is a manifest. So
;;; each concern here is a manifest that names: the tools, which are Guix's packages; the
;;; fragment for direnv, if it has one; and, with a fragment, what reads it.
;;;
;;; Nothing is defined here: the packages are elsewhere. A project puts concerns together:
;;;
;;;   ;; manifest.scm
;;;   (use-modules (guix profiles) (gnu packages) (arriccio manifests))
;;;   (concatenate-manifests (list go (specifications->manifest '("protobuf"))))

(define-module (arriccio manifests)
  #:use-module (gnu packages)
  #:use-module (guix profiles)
  #:use-module (arriccio packages direnv)
  #:use-module (arriccio packages envrc)
  #:export (go
            racket))

(define (concern specifications . packages)
  "The manifest of the packages SPECIFICATIONS name, with PACKAGES."
  (packages->manifest
   (append (map specification->package specifications) packages)))

(define go
  (concern '("go" "gopls" "delve")
           go-envrc direnv-profile))

(define racket
  (concern '("racket")
           racket-envrc direnv-profile))
