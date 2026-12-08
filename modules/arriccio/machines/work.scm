;;; modules/arriccio/machines/work.scm — the work machine: Guix System inside WSL2.

(define-module (arriccio machines work)
  #:use-module (gnu)
  #:use-module (arriccio piece)
  #:use-module (arriccio wsl)
  #:use-module (arriccio pieces base)
  #:use-module (arriccio pieces corporate-ca)
  #:use-module (arriccio pieces intonaco)
  #:export (work
            %user))

(define %user
  ;; The account WSL logs into.
  "avit")

(define %pieces
  (list base
        (corporate-ca)
        intonaco))

(define %base
  (wsl-operating-system #:user %user
                        #:host-name "arriccio"
                        #:timezone "Europe/Rome"))

(define work
  (operating-system
    (inherit %base)
    (packages (append (pieces-packages %pieces)
                      %base-packages))
    (services (append (pieces-system-services %pieces)
                      (operating-system-user-services %base)))))
