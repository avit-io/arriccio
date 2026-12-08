;;; site.el --- Arriccio's site, from its Org files  -*- lexical-binding: t; -*-

;; The site is the documentation as it is in the repository: README.org becomes index.html, every
;; doc/*.org its page, with Ocra's colours (tools/site.css) and the logo in Ocra's ink.
;;
;;   emacs --batch -l tools/site.el     the site, in _site/
;;
;; Links between Org files become links between pages (`org-html-link-org-files-as-html').

;;; Code:

(require 'ox-html)
(defvar logo-main nil)                  ; logo.el as a library, not as a program
(load (expand-file-name "logo.el" (file-name-directory load-file-name)) nil t)

(defconst site-root
  (file-name-as-directory (expand-file-name ".." (file-name-directory load-file-name))))
(defconst site-out (expand-file-name "_site/" site-root))

(setq org-html-doctype "html5"
      org-html-html5-fancy t
      org-html-head-include-default-style nil
      org-html-head-include-scripts nil
      org-html-validation-link nil
      org-html-postamble nil
      org-html-link-org-files-as-html t
      org-export-with-toc nil
      org-export-with-section-numbers nil
      org-export-with-author nil
      org-export-with-date nil
      org-export-with-sub-superscripts nil
      org-html-htmlize-output-type nil   ; code blocks plain, coloured by the style sheet
      make-backup-files nil)

(defun site--logo-in-ink (html _backend _info)
  "On the site the logo has no white ground: Ocra's ink on the page's plaster."
  (replace-regexp-in-string "src=\"logo.svg\"" "src=\"logo-page.svg\"" html t t))

(defun site--export (org html css)
  "Export the file ORG to HTML, linking the style sheet CSS."
  (let ((org-html-head (format "<link rel=\"stylesheet\" href=\"%s\">\n<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">" css))
        (org-export-filter-final-output-functions '(site--logo-in-ink)))
    (make-directory (file-name-directory html) t)
    (with-current-buffer (find-file-noselect org)
      (org-export-to-file 'html html)
      (kill-buffer))))

(when noninteractive
  (delete-directory site-out t)
  (make-directory site-out t)
  (site--export (expand-file-name "README.org" site-root)
                (expand-file-name "index.html" site-out)
                "site.css")
  (dolist (org (directory-files (expand-file-name "doc" site-root) t "\\.org\\'"))
    (site--export org
                  (expand-file-name (concat "doc/" (file-name-base org) ".html") site-out)
                  "../site.css"))
  (copy-file (expand-file-name "tools/site.css" site-root) (expand-file-name "site.css" site-out))
  (with-temp-file (expand-file-name "logo-page.svg" site-out)
    (insert (logo-svg (logo-dots) nil "#15130f")))
  (setq command-line-args-left nil))

;;; site.el ends here
