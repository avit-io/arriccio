;;; modules/arriccio/stage.scm — the one seam between describing a build and running it.
;;;
;;; What a build does is an ordinary procedure, in an ordinary module under (arriccio build …):
;;; it can be loaded and called by hand. This file is the only place where code crosses to the
;;; build side, and it crosses as one call.

(define-module (arriccio stage)
  #:use-module (guix gexp)
  #:use-module (guix modules)
  #:export (call-at-build))

(define (build-side? name)
  ;; The modules a builder may bring along: Guix's own, and ours.
  (memq (car name) '(guix gnu arriccio)))

(define (call-at-build module procedure . arguments)
  "A builder that calls PROCEDURE, a symbol exported by MODULE, with the output directory
followed by ARGUMENTS. File-like ARGUMENTS (packages, origins, …) arrive as their file names."
  (with-imported-modules (source-module-closure (list module) #:select? build-side?)
    (gexp (begin
            (use-modules (ungexp module))
            ((ungexp procedure) (ungexp output) (ungexp-splicing arguments))))))
