;;; modules/arriccio/machines/work.scm — the work machine: Guix System inside WSL2.

(define-module (arriccio machines work)
  #:use-module (arriccio machine)
  #:use-module (arriccio wsl)
  #:use-module (arriccio pieces base)
  #:use-module (arriccio pieces corporate-ca)
  #:use-module (arriccio pieces intonaco)
  #:export (work
            %user))

(define %user "avit")

(define work
  (machine
   ;; WSL has to be told whom to become once the system has started.
   #:base (wsl-operating-system #:login %user
                                #:host-name "arriccio"
                                #:timezone "Europe/Rome")
   #:user %user
   #:pieces (list base
                  (corporate-ca)
                  intonaco)))
