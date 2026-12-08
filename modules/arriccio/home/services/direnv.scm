;;; modules/arriccio/home/services/direnv.scm — direnv, as a home service.
;;;
;;; direnv gives a directory its own environment on entering it: that is how a project gets
;;; its tools (see manifest.scm and .envrc). It takes two things, the program and its hook in
;;; the shell, so it is a service type.

(define-module (arriccio home services direnv)
  #:use-module (gnu home services)
  #:use-module (gnu home services shells)
  #:use-module (gnu packages)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (home-direnv-service-type))

(define (direnv-packages _)
  (list (specification->package "direnv")))

(define (direnv-bash _)
  (home-bash-extension
   (bashrc (list (plain-file "direnv.bash"
                             "eval \"$(direnv hook bash)\"\n")))))

(define home-direnv-service-type
  (service-type
   (name 'home-direnv)
   (extensions
    (list (service-extension home-profile-service-type direnv-packages)
          (service-extension home-bash-service-type direnv-bash)))
   (default-value #f)
   (description "Install direnv and hook it into Bash.")))
