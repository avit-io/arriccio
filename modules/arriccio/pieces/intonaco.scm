;;; modules/arriccio/pieces/intonaco.scm — the editor: Intonaco on top of the arriccio.
;;;
;;; For now in the system profile, for every user. Its tmux fragment is not wired in:
;;; that belongs to the user's home, and arriccio has no Guix Home yet. Until then, in
;;; ~/.config/tmux/tmux.conf:
;;;
;;;   source-file /run/current-system/profile/share/intonaco/tmux/intonaco.conf
;;;   source-file /run/current-system/profile/share/intonaco/tmux/ocra.conf

(define-module (arriccio pieces intonaco)
  #:use-module ((arriccio packages intonaco) #:prefix package:)
  #:use-module (arriccio piece)
  #:export (intonaco))

(define intonaco
  (piece
   (name 'intonaco)
   (packages (list package:intonaco))))
