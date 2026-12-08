;;; modules/arriccio/machines/work.scm — the work machine: Guix System inside WSL2.
;;;
;;; WSL provides the kernel, the drivers and the network: there is no
;;; bootloader, no kernel, no firmware and no file system to declare. Guix's
;;; own wsl-os takes care of that, including the program that boots shepherd
;;; when WSL starts the distribution; this file only adds what is ours.

(define-module (arriccio machines work)
  #:use-module (gnu)
  #:use-module (gnu system images wsl2)
  #:use-module (guix gexp)
  #:use-module (arriccio piece)
  #:use-module (arriccio pieces base)
  #:use-module (arriccio pieces corporate-ca)
  #:use-module (arriccio pieces intonaco)
  #:export (work
            %user))

(define %user
  ;; The account WSL logs into. wsl-os runs a boot program as root's shell,
  ;; which starts the system and then a login shell as this user.
  "avit")

(define %pieces
  (list base
        (corporate-ca)
        intonaco))

(define work
  (operating-system
    (inherit wsl-os)
    (host-name "arriccio")
    (timezone "Europe/Rome")
    (locale "en_US.utf8")
    ;; WSL mounts the root file system before anything of ours runs; Guix
    ;; never mounts "/" itself, but `guix system reconfigure` wants it
    ;; declared, and it must say where the store is. Image builds replace it
    ;; with their own.
    (file-systems (list (file-system
                          (device "none")
                          (mount-point "/")
                          (type "ext4")
                          (check? #f))))
    (users (cons* (user-account
                   (name %user)
                   (group "users")
                   (supplementary-groups '("wheel")))
                  (user-account
                   (inherit %root-account)
                   (shell (wsl-boot-program %user)))
                  %base-user-accounts))
    ;; Root cannot log in (its shell is the boot program) and the account has
    ;; no password: the Windows session is the boundary, so wheel needs none.
    (sudoers-file
     (plain-file "sudoers"
                 (string-append (plain-file-content %sudoers-specification)
                                "%wheel ALL=(ALL) NOPASSWD: ALL\n")))
    (packages (append (pieces-packages %pieces)
                      %base-packages))
    (services (append (pieces-system-services %pieces)
                      (operating-system-user-services wsl-os)))))
