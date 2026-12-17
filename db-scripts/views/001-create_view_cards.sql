-- =====================================================
-- 003-create_view_cards.sql
-- Descrição: Views de consulta para visualizar os cards e todas as suas
--            informações, sem expor ids.
--
--   vw_cards         -> 1 linha por card da coleção (visão geral)
--   vw_card_attacks  -> 1 linha por ataque (com o texto completo do efeito)
--
-- Pré-requisito: 001-create_tables.sql e 002-base_set_complete_seed.sql.
-- Pode ser executado várias vezes (recria as views).
-- =====================================================

BEGIN;

DROP VIEW IF EXISTS vw_card_attacks;
DROP VIEW IF EXISTS vw_cards;

-- =====================================================
-- vw_cards
-- =====================================================
CREATE VIEW vw_cards AS
WITH
-- Custo em texto, ex.: '2 Fire + 1 Colorless' (Colorless sempre por último)
cost_text AS (
    SELECT
        cc.cost_id,
        string_agg(
            cc.quantity || ' ' || et.name,
            ' + '
            ORDER BY (et.name = 'Colorless'), et.id
        ) AS cost
    FROM tbl_cost_components cc
    JOIN tbl_energy_types et ON et.id = cc.energy_type_id
    GROUP BY cc.cost_id
),

-- Fraqueza e resistência em texto, ex.: 'Water ×2' / 'Fighting -30'
modifiers AS (
    SELECT
        m.card_id,
        string_agg(
            t.name || ' ' ||
            CASE m.operation
                WHEN 'MULTIPLY' THEN '×'
                WHEN 'ADD'      THEN '+'
                ELSE '-'
            END || m.modifier_value,
            ', '
            ORDER BY t.id
        ) FILTER (WHERE m.modifier_kind = 'WEAKNESS')   AS weakness,
        string_agg(
            t.name || ' ' ||
            CASE m.operation
                WHEN 'MULTIPLY' THEN '×'
                WHEN 'ADD'      THEN '+'
                ELSE '-'
            END || m.modifier_value,
            ', '
            ORDER BY t.id
        ) FILTER (WHERE m.modifier_kind = 'RESISTANCE') AS resistance
    FROM tbl_card_damage_modifiers m
    JOIN tbl_types t ON t.id = m.type_id
    GROUP BY m.card_id
),

-- Resumo dos ataques em uma linha, ex.: 'Slash (3 Colorless) 30 | Flamethrower (2 Fire + 1 Colorless) 50'
attack_summary AS (
    SELECT
        a.card_id,
        string_agg(
            a.attack_name || ' (' || ct.cost || ')' || COALESCE(' ' || a.damage_value, ''),
            ' | '
            ORDER BY a.attack_order
        ) AS attacks
    FROM tbl_attacks a
    JOIN cost_text ct ON ct.cost_id = a.cost_id
    GROUP BY a.card_id
),

ability_summary AS (
    SELECT
        ab.card_id,
        string_agg(ab.ability_name || ' (' || ab.ability_type || ')', ' | ' ORDER BY ab.id) AS abilities
    FROM tbl_card_abilities ab
    GROUP BY ab.card_id
),

-- Idiomas e se há variante holográfica
variant_summary AS (
    SELECT
        v.card_print_id,
        string_agg(DISTINCT v.language_code, ', ') AS languages,
        COALESCE(bool_or(vt.name = 'Holo'), FALSE) AS is_holo
    FROM tbl_card_variants v
    LEFT JOIN tbl_card_variant_attributes va ON va.card_variant_id = v.id
    LEFT JOIN tbl_variant_types vt           ON vt.id = va.variant_type_id
    GROUP BY v.card_print_id
)

SELECT
    col.set_name                                              AS collection,
    p.card_number_in_collection::text || '/' || col.total_cards_in_collection::text
                                                              AS card_number,
    COALESCE(s.species_name, c.name)                          AS card_name,
    c.card_category                                           AS category,
    st.name                                                   AS stage,
    COALESCE(pt.name, et.name)                                AS card_type,
    c.hp,
    r.name                                                    AS rarity,
    COALESCE(vs.is_holo, FALSE)                               AS is_holo,
    ar.name                                                   AS artist,
    s.pokedex_number,
    s.classification,
    s.height_m,
    s.weight_kg,
    evo.species_name                                          AS evolves_from,
    CASE WHEN c.card_category = 'POKEMON'
         THEN COALESCE(rc.cost, 'None')
    END                                                       AS retreat_cost,
    m.weakness,
    m.resistance,
    abl.abilities,
    atk.attacks,
    c.rules_text,
    vs.languages,
    p.release_date
FROM tbl_card_prints p
JOIN tbl_collections col          ON col.id = p.collection_id
JOIN tbl_cards c                  ON c.id   = p.card_id
JOIN tbl_artists ar               ON ar.id  = c.artist_id
LEFT JOIN tbl_pokemon_species s   ON s.id   = c.pokemon_species_id
LEFT JOIN tbl_pokemon_species evo ON evo.id = s.evolves_from_species_id
LEFT JOIN tbl_types pt            ON pt.id  = s.primary_type_id
LEFT JOIN tbl_energy_types et     ON et.id  = c.energy_type_id
LEFT JOIN tbl_stages st           ON st.id  = c.stage_id
LEFT JOIN tbl_rarities r          ON r.id   = c.rarity_id
LEFT JOIN cost_text rc            ON rc.cost_id = c.retreat_cost_id
LEFT JOIN modifiers m             ON m.card_id  = c.id
LEFT JOIN attack_summary atk      ON atk.card_id = c.id
LEFT JOIN ability_summary abl     ON abl.card_id = c.id
LEFT JOIN variant_summary vs      ON vs.card_print_id = p.id
ORDER BY col.set_name, p.card_number_in_collection;

COMMENT ON VIEW vw_cards IS
    'Visão geral dos cards por coleção, sem ids: nome, tipo, estágio, HP, raridade, artista, fraqueza/resistência, recuo, habilidades e ataques.';

-- =====================================================
-- vw_card_attacks
-- Um ataque por linha, com custo e texto completo do efeito.
-- =====================================================
CREATE VIEW vw_card_attacks AS
SELECT
    col.set_name                                              AS collection,
    p.card_number_in_collection::text || '/' || col.total_cards_in_collection::text
                                                              AS card_number,
    COALESCE(s.species_name, c.name)                          AS card_name,
    a.attack_order,
    a.attack_name,
    (
        SELECT string_agg(
                   cc.quantity || ' ' || et.name,
                   ' + '
                   ORDER BY (et.name = 'Colorless'), et.id
               )
        FROM tbl_cost_components cc
        JOIN tbl_energy_types et ON et.id = cc.energy_type_id
        WHERE cc.cost_id = a.cost_id
    )                                                         AS energy_cost,
    a.damage_value                                            AS damage,
    a.effect_text
FROM tbl_attacks a
JOIN tbl_cards c                ON c.id = a.card_id
JOIN tbl_card_prints p          ON p.card_id = c.id
JOIN tbl_collections col        ON col.id = p.collection_id
LEFT JOIN tbl_pokemon_species s ON s.id = c.pokemon_species_id
ORDER BY col.set_name, p.card_number_in_collection, a.attack_order;

COMMENT ON VIEW vw_card_attacks IS
    'Ataques dos cards (um por linha), sem ids, com custo de energia, dano e texto do efeito.';

COMMIT;

-- =====================================================
-- EXEMPLOS DE USO
-- =====================================================
-- SELECT * FROM vw_cards;
-- SELECT card_number, card_name, card_type, hp, rarity, weakness, attacks FROM vw_cards WHERE is_holo;
-- SELECT * FROM vw_cards WHERE category = 'TRAINER';
-- SELECT * FROM vw_cards WHERE card_name ILIKE 'char%';
-- SELECT * FROM vw_card_attacks WHERE card_name = 'Charizard';
