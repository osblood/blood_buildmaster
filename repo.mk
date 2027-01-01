# blood_buildmaster: it calls hero_builder and hero_system_sal, with clients made from their schemas.
# The program is hbuildmaster (server/): the server and the command line. The service keeps the name blood_buildmaster.
NAME     = hbuildmaster
CONTRACT = blood_buildmaster

##@ blood_buildmaster
.PHONY: clients
clients: ## Make the api.blood of builder, sal and router again, from the checkouts beside this one
	@scripts/clients.py

.PHONY: image
image: ## The image that builds run in, when they run in a container. Needs docker
	@scripts/image.sh

HDOCS ?= $(firstword $(wildcard $(BIN)/hdocs) $(shell command -v hdocs 2>/dev/null))

.PHONY: docs-check docs-build
docs-check: ## Verify manual chapter order and links
	@$(HDOCS) check docs/blood_buildmaster_manual

docs-build: ## Build the manual (PDF and ebook) in strict mode
	@$(HDOCS) build docs/blood_buildmaster_manual --strict

# macOS has no OpenSSL to build with. Only the static library is taken, so that the program also runs on a Mac without Homebrew.
.PHONY: openssl
openssl: libs ## macOS: put OpenSSL 3 where the build of the network node finds it
ifeq ($(shell uname -s),Darwin)
	@from=$$(brew --prefix openssl@3 2>/dev/null); [ -e "$$from/lib/libcrypto.a" ] || { echo "OpenSSL 3 is not there: brew install openssl@3" >&2; exit 1; }; \
	to=lib/mycelium_node/openssl; \
	cmp -s "$$from/lib/libcrypto.a" $$to/lib/libcrypto.a || { rm -rf $$to && mkdir -p $$to/include $$to/lib && cp -RL "$$from/include/openssl" $$to/include/ && cp -L "$$from/lib/libcrypto.a" $$to/lib/; }
endif
gen: openssl
