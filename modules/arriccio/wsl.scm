;;; modules/arriccio/wsl.scm — the base of a machine inside WSL2.
;;;
;;; WSL provides the kernel, the drivers, the network and the root file system: the system
;;; declares none of them. What it needs is a way to start: WSL does not run the distribution's
;;; init, it opens a shell. So root's shell is Guix's `wsl-boot-program`, which starts shepherd
;;; and then opens a login shell as the user.
;;;
;;; Only what WSL imposes is here. The user's account is not: it belongs to the machine (see
;;; arriccio machine), and this base is only told its name, to know whom to log in as.
;;;
;;; This is arriccio's own and not Guix's make-wsl-os, which has changed shape over time
;;; (wsl-os before) and today makes WSL log in as the user directly, so that the boot program,
;;; and with it shepherd and the Guix daemon, never runs. Only wsl-boot-program comes from Guix.

(define-module (arriccio wsl)
  #:use-module (gnu)
  #:use-module (gnu bootloader)
  #:use-module (gnu packages)
  #:use-module (gnu system images wsl2)
  #:use-module (guix build-system trivial)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module ((guix licenses) #:select (fsdg-compatible))
  #:export (wsl-operating-system))

(define nothing
  ;; What stands for the kernel and the bootloader, which WSL provides.
  (package
    (name "nothing")
    (version "0")
    (source #f)
    (build-system trivial-build-system)
    (arguments (list #:builder #~(mkdir #$output)))
    (home-page #f)
    (synopsis "Stands for what WSL provides")
    (description "An empty directory, in place of a kernel or a bootloader.")
    (license (fsdg-compatible "nothing"))))

(define no-bootloader
  (bootloader
   (name 'none)
   (package nothing)
   (configuration-file "/dev/null")
   (configuration-file-generator (lambda _ (plain-file "no-bootloader" "")))
   (installer #~(const #t))))

(define (wsl.conf host-name)
  ;; Read by WSL when it starts the distribution. The default user is root: its shell is the
  ;; boot program, which then becomes the user.
  (plain-file "wsl.conf"
              (string-append "[user]\ndefault=root\n\n"
                             "[boot]\nsystemd=false\n\n"
                             "[automount]\nenabled=true\nroot=/mnt\n"
                             "options=metadata,umask=22,fmask=11\n\n"
                             "[network]\nhostname=" host-name "\n"
                             "generateHosts=true\ngenerateResolvConf=true\n\n"
                             "[interop]\nenabled=true\nappendWindowsPath=true\n")))

(define* (wsl-operating-system #:key login host-name (timezone "Etc/UTC"))
  "An operating system for WSL2 that, once started, opens a shell as LOGIN. The account
itself is not made here: the machine built on this base must have it."
  (operating-system
    (host-name host-name)
    (timezone timezone)
    (bootloader (bootloader-configuration (bootloader no-bootloader)))
    (kernel nothing)
    (initrd (lambda _ (plain-file "no-initrd" "")))
    (initrd-modules '())
    (firmware '())
    ;; WSL mounts "/" before anything of ours runs; Guix never mounts it itself, but `guix
    ;; system reconfigure` wants it declared, and it says where the store is. Image builds
    ;; replace it with their own.
    (file-systems (list (file-system
                          (device "none")
                          (mount-point "/")
                          (type "ext4")
                          (check? #f))))
    (users (cons (user-account
                  (inherit %root-account)
                  (shell (wsl-boot-program login)))
                 %base-user-accounts))
    ;; Root cannot log in (its shell is the boot program) and the user has no password: the
    ;; Windows session is the boundary, so wheel needs none. This is WSL's rule, which is why
    ;; it is here and not with the account.
    (sudoers-file
     (plain-file "sudoers"
                 (string-append (plain-file-content %sudoers-specification)
                                "%wheel ALL=(ALL) NOPASSWD: ALL\n")))
    (services
     (list (service guix-service-type)
           (simple-service 'wsl-conf etc-service-type
                           `(("wsl.conf" ,(wsl.conf host-name))))
           (service special-files-service-type
                    `(("/bin/sh" ,(file-append (specification->package "bash") "/bin/bash"))
                      ("/bin/mount" ,(file-append (specification->package "util-linux")
                                                  "/bin/mount"))
                      ("/usr/bin/env" ,(file-append (specification->package "coreutils")
                                                    "/bin/env"))))))))
