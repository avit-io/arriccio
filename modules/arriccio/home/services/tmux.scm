;;; modules/arriccio/home/services/tmux.scm — tmux, as a home service others extend.
;;;
;;; The value of the service is a list of file-like fragments. ~/.config/tmux/tmux.conf
;;; sources each of them. Whoever has something to say to tmux extends this service with its
;;; own fragments, and nobody writes tmux.conf: that is how two concerns share one file
;;; without knowing of each other.

(define-module (arriccio home services tmux)
  #:use-module (gnu home services)
  #:use-module (gnu packages)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (srfi srfi-1)
  #:export (home-tmux-service-type))

(define (tmux.conf fragments)
  (apply mixed-text-file "tmux.conf"
         (append-map (lambda (fragment)
                       (list "source-file " fragment "\n"))
                     fragments)))

(define (tmux-files fragments)
  `(("tmux/tmux.conf" ,(tmux.conf fragments))))

(define home-tmux-service-type
  (service-type
   (name 'home-tmux)
   (extensions
    (list (service-extension home-profile-service-type
                             (lambda (_)
                               (list (specification->package "tmux"))))
          (service-extension home-xdg-configuration-files-service-type
                             tmux-files)))
   (compose concatenate)
   (extend append)
   (default-value '())
   (description "Install tmux, with a @file{tmux.conf} that sources the fragments
given as the service's value and by the services that extend it.")))
