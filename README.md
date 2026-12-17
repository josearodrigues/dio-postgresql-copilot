# Pokémon TCG Base Set — PostgreSQL

Projeto de modelagem e implementação de um banco de dados relacional para organizar as cartas da coleção **Pokémon TCG Base Set**, desenvolvido como atividade prática do Bootcamp Bradesco — Agentes de IA do Zero à Prática, da DIO.

O projeto explora modelagem relacional, normalização, integridade referencial, consultas SQL e uso de IA/Copilot como apoio ao desenvolvimento e à revisão do modelo.

## Objetivo

Construir uma base de dados capaz de representar cartas Pokémon, cartas de Treinador e cartas de Energia, relacionando suas características e informações complementares sem concentrar todos os dados em uma única estrutura.

A solução permite consultar informações das cartas e seus ataques por meio de views, além de manter os dados organizados em tabelas relacionadas.

## Tecnologias

- **PostgreSQL 18** — banco de dados relacional.
- **Docker Compose** — provisionamento dos serviços.
- **pgAdmin 4** — administração visual do PostgreSQL.
- **SQL** — definição do esquema, constraints, carga de dados e views.
- **Makefile** — automação dos comandos operacionais.
- **Python** — scripts auxiliares para preparação e geração de dados.
- **IA/Copilot** — apoio iterativo à análise e evolução da modelagem.

## Modelo de dados

O esquema é composto por **17 tabelas**, organizadas por responsabilidade:

| Grupo | Tabelas |
| --- | --- |
| Catálogos e domínios | `tbl_types`, `tbl_energy_types`, `tbl_stages`, `tbl_rarities`, `tbl_artists`, `tbl_variant_types`, `tbl_collections` |
| Espécies e cartas | `tbl_pokemon_species`, `tbl_cards`, `tbl_card_abilities`, `tbl_card_damage_modifiers` |
| Custos e ataques | `tbl_costs`, `tbl_cost_components`, `tbl_attacks` |
| Impressões e variantes | `tbl_card_prints`, `tbl_card_variants`, `tbl_card_variant_attributes` |

O modelo contempla:

- Diferenciação entre cartas Pokémon, Treinador e Energia.
- Espécies, estágios evolutivos, tipos, raridades e artistas.
- Ataques, custos compostos de energia e efeitos.
- Habilidades, fraquezas e resistências.
- Coleções, numeração das cartas, impressões e variantes.

### Views para consulta

Duas views oferecem uma camada de consulta consolidada, evitando que consultas recorrentes precisem reconstruir manualmente os relacionamentos:

- **`vw_cards`** — apresenta uma linha por carta da coleção, reunindo atributos, custos, habilidades, ataques, fraquezas, resistências e informações de variantes.
- **`vw_card_attacks`** — apresenta uma linha por ataque, incluindo custo de energia, dano e texto do efeito.

## Dados disponíveis

A carga do Base Set contempla **102 cartas**:

| Categoria | Quantidade |
| --- | ---: |
| Pokémon | 69 |
| Treinadores | 26 |
| Energias | 7 |
| **Total** | **102** |

Na validação local realizada após a restauração do backup do projeto, foram confirmados:

- 17 tabelas e 2 views.
- 102 registros em `tbl_cards`.
- 69 espécies em `tbl_pokemon_species`.
- 114 ataques em `tbl_attacks`.
- 102 registros retornados por `vw_cards`.
- 114 registros retornados por `vw_card_attacks`.

Esses números registram o estado validado do banco restaurado; não representam uma execução automatizada de testes em ambiente limpo.

## Estrutura do repositório

```text
.
├── artifacts/                  # Arquivos JSON de dados de apoio
├── assets/                     # Recursos visuais
├── backups/                    # Backups lógicos do PostgreSQL
├── db-scripts/
│   ├── tables/                 # Criação das tabelas
│   ├── seeds/                  # Carga de dados do Base Set
│   └── views/                  # Views de consulta
├── .env.example                # Modelo das variáveis de ambiente
├── compose.yml                 # PostgreSQL e pgAdmin
├── gera_senhas.sh              # Geração de senhas aleatórias
└── Makefile                    # Atalhos operacionais
```

## Como executar

### Pré-requisitos

- Docker Engine
- Docker Compose
- GNU Make
- OpenSSL (opcional, para gerar senhas)

### 1. Configurar o ambiente

Clone o repositório e entre na pasta do projeto. Crie o arquivo local de configuração:

```bash
cp .env.example .env
```

Defina valores para `POSTGRES_PASSWORD` e `PGADMIN_PASSWORD` no arquivo `.env`. Não compartilhe esse arquivo nem publique credenciais.

### 2. Iniciar os serviços

```bash
make up
```

O Docker Compose inicia:

| Serviço | Acesso local |
| --- | --- |
| PostgreSQL | `localhost:5432` |
| pgAdmin | [http://localhost:5050](http://localhost:5050) |

As portas podem ser alteradas pelas variáveis definidas no arquivo `.env`.

### 3. Criar e carregar o banco

Com os containers em execução, conecte-se ao banco com:

```bash
make psql
```

Execute os scripts SQL **nesta ordem**:

1. `db-scripts/tables/001-create_tables.sql`
2. `db-scripts/seeds/001-base_set_complete_seed.sql`
3. `db-scripts/views/001-create_view_cards.sql`

A ordem é necessária porque o script de seed também realiza ajustes no esquema de `tbl_cards`, utilizados posteriormente pelas views.

> **Atenção:** o seed executa operações `TRUNCATE ... RESTART IDENTITY CASCADE`. Ele deve ser utilizado para carga inicial ou em ambiente cujos dados possam ser substituídos. Sua execução pode apagar dados existentes nas tabelas relacionadas.

## Comandos úteis

O `Makefile` disponibiliza atalhos para administrar o ambiente:

| Comando | Descrição |
| --- | --- |
| `make up` | Cria e inicia os containers |
| `make down` | Encerra os containers, preservando os volumes |
| `make start` / `make stop` | Inicia ou para os containers existentes |
| `make restart` | Reinicia os serviços |
| `make ps` | Exibe o estado dos serviços |
| `make logs` | Acompanha os logs dos serviços |
| `make logs-db` | Acompanha os logs do PostgreSQL |
| `make logs-pgadmin` | Acompanha os logs do pgAdmin |
| `make psql` | Abre o terminal do PostgreSQL |
| `make shell-db` | Abre um shell no container do PostgreSQL |
| `make shell-pgadmin` | Abre um shell no container do pgAdmin |
| `make backup` | Gera um backup lógico em `backups/` |
| `make restore FILE=backups/arquivo.sql CONFIRM=YES` | Restaura um backup SQL, substituindo todo o schema `public` |
| `make clean` | Remove containers e volumes, apagando os dados |

> **Atenção:** `make clean` remove também os volumes do Docker e, consequentemente, os dados persistidos do banco e do pgAdmin.

Para consultar a lista de comandos diretamente no terminal:

```bash
make help
```

## Aprendizados e conceitos praticados

- Organização de um domínio em tabelas relacionais.
- Normalização e redução de redundância.
- Chaves primárias, chaves estrangeiras e constraints.
- Modelagem de relacionamentos entre cartas, espécies, ataques e custos.
- Consultas SQL e criação de views.
- Provisionamento de banco de dados com Docker Compose.
- Automação de tarefas operacionais com Makefile.
- Uso de IA/Copilot como apoio à análise, revisão e evolução incremental do modelo.

## Observações

Este repositório apresenta um projeto educacional e experimental. O modelo e os scripts refletem o escopo da coleção Base Set e não pretendem representar todo o catálogo ou todas as regras do Pokémon TCG.
