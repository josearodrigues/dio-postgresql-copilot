.PHONY: help up down stop start restart ps logs logs-db logs-pgadmin \
        shell-db shell-pgadmin psql backup restore clean

COMPOSE := docker compose
BACKUP_DIR := backups

help: ## Exibe os comandos disponíveis
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
	awk 'BEGIN {FS = ":.*?## "}; {printf "  %-18s %s\n", $$1, $$2}'

up: ## Cria e inicia os containers
	$(COMPOSE) up -d

down: ## Derruba os containers (preserva volumes)
	$(COMPOSE) down

stop: ## Para os containers
	$(COMPOSE) stop

start: ## Inicia os containers existentes
	$(COMPOSE) start

restart: ## Reinicia os containers
	$(COMPOSE) restart

ps: ## Exibe o status dos containers
	$(COMPOSE) ps

logs: ## Acompanha os logs de todos os serviços
	$(COMPOSE) logs -f

logs-db: ## Acompanha os logs do PostgreSQL
	$(COMPOSE) logs -f postgres

logs-pgadmin: ## Acompanha os logs do pgAdmin
	$(COMPOSE) logs -f pgadmin

psql: ## Abre o terminal interativo do PostgreSQL
	$(COMPOSE) exec postgres sh -c 'exec psql -U "$$POSTGRES_USER" -d "$$POSTGRES_DB"'

shell-db: ## Abre um shell no container PostgreSQL
	$(COMPOSE) exec postgres sh

shell-pgadmin: ## Abre um shell no container pgAdmin
	$(COMPOSE) exec pgadmin sh

backup: ## Gera backup lógico do banco configurado
	@mkdir -p $(BACKUP_DIR)
	$(COMPOSE) exec -T postgres sh -c \
	'exec pg_dump -U "$$POSTGRES_USER" -d "$$POSTGRES_DB"' \
	> $(BACKUP_DIR)/backup-$$(date +%Y%m%d-%H%M%S).sql

restore: ## Restaura backup SQL (exige FILE=... e CONFIRM=YES; substitui o schema public)
	@test -n "$(FILE)" || (echo "Uso: make restore FILE=backups/arquivo.sql CONFIRM=YES"; exit 1)
	@test -f "$(FILE)" || (echo "Arquivo não encontrado: $(FILE)"; exit 1)
	@test "$(CONFIRM)" = "YES" || (echo "ATENÇÃO: a restauração substitui todo o schema public. Confirme com CONFIRM=YES."; exit 1)
	$(COMPOSE) exec -T postgres sh -c 'psql -v ON_ERROR_STOP=1 -U "$$POSTGRES_USER" -d "$$POSTGRES_DB" -c "DROP SCHEMA public CASCADE; CREATE SCHEMA public AUTHORIZATION $$POSTGRES_USER;"'
	$(COMPOSE) exec -T postgres sh -c 'exec psql -v ON_ERROR_STOP=1 -U "$$POSTGRES_USER" -d "$$POSTGRES_DB"' < "$(FILE)"

clean: ## Remove containers e volumes (ATENÇÃO: apaga os dados)
	$(COMPOSE) down -v
