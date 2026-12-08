;;; modules/arriccio/pieces/intonaco.scm — the editor: Intonaco on top of the arriccio.
;;;
;;; The package goes in the system profile. The user's home gets ~/.config/tmux/tmux.conf,
;;; which includes Intonaco's fragment and the colours of Ocra straight from the store, and
;;; then ~/.config/tmux/local.conf if there is one: tmux.conf belongs to arriccio, what one
;;; wants to add by hand goes in local.conf.

(define-module (arriccio pieces intonaco)
  #:use-module (gnu services)
  #:use-module (gnu home services)
  #:use-module (guix gexp)
  #:use-module ((arriccio packages intonaco) #:prefix package:)
  #:use-module (arriccio piece)
  #:export (intonaco))

(define tmux.conf
  (mixed-text-file
   "tmux.conf"
   "source-file " package:intonaco "/share/intonaco/tmux/intonaco.conf\n"
   "source-file " package:intonaco "/share/intonaco/tmux/ocra.conf\n"
   "source-file -q ~/.config/tmux/local.conf\n"))

(define intonaco
  (piece
   (name 'intonaco)
   (packages (list package:intonaco))
   (home (list (simple-service 'intonaco-tmux
                               home-xdg-configuration-files-service-type
                               `(("tmux/tmux.conf" ,tmux.conf)))))))
