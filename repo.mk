# blood_buildmaster: it calls hero_builder and hero_system_sal, with clients made from their schemas.
##@ blood_buildmaster
.PHONY: clients
clients: ## Make builder/api.blood and sal/api.blood again, from ../hero_rust_builder and ../hero_system_sal
	@scripts/clients.py
