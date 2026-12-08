;;; modules/arriccio/piece.scm — the unit arriccio is made of.
;;;
;;; A piece is a named bundle of what one concern adds to a machine: system
;;; services, Guix Home services, packages. A machine is a list of pieces
;;; applied on top of a base operating-system. Pieces are plain values, so
;;; they compose with ordinary Scheme (list, append, procedures that take
;;; arguments and return a piece).

(define-module (arriccio piece)
  #:use-module (guix records)
  #:use-module (srfi srfi-1)
  #:export (piece
            piece?
            piece-name
            piece-system
            piece-home
            piece-packages
            pieces-system-services
            pieces-home-services
            pieces-packages))

(define-record-type* <piece> piece make-piece
  piece?
  (name     piece-name)                         ;symbol
  (system   piece-system   (default '()))       ;list of system services
  (home     piece-home     (default '()))       ;list of Guix Home services
  (packages piece-packages (default '())))      ;list of packages

(define (pieces-system-services pieces)
  (append-map piece-system pieces))

(define (pieces-home-services pieces)
  (append-map piece-home pieces))

(define (pieces-packages pieces)
  (append-map piece-packages pieces))
