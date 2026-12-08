;;; system.scm — the machine: Guix System inside WSL2.
;;;
;;; Guix's answer to "what is this machine" is one value, an operating-system, and this file is
;;; that value. `make check` evaluates it, `make image` turns it into what `wsl --import`
;;; reads, `make reconfigure` applies it to the machine that is running.

(use-modules (gnu)
             (gnu home)
             (gnu services guix)
             (gnu system images wsl2)
             (gnu packages package-management)
             (guix channels)
             (guix packages)
             (guix build-system trivial)
             ((guix licenses) #:select (fsdg-compatible)))

(define %user "avit")
(define %host-name "arriccio")

;; The Guix inside the machine is the one the machine was built from: same channels, same
;; commits. `guix shell` in a project then draws from the same world, with nothing to pull.
(define %channels (load "channels-lock.scm"))

;; The user's home is a value of its own, in home.scm. The machine deploys it when it starts
;; and at every reconfigure: there is no `guix home reconfigure` to run apart.
(define %home (load "home.scm"))

;;;
;;; What WSL imposes.
;;;
;;; WSL provides the kernel, the drivers, the network and the root file system: the system
;;; declares none of them. What it needs is a way to start: WSL does not run the
;;; distribution's init, it opens a shell. So root's shell is Guix's `wsl-boot-program`, which
;;; starts shepherd and then opens a login shell as the user.
;;;
;;; Guix has its own base for WSL (make-wsl-os), but today it makes WSL log in as the user
;;; directly, so that the boot program, and with it shepherd and the Guix daemon, never runs.
;;; Only wsl-boot-program is taken from there.

(define nothing
  ;; What stands for the kernel and the bootloader.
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

(define wsl.conf
  ;; Read by WSL when it starts the distribution. The default user is root: its shell is the
  ;; boot program, which then becomes the user.
  (plain-file "wsl.conf"
              (string-append "[user]\ndefault=root\n\n"
                             "[boot]\nsystemd=false\n\n"
                             "[automount]\nenabled=true\nroot=/mnt\n"
                             "options=metadata,umask=22,fmask=11\n\n"
                             "[network]\nhostname=" %host-name "\n"
                             "generateHosts=true\ngenerateResolvConf=true\n\n"
                             "[interop]\nenabled=true\nappendWindowsPath=true\n")))

;;;
;;; The machine.
;;;

(operating-system
  (host-name %host-name)
  (timezone "Europe/Rome")

  (bootloader (bootloader-configuration (bootloader no-bootloader)))
  (kernel nothing)
  (initrd (lambda _ (plain-file "no-initrd" "")))
  (initrd-modules '())
  (firmware '())
  ;; WSL mounts "/" before anything of ours runs; Guix never mounts it itself, but `guix
  ;; system reconfigure` wants it declared. Image builds replace it with their own.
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
  ;; Root cannot log in (its shell is the boot program) and the user has no password: the
  ;; Windows session is the boundary, so wheel needs none.
  (sudoers-file
   (plain-file "sudoers"
               (string-append (plain-file-content %sudoers-specification)
                              "%wheel ALL=(ALL) NOPASSWD: ALL\n")))

  ;; Only what it takes to clone this repository and apply it. One's own tools belong to the
  ;; home (home.scm), a language's tools to the project that uses it.
  (packages (append (specifications->packages '("git" "make" "curl" "nss-certs"))
                    %base-packages))

  (services
   (list (service guix-service-type
                  (guix-configuration
                   (channels %channels)
                   (guix (guix-for-channels %channels))))
         (service guix-home-service-type
                  `((,%user ,%home)))
         (simple-service 'wsl-conf etc-service-type
                         `(("wsl.conf" ,wsl.conf)))
         (service special-files-service-type
                  `(("/bin/sh" ,(file-append (specification->package "bash") "/bin/bash"))
                    ("/bin/mount" ,(file-append (specification->package "util-linux")
                                                "/bin/mount"))
                    ("/usr/bin/env" ,(file-append (specification->package "coreutils")
                                                  "/bin/env")))))))
