-- =====================================================
-- Seed Data: 002-base_set_complete_seed.sql
-- Descrição: Script ÚNICO que substitui 001-initial_seeds e
--            002-complete_base_set_seeds. Carrega os 102 cards
--            do Base Set (69 Pokémon, 26 Treinadores, 7 Energias).
--
-- Pré-requisito: 001-create_tables.sql já executado.
--
-- ATENÇÃO: o script é DESTRUTIVO para as tabelas de domínio
-- (TRUNCATE ... RESTART IDENTITY CASCADE). Isso é necessário porque
-- o seed antigo (001) usava ids diferentes dos do seed completo e
-- causaria conflitos de chave/unicidade. Pode ser executado quantas
-- vezes quiser (idempotente).
-- =====================================================

BEGIN;

-- =====================================================
-- PARTE 1. AJUSTES NAS TABELAS
-- =====================================================
-- Treinadores e Energias não têm espécie, estágio, HP nem (as energias
-- básicas) raridade. Por isso essas colunas precisam aceitar NULL.
-- Também faltava onde guardar o nome e o texto dessas cartas.

ALTER TABLE tbl_cards
    ALTER COLUMN pokemon_species_id DROP NOT NULL,
    ALTER COLUMN stage_id           DROP NOT NULL,
    ALTER COLUMN rarity_id          DROP NOT NULL;

ALTER TABLE tbl_cards
    ADD COLUMN IF NOT EXISTS card_category  VARCHAR(20) NOT NULL DEFAULT 'POKEMON',
    ADD COLUMN IF NOT EXISTS name           VARCHAR(100),   -- só Treinador/Energia (Pokémon usa a espécie)
    ADD COLUMN IF NOT EXISTS rules_text     TEXT,           -- texto de regras de Treinador/Energia
    ADD COLUMN IF NOT EXISTS energy_type_id SMALLINT;       -- tipo de energia fornecida (cards de Energia)

ALTER TABLE tbl_cards DROP CONSTRAINT IF EXISTS chk_card_category;
ALTER TABLE tbl_cards ADD CONSTRAINT chk_card_category
    CHECK (card_category IN ('POKEMON', 'TRAINER', 'ENERGY'));

ALTER TABLE tbl_cards DROP CONSTRAINT IF EXISTS fk_card_energy_type;
ALTER TABLE tbl_cards ADD CONSTRAINT fk_card_energy_type
    FOREIGN KEY (energy_type_id) REFERENCES tbl_energy_types(id);

ALTER TABLE tbl_cards DROP CONSTRAINT IF EXISTS chk_card_category_fields;
ALTER TABLE tbl_cards ADD CONSTRAINT chk_card_category_fields CHECK (
    (
        card_category = 'POKEMON'
        AND pokemon_species_id IS NOT NULL
        AND stage_id IS NOT NULL
        AND hp IS NOT NULL
        AND energy_type_id IS NULL
    )
    OR (
        card_category = 'TRAINER'
        AND name IS NOT NULL
        AND pokemon_species_id IS NULL
        AND stage_id IS NULL
        AND energy_type_id IS NULL
    )
    OR (
        card_category = 'ENERGY'
        AND name IS NOT NULL
        AND energy_type_id IS NOT NULL
        AND pokemon_species_id IS NULL
        AND stage_id IS NULL
    )
);

-- =====================================================
-- PARTE 2. LIMPEZA (torna o script re-executável)
-- =====================================================
TRUNCATE TABLE
    tbl_card_variant_attributes,
    tbl_card_variants,
    tbl_card_prints,
    tbl_card_damage_modifiers,
    tbl_card_abilities,
    tbl_attacks,
    tbl_cards,
    tbl_cost_components,
    tbl_costs,
    tbl_pokemon_species,
    tbl_collections,
    tbl_artists,
    tbl_variant_types,
    tbl_rarities,
    tbl_stages,
    tbl_energy_types,
    tbl_types
RESTART IDENTITY CASCADE;

-- =====================================================
-- PARTE 3. TABELAS DE APOIO (LOOKUPS)
-- =====================================================
INSERT INTO tbl_types (id, name)
OVERRIDING SYSTEM VALUE
VALUES
(1, 'Grass'),
(2, 'Fire'),
(3, 'Water'),
(4, 'Lightning'),
(5, 'Psychic'),
(6, 'Fighting'),
(7, 'Colorless');

INSERT INTO tbl_energy_types (id, name)
OVERRIDING SYSTEM VALUE
VALUES
(1, 'Grass'),
(2, 'Fire'),
(3, 'Water'),
(4, 'Lightning'),
(5, 'Psychic'),
(6, 'Fighting'),
(7, 'Colorless');

INSERT INTO tbl_stages (id, name)
OVERRIDING SYSTEM VALUE
VALUES
(1, 'Basic'),
(2, 'Stage 1'),
(3, 'Stage 2');

INSERT INTO tbl_rarities (id, name)
OVERRIDING SYSTEM VALUE
VALUES
(1, 'Common'),
(2, 'Uncommon'),
(3, 'Rare'),
(4, 'Rare Holo');

INSERT INTO tbl_variant_types (id, name)
OVERRIDING SYSTEM VALUE
VALUES
(1, 'Unlimited'),
(2, '1st Edition'),
(3, 'Shadowless'),
(4, 'Holo');

INSERT INTO tbl_artists (id, name)
OVERRIDING SYSTEM VALUE
VALUES
(1, 'Mitsuhiro Arita'),
(2, 'Ken Sugimori'),
(3, 'Keiji Kinebuchi'),
(4, 'Kagemaru Himeno'),
(5, 'Atsuko Nishida'),
(6, 'Tomoaki Imakuni');

-- =====================================================
-- PARTE 4. COLEÇÃO
-- =====================================================
INSERT INTO tbl_collections (id, set_name, release_date, total_cards_in_collection)
OVERRIDING SYSTEM VALUE
VALUES (1, 'Base Set', '1999-01-09', 102);

-- =====================================================
-- PARTE 5. ESPÉCIES DE POKÉMON (69)
-- Altura/peso/classificação enriquecidos via PokéAPI.
-- O id de cada espécie é igual ao número da Pokédex.
-- Obs.: secondary_type_id foi deixado NULL. O jogo de cartas só tem um
--       tipo por Pokémon, e a tabela tbl_types só contém os 7 tipos do TCG
--       (os valores secundários do seed anterior, como Bulbasaur = Psychic,
--       estavam incorretos).
-- =====================================================
INSERT INTO tbl_pokemon_species
    (id, pokedex_number, species_name, classification, primary_type_id, height_m, weight_kg, evolves_from_species_id)
OVERRIDING SYSTEM VALUE
VALUES
(1, 1, 'Bulbasaur', 'Seed Pokémon', 1, 0.70, 6.90, NULL),
(2, 2, 'Ivysaur', 'Seed Pokémon', 1, 1.00, 13.00, 1),
(3, 3, 'Venusaur', 'Seed Pokémon', 1, 2.00, 100.00, 2),
(4, 4, 'Charmander', 'Lizard Pokémon', 2, 0.60, 8.50, NULL),
(5, 5, 'Charmeleon', 'Flame Pokémon', 2, 1.10, 19.00, 4),
(6, 6, 'Charizard', 'Flame Pokémon', 2, 1.70, 90.50, 5),
(7, 7, 'Squirtle', 'Tiny Turtle Pokémon', 3, 0.50, 9.00, NULL),
(8, 8, 'Wartortle', 'Turtle Pokémon', 3, 1.00, 22.50, 7),
(9, 9, 'Blastoise', 'Shellfish Pokémon', 3, 1.60, 85.50, 8),
(10, 10, 'Caterpie', 'Worm Pokémon', 1, 0.30, 2.90, NULL),
(11, 11, 'Metapod', 'Cocoon Pokémon', 1, 0.70, 9.90, 10),
(13, 13, 'Weedle', 'Hairy Bug Pokémon', 1, 0.30, 3.20, NULL),
(14, 14, 'Kakuna', 'Cocoon Pokémon', 1, 0.60, 10.00, 13),
(15, 15, 'Beedrill', 'Poison Bee Pokémon', 1, 1.00, 29.50, 14),
(16, 16, 'Pidgey', 'Tiny Bird Pokémon', 7, 0.30, 1.80, NULL),
(17, 17, 'Pidgeotto', 'Bird Pokémon', 7, 1.10, 30.00, 16),
(19, 19, 'Rattata', 'Mouse Pokémon', 7, 0.30, 3.50, NULL),
(20, 20, 'Raticate', 'Mouse Pokémon', 7, 0.70, 18.50, 19),
(25, 25, 'Pikachu', 'Mouse Pokémon', 4, 0.40, 6.00, NULL),
(26, 26, 'Raichu', 'Mouse Pokémon', 4, 0.80, 30.00, 25),
(27, 27, 'Sandshrew', 'Mouse Pokémon', 6, 0.60, 12.00, NULL),
(32, 32, 'Nidoran ♂', 'Poison Pin Pokémon', 1, 0.50, 9.00, NULL),
(33, 33, 'Nidorino', 'Poison Pin Pokémon', 1, 0.90, 19.50, 32),
(34, 34, 'Nidoking', 'Drill Pokémon', 1, 1.40, 62.00, 33),
(35, 35, 'Clefairy', 'Fairy Pokémon', 7, 0.60, 7.50, NULL),
(37, 37, 'Vulpix', 'Fox Pokémon', 2, 0.60, 9.90, NULL),
(38, 38, 'Ninetales', 'Fox Pokémon', 2, 1.10, 19.90, 37),
(50, 50, 'Diglett', 'Mole Pokémon', 6, 0.20, 0.80, NULL),
(51, 51, 'Dugtrio', 'Mole Pokémon', 6, 0.70, 33.30, 50),
(58, 58, 'Growlithe', 'Puppy Pokémon', 2, 0.70, 19.00, NULL),
(59, 59, 'Arcanine', 'Legendary Pokémon', 2, 1.90, 155.00, 58),
(60, 60, 'Poliwag', 'Tadpole Pokémon', 3, 0.60, 12.40, NULL),
(61, 61, 'Poliwhirl', 'Tadpole Pokémon', 3, 1.00, 20.00, 60),
(62, 62, 'Poliwrath', 'Tadpole Pokémon', 3, 1.30, 54.00, 61),
(63, 63, 'Abra', 'Psi Pokémon', 5, 0.90, 19.50, NULL),
(64, 64, 'Kadabra', 'Psi Pokémon', 5, 1.30, 56.50, 63),
(65, 65, 'Alakazam', 'Psi Pokémon', 5, 1.50, 48.00, 64),
(66, 66, 'Machop', 'Superpower Pokémon', 6, 0.80, 19.50, NULL),
(67, 67, 'Machoke', 'Superpower Pokémon', 6, 1.50, 70.50, 66),
(68, 68, 'Machamp', 'Superpower Pokémon', 6, 1.60, 130.00, 67),
(77, 77, 'Ponyta', 'Fire Horse Pokémon', 2, 1.00, 30.00, NULL),
(81, 81, 'Magnemite', 'Magnet Pokémon', 4, 0.30, 6.00, NULL),
(82, 82, 'Magneton', 'Magnet Pokémon', 4, 1.00, 60.00, 81),
(83, 83, 'Farfetch''d', 'Wild Duck Pokémon', 7, 0.80, 15.00, NULL),
(84, 84, 'Doduo', 'Twin Bird Pokémon', 7, 1.40, 39.20, NULL),
(86, 86, 'Seel', 'Sea Lion Pokémon', 3, 1.10, 90.00, NULL),
(87, 87, 'Dewgong', 'Sea Lion Pokémon', 3, 1.70, 120.00, 86),
(92, 92, 'Gastly', 'Gas Pokémon', 5, 1.30, 0.10, NULL),
(93, 93, 'Haunter', 'Gas Pokémon', 5, 1.60, 0.10, 92),
(95, 95, 'Onix', 'Rock Snake Pokémon', 6, 8.80, 210.00, NULL),
(96, 96, 'Drowzee', 'Hypnosis Pokémon', 5, 1.00, 32.40, NULL),
(100, 100, 'Voltorb', 'Ball Pokémon', 4, 0.50, 10.40, NULL),
(101, 101, 'Electrode', 'Ball Pokémon', 4, 1.20, 66.60, 100),
(107, 107, 'Hitmonchan', 'Punching Pokémon', 6, 1.40, 50.20, NULL),
(109, 109, 'Koffing', 'Poison Gas Pokémon', 1, 0.60, 1.00, NULL),
(113, 113, 'Chansey', 'Egg Pokémon', 7, 1.10, 34.60, NULL),
(114, 114, 'Tangela', 'Vine Pokémon', 1, 1.00, 35.00, NULL),
(120, 120, 'Staryu', 'Star Shape Pokémon', 3, 0.80, 34.50, NULL),
(121, 121, 'Starmie', 'Mysterious Pokémon', 3, 1.10, 80.00, 120),
(124, 124, 'Jynx', 'Human Shape Pokémon', 5, 1.40, 40.60, NULL),
(125, 125, 'Electabuzz', 'Electric Pokémon', 4, 1.10, 30.00, NULL),
(126, 126, 'Magmar', 'Spitfire Pokémon', 2, 1.30, 44.50, NULL),
(129, 129, 'Magikarp', 'Fish Pokémon', 3, 0.90, 10.00, NULL),
(130, 130, 'Gyarados', 'Atrocious Pokémon', 3, 6.50, 235.00, 129),
(137, 137, 'Porygon', 'Virtual Pokémon', 7, 0.80, 36.50, NULL),
(145, 145, 'Zapdos', 'Electric Pokémon', 4, 1.60, 52.60, NULL),
(147, 147, 'Dratini', 'Dragon Pokémon', 7, 1.80, 3.30, NULL),
(148, 148, 'Dragonair', 'Dragon Pokémon', 7, 4.00, 16.50, 147),
(150, 150, 'Mewtwo', 'Genetic Pokémon', 5, 2.00, 122.00, NULL);

-- =====================================================
-- PARTE 6. CUSTOS DE ATAQUE E RECUO
-- ids 1-43: custos de ataque | ids 44-46: custos de recuo (1, 2 e 3 Colorless)
-- =====================================================
INSERT INTO tbl_costs (id, cost_type)
OVERRIDING SYSTEM VALUE
SELECT n, CASE WHEN n <= 43 THEN 'ATTACK' ELSE 'RETREAT' END
FROM generate_series(1, 46) AS n;

INSERT INTO tbl_cost_components (cost_id, energy_type_id, quantity)
VALUES
(1, 1, 1),
(2, 1, 1), (2, 7, 1),
(3, 1, 1), (3, 7, 2),
(4, 1, 2),
(5, 1, 2), (5, 7, 2),
(6, 1, 3),
(7, 1, 4),
(8, 2, 1), (8, 7, 1),
(9, 2, 2),
(10, 2, 2), (10, 7, 1),
(11, 2, 2), (11, 7, 2),
(12, 2, 4),
(13, 3, 1),
(14, 3, 1), (14, 7, 1),
(15, 3, 1), (15, 7, 2),
(16, 3, 2),
(17, 3, 2), (17, 7, 1),
(18, 3, 2), (18, 7, 2),
(19, 3, 3),
(20, 3, 4),
(21, 4, 1),
(22, 4, 1), (22, 7, 1),
(23, 4, 1), (23, 7, 2),
(24, 4, 2), (24, 7, 1),
(25, 4, 2), (25, 7, 2),
(26, 4, 3),
(27, 4, 3), (27, 7, 1),
(28, 4, 4),
(29, 5, 1),
(30, 5, 1), (30, 7, 1),
(31, 5, 2),
(32, 5, 2), (32, 7, 1),
(33, 5, 3),
(34, 6, 1),
(35, 6, 2),
(36, 6, 2), (36, 7, 1),
(37, 6, 2), (37, 7, 2),
(38, 6, 3), (38, 7, 1),
(39, 6, 4),
(40, 7, 1),
(41, 7, 2),
(42, 7, 3),
(43, 7, 4),
(44, 7, 1),
(45, 7, 2),
(46, 7, 3);

-- =====================================================
-- PARTE 7. CARDS
-- 7.1 Cards 1-69: Pokémon (card_category assume o DEFAULT 'POKEMON')
--     retreat_cost_id NULL = sem custo de recuo
-- =====================================================
INSERT INTO tbl_cards (id, pokemon_species_id, stage_id, rarity_id, artist_id, hp, retreat_cost_id)
OVERRIDING SYSTEM VALUE
VALUES
(1, 65, 3, 4, 2, 80, 46),
(2, 9, 3, 4, 2, 100, 46),
(3, 113, 1, 4, 2, 120, 44),
(4, 6, 3, 4, 1, 120, 46),
(5, 35, 1, 4, 2, 40, 44),
(6, 130, 2, 4, 1, 100, 46),
(7, 107, 1, 4, 2, 70, 45),
(8, 68, 3, 4, 2, 100, 46),
(9, 82, 2, 4, 3, 60, 44),
(10, 150, 1, 4, 2, 60, 46),
(11, 34, 3, 4, 2, 90, 46),
(12, 38, 2, 4, 2, 80, 44),
(13, 62, 3, 4, 2, 90, 46),
(14, 26, 2, 4, 2, 80, 44),
(15, 3, 3, 4, 1, 100, 45),
(16, 145, 1, 4, 2, 90, 46),
(17, 15, 3, 3, 2, 80, NULL),
(18, 148, 2, 3, 1, 80, 45),
(19, 51, 2, 3, 3, 70, 45),
(20, 125, 1, 3, 2, 70, 45),
(21, 101, 2, 3, 3, 80, 44),
(22, 17, 2, 3, 2, 60, 44),
(23, 59, 2, 2, 2, 100, 46),
(24, 5, 2, 2, 1, 80, 44),
(25, 87, 2, 2, 1, 80, 46),
(26, 147, 1, 2, 2, 40, 44),
(27, 83, 1, 2, 2, 50, 44),
(28, 58, 1, 2, 2, 60, 44),
(29, 93, 2, 2, 3, 60, 44),
(30, 2, 2, 2, 2, 60, 44),
(31, 124, 1, 2, 2, 70, 45),
(32, 64, 2, 2, 2, 60, 46),
(33, 14, 2, 2, 3, 80, 45),
(34, 67, 2, 2, 2, 80, 46),
(35, 129, 1, 2, 1, 30, 44),
(36, 126, 1, 2, 2, 50, 45),
(37, 33, 2, 2, 1, 60, 44),
(38, 61, 2, 2, 2, 60, 44),
(39, 137, 1, 2, 6, 30, 44),
(40, 20, 2, 2, 2, 60, 44),
(41, 86, 1, 2, 2, 60, 44),
(42, 8, 2, 2, 2, 70, 44),
(43, 63, 1, 1, 1, 30, NULL),
(44, 1, 1, 1, 1, 40, 44),
(45, 10, 1, 1, 2, 40, 44),
(46, 4, 1, 1, 1, 50, 44),
(47, 50, 1, 1, 3, 30, NULL),
(48, 84, 1, 1, 1, 50, NULL),
(49, 96, 1, 1, 2, 50, 44),
(50, 92, 1, 1, 3, 30, NULL),
(51, 109, 1, 1, 1, 50, 44),
(52, 66, 1, 1, 1, 50, 44),
(53, 81, 1, 1, 3, 40, 44),
(54, 11, 2, 1, 2, 70, 45),
(55, 32, 1, 1, 2, 40, 44),
(56, 95, 1, 1, 2, 90, 46),
(57, 16, 1, 1, 2, 40, 44),
(58, 25, 1, 1, 1, 40, 44),
(59, 60, 1, 1, 2, 40, 44),
(60, 77, 1, 1, 2, 40, 44),
(61, 19, 1, 1, 1, 30, NULL),
(62, 27, 1, 1, 2, 40, 44),
(63, 7, 1, 1, 1, 40, 44),
(64, 121, 2, 1, 3, 60, 44),
(65, 120, 1, 1, 3, 40, 44),
(66, 114, 1, 1, 1, 50, 45),
(67, 100, 1, 1, 3, 40, 44),
(68, 37, 1, 1, 2, 50, 44),
(69, 13, 1, 1, 1, 40, 44);

-- 7.2 Cards 70-95: Treinadores | 96-102: Energias
INSERT INTO tbl_cards (id, card_category, name, rarity_id, artist_id, energy_type_id, rules_text)
OVERRIDING SYSTEM VALUE
VALUES
-- Treinadores Rare (70-79)
(70, 'TRAINER', 'Clefairy Doll', 3, 3, NULL, 'Play Clefairy Doll as if it were a Basic Pokémon. While in play, Clefairy Doll counts as a Pokémon (instead of a Trainer card). Clefairy Doll has no attacks, can''t retreat, and can''t be Asleep, Confused, Paralyzed, or Poisoned. If Clefairy Doll is Knocked Out, it doesn''t count as a Knocked Out Pokémon. At any time during your turn before your attack, you may discard Clefairy Doll.'),
(71, 'TRAINER', 'Computer Search', 3, 3, NULL, 'Discard 2 of the other cards from your hand in order to search your deck for any card and put it into your hand. Shuffle your deck afterward.'),
(72, 'TRAINER', 'Devolution Spray', 3, 3, NULL, 'Choose 1 of your own Pokémon in play and a Stage of Evolution. Discard all Evolution cards of that Stage or higher attached to that Pokémon. That Pokémon is no longer Asleep, Confused, Paralyzed, Poisoned, or anything else that might be the result of an attack (just as if you had evolved it).'),
(73, 'TRAINER', 'Impostor Professor Oak', 3, 2, NULL, 'Your opponent shuffles his or her hand into his or her deck, then draws 7 cards.'),
(74, 'TRAINER', 'Item Finder', 3, 3, NULL, 'Discard 2 of the other cards from your hand in order to put a Trainer card from your discard pile into your hand.'),
(75, 'TRAINER', 'Lass', 3, 2, NULL, 'You and your opponent show each other your hands, then shuffle all the Trainer cards from your hands into your decks.'),
(76, 'TRAINER', 'Pokémon Breeder', 3, 2, NULL, 'Put a Stage 2 Evolution card from your hand on the matching Basic Pokémon. You can only play this card when you would be allowed to evolve that Pokémon anyway.'),
(77, 'TRAINER', 'Pokémon Trader', 3, 2, NULL, 'Trade 1 of the Basic Pokémon or Evolution cards in your hand for 1 of the Basic Pokémon or Evolution cards from your deck. Show both cards to your opponent. Shuffle your deck afterward.'),
(78, 'TRAINER', 'Scoop Up', 3, 3, NULL, 'Choose 1 of your own Pokémon in play and return its Basic Pokémon card to your hand. (Discard all cards attached to that card.)'),
(79, 'TRAINER', 'Super Energy Removal', 3, 3, NULL, 'Discard 1 Energy card attached to 1 of your Pokémon in order to choose 1 of your opponent''s Pokémon and up to 2 Energy cards attached to it. Discard those Energy cards.'),
-- Treinadores Uncommon (80-90)
(80, 'TRAINER', 'Defender', 2, 3, NULL, 'Attach Defender to 1 of your Pokémon. At the end of your opponent''s next turn, discard Defender. Damage done to that Pokémon by attacks is reduced by 20 (after applying Weakness and Resistance).'),
(81, 'TRAINER', 'Energy Retrieval', 2, 3, NULL, 'Trade 1 of the other cards in your hand for up to 2 basic Energy cards from your discard pile.'),
(82, 'TRAINER', 'Full Heal', 2, 3, NULL, 'Your Active Pokémon is no longer Asleep, Confused, Paralyzed, or Poisoned.'),
(83, 'TRAINER', 'Maintenance', 2, 3, NULL, 'Shuffle 2 of the other cards from your hand into your deck in order to draw a card.'),
(84, 'TRAINER', 'PlusPower', 2, 3, NULL, 'Attach PlusPower to your Active Pokémon. At the end of your turn, discard PlusPower. If this Pokémon''s attack does damage to the Defending Pokémon (after applying Weakness and Resistance), the attack does 10 more damage to the Defending Pokémon.'),
(85, 'TRAINER', 'Pokémon Center', 2, 3, NULL, 'Remove all damage counters from all of your own Pokémon with damage counters on them, then discard all Energy cards attached to those Pokémon.'),
(86, 'TRAINER', 'Pokémon Flute', 2, 3, NULL, 'Choose 1 Basic Pokémon card from your opponent''s discard pile and put it onto his or her Bench. (You can''t play Pokémon Flute if your opponent''s Bench is full.)'),
(87, 'TRAINER', 'Pokédex', 2, 3, NULL, 'Look at up to 5 cards from the top of your deck and rearrange them as you like.'),
(88, 'TRAINER', 'Professor Oak', 2, 2, NULL, 'Discard your hand, then draw 7 cards.'),
(89, 'TRAINER', 'Revive', 2, 3, NULL, 'Put 1 Basic Pokémon card from your discard pile onto your Bench. Put damage counters on that Pokémon equal to half its HP (rounded down to the nearest 10). (You can''t play Revive if your Bench is full.)'),
(90, 'TRAINER', 'Super Potion', 2, 3, NULL, 'Discard 1 Energy card attached to your own Pokémon in order to remove up to 4 damage counters from that Pokémon.'),
-- Treinadores Common (91-95)
(91, 'TRAINER', 'Bill', 1, 2, NULL, 'Draw 2 cards.'),
(92, 'TRAINER', 'Energy Removal', 1, 3, NULL, 'Choose 1 Energy card attached to 1 of your opponent''s Pokémon and discard it.'),
(93, 'TRAINER', 'Gust of Wind', 1, 3, NULL, 'Choose 1 of your opponent''s Benched Pokémon and switch it with his or her Active Pokémon.'),
(94, 'TRAINER', 'Potion', 1, 3, NULL, 'Remove up to 2 damage counters from 1 of your Pokémon.'),
(95, 'TRAINER', 'Switch', 1, 3, NULL, 'Switch 1 of your own Benched Pokémon with your Active Pokémon.'),
-- Energias
(96, 'ENERGY', 'Double Colorless Energy', 2, 3, 7, 'Provides ColorlessColorless energy.
Doesn''t count as a basic Energy card.'),
(97, 'ENERGY', 'Fighting Energy', NULL, 3, 6, NULL),
(98, 'ENERGY', 'Fire Energy', NULL, 3, 2, NULL),
(99, 'ENERGY', 'Grass Energy', NULL, 3, 1, NULL),
(100, 'ENERGY', 'Lightning Energy', NULL, 3, 4, NULL),
(101, 'ENERGY', 'Psychic Energy', NULL, 3, 5, NULL),
(102, 'ENERGY', 'Water Energy', NULL, 3, 3, NULL);

-- =====================================================
-- PARTE 8. HABILIDADES (POKÉMON POWERS)
-- =====================================================
INSERT INTO tbl_card_abilities (id, card_id, ability_name, ability_type, description)
OVERRIDING SYSTEM VALUE
VALUES
(1, 1, 'Damage Swap', 'Pokémon Power', 'As often as you like during your turn (before your attack), you may move 1 damage counter from 1 of your Pokémon to another as long as you don''t Knock Out that Pokémon. This power can''t be used if Alakazam is Asleep, Confused, or Paralyzed.'),
(2, 2, 'Rain Dance', 'Pokémon Power', 'As often as you like during your turn (before your attack), you may attach 1 Water Energy card to 1 of your Water Pokémon. (This doesn''t use up your 1 Energy card attachment for the turn.) This power can''t be used if Blastoise is Asleep, Confused, or Paralyzed.'),
(3, 4, 'Energy Burn', 'Pokémon Power', 'As often as you like during your turn (before your attack), you may turn all Energy attached to Charizard into Fire Energy for the rest of the turn. This power can''t be used if Charizard is Asleep, Confused, or Paralyzed.'),
(4, 8, 'Strikes Back', 'Pokémon Power', 'Whenever your opponent''s attack damages Machamp (even if Machamp is Knocked Out), this power does 10 damage to the attacking Pokémon. (Don''t apply Weakness and Resistance.) This power can''t be used if Machamp is Asleep, Confused, or Paralyzed when your opponent attacks.'),
(5, 15, 'Energy Trans', 'Pokémon Power', 'As often as you like during your turn (before your attack), you may take 1 Grass Energy card attached to 1 of your Pokémon and attach it to a different one. This power can''t be used if Venusaur is Asleep, Confused, or Paralyzed.'),
(6, 21, 'Buzzap', 'Pokémon Power', 'At any time during your turn (before your attack), you may Knock Out Electrode and attach it to 1 of your other Pokémon. If you do, choose a type of Energy. Electrode is now an Energy card (instead of a Pokémon) that provides 2 energy of that type. You can''t use this power if Electrode is Asleep, Confused, or Paralyzed.');

-- =====================================================
-- PARTE 9. ATAQUES (114)
-- =====================================================
INSERT INTO tbl_attacks (id, card_id, cost_id, attack_order, attack_name, damage_value, effect_text)
OVERRIDING SYSTEM VALUE
VALUES
(1, 1, 33, 1, 'Confuse Ray', 30, 'Flip a coin. If heads, the Defending Pokémon is now Confused.'),
(2, 2, 19, 1, 'Hydro Pump', 40, 'Does 40 damage plus 10 more damage for each Water Energy attached to Blastoise but not used to pay for this attack''s Energy cost. Extra Water Energy after the 2nd doesn''t count.'),
(3, 3, 41, 1, 'Scrunch', NULL, 'Flip a coin. If heads, prevent all damage done to Chansey during your opponent''s next turn. (Any other effects of attacks still happen.)'),
(4, 3, 43, 2, 'Double-edge', 80, 'Chansey does 80 damage to itself.'),
(5, 4, 12, 1, 'Fire Spin', 100, 'Discard 2 Energy cards attached to Charizard in order to use this attack.'),
(6, 5, 40, 1, 'Sing', NULL, 'Flip a coin. If heads, the Defending Pokémon is now Asleep.'),
(7, 5, 42, 2, 'Metronome', NULL, 'Choose 1 of the Defending Pokémon''s attacks. Metronome copies that attack except for its Energy costs and anything else required in order to use that attack, such as discarding Energy cards. (No matter what type the Defending Pokémon is, Clefairy''s type is still Colorless.)'),
(8, 6, 19, 1, 'Dragon Rage', 50, NULL),
(9, 6, 20, 2, 'Bubblebeam', 40, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(10, 7, 34, 1, 'Jab', 20, NULL),
(11, 7, 36, 2, 'Special Punch', 40, NULL),
(12, 8, 38, 1, 'Seismic Toss', 60, NULL),
(13, 9, 24, 1, 'Thunder Wave', 30, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(14, 9, 25, 2, 'Selfdestruct', 80, 'Does 20 damage to each Pokémon on each player''s Bench. (Don''t apply Weakness and Resistance for Benched Pokémon.) Magneton does 80 damage to itself.'),
(15, 10, 30, 1, 'Psychic', 10, 'Does 10 damage plus 10 more damage for each Energy card attached to the Defending Pokémon.'),
(16, 10, 31, 2, 'Barrier', NULL, 'Discard 1 Psychic Energy card attached to Mewtwo in order to prevent all effects of attacks, including damage, done to Mewtwo during your opponent''s next turn.'),
(17, 11, 3, 1, 'Thrash', 30, 'Flip a coin. If heads, this attack does 30 damage plus 10 more damage; if tails, this attack does 30 damage and Nidoking does 10 damage to itself.'),
(18, 11, 6, 2, 'Toxic', 20, 'The Defending Pokémon is now Poisoned. It now takes 20 Poison damage instead of 10 after each player''s turn (even if it was already Poisoned).'),
(19, 12, 41, 1, 'Lure', NULL, 'If your opponent has any Benched Pokémon, choose 1 of them and switch it with his or her Active Pokémon.'),
(20, 12, 12, 2, 'Fire Blast', 80, 'Discard 1 Fire Energy card attached to Ninetales in order to use this attack.'),
(21, 13, 17, 1, 'Water Gun', 30, 'Does 30 damage plus 10 more damage for each Water Energy attached to Poliwrath but not used to pay for this attack''s Energy cost. Extra Water Energy after the 2nd doesn''t count.'),
(22, 13, 18, 2, 'Whirlpool', 40, 'If the Defending Pokémon has any Energy cards attached to it, choose 1 of them and discard it.'),
(23, 14, 23, 1, 'Agility', 20, 'Flip a coin. If heads, during your opponent''s next turn, prevent all effects of attacks, including damage, done to Raichu.'),
(24, 14, 27, 2, 'Thunder', 60, 'Flip a coin. If tails, Raichu does 30 damage to itself.'),
(25, 15, 7, 1, 'Solarbeam', 60, NULL),
(26, 16, 27, 1, 'Thunder', 60, 'Flip a coin. If tails, Zapdos does 30 damage to itself.'),
(27, 16, 28, 2, 'Thunderbolt', 100, 'Discard all Energy cards attached to Zapdos in order to use this attack.'),
(28, 17, 42, 1, 'Twineedle', 30, 'Flip 2 coins. This attack does 30 damage times the number of heads.'),
(29, 17, 6, 2, 'Poison Sting', 40, 'Flip a coin. If heads, the Defending Pokémon is now Poisoned.'),
(30, 18, 42, 1, 'Slam', 30, 'Flip 2 coins. This attack does 30 damage times the number of heads.'),
(31, 18, 43, 2, 'Hyper Beam', 20, 'If the Defending Pokémon has any Energy cards attached to it, choose 1 of them and discard it.'),
(32, 19, 36, 1, 'Slash', 40, NULL),
(33, 19, 39, 2, 'Earthquake', 70, 'Does 10 damage to each of your own Benched Pokémon. (Don''t apply Weakness and Resistance for Benched Pokémon.)'),
(34, 20, 21, 1, 'Thundershock', 10, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(35, 20, 22, 2, 'Thunderpunch', 30, 'Flip a coin. If heads, this attack does 30 damage plus 10 more damage; if tails, this attack does 30 damage plus Electabuzz does 10 damage to itself.'),
(36, 21, 26, 1, 'Electric Shock', 50, 'Flip a coin. If tails, Electrode does 10 damage to itself.'),
(37, 22, 41, 1, 'Whirlwind', 20, 'If your opponent has any Benched Pokémon, he or she chooses 1 of them and switches it with the Defending Pokémon. (Do the damage before switching the Pokémon.)'),
(38, 22, 42, 2, 'Mirror Move', NULL, 'If Pidgeotto was attacked last turn, do the final result of that attack on Pidgeotto to the Defending Pokémon.'),
(39, 23, 10, 1, 'Flamethrower', 50, 'Discard 1 Fire Energy card attached to Arcanine in order to use this attack.'),
(40, 23, 11, 2, 'Take Down', 80, 'Arcanine does 30 damage to itself.'),
(41, 24, 42, 1, 'Slash', 30, NULL),
(42, 24, 10, 2, 'Flamethrower', 50, 'Discard 1 Fire Energy card attached to Charmeleon in order to use this attack.'),
(43, 25, 17, 1, 'Aurora Beam', 50, NULL),
(44, 25, 18, 2, 'Ice Beam', 30, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(45, 26, 40, 1, 'Pound', 10, NULL),
(46, 27, 40, 1, 'Leek Slap', 30, 'Flip a coin. If tails, this attack does nothing. Either way, you can''t use this attack again as long as Farfetch''d stays in play (even putting Farfetch''d on the Bench won''t let you use it again).'),
(47, 27, 42, 2, 'Pot Smash', 30, NULL),
(48, 28, 8, 1, 'Flare', 20, NULL),
(49, 29, 29, 1, 'Hypnosis', NULL, 'The Defending Pokémon is now Asleep.'),
(50, 29, 31, 2, 'Dream Eater', 50, 'You can''t use this attack unless the Defending Pokémon is Asleep.'),
(51, 30, 3, 1, 'Vine Whip', 30, NULL),
(52, 30, 6, 2, 'Poisonpowder', 20, 'The Defending Pokémon is now Poisoned.'),
(53, 31, 29, 1, 'Doubleslap', 10, 'Flip 2 coins. This attack does 10 damage times the number of heads.'),
(54, 31, 32, 2, 'Meditate', 20, 'Does 20 damage plus 10 more damage for each damage counter on the Defending Pokémon.'),
(55, 32, 31, 1, 'Recover', NULL, 'Discard 1 Psychic Energy card attached to Kadabra in order to use this attack. Remove all damage counters from Kadabra.'),
(56, 32, 32, 2, 'Super Psy', 50, NULL),
(57, 33, 41, 1, 'Stiffen', NULL, 'Flip a coin. If heads, prevent all damage done to Kakuna during your opponent''s next turn. (Any other effects of attacks still happen.)'),
(58, 33, 4, 2, 'Poisonpowder', 20, 'Flip a coin. If heads, the Defending Pokémon is now Poisoned.'),
(59, 34, 36, 1, 'Karate Chop', 50, 'Does 50 damage minus 10 damage for each damage counter on Machoke.'),
(60, 34, 37, 2, 'Submission', 60, 'Machoke does 20 damage to itself.'),
(61, 35, 40, 1, 'Tackle', 10, NULL),
(62, 35, 13, 2, 'Flail', 10, 'Does 10 damage times the number of damage counters on Magikarp.'),
(63, 36, 9, 1, 'Fire Punch', 30, NULL),
(64, 36, 10, 2, 'Flamethrower', 50, 'Discard 1 Fire Energy card attached to Magmar in order to use this attack.'),
(65, 37, 3, 1, 'Double Kick', 30, 'Flip 2 coins. This attack does 30 damage times the number of heads.'),
(66, 37, 5, 2, 'Horn Drill', 50, NULL),
(67, 38, 16, 1, 'Amnesia', NULL, 'Choose 1 of the Defending Pokémon''s attacks. That Pokémon can''t use that attack during your opponent''s next turn.'),
(68, 38, 17, 2, 'Doubleslap', 30, 'Flip 2 coins. This attack does 30 damage times the number of heads.'),
(69, 39, 40, 1, 'Conversion 1', NULL, 'If the Defending Pokémon has a Weakness, you may change it to a type of your choice other than Colorless.'),
(70, 39, 41, 2, 'Conversion 2', NULL, 'Change Porygon''s Resistance to a type of your choice other than Colorless.'),
(71, 40, 40, 1, 'Bite', 20, NULL),
(72, 40, 42, 2, 'Super Fang', NULL, 'Does damage to the Defending Pokémon equal to half the Defending Pokémon''s remaining HP (rounded up to the nearest 10).'),
(73, 41, 13, 1, 'Headbutt', 10, NULL),
(74, 42, 14, 1, 'Withdraw', NULL, 'Flip a coin. If heads, prevent all damage done to Wartortle during your opponent''s next turn. (Any other effects of attacks still happen.)'),
(75, 42, 15, 2, 'Bite', 40, NULL),
(76, 43, 29, 1, 'Psyshock', 10, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(77, 44, 4, 1, 'Leech Seed', 20, 'Unless all damage from this attack is prevented, you may remove 1 damage counter from Bulbasaur.'),
(78, 45, 1, 1, 'String Shot', 10, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(79, 46, 40, 1, 'Scratch', 10, NULL),
(80, 46, 8, 2, 'Ember', 30, 'Discard 1 Fire Energy card attached to Charmander in order to use this attack.'),
(81, 47, 34, 1, 'Dig', 10, NULL),
(82, 47, 35, 2, 'Mud Slap', 30, NULL),
(83, 48, 40, 1, 'Fury Attack', 10, 'Flip 2 coins. This attack does 10 damage times the number of heads.'),
(84, 49, 40, 1, 'Pound', 10, NULL),
(85, 49, 31, 2, 'Confuse Ray', 10, 'Flip a coin. If heads, the Defending Pokémon is now Confused.'),
(86, 50, 29, 1, 'Sleeping Gas', NULL, 'Flip a coin. If heads, the Defending Pokémon is now Asleep.'),
(87, 50, 30, 2, 'Destiny Bond', NULL, 'Discard 1 Psychic Energy card attached to Gastly in order to use this attack. If a Pokémon Knocks Out Gastly during your opponent''s next turn, Knock Out that Pokémon.'),
(88, 51, 4, 1, 'Foul Gas', 10, 'Flip a coin. If heads, the Defending Pokémon is now Poisoned; if tails, it is now Confused.'),
(89, 52, 34, 1, 'Low Kick', 20, NULL),
(90, 53, 21, 1, 'Thunder Wave', 10, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(91, 53, 22, 2, 'Selfdestruct', 40, 'Does 10 damage to each Pokémon on each player''s Bench. (Don''t apply Weakness and Resistance for Benched Pokémon.) Magnemite does 40 damage to itself.'),
(92, 54, 41, 1, 'Stiffen', NULL, 'Flip a coin. If heads, prevent all damage done to Metapod during your opponent''s next turn. (Any other effects of attacks still happen.)'),
(93, 54, 4, 2, 'Stun Spore', 20, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(94, 55, 1, 1, 'Horn Hazard', 30, 'Flip a coin. If tails, this attack does nothing.'),
(95, 56, 34, 1, 'Rock Throw', 10, NULL),
(96, 56, 35, 2, 'Harden', NULL, 'During your opponent''s next turn, whenever 30 or less damage is done to Onix (after applying Weakness and Resistance), prevent that damage. (Any other effects of attacks still happen.)'),
(97, 57, 41, 1, 'Whirlwind', 10, 'If your opponent has any Benched Pokémon, he or she chooses 1 of them and switches it with the Defending Pokémon. (Do the damage before switching the Pokémon.)'),
(98, 58, 40, 1, 'Gnaw', 10, NULL),
(99, 58, 22, 2, 'Thunder Jolt', 30, 'Flip a coin. If tails, Pikachu does 10 damage to itself.'),
(100, 59, 13, 1, 'Water Gun', 10, 'Does 10 damage plus 10 more damage for each Water Energy attached to Poliwag but not used to pay for this attack''s Energy cost. Extra Water Energy after the 2nd don''t count.'),
(101, 60, 41, 1, 'Smash Kick', 20, NULL),
(102, 60, 9, 2, 'Flame Tail', 30, NULL),
(103, 61, 40, 1, 'Bite', 20, NULL),
(104, 62, 34, 1, 'Sand-attack', 10, 'If the Defending Pokémon tries to attack during your opponent''s next turn, your opponent flips a coin. If tails, that attack does nothing.'),
(105, 63, 13, 1, 'Bubble', 10, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(106, 63, 14, 2, 'Withdraw', NULL, 'Flip a coin. If heads, prevent all damage done to Squirtle during your opponent''s next turn. (Any other effects of attacks still happen.)'),
(107, 64, 16, 1, 'Recover', NULL, 'Discard 1 Water Energy card attached to Starmie in order to use this attack. Remove all damage counters from Starmie.'),
(108, 64, 15, 2, 'Star Freeze', 20, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(109, 65, 13, 1, 'Slap', 20, NULL),
(110, 66, 2, 1, 'Bind', 20, 'Flip a coin. If heads, the Defending Pokémon is now Paralyzed.'),
(111, 66, 6, 2, 'Poisonpowder', 20, 'The Defending Pokémon is now Poisoned.'),
(112, 67, 40, 1, 'Tackle', 10, NULL),
(113, 68, 9, 1, 'Confuse Ray', 10, 'Flip a coin. If heads, the Defending Pokémon is now Confused.'),
(114, 69, 1, 1, 'Poison Sting', 10, 'Flip a coin. If heads, the Defending Pokémon is now Poisoned.');

-- =====================================================
-- PARTE 10. FRAQUEZAS E RESISTÊNCIAS (84)
-- =====================================================
INSERT INTO tbl_card_damage_modifiers (id, card_id, modifier_kind, type_id, operation, modifier_value)
OVERRIDING SYSTEM VALUE
VALUES
(1, 1, 'WEAKNESS', 5, 'MULTIPLY', 2),
(2, 2, 'WEAKNESS', 4, 'MULTIPLY', 2),
(3, 3, 'WEAKNESS', 6, 'MULTIPLY', 2),
(4, 3, 'RESISTANCE', 5, 'SUBTRACT', 30),
(5, 4, 'WEAKNESS', 3, 'MULTIPLY', 2),
(6, 4, 'RESISTANCE', 6, 'SUBTRACT', 30),
(7, 5, 'WEAKNESS', 6, 'MULTIPLY', 2),
(8, 5, 'RESISTANCE', 5, 'SUBTRACT', 30),
(9, 6, 'WEAKNESS', 1, 'MULTIPLY', 2),
(10, 6, 'RESISTANCE', 6, 'SUBTRACT', 30),
(11, 7, 'WEAKNESS', 5, 'MULTIPLY', 2),
(12, 8, 'WEAKNESS', 5, 'MULTIPLY', 2),
(13, 9, 'WEAKNESS', 6, 'MULTIPLY', 2),
(14, 10, 'WEAKNESS', 5, 'MULTIPLY', 2),
(15, 11, 'WEAKNESS', 5, 'MULTIPLY', 2),
(16, 12, 'WEAKNESS', 3, 'MULTIPLY', 2),
(17, 13, 'WEAKNESS', 1, 'MULTIPLY', 2),
(18, 14, 'WEAKNESS', 6, 'MULTIPLY', 2),
(19, 15, 'WEAKNESS', 2, 'MULTIPLY', 2),
(20, 16, 'RESISTANCE', 6, 'SUBTRACT', 30),
(21, 17, 'WEAKNESS', 2, 'MULTIPLY', 2),
(22, 17, 'RESISTANCE', 6, 'SUBTRACT', 30),
(23, 18, 'RESISTANCE', 5, 'SUBTRACT', 30),
(24, 19, 'WEAKNESS', 1, 'MULTIPLY', 2),
(25, 19, 'RESISTANCE', 4, 'SUBTRACT', 30),
(26, 20, 'WEAKNESS', 6, 'MULTIPLY', 2),
(27, 21, 'WEAKNESS', 6, 'MULTIPLY', 2),
(28, 22, 'WEAKNESS', 4, 'MULTIPLY', 2),
(29, 22, 'RESISTANCE', 6, 'SUBTRACT', 30),
(30, 23, 'WEAKNESS', 3, 'MULTIPLY', 2),
(31, 24, 'WEAKNESS', 3, 'MULTIPLY', 2),
(32, 25, 'WEAKNESS', 4, 'MULTIPLY', 2),
(33, 26, 'RESISTANCE', 5, 'SUBTRACT', 30),
(34, 27, 'WEAKNESS', 4, 'MULTIPLY', 2),
(35, 27, 'RESISTANCE', 6, 'SUBTRACT', 30),
(36, 28, 'WEAKNESS', 3, 'MULTIPLY', 2),
(37, 29, 'RESISTANCE', 6, 'SUBTRACT', 30),
(38, 30, 'WEAKNESS', 2, 'MULTIPLY', 2),
(39, 31, 'WEAKNESS', 5, 'MULTIPLY', 2),
(40, 32, 'WEAKNESS', 5, 'MULTIPLY', 2),
(41, 33, 'WEAKNESS', 2, 'MULTIPLY', 2),
(42, 34, 'WEAKNESS', 5, 'MULTIPLY', 2),
(43, 35, 'WEAKNESS', 4, 'MULTIPLY', 2),
(44, 36, 'WEAKNESS', 3, 'MULTIPLY', 2),
(45, 37, 'WEAKNESS', 5, 'MULTIPLY', 2),
(46, 38, 'WEAKNESS', 1, 'MULTIPLY', 2),
(47, 39, 'WEAKNESS', 6, 'MULTIPLY', 2),
(48, 39, 'RESISTANCE', 5, 'SUBTRACT', 30),
(49, 40, 'WEAKNESS', 6, 'MULTIPLY', 2),
(50, 40, 'RESISTANCE', 5, 'SUBTRACT', 30),
(51, 41, 'WEAKNESS', 4, 'MULTIPLY', 2),
(52, 42, 'WEAKNESS', 4, 'MULTIPLY', 2),
(53, 43, 'WEAKNESS', 5, 'MULTIPLY', 2),
(54, 44, 'WEAKNESS', 2, 'MULTIPLY', 2),
(55, 45, 'WEAKNESS', 2, 'MULTIPLY', 2),
(56, 46, 'WEAKNESS', 3, 'MULTIPLY', 2),
(57, 47, 'WEAKNESS', 1, 'MULTIPLY', 2),
(58, 47, 'RESISTANCE', 4, 'SUBTRACT', 30),
(59, 48, 'WEAKNESS', 4, 'MULTIPLY', 2),
(60, 48, 'RESISTANCE', 6, 'SUBTRACT', 30),
(61, 49, 'WEAKNESS', 5, 'MULTIPLY', 2),
(62, 50, 'RESISTANCE', 6, 'SUBTRACT', 30),
(63, 51, 'WEAKNESS', 5, 'MULTIPLY', 2),
(64, 52, 'WEAKNESS', 5, 'MULTIPLY', 2),
(65, 53, 'WEAKNESS', 6, 'MULTIPLY', 2),
(66, 54, 'WEAKNESS', 2, 'MULTIPLY', 2),
(67, 55, 'WEAKNESS', 5, 'MULTIPLY', 2),
(68, 56, 'WEAKNESS', 1, 'MULTIPLY', 2),
(69, 57, 'WEAKNESS', 4, 'MULTIPLY', 2),
(70, 57, 'RESISTANCE', 6, 'SUBTRACT', 30),
(71, 58, 'WEAKNESS', 6, 'MULTIPLY', 2),
(72, 59, 'WEAKNESS', 1, 'MULTIPLY', 2),
(73, 60, 'WEAKNESS', 3, 'MULTIPLY', 2),
(74, 61, 'WEAKNESS', 6, 'MULTIPLY', 2),
(75, 61, 'RESISTANCE', 5, 'SUBTRACT', 30),
(76, 62, 'WEAKNESS', 1, 'MULTIPLY', 2),
(77, 62, 'RESISTANCE', 4, 'SUBTRACT', 30),
(78, 63, 'WEAKNESS', 4, 'MULTIPLY', 2),
(79, 64, 'WEAKNESS', 4, 'MULTIPLY', 2),
(80, 65, 'WEAKNESS', 4, 'MULTIPLY', 2),
(81, 66, 'WEAKNESS', 2, 'MULTIPLY', 2),
(82, 67, 'WEAKNESS', 6, 'MULTIPLY', 2),
(83, 68, 'WEAKNESS', 3, 'MULTIPLY', 2),
(84, 69, 'WEAKNESS', 2, 'MULTIPLY', 2);

-- =====================================================
-- PARTE 11. IMPRESSÕES, VARIANTES E ATRIBUTOS
-- Para o Base Set: print N = card N, na posição N da coleção,
-- e variante N = print N (edição em inglês).
-- =====================================================
INSERT INTO tbl_card_prints (id, card_id, collection_id, card_number_in_collection, release_date)
OVERRIDING SYSTEM VALUE
SELECT n, n, 1, n, DATE '1999-01-09'
FROM generate_series(1, 102) AS n;

INSERT INTO tbl_card_variants (id, card_print_id, language_code, notes)
OVERRIDING SYSTEM VALUE
SELECT n, n, 'EN', 'Original 1999 English Base Set Release'
FROM generate_series(1, 102) AS n;

-- Holográficos: cards 1 a 16 (variant_type 4 = Holo)
INSERT INTO tbl_card_variant_attributes (card_variant_id, variant_type_id)
SELECT n, 4
FROM generate_series(1, 16) AS n;

-- =====================================================
-- PARTE 12. AJUSTE DAS SEQUÊNCIAS DE IDENTITY
-- Os ids foram inseridos manualmente (OVERRIDING SYSTEM VALUE), então
-- sem isto o próximo INSERT sem id colidiria com o id 1.
-- =====================================================
DO $$
DECLARE
    t TEXT;
BEGIN
    FOREACH t IN ARRAY ARRAY[
        'tbl_types', 'tbl_energy_types', 'tbl_stages', 'tbl_rarities',
        'tbl_artists', 'tbl_variant_types', 'tbl_collections',
        'tbl_pokemon_species', 'tbl_costs', 'tbl_cards', 'tbl_attacks',
        'tbl_card_abilities', 'tbl_card_damage_modifiers',
        'tbl_card_prints', 'tbl_card_variants'
    ]
    LOOP
        EXECUTE format(
            'SELECT setval(pg_get_serial_sequence(%L, ''id''), (SELECT MAX(id) FROM %I))',
            t, t
        );
    END LOOP;
END $$;

-- =====================================================
-- PARTE 13. VALIDAÇÕES (abortam a transação se algo estiver errado)
-- =====================================================
DO $$
BEGIN
    IF (SELECT COUNT(*) FROM tbl_cards) <> 102 THEN
        RAISE EXCEPTION 'Esperado 102 cards, encontrado %', (SELECT COUNT(*) FROM tbl_cards);
    END IF;
    IF (SELECT COUNT(*) FROM tbl_cards WHERE card_category = 'POKEMON') <> 69 THEN
        RAISE EXCEPTION 'Esperado 69 cards de Pokémon';
    END IF;
    IF (SELECT COUNT(*) FROM tbl_cards WHERE card_category = 'TRAINER') <> 26 THEN
        RAISE EXCEPTION 'Esperado 26 cards de Treinador';
    END IF;
    IF (SELECT COUNT(*) FROM tbl_cards WHERE card_category = 'ENERGY') <> 7 THEN
        RAISE EXCEPTION 'Esperado 7 cards de Energia';
    END IF;
    IF (SELECT COUNT(*) FROM tbl_card_prints) <> 102
       OR (SELECT COUNT(*) FROM tbl_card_variants) <> 102 THEN
        RAISE EXCEPTION 'Esperado 102 prints e 102 variantes';
    END IF;
    IF EXISTS (
        SELECT 1 FROM tbl_cards c
        WHERE c.card_category = 'POKEMON'
          AND NOT EXISTS (SELECT 1 FROM tbl_attacks a WHERE a.card_id = c.id)
    ) THEN
        RAISE EXCEPTION 'Há Pokémon sem nenhum ataque';
    END IF;
END $$;

COMMIT;
