;;; modules/arriccio/packages/intonaco.scm — Intonaco, packaged for Guix.
;;;
;;; The same shape as intonaco's nix/intonaco.nix:
;;;
;;;   bin/intonaco                  Emacs with Intonaco's configuration
;;;   bin/intonaco-sessionizer      with fzf, tmux and the Emacs above first on the PATH
;;;   libexec/intonaco/bin/emacs    the same Emacs under its usual name, so that
;;;                                 `emacsclient -a ''` starts this one and not a bare one
;;;   share/intonaco/               early-init.el, init.el, lisp/, tmux/, ocra/
;;;   share/intonaco/tmux/ocra.conf the colours of Ocra for tmux, written by bottega
;;;
;;; The Emacs packages are propagated, as Guix does for Emacs: installed in a profile they
;;; end up on EMACSLOADPATH, the tree-sitter grammars on TREE_SITTER_GRAMMAR_PATH.
;;;
;;; Dependencies are looked up by name, newest first, when the package is used (the input
;;; fields are thunks): a package that the pinned Guix does not have is skipped, and two
;;; that Guix may lack have a fallback defined here.

(define-module (arriccio packages intonaco)
  #:use-module (gnu packages)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix utils) #:select (version>?))
  #:use-module (guix build-system)
  #:use-module (guix build-system emacs)
  #:use-module (guix build-system go)
  #:use-module (guix build-system trivial)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (srfi srfi-1)
  #:use-module (ice-9 match)
  #:export (intonaco
            intonaco-sessionizer))

;;;
;;; Sources. To update: change the commit, then
;;;   git clone URL dir && git -C dir checkout COMMIT && guix hash -x --serializer=nar dir
;;;

(define %intonaco-commit "1af84d6b105ece606fc0e25f3d015bf13ac504d5") ;2026-12-06
(define %intonaco-version (git-version "0.1.0" "0" %intonaco-commit))

(define %intonaco-source
  (origin
    (method git-fetch)
    (uri (git-reference
          (url "https://github.com/avit-io/intonaco")
          (commit %intonaco-commit)))
    (file-name (git-file-name "intonaco" %intonaco-version))
    (sha256
     (base32 "1j95xy8plb1fkrjyanlyr989khc0538bbi773y2cn89c9273drpg"))))

;; From bottega only Ocra: lisp/bottega-ocra.eld (the palette) and lisp/bottega-ocra.el
;; (what writes the colours for tmux).
(define %bottega-commit "14501fe29fdf9338ae2b27bdd88c0a45dc118c5f") ;2026-12-06

(define %bottega-source
  (origin
    (method git-fetch)
    (uri (git-reference
          (url "https://github.com/avit-io/bottega")
          (commit %bottega-commit)))
    (file-name (git-file-name "bottega" (git-version "0" "0" %bottega-commit)))
    (sha256
     (base32 "017laly5bza0y3vjm8b99ijr2yi2rdi9bi9qfv7pn4cn5qxmkpj9"))))

;;;
;;; Looking packages up.
;;;

(define (guix-package name)
  "The newest package of Guix called NAME, or #f."
  (match (find-packages-by-name name)
    ((package . _) package)
    (() #f)))

(define (guix-package* name)
  "Like `guix-package', but NAME must be there."
  (or (guix-package name)
      (error "arriccio: Guix has no package called" name)))

(define (tree-sitter-grammars)
  "Every tree-sitter grammar Guix has, like nixpkgs' with-all-grammars: for each name the
newest version only, since a profile cannot hold two of the same name."
  (let ((newest (make-hash-table)))
    (fold-packages (lambda (package _)
                     (when (eq? 'tree-sitter
                                (build-system-name (package-build-system package)))
                       (let ((known (hash-ref newest (package-name package))))
                         (when (or (not known)
                                   (version>? (package-version package)
                                              (package-version known)))
                           (hash-set! newest (package-name package) package)))))
                   #f)
    ;; Sorted, so that the same Guix gives the same profile.
    (sort (hash-map->list (lambda (_ package) package) newest)
          (lambda (a b) (string<? (package-name a) (package-name b))))))

;;;
;;; Fallbacks: used only if the pinned Guix has no package of that name. Not exported, so
;;; that looking packages up by name never finds them.
;;;

(define emacs-treesit-auto/fallback
  (package
    (name "emacs-treesit-auto")
    (version "1.0.9")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/renzmann/treesit-auto")
             (commit "3106c739c2a84bec2cb671997fe074e5dd5dd967")))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1b7kx2mm0xpab8vhnsysral0bgp3ydk01k42j7w0as7ip3m0pkxf"))))
    (build-system emacs-build-system)
    ;; It requires treesit: compiled with an Emacs that has tree-sitter, not emacs-minimal.
    (arguments (list #:emacs (guix-package* "emacs-no-x")))
    (home-page "https://github.com/renzmann/treesit-auto")
    (synopsis "Use tree-sitter modes when their grammar is available")
    (description "treesit-auto picks the tree-sitter major mode for a file when the
grammar for its language is installed, and the usual mode otherwise.")
    (license license:gpl3+)))

(define emacs-gleam-ts-mode/fallback
  (package
    (name "emacs-gleam-ts-mode")
    (version "0.1.0")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/gleam-lang/gleam-mode")
             (commit "0249335394d97b9abf8ffab546ce1b9df92c5f0f")))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0a0v5l3sl6ba47a376rri0zfm4mngm2ii8n6cqki745slk5wxgi2"))))
    (build-system emacs-build-system)
    (arguments (list #:emacs (guix-package* "emacs-no-x")))
    (home-page "https://github.com/gleam-lang/gleam-mode")
    (synopsis "Tree-sitter major mode for Gleam")
    (description "gleam-ts-mode is a major mode for the Gleam programming language,
based on Emacs's built-in tree-sitter support.")
    (license (list license:asl2.0 license:gpl3+))))

(define (emacs-packages)
  "The Emacs packages of nix/intonaco.nix, as Guix names them."
  (append
   (filter-map guix-package
               '(;; search
                 "emacs-vertico" "emacs-orderless" "emacs-marginalia" "emacs-consult"
                 ;; code
                 "emacs-envrc" "emacs-racket-mode" "emacs-magit" "emacs-vundo"
                 "emacs-haskell-mode" "emacs-nix-mode"
                 ;; keys: built into Emacs from 30 on, so Guix may not have it
                 "emacs-which-key"))
   (list (or (guix-package "emacs-treesit-auto") emacs-treesit-auto/fallback)
         (or (guix-package "emacs-gleam-ts-mode") emacs-gleam-ts-mode/fallback))
   (tree-sitter-grammars)))

;;;
;;; The packages.
;;;

(define intonaco-sessionizer
  (package
    (name "intonaco-sessionizer")
    (version %intonaco-version)
    (source %intonaco-source)
    (build-system go-build-system)
    (arguments
     (list #:import-path "github.com/avit-io/intonaco/cmd/intonaco-sessionizer"
           #:unpack-path "github.com/avit-io/intonaco"
           #:install-source? #f
           ;; go.mod says go 1.22: the newest Go of Guix, not the default.
           #:go (guix-package* "go")))
    (home-page "https://github.com/avit-io/intonaco")
    (synopsis "Pick a project and open its tmux session with Emacs")
    (description "intonaco-sessionizer is Primeagen's tmux-sessionizer with Emacs: it
picks a project with fzf and brings the terminal into its tmux session, with an Emacs
daemon named like the session.")
    ;; The repository declares no licence.
    (license #f)))

(define intonaco
  (package
    (name "intonaco")
    (version %intonaco-version)
    (source %intonaco-source)
    (build-system trivial-build-system)
    (arguments
     (list
      #:modules '((guix build utils))
      #:builder
      (with-imported-modules '((guix build utils))
        #~(begin
            (use-modules (guix build utils)
                         (ice-9 popen)
                         (ice-9 textual-ports))
            (let* ((share   (string-append #$output "/share/intonaco"))
                   (libexec (string-append #$output "/libexec/intonaco/bin"))
                   (bin     (string-append #$output "/bin"))
                   (emacs   #$(file-append (guix-package* "emacs-no-x") "/bin/emacs"))
                   (client  #$(file-append (guix-package* "emacs-no-x") "/bin/emacsclient"))
                   (sh      #$(file-append (guix-package* "bash-minimal") "/bin/sh"))
                   (ocra    (string-append #$%bottega-source "/lisp")))

              (define (script file . lines)
                (call-with-output-file file
                  (lambda (port)
                    (format port "#!~a~%" sh)
                    (for-each (lambda (line) (display line port) (newline port))
                              lines)))
                (chmod file #o555))

              (define (ocra-output what file)
                ;; bottega writes the colours of Ocra for WHAT on standard output.
                (let* ((port (open-pipe* OPEN_READ emacs "--batch" "-Q" "-L" ocra
                                         "-l" "bottega-ocra" "-f" "bottega-ocra-batch"
                                         what))
                       (text (get-string-all port)))
                  (unless (zero? (status:exit-val (close-pipe port)))
                    (error "bottega-ocra-batch failed for" what))
                  (call-with-output-file file (lambda (out) (display text out)))))

              (setenv "HOME" (getcwd))

              ;; The configuration, read-only in the store: the state goes to
              ;; $XDG_STATE_HOME/intonaco, as early-init.el says.
              (mkdir-p share)
              (for-each (lambda (file)
                          (copy-recursively (string-append #$%intonaco-source "/" file)
                                            (string-append share "/" file)))
                        '("early-init.el" "init.el" "lisp" "tmux"))
              (make-file-writable (string-append share "/tmux"))
              (install-file (string-append ocra "/bottega-ocra.eld")
                            (string-append share "/ocra"))
              (ocra-output "tmux" (string-append share "/tmux/ocra.conf"))
              (ocra-output "tmux-light" (string-append share "/tmux/ocra-light.conf"))

              ;; Emacs under its own name, first on the sessionizer's PATH.
              (mkdir-p libexec)
              (script (string-append libexec "/emacs")
                      (string-append "exec " emacs " --init-directory=" share " \"$@\""))
              (symlink client (string-append libexec "/emacsclient"))

              (mkdir-p bin)
              (symlink (string-append libexec "/emacs") (string-append bin "/intonaco"))
              (script (string-append bin "/intonaco-sessionizer")
                      (string-append "export PATH=" libexec ":"
                                     #$(file-append (guix-package* "fzf") "/bin") ":"
                                     #$(file-append (guix-package* "tmux") "/bin")
                                     "${PATH:+:$PATH}")
                      (string-append "exec "
                                     #$(file-append intonaco-sessionizer
                                                    "/bin/intonaco-sessionizer")
                                     " \"$@\"")))))))
    (propagated-inputs
     ;; Emacs itself too: its search paths (EMACSLOADPATH, TREE_SITTER_GRAMMAR_PATH) are
     ;; what puts the packages below in its reach.
     (append (list (guix-package* "emacs-no-x"))
             (emacs-packages)
             ;; On the PATH for racket-mode, consult-ripgrep, envrc; tmux for the sessions.
             (filter-map guix-package '("racket" "ripgrep" "direnv" "tmux"))))
    (home-page "https://github.com/avit-io/intonaco")
    (synopsis "Emacs as one wants it: the look, and the standard tools")
    (description "Intonaco is an Emacs configuration for those who come from Neovim and
work one project per tmux session: a fast search, a bare screen, the colours of Ocra.")
    ;; The repository declares no licence.
    (license #f)))
