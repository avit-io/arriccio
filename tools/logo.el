;;; logo.el --- Arriccio's logo  -*- lexical-binding: t; -*-

;; The logo, stippled like bottega's, Scalpello's and Intonaco's. A piece of wall on a floor in
;; perspective: on the left the bare bricks, then the arriccio, the coarse lime that comes before
;; the intonaco, rough and grainy, spread up to an edge that wanders. On it the sinopia, the
;; drawing in red earth that the painter sketches on the arriccio: a halo and the lines that
;; square it. In front, laid on the ground, the float (the frattazzo) that spread it.
;;
;;   emacs --batch -l tools/logo.el > logo.svg             the image, black on white
;;   emacs --batch -l tools/logo.el page > logo-page.svg   Ocra's ink, no background
;;   rsvg-convert logo.svg -o logo.png                     a raster preview
;;
;; Deterministic: the same seed, the same dots. The generator is Racket's (MRG32k3a), started where
;; Racket's (random-seed 1305) leaves it, as for Intonaco's logo.

;;; Code:

;;;; The generator

(defun logo--generator (racket-state)
  "A generator from RACKET-STATE, the vector of `pseudo-random-generator->vector'."
  (let ((v racket-state))
    ;; Racket lists the newest first: x12 x11 x10 x22 x21 x20
    (vector (aref v 2) (aref v 1) (aref v 0) (aref v 5) (aref v 4) (aref v 3))))

(defun logo--random (s)
  "The next number of S in (0, 1), as Racket's (random) gives it."
  (let ((p1 (mod (- (* 1403580 (aref s 1)) (* 810728 (aref s 0))) 4294967087))
        (p2 (mod (- (* 527612 (aref s 5)) (* 1370589 (aref s 3))) 4294944443)))
    (aset s 0 (aref s 1)) (aset s 1 (aref s 2)) (aset s 2 p1)
    (aset s 3 (aref s 4)) (aset s 4 (aref s 5)) (aset s 5 p2)
    (* (float (1+ (if (> p1 p2) (- p1 p2) (+ (- p1 p2) 4294967087)))) (/ 1.0 4294967088))))

(defun logo--sqr (x) (* x x))

(defconst logo-side 400)

;; The vanishing point on the horizon: everything that recedes goes there.
(defconst logo-fx 300) (defconst logo-horizon 30)

;;;; The wall
;; The front face is a rectangle; the top face comes from pushing the upper edge towards the
;; vanishing point, the side face is the thickness of the wall, in shadow.

(defconst logo-left 40) (defconst logo-right 262) (defconst logo-top 92) (defconst logo-bottom 286)
(defconst logo-depth 0.16)
(defun logo--towards-vanishing (x y tt)
  (cons (+ x (* (- logo-fx x) tt)) (+ y (* (- logo-horizon y) tt))))
(defconst logo-left-back (car (logo--towards-vanishing logo-left logo-top logo-depth)))
(defconst logo-top-back (cdr (logo--towards-vanishing logo-left logo-top logo-depth)))
(defconst logo-right-back (car (logo--towards-vanishing logo-right logo-top logo-depth)))

(defun logo--on-front-face (x y)
  (and (<= logo-left x logo-right) (<= logo-top y logo-bottom)))

(defun logo--on-side-face (x y)                 ; on the right, towards the vanishing point
  (and (<= logo-right x logo-right-back)
       (let* ((tt (/ (- x logo-right) (- logo-right-back logo-right)))
              (up (+ logo-top (* tt (- logo-top-back logo-top))))
              (down (+ logo-bottom
                       (* tt (- (+ logo-bottom (* (- logo-horizon logo-bottom) logo-depth)) logo-bottom)))))
         (<= up y down))))

(defun logo--on-top-face (x y)
  (and (<= logo-top-back y logo-top)
       (let* ((tt (/ (- logo-top y) (- logo-top logo-top-back)))
              (l (+ logo-left (* tt (- logo-left-back logo-left))))
              (r (+ logo-right (* tt (- logo-right-back logo-right)))))
         (<= l x r))))

;;;; The bricks
;; Courses of bricks, every other one shifted by half a brick; the mortar between them is pale.

(defconst logo-course 15) (defconst logo-brick 36)

(defun logo--bricks (x y)
  (let* ((row (floor (/ (- y logo-top) logo-course)))
         (shift (if (= 0 (logand row 1)) 0 (/ logo-brick 2)))
         (in-row (- (- y logo-top) (* row logo-course)))
         (in-brick (mod (+ (- x logo-left) shift) logo-brick)))
    (if (or (< in-row 3.4) (< in-brick 3.4))
        0.04
      (+ 0.66 (* 0.12 (sin (+ (* 1.7 row) (* 2.3 (floor (/ (+ (- x logo-left) shift) logo-brick))))))))))

;;;; The arriccio
;; Coarse lime with sand in it: a grain that changes every few dots, never smooth. The grain is
;; a hash of the cell, so it is the same at every run.

(defun logo--grain (x y)
  "A value in [0, 1) that changes every 5 units: the sand in the lime."
  (let ((v (* 43758.5453 (sin (+ (* 12.9898 (floor (/ x 5.0))) (* 78.233 (floor (/ y 5.0))))))))
    (- v (ffloor v))))

(defun logo--edge (y)
  "Where the arriccio begins, at height Y: a ragged edge, as the float leaves it."
  (+ 108 (* 9 (sin (/ y 14.0))) (* 4 (sin (/ y 5.1))) (* 1.5 (sin (/ y 2.3)))))

;;;; The sinopia
;; A halo, and the lines that square it: the drawing under the fresco, before the intonaco.

(defconst logo-halo-x 192) (defconst logo-halo-y 176) (defconst logo-halo-r 46)

(defun logo--sinopia (x y)
  (let ((ring (abs (- (sqrt (+ (logo--sqr (- x logo-halo-x)) (logo--sqr (- y logo-halo-y))))
                      logo-halo-r))))
    (cond ((< ring 1.9) 0.92)                                         ; the halo, firm
          ((< (abs (- x logo-halo-x)) 1.1) 0.8)                       ; the plumb line
          ((< (abs (- y logo-halo-y)) 1.1) 0.8)                       ; the horizontal
          ((and (< (abs (- y (+ logo-halo-y logo-halo-r 34))) 0.8)    ; the shoulders, below
                (< (abs (- x logo-halo-x)) 70))
           0.8))))

(defun logo--wall (x y)
  (let ((e (logo--edge y)))
    (cond ((< x (- e 4)) (logo--bricks x y))
          ((< x e) 0.9)                               ; the cut edge of the arriccio, in its thickness
          ((< x (+ e 2)) 0.02)                        ; the edge catches the light
          ((and (> x (+ e 14)) (logo--sinopia x y)))
          (t (+ 0.12 (* 0.42 (expt (logo--grain x y) 2)))))))   ; the arriccio: rough, grainy

;;;; The float, laid on the ground
;; A board seen from above in perspective, with its handle standing on it; the handle throws a
;; shadow on the board, the board one on the floor.

(defconst logo-board '((64 . 338) (224 . 322) (242 . 362) (78 . 382)))

(defun logo--cross (a b x y)
  (- (* (- (car b) (car a)) (- y (cdr a))) (* (- (cdr b) (cdr a)) (- x (car a)))))

(defun logo--in-board (x y)
  (let ((corners logo-board) (inside t))
    (dotimes (k 4)
      (let ((a (nth k corners)) (b (nth (mod (1+ k) 4) corners)))
        (when (< (logo--cross a b x y) 0) (setq inside nil))))
    inside))

(defun logo--near-board-rim (x y)
  (let ((corners logo-board) (near nil))
    (dotimes (k 4)
      (let* ((a (nth k corners)) (b (nth (mod (1+ k) 4) corners))
             (len (sqrt (+ (logo--sqr (- (car b) (car a))) (logo--sqr (- (cdr b) (cdr a)))))))
        (when (< (abs (/ (logo--cross a b x y) len)) 2.4) (setq near t))))
    near))

(defun logo--segment-distance (x y ax ay bx by)
  (let* ((dx (- bx ax)) (dy (- by ay))
         (tt (max 0 (min 1 (/ (+ (* (- x ax) dx) (* (- y ay) dy)) (+ (* dx dx) (* dy dy)))))))
    (sqrt (+ (logo--sqr (- x (+ ax (* tt dx)))) (logo--sqr (- y (+ ay (* tt dy))))))))

(defconst logo-handle '(116 334 186 327))      ; raised above the board's middle

(defun logo--float (x y &optional offset-x offset-y)
  (let* ((x (- x (or offset-x 0))) (y (- y (or offset-y 0)))
         (h (apply #'logo--segment-distance x y logo-handle)))
    (cond ((< h 5.5) (if (< h 1.6) 0.35 0.95))              ; the handle, a line of light on it
          ((logo--in-board x y)
           (cond ((logo--near-board-rim x y) 0.9)           ; the rim of the board
                 ((< (apply #'logo--segment-distance (- x 3) (- y -9) logo-handle) 6) 0.7)
                 (t (+ 0.46 (* 0.12 (sin (/ (+ (* 0.1 x) y) 2.2)))))))))) ; the grain of the wood

;;;; The floor
;; Square tiles in central perspective, as in the other logos; far away they fade.

(defconst logo-eye 60) (defconst logo-tile 24) (defconst logo-half-width 4)

(defun logo--floor-tiles (x y)
  (if (<= y logo-horizon)
      0
    (let* ((distance (/ (* logo-eye 400) (- y logo-horizon)))
           (sideways (/ (* (- x logo-fx) distance) 400))
           (dark (= 1 (logand 1 (+ (floor (/ sideways logo-tile)) (floor (/ distance logo-tile))))))
           (fade (max 0 (min 1 (/ (- y 225) 80)))))
      (if (< (abs sideways) (* logo-half-width logo-tile))
          (* fade (if dark 0.5 0.02))
        0))))

(defun logo--wall-shadow (x y)
  (let* ((ex (/ (- x (+ logo-right 40)) 66)) (ey (/ (- y (- logo-bottom 6)) 14))
         (s (+ (logo--sqr ex) (logo--sqr ey))))
    (if (< s 1) (* 0.9 (expt (- 1 s) 0.5)) 0)))

;;;; The scene: what stands in front covers what stands behind

(defun logo--darkness (x y)
  (cond
   ((logo--float x y))
   ((logo--float x y -3 5) (max 0.55 (logo--floor-tiles x y)))     ; the shadow of the float
   ((logo--on-front-face x y) (logo--wall x y))
   ((logo--on-top-face x y) 0.11)
   ((logo--on-side-face x y) 0.62)
   (t (max (logo--wall-shadow x y) (logo--floor-tiles x y)))))

;;;; The dots
;; Candidates in random order, kept with probability equal to the darkness, never too close.

(defun logo--stipple (n)
  (let* ((random (logo--generator   ; Giotto paints the Scrovegni chapel: (random-seed 1305)
                  [1148000779 2656724382 1220390026 2932029104 3740521908 3433698642]))
         (cell 11)
         (cells (/ logo-side cell))
         (grid (make-vector (* (1+ cells) (1+ cells)) nil))
         (at (lambda (i j) (and (<= 0 i cells) (<= 0 j cells) (+ (* i (1+ cells)) j))))
         (dots '()))
    (dotimes (_ n)
      (let* ((x (* logo-side (logo--random random))) (y (* logo-side (logo--random random)))
             (d (logo--darkness x y))
             (i (/ (floor x) cell)) (j (/ (floor y) cell)))
        (when (and (< (logo--random random) (expt d 0.8))
                   ;; darker, closer: from 1.8 to 10.8
                   (let ((distance (+ 1.8 (* 9 (expt (- 1 d) 1.5)))) (near nil))
                     (dolist (di '(-1 0 1))
                       (dolist (dj '(-1 0 1))
                         (let ((k (funcall at (+ i di) (+ j dj))))
                           (when k
                             (dolist (p (aref grid k))
                               (when (< (+ (logo--sqr (- x (car p))) (logo--sqr (- y (cdr p))))
                                        (logo--sqr distance))
                                 (setq near t)))))))
                     (not near)))
          (let ((k (funcall at i j)))
            (aset grid k (cons (cons x y) (aref grid k))))
          (push (cons x y) dots))))
    (nreverse dots)))

(defun logo--tenth (x)
  "X to a tenth, printed as Racket prints it."
  (format "%s" (/ (fround (* 10 x)) 10)))

(defun logo-svg (dots &optional background ink)
  "DOTS as an SVG: on BACKGROUND (nil for none), in INK."
  (with-output-to-string
    (princ (format "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 %d %d\" width=\"%d\" height=\"%d\">\n"
                   logo-side logo-side logo-side logo-side))
    (when background
      (princ (format "<rect width=\"100%%\" height=\"100%%\" fill=\"%s\"/>\n" background)))
    (princ (format "<g fill=\"%s\">\n" ink))
    (dolist (p dots)
      (princ (format "<circle cx=\"%s\" cy=\"%s\" r=\"1.3\"/>\n" (logo--tenth (car p)) (logo--tenth (cdr p)))))
    (princ "</g>\n</svg>\n")))

(defconst logo--hot
  '(logo--random logo--sqr logo--on-front-face logo--on-side-face logo--on-top-face
    logo--bricks logo--grain logo--edge logo--sinopia logo--wall logo--cross
    logo--in-board logo--near-board-rim logo--segment-distance logo--float
    logo--floor-tiles logo--wall-shadow logo--darkness logo--stipple)
  "What runs 400000 times: compiled, it takes seconds instead of a minute.")

(defun logo-dots ()
  "The dots of the logo."
  (mapc #'byte-compile logo--hot)
  (logo--stipple 400000))

;; Run as a program (emacs --batch -l tools/logo.el); tools/site.el loads it as a library and sets
;; this to nil first.
(defvar logo-main t)

(when (and noninteractive logo-main)
  (let ((dots (logo-dots)))
    (princ (if (equal command-line-args-left '("page"))
               (logo-svg dots nil "#15130f")   ; the ink of light Ocra
             (logo-svg dots "#fff" "#111"))))
  (setq command-line-args-left nil))

;;; logo.el ends here
