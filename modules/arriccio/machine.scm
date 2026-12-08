;;; modules/arriccio/machine.scm — a machine: a base, a user, and pieces laid on top.
;;;
;;; The base says how the system starts (arriccio wsl, or one day a disk and a bootloader).
;;; The user is the one account of the machine: it is the machine's, not the base's.
;;; The pieces are everything else. `machine' is the only place that knows how the three
;;; become an operating-system, so a file in machines/ is just the three of them.
;;;
;;; What the pieces put in their `home' field becomes the user's Guix Home, deployed by the
;;; system itself (guix-home-service-type): there is no separate `guix home reconfigure'.

(define-module (arriccio machine)
  #:use-module (gnu system)
  #:use-module (gnu system shadow)
  #:use-module (gnu services)
  #:use-module (gnu services guix)
  #:use-module (gnu home)
  #:use-module (arriccio piece)
  #:export (machine))

(define (home-services user pieces)
  ;; No piece with a home, no Guix Home at all.
  (let ((home (pieces-home-services pieces)))
    (if (null? home)
        '()
        (list (service guix-home-service-type
                       `((,user ,(home-environment (services home)))))))))

(define* (machine #:key base user (pieces '()))
  "The operating system BASE, with the account USER (a member of wheel) and with what
PIECES add: their packages, their system services, and their home services as USER's home."
  (operating-system
    (inherit base)
    (users (cons (user-account
                  (name user)
                  (group "users")
                  (supplementary-groups '("wheel")))
                 (operating-system-users base)))
    (packages (append (pieces-packages pieces)
                      (operating-system-packages base)))
    (services (append (pieces-system-services pieces)
                      (home-services user pieces)
                      (operating-system-user-services base)))))
