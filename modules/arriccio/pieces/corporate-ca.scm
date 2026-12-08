;;; modules/arriccio/pieces/corporate-ca.scm — trust extra certificate authorities.
;;;
;;; Behind a TLS-inspecting proxy (Netskope and the like) every HTTPS
;;; connection is signed by the company's CA. Guix finds authorities in
;;; /etc/ssl/certs, which on Guix System is the etc/ssl/certs directory of the
;;; system profile: a package that installs a .pem there is enough, for the
;;; daemon's substitutes, for git and for guix pull. The profile hook also adds
;;; it to /etc/ssl/certs/ca-certificates.crt.
;;;
;;; The certificates are not part of this repository: they are read from
;;; local/ca/*.pem, next to the checkout, and that directory is in .gitignore.

(define-module (arriccio pieces corporate-ca)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix build-system trivial)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (ice-9 ftw)
  #:use-module (srfi srfi-26)
  #:use-module (arriccio piece)
  #:export (corporate-ca
            %local-ca-directory))

(define %local-ca-directory
  ;; ROOT/modules/arriccio/pieces/corporate-ca.scm → ROOT/local/ca. When
  ;; arriccio is used as a pulled channel there is no checkout, and no
  ;; local/ca: the piece is then empty.
  (let ((self (search-path %load-path "arriccio/pieces/corporate-ca.scm")))
    (and self
         (let loop ((dir (canonicalize-path self)) (up 4))
           (if (zero? up)
               (string-append dir "/local/ca")
               (loop (dirname dir) (- up 1)))))))

(define (pem-files directory)
  (if (and directory (file-exists? directory))
      (map (cut string-append directory "/" <>)
           (or (scandir directory (cut string-suffix? ".pem" <>)) '()))
      '()))

(define (ca-package files)
  (package
    (name "corporate-ca")
    (version "0")
    (source #f)
    (build-system trivial-build-system)
    (arguments
     (list
      #:modules '((guix build utils))
      #:builder
      #~(begin
          (use-modules (guix build utils))
          (let ((certs (string-append #$output "/etc/ssl/certs")))
            (mkdir-p certs)
            (for-each (lambda (pem)
                        (copy-file pem
                                   (string-append certs "/"
                                                  (strip-store-file-name pem))))
                      '#$(map (lambda (file)
                                (local-file (canonicalize-path file)
                                            (basename file)))
                              files))))))
    (home-page #f)
    (synopsis "Certificate authorities of the local network")
    (description "The @file{.pem} files found in @file{local/ca} when the
system was built, installed in @file{etc/ssl/certs}.")
    (license license:public-domain)))

(define* (corporate-ca #:optional (directory %local-ca-directory))
  "Return a piece that trusts every .pem in DIRECTORY, or an empty piece if
there is none."
  (let ((files (pem-files directory)))
    (piece
     (name 'corporate-ca)
     (packages (if (null? files) '() (list (ca-package files)))))))
