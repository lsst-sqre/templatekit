.PHONY: help
help:
	@echo "Make command reference"
	@echo "  make init ........ (initialize for development)"
	@echo "  make update-deps . (update dependencies and pre-commit hooks)"
	@echo "  make update ...... (update dependencies and re-initialize)"

.PHONY: init
init:
	uv sync --group lint --group tox --group docs
	uv run pre-commit install

.PHONY: update-deps
update-deps:
	uv lock --upgrade
	uv run --only-group=lint pre-commit autoupdate

.PHONY: update
update: update-deps init
