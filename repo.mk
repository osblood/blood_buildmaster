# blood_buildmaster: it calls hero_builder and hero_system_sal, with clients made from their schemas.
##@ blood_buildmaster
.PHONY: clients
clients: ## Make the api.blood of builder, sal and router again, from the checkouts beside this one
	@scripts/clients.py

.PHONY: image
image: ## The image that builds run in, when they run in a container. Needs docker
	@scripts/image.sh
