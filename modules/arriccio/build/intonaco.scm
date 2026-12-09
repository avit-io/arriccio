;;; modules/arriccio/build/intonaco.scm — what building Intonaco does.
;;;
;;; Ordinary procedures over file names: nothing here knows of Guix's packages. To try it by
;;; hand, from `guix repl -L modules`:
;;;
;;;   (use-modules (arriccio build intonaco))
;;;   (install "/tmp/intonaco" SOURCE BOTTEGA EMACS SH FZF TMUX SESSIONIZER)
;;;
;;; where each argument is a directory: the two checkouts, and where each tool is installed.

(define-module (arriccio build intonaco)
  #:use-module (guix build utils)
  #:use-module (ice-9 popen)
  #:use-module (ice-9 textual-ports)
  #:export (install))

(define (script file sh . lines)
  "Write FILE, an executable that SH runs, made of LINES."
  (mkdir-p (dirname file))
  (call-with-output-file file
    (lambda (port)
      (format port "#!~a~%" sh)
      (for-each (lambda (line) (display line port) (newline port)) lines)))
  (chmod file #o555))

(define (ocra-colours emacs ocra what)
  "The colours of Ocra for WHAT, as bottega (its lisp/ is OCRA) writes them."
  (let* ((port (open-pipe* OPEN_READ emacs "--batch" "-Q" "-L" ocra
                           "-l" "bottega-ocra" "-f" "bottega-ocra-batch" what))
         (text (get-string-all port)))
    (unless (zero? (status:exit-val (close-pipe port)))
      (error "bottega-ocra-batch failed for" what))
    text))

(define (write-text file text)
  (call-with-output-file file (lambda (port) (display text port))))

(define (install output source bottega emacs sh fzf tmux sessionizer)
  "Install Intonaco in OUTPUT, from its checkout SOURCE and bottega's checkout BOTTEGA. The
other arguments are the directories where each tool is installed."
  (let ((share   (string-append output "/share/intonaco"))
        (libexec (string-append output "/libexec/intonaco/bin"))
        (bin     (string-append output "/bin"))
        (ocra    (string-append bottega "/lisp"))
        (emacs   (string-append emacs "/bin/emacs"))
        (client  (string-append emacs "/bin/emacsclient"))
        (sh      (string-append sh "/bin/sh")))

    ;; Emacs wants a home, even in batch.
    (setenv "HOME" (getcwd))

    ;; The configuration, read-only where it is installed: the state goes to
    ;; $XDG_STATE_HOME/intonaco, as early-init.el says.
    (mkdir-p share)
    (for-each (lambda (file)
                (copy-recursively (string-append source "/" file)
                                  (string-append share "/" file)))
              '("early-init.el" "init.el" "lisp" "tmux"))
    (make-file-writable (string-append share "/tmux"))
    (install-file (string-append ocra "/bottega-ocra.eld")
                  (string-append share "/ocra"))
    (write-text (string-append share "/tmux/ocra.conf")
                (ocra-colours emacs ocra "tmux"))
    (write-text (string-append share "/tmux/ocra-light.conf")
                (ocra-colours emacs ocra "tmux-light"))

    ;; Emacs under its own name, first on the sessionizer's PATH, so that `emacsclient -a ''`
    ;; starts this one and not a bare one.
    (script (string-append libexec "/emacs") sh
            (string-append "exec " emacs " --init-directory=" share " \"$@\""))
    (symlink client (string-append libexec "/emacsclient"))

    (mkdir-p bin)
    (symlink (string-append libexec "/emacs") (string-append bin "/intonaco"))
    (script (string-append bin "/intonaco-sessionizer") sh
            (string-append "export PATH=" libexec ":" fzf "/bin:" tmux "/bin"
                           "${PATH:+:$PATH}")
            (string-append "exec " sessionizer "/bin/intonaco-sessionizer \"$@\""))))
