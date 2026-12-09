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
             (gnu home services)
             (gnu services)
             (arriccio home services direnv)
             (arriccio home services intonaco))

(home-environment
  (services
   (list (service home-intonaco-service-type)

         ;; A project's own tools, on entering its directory.
         (service home-direnv-service-type)

         ;; The packages of arriccio, by name, from any directory: `guix shell intonaco`.
         ;; They are read from the clone, so that a package added there is there at once.
         (simple-service 'arriccio-packages
                         home-environment-variables-service-type
                         '(("GUIX_PACKAGE_PATH" . "$HOME/arriccio/modules"))))))
