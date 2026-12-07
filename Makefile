COMPOSE := docker compose
DATA_DIRS := ollama webui
SHELL := /bin/bash

# Sharded HF GGUF import: MODEL=hf.co/<org>/<repo>:<QUANT>
IMPORT := /root/.ollama/import
HF_REF  = $(patsubst hf.co/%,%,$(MODEL))
REPO    = $(word 1,$(subst :, ,$(HF_REF)))
QUANT   = $(word 2,$(subst :, ,$(HF_REF)))
NAME    = $(shell echo $(REPO) | sed 's|.*/||; s|-GGUF$$||' | tr A-Z a-z):$(shell echo $(QUANT) | tr A-Z a-z)
IMPORT_DIR = $(subst /,_,$(REPO))

.PHONY: up down logs pull import ps clean purge

up:
	$(COMPOSE) up -d

down:
	$(COMPOSE) down

ps:
	$(COMPOSE) ps

logs:
	$(COMPOSE) logs -f

# Pull a model, e.g. make pull MODEL=llama3.2
# Sharded HF GGUF repos automatically fall back to `import`
pull:
	@test -n "$(MODEL)" || { echo "Usage: make pull MODEL=<name>"; exit 1; }
	@set -o pipefail; $(COMPOSE) exec ollama ollama pull $(MODEL) 2>&1 | tee .pull.log \
	  || { grep -q sharded .pull.log && $(MAKE) --no-print-directory import; }
	@rm -f .pull.log

# Download a sharded HF GGUF (+ mmproj), merge it, create it in Ollama.
# Re-runs skip download/merge if the merged GGUF already exists.
import:
	@test -n "$(QUANT)" || { echo "Usage: make import MODEL=hf.co/<org>/<repo>:<QUANT>"; exit 1; }
	docker run --rm -e HF_TOKEN -v $(CURDIR)/ollama/import/$(IMPORT_DIR):/data python:3.12-slim sh -c \
	  'pip -q install -U huggingface_hub \
	   && hf download $(REPO) --include "mmproj*" --local-dir /data \
	   && { [ -f /data/$(QUANT).gguf ] || hf download $(REPO) --include "*[-/]$(QUANT)-*" --local-dir /data; }'
	docker run --rm -v $(CURDIR)/ollama/import/$(IMPORT_DIR):/data --entrypoint sh ghcr.io/ggml-org/llama.cpp:full -c \
	  '[ -f /data/$(QUANT).gguf ] && exit 0; \
	   f=$$(find /data -name "*-$(QUANT)-00001-of-*.gguf" | head -1); \
	   [ -n "$$f" ] || { echo "No $(QUANT) shard found"; ls -R /data; exit 1; }; \
	   /app/llama-gguf-split --merge "$$f" /data/$(QUANT).gguf && find /data -name "*-of-*.gguf" -delete'
	$(COMPOSE) exec -T ollama sh -c 'd=$(IMPORT)/$(IMPORT_DIR); \
	  p=$$(find $$d -maxdepth 1 -name "mmproj*.gguf" | sort | head -1); \
	  { echo "FROM $$d/$(QUANT).gguf"; [ -z "$$p" ] || echo "FROM $$p"; } > $$d/Modelfile \
	  && ollama create $(NAME) -f $$d/Modelfile'
	$(COMPOSE) exec -T ollama rm -rf $(IMPORT)/$(IMPORT_DIR)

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