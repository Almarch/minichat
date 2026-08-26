COMPOSE := docker compose
DATA_DIRS := ollama webui

.PHONY: up down logs pull ps clean purge

up:
	$(COMPOSE) up -d

down:
	$(COMPOSE) down

ps:
	$(COMPOSE) ps

logs:
	$(COMPOSE) logs -f

# Pull a model, e.g. make pull MODEL=llama3.2
pull:
	@test -n "$(MODEL)" || { echo "Usage: make pull MODEL=<name>"; exit 1; }
	$(COMPOSE) exec ollama ollama pull $(MODEL)

# Wipe bind-mounted data using a root container: no host sudo needed
clean: down
	docker run --rm \
		-v $(CURDIR):/target \
		alpine:3.20 \
		sh -c 'for d in $(DATA_DIRS); do rm -rf "/target/$$d"/* "/target/$$d"/.[!.]* 2>/dev/null || true; done'
	@echo "Data directories emptied."

# clean + remove containers, network and dangling images
purge: clean
	$(COMPOSE) down --remove-orphans --rmi local