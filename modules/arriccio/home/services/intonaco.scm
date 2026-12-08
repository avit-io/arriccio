;;; modules/arriccio/home/services/intonaco.scm — Intonaco, as a home service.
;;;
;;; One concern, said once: the editor in the profile, and its fragment and the colours of
;;; Ocra handed to tmux. It extends two services and writes no file of its own.

(define-module (arriccio home services intonaco)
  #:use-module (gnu home services)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (guix records)
  #:use-module ((arriccio packages intonaco) #:prefix package:)
  #:use-module (arriccio home services tmux)
  #:export (home-intonaco-configuration
            home-intonaco-configuration?
            home-intonaco-service-type))

(define-record-type* <home-intonaco-configuration>
  home-intonaco-configuration make-home-intonaco-configuration
  home-intonaco-configuration?
  (package home-intonaco-configuration-package    ;file-like
           (default package:intonaco)))

(define (intonaco-packages config)
  (list (home-intonaco-configuration-package config)))

(define (intonaco-tmux-fragments config)
  (let ((package (home-intonaco-configuration-package config)))
    (list (file-append package "/share/intonaco/tmux/intonaco.conf")
          (file-append package "/share/intonaco/tmux/ocra.conf"))))

(define home-intonaco-service-type
  (service-type
   (name 'home-intonaco)
   (extensions
    (list (service-extension home-profile-service-type intonaco-packages)
          (service-extension home-tmux-service-type intonaco-tmux-fragments)))
   (default-value (home-intonaco-configuration))
   (description "Install Intonaco, and have tmux load its fragment and the colours
of Ocra.")))
