EMACS ?= emacs

.PHONY: bootstrap check test publish

bootstrap:
	$(EMACS) -Q --batch -l scripts/bootstrap.el

check:
	$(EMACS) -Q --batch -l scripts/check.el

test:
	@status=0; \
	for f in tests/*-test.el; do \
	  echo "== $$f"; \
	  $(EMACS) -Q --batch -l "$$f" || status=1; \
	done; \
	exit $$status

publish:
	./scripts/publish.sh
