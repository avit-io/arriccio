# Every target runs Guix at the revision channels-lock.scm names, never at the one installed.

GUIX ?= guix
LOCK  = channels-lock.scm
TM    = $(GUIX) time-machine -C $(LOCK) --

.PHONY: lock check image reconfigure clean

# Pin channels.scm to today's commits. Run it to update, then commit channels-lock.scm.
lock:
	$(GUIX) time-machine -C channels.scm -- describe -f channels > $(LOCK).tmp
	mv $(LOCK).tmp $(LOCK)

# Evaluate the machine and compute its derivation, without building it.
check:
	$(TM) system build -d --no-grafts -L modules system.scm

# The WSL2 image, in _build/arriccio-wsl2.tar.gz, ready for `wsl --import`.
image:
	mkdir -p _build
	cp -L --no-preserve=mode \
	  "$$($(TM) system image -t wsl2 -L modules system.scm)" _build/arriccio-wsl2.tar.gz
	cd _build && sha256sum arriccio-wsl2.tar.gz > arriccio-wsl2.tar.gz.sha256

# Inside the running machine: apply this checkout to it.
reconfigure:
	sudo $(TM) system reconfigure --no-bootloader -L modules system.scm

clean:
	rm -rf _build
