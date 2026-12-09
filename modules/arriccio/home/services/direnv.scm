;;; modules/arriccio/home/services/direnv.scm — direnv, as a home service.
;;;
;;; direnv gives a directory its own environment on entering it: that is how a project gets
;;; its tools (see manifest.scm and .envrc). It takes three things: the program, its hook in
;;; the shell, and `use profile` in its library, so it is a service type.
;;;
;;; `use profile` is this home's side of a relation with a project's profile. Of the other
;;; side it knows two names, `guix` and `envrc-fragments` (arriccio packages direnv): not
;;; which fragments there are, nor what a manifest holds.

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

(define (direnv-library _)
  `(("direnv/lib/profile.sh" ,(local-file "direnv/profile.sh"))))

(define home-direnv-service-type
  (service-type
   (name 'home-direnv)
   (extensions
    (list (service-extension home-profile-service-type direnv-packages)
          (service-extension home-bash-service-type direnv-bash)
          (service-extension home-xdg-configuration-files-service-type direnv-library)))
   (default-value #f)
   (description "Install direnv, hook it into Bash, and give it @code{use profile}.")))
