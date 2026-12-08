;;; modules/arriccio/pieces/base.scm — what every machine has.

(define-module (arriccio pieces base)
  #:use-module (gnu packages)
  #:use-module (arriccio piece)
  #:export (base))

(define base
  (piece
   (name 'base)
   ;; git and make are here because the first thing to do on a new machine is
   ;; to clone arriccio itself and `make reconfigure` from it.
   (packages (specifications->packages
              '("git" "make" "curl" "nss-certs")))))
