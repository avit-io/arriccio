# Every target runs Guix at the revision channels-lock.scm names, never at the one installed.

GUIX    ?= guix
MACHINE ?= work
LOCK     = channels-lock.scm
TM       = $(GUIX) time-machine -C $(LOCK) --
OS       = '(@ (arriccio machines $(MACHINE)) $(MACHINE))'

.PHONY: lock check image reconfigure site logo clean

# Pin channels.scm to today's commits. Run it to update, then commit channels-lock.scm.
lock:
	$(GUIX) time-machine -C channels.scm -- describe -f channels > $(LOCK).tmp
	mv $(LOCK).tmp $(LOCK)

# Without a lock the first build makes one (order-only: an older lock is never overwritten).
$(LOCK):
	$(MAKE) lock

# Evaluate the machine and compute its derivation, without building it.
check: | $(LOCK)
	$(TM) system build -d --no-grafts -L modules -e $(OS)

# The WSL2 image, in _build/arriccio-wsl2.tar.gz, ready for `wsl --import`.
image: | $(LOCK)
	mkdir -p _build
	cp -L --no-preserve=mode \
	  "$$($(TM) system image -t wsl2 -L modules -e $(OS))" _build/arriccio-wsl2.tar.gz
	cd _build && sha256sum arriccio-wsl2.tar.gz > arriccio-wsl2.tar.gz.sha256

# Inside the running machine: apply this checkout to it.
reconfigure: | $(LOCK)
	sudo $(TM) system reconfigure --no-bootloader -L modules -e $(OS)

# The site, from README.org and doc/*.org, in _site/. Any Emacs with Org will do.
site:
	emacs --batch -l tools/site.el

logo:
	emacs --batch -l tools/logo.el > logo.svg

clean:
	rm -rf _build _site
