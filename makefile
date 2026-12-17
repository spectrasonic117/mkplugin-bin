PREFIX ?= $(HOME)/.local

BIN = mkplugin
BINDIR = $(PREFIX)/bin
DATDIR = $(PREFIX)/libexec/$(BIN)

.PHONY: install uninstall
install:
	mkdir -p "$(BINDIR)" "$(DATDIR)"
	cp -R ./templates ./skills "$(DATDIR)/"
	install -m 755 "./$(BIN).sh" "$(DATDIR)/$(BIN).sh"
	install -m 755 "./$(BIN)" "$(BINDIR)/$(BIN)"
	@printf 'Instalado: %s\n' "$(BINDIR)/$(BIN)"

uninstall:
	rm -f "$(BINDIR)/$(BIN)"
	rm -rf "$(DATDIR)"
