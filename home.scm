;;; home.scm — the user's home: one's own tools.
;;;
;;; Guix's answer to "what does this person work with" is one value, a home-environment: a
;;; list of services. The machine deploys it (see system.scm); `guix home build -L modules
;;; home.scm` builds it alone.
;;;
;;; To add something of one's own to a service, extend it. For tmux, for example:
;;;
;;;   (simple-service 'my-tmux home-tmux-service-type
;;;                   (list (local-file "tmux.conf")))

(use-modules (gnu home)
             (gnu services)
             (arriccio home services intonaco))

(home-environment
  (services
   (list (service home-intonaco-service-type))))
