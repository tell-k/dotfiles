.PHONY: help setup create_symlinks remove_symlinks

help:
	@echo "Please use \`make <target>' where <target> is one of"
	@echo "  setup               to setup dotfiles."
	@echo "  create_symlinks     to create symbolic links."
	@echo "  remove_symlinks     to remove symbolic links."

setup: remove_symlinks create_symlinks

create_symlinks:
	./scripts/create_symbolic_link.sh
remove_symlinks:
	./scripts/remove_symbolic_link.sh
