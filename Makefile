# sddm-theme-tui — a terminal-style SDDM theme.
THEME   := tui
VERSION := $(shell cat VERSION 2>/dev/null || echo 0.0.0)

PREFIX  ?= /usr
DESTDIR ?=
THEMEDIR := $(DESTDIR)$(PREFIX)/share/sddm/themes/$(THEME)
BINDIR   := $(DESTDIR)$(PREFIX)/bin
LICDIR   := $(DESTDIR)$(PREFIX)/share/licenses/sddm-theme-tui

QMLLINT ?= /usr/lib/qt6/bin/qmllint
PYTHON  ?= python3
SHOTS   := build/shots

THEME_FILES := theme/Main.qml theme/metadata.desktop theme/theme.conf theme/preview.png \
               $(wildcard theme/components/*.qml) $(wildcard theme/backgrounds/default.*)

.PHONY: all install uninstall preview screenshot shots lint package clean

all: lint

install:
	install -d $(THEMEDIR)/components $(THEMEDIR)/backgrounds
	install -m644 theme/Main.qml theme/metadata.desktop theme/theme.conf theme/preview.png $(THEMEDIR)/
	install -m644 theme/components/*.qml $(THEMEDIR)/components/
	$(foreach f,$(wildcard theme/backgrounds/default.*),install -m644 $(f) $(THEMEDIR)/backgrounds/;)
	install -Dm755 scripts/sddm-tui-sync $(BINDIR)/sddm-tui-sync
	install -Dm755 scripts/sddm-tui-colors $(BINDIR)/sddm-tui-colors
	install -Dm644 LICENSE $(LICDIR)/LICENSE

uninstall:
	rm -rf $(THEMEDIR) $(LICDIR)
	rm -f $(BINDIR)/sddm-tui-sync $(BINDIR)/sddm-tui-colors

# Interactive window with mock users. Password is "password".
preview:
	$(PYTHON) test/preview.py

# The screenshot metadata.desktop points at.
screenshot:
	$(PYTHON) test/preview.py --size 1920x1080 --keys type:hunter2 --set CursorBlink=false --shot theme/preview.png

# Every screen state, rendered offscreen into build/shots.
shots:
	@mkdir -p $(SHOTS)
	$(PYTHON) test/preview.py --shot $(SHOTS)/idle.png
	$(PYTHON) test/preview.py --keys type:wrong Return wait:1100 --delay 400 --shot $(SHOTS)/failed.png
	$(PYTHON) test/preview.py --keys type:x Return --delay 250 --shot $(SHOTS)/busy.png
	$(PYTHON) test/preview.py --keys F2 --shot $(SHOTS)/users.png
	$(PYTHON) test/preview.py --keys F3 Down --shot $(SHOTS)/sessions.png
	$(PYTHON) test/preview.py --keys F10 --shot $(SHOTS)/power.png
	$(PYTHON) test/preview.py --keys F1 --shot $(SHOTS)/help.png
	$(PYTHON) test/preview.py --users 0 --caps --shot $(SHOTS)/typed-user.png
	$(PYTHON) test/preview.py --secondary --shot $(SHOTS)/secondary.png
	$(PYTHON) test/preview.py --size 1366x768 --shot $(SHOTS)/1366x768.png
	$(PYTHON) test/preview.py --size 3840x2160 --shot $(SHOTS)/3840x2160.png
	$(PYTHON) test/preview.py --set Blur=false --set ClockStyle=small --set StatusBar=top --shot $(SHOTS)/no-blur.png

lint:
	cd theme && $(QMLLINT) -I . Main.qml components/*.qml 2>&1 \
	  | grep -E '^Warning' | grep -vE '\[(unqualified|missing-property|incompatible-type)\]' \
	  | (! grep .)

package:
	@mkdir -p build
	tar -czf build/sddm-theme-tui-$(VERSION).tar.gz --transform 's,^theme,$(THEME),' $(THEME_FILES)

clean:
	rm -rf build
