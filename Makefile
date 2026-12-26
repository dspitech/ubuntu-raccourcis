# Makefile : raccourcis de développement
.PHONY: deb test lint docs install clean repo owner perms

# Les droits d'exécution se perdent avec un zip ou un commit fait sous Windows
EXECUTABLES = build-deb.sh install.sh uninstall.sh scripts/*.sh tests/run_tests.sh \
  src/usr/bin/raccourci src/etc/update-motd.d/99-raccourci \
  src/usr/share/raccourci/lib/cleanup.sh packaging/DEBIAN/postinst \
  packaging/DEBIAN/prerm packaging/DEBIAN/postrm

deb: perms
	./build-deb.sh

test: perms
	bash tests/run_tests.sh

lint:
	shellcheck -s bash src/usr/bin/raccourci src/usr/share/raccourci/lib/*.sh src/usr/share/raccourci/modules/*.sh \
	  src/usr/share/raccourci/raccourci.sh src/etc/bash_completion.d/raccourci build-deb.sh install.sh uninstall.sh \
	  scripts/*.sh tests/run_tests.sh
	shellcheck -s sh src/etc/update-motd.d/99-raccourci src/etc/profile.d/raccourci.sh \
	  src/usr/share/raccourci/lib/integrate.sh src/usr/share/raccourci/lib/cleanup.sh packaging/DEBIAN/postinst \
	  packaging/DEBIAN/prerm packaging/DEBIAN/postrm

docs: perms
	./scripts/gen-reference.sh --inject README.md

install: deb
	sudo apt install ./dist/raccourci_$$(cat src/usr/share/raccourci/VERSION)_all.deb

repo: deb
	./scripts/publish-apt-repo.sh dist public

owner: perms
	@test -n "$(REPO)" || { echo "Usage : make owner REPO=compte/depot"; exit 1; }
	./scripts/set-owner.sh $(REPO)

perms:
	@chmod +x $(EXECUTABLES)

clean:
	rm -rf dist public
