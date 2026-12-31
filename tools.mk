# tools.mk - The make commands of a Working Group repository
#
# The Makefile of each Working Group repository downloads this file and
# work-items.pl from OSTERA-org-Working-Groups/wg-tools, at the version
# named in its .github/workflows/work-items.yml, into .wg-tools/<version>/,
# and includes this file. TOOLS_DIR, TOOLS_VERSION, and TOOLS_URL come from
# that Makefile.
#
# The commands are explained in docs/work-items.md of wg-tools.

PERL   ?= perl
SCRIPT := $(TOOLS_DIR)/work-items.pl
BASE   ?=
FORCE  ?=
ID     ?=
FILE   ?=
STAGE  ?=

.DEFAULT_GOAL := help
.PHONY: help update check build clean status init-doc start-doc add-draft last-call public-review approved published check-pdf tools

help:
	@echo "make init-doc        Add a work item, or a new version of one, that is only Planned"
	@echo "make start-doc       The same, with the date the baseline text was accepted, or record that date"
	@echo "make add-draft       Add a draft: copy its files in, and fill in its fields"
	@echo "make check-pdf       Check any PDF, without changing anything: FILE=~/Downloads/x.pdf"
	@echo "make last-call       Open a Working Group Last Call, or change, withdraw, or record its outcome"
	@echo "make public-review   The same, for a Public Review"
	@echo "make approved        Record the draft the Working Group approved, and when"
	@echo "make published       Record the publication date of a version, which is the date on its cover page"
	@echo "make status          Show where each work item stands"
	@echo "make update          Run before you commit: write SHA512SUMS and check everything"
	@echo "make check           Check without changing anything (BASE=origin/main to compare with main)"
	@echo "make build           Check, then prepare 06-Website for Jekyll"
	@echo "make clean           Delete what make build wrote"
	@echo "make tools           Download the commands again now, instead of once a day"
	@echo ""
	@echo "Commands: wg-tools $(TOOLS_VERSION). Explained at"
	@echo "https://github.com/OSTERA-org-Working-Groups/wg-tools/blob/$(TOOLS_VERSION)/docs/work-items.md"

update:
	@$(PERL) $(SCRIPT) update $(if $(FORCE),--force)

check:
	@$(PERL) $(SCRIPT) check $(if $(BASE),--base $(BASE))

build:
	@$(PERL) $(SCRIPT) build $(if $(BASE),--base $(BASE))

clean status:
	@$(PERL) $(SCRIPT) $@

init-doc start-doc add-draft last-call public-review approved published:
	@$(PERL) $(SCRIPT) $@ $(if $(ID),--id $(ID))

# check-pdf changes nothing, so it can be used on any PDF, at any time.
check-pdf:
	@test -n "$(FILE)" || { echo "usage: make check-pdf FILE=<PDF>, for example FILE=~/Downloads/draft-ts-jordan-jcs-02.pdf"; exit 2; }
	@$(PERL) $(SCRIPT) check-pdf --file "$(FILE)" $(if $(STAGE),--stage $(STAGE)) $(if $(ID),--id $(ID))

# The Makefile downloads the commands again once a day. This forgets the
# last download, so the next make command downloads them right away.
tools:
	@rm -f $(TOOLS_DIR)/.fetched
	@$(MAKE) --no-print-directory help >/dev/null
	@echo "Downloaded wg-tools $(TOOLS_VERSION) again from $(TOOLS_URL)"
