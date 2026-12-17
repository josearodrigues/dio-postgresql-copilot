BEGIN;

-- =====================================================
-- LOOKUPS
-- =====================================================

CREATE TABLE tbl_types (
    id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE tbl_energy_types (
    id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE tbl_stages (
    id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE tbl_rarities (
    id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE tbl_artists (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE tbl_variant_types (
    id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE
);

-- =====================================================
-- COLLECTIONS
-- =====================================================

CREATE TABLE tbl_collections (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    set_name VARCHAR(100) NOT NULL,
    release_date DATE,
    total_cards_in_collection INTEGER NOT NULL,

    CONSTRAINT uq_collection_name
        UNIQUE (set_name),

    CONSTRAINT chk_collection_total_cards
        CHECK (total_cards_in_collection > 0)
);

-- =====================================================
-- POKEMON SPECIES
-- =====================================================

CREATE TABLE tbl_pokemon_species (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    pokedex_number INTEGER NOT NULL,
    species_name VARCHAR(100) NOT NULL,

    classification VARCHAR(100),

    primary_type_id SMALLINT NOT NULL,
    secondary_type_id SMALLINT,

    height_m NUMERIC(5,2),
    weight_kg NUMERIC(7,2),

    evolves_from_species_id INTEGER,

    CONSTRAINT uq_species_name
        UNIQUE (species_name),

    CONSTRAINT uq_species_pokedex
        UNIQUE (pokedex_number),

    CONSTRAINT chk_species_height
        CHECK (height_m IS NULL OR height_m > 0),

    CONSTRAINT chk_species_weight
        CHECK (weight_kg IS NULL OR weight_kg > 0),

    CONSTRAINT chk_species_secondary_type
        CHECK (
            secondary_type_id IS NULL
            OR secondary_type_id <> primary_type_id
        ),

    CONSTRAINT fk_species_primary_type
        FOREIGN KEY (primary_type_id)
        REFERENCES tbl_types(id),

    CONSTRAINT fk_species_secondary_type
        FOREIGN KEY (secondary_type_id)
        REFERENCES tbl_types(id),

    CONSTRAINT fk_species_evolves_from
        FOREIGN KEY (evolves_from_species_id)
        REFERENCES tbl_pokemon_species(id)
);

-- =====================================================
-- COSTS
-- =====================================================

CREATE TABLE tbl_costs (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    cost_type VARCHAR(20) NOT NULL,

    CONSTRAINT chk_cost_type
        CHECK (
            cost_type IN (
                'ATTACK',
                'RETREAT'
            )
        )
);

CREATE TABLE tbl_cost_components (
    cost_id INTEGER NOT NULL,
    energy_type_id SMALLINT NOT NULL,
    quantity SMALLINT NOT NULL,

    PRIMARY KEY (
        cost_id,
        energy_type_id
    ),

    CONSTRAINT chk_cost_quantity
        CHECK (quantity > 0),

    CONSTRAINT fk_cost_component_cost
        FOREIGN KEY (cost_id)
        REFERENCES tbl_costs(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_cost_component_energy
        FOREIGN KEY (energy_type_id)
        REFERENCES tbl_energy_types(id)
);

-- =====================================================
-- CARD DEFINITIONS
-- =====================================================

CREATE TABLE tbl_cards (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    pokemon_species_id INTEGER NOT NULL,

    stage_id SMALLINT NOT NULL,
    rarity_id SMALLINT NOT NULL,
    artist_id INTEGER NOT NULL,

    hp SMALLINT,

    retreat_cost_id INTEGER,

    CONSTRAINT chk_card_hp
        CHECK (
            hp IS NULL
            OR hp > 0
        ),

    CONSTRAINT fk_card_species
        FOREIGN KEY (pokemon_species_id)
        REFERENCES tbl_pokemon_species(id),

    CONSTRAINT fk_card_stage
        FOREIGN KEY (stage_id)
        REFERENCES tbl_stages(id),

    CONSTRAINT fk_card_rarity
        FOREIGN KEY (rarity_id)
        REFERENCES tbl_rarities(id),

    CONSTRAINT fk_card_artist
        FOREIGN KEY (artist_id)
        REFERENCES tbl_artists(id),

    CONSTRAINT fk_card_retreat_cost
        FOREIGN KEY (retreat_cost_id)
        REFERENCES tbl_costs(id)
);

-- =====================================================
-- ATTACKS
-- =====================================================

CREATE TABLE tbl_attacks (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    card_id INTEGER NOT NULL,

    cost_id INTEGER NOT NULL,

    attack_order SMALLINT NOT NULL,

    attack_name VARCHAR(100) NOT NULL,

    damage_value SMALLINT,

    effect_text TEXT,

    CONSTRAINT uq_card_attack_order
        UNIQUE (
            card_id,
            attack_order
        ),

    CONSTRAINT chk_attack_order
        CHECK (
            attack_order > 0
        ),

    CONSTRAINT chk_attack_damage
        CHECK (
            damage_value IS NULL
            OR damage_value >= 0
        ),

    CONSTRAINT fk_attack_card
        FOREIGN KEY (card_id)
        REFERENCES tbl_cards(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_attack_cost
        FOREIGN KEY (cost_id)
        REFERENCES tbl_costs(id)
);

-- =====================================================
-- ABILITIES
-- =====================================================

CREATE TABLE tbl_card_abilities (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    card_id INTEGER NOT NULL,

    ability_name VARCHAR(150) NOT NULL,

    ability_type VARCHAR(50) NOT NULL,

    description TEXT NOT NULL,

    CONSTRAINT fk_ability_card
        FOREIGN KEY (card_id)
        REFERENCES tbl_cards(id)
        ON DELETE CASCADE
);

-- =====================================================
-- DAMAGE MODIFIERS
-- =====================================================

CREATE TABLE tbl_card_damage_modifiers (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    card_id INTEGER NOT NULL,

    modifier_kind VARCHAR(20) NOT NULL,

    type_id SMALLINT NOT NULL,

    operation VARCHAR(20) NOT NULL,

    modifier_value SMALLINT NOT NULL,

    CONSTRAINT chk_modifier_kind
        CHECK (
            modifier_kind IN (
                'WEAKNESS',
                'RESISTANCE'
            )
        ),

    CONSTRAINT chk_modifier_operation
        CHECK (
            operation IN (
                'MULTIPLY',
                'ADD',
                'SUBTRACT'
            )
        ),

    CONSTRAINT chk_modifier_value
        CHECK (
            modifier_value > 0
        ),

    CONSTRAINT uq_modifier
        UNIQUE (
            card_id,
            modifier_kind,
            type_id
        ),

    CONSTRAINT fk_modifier_card
        FOREIGN KEY (card_id)
        REFERENCES tbl_cards(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_modifier_type
        FOREIGN KEY (type_id)
        REFERENCES tbl_types(id)
);

-- =====================================================
-- CARD PRINTS
-- =====================================================

CREATE TABLE tbl_card_prints (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    card_id INTEGER NOT NULL,

    collection_id INTEGER NOT NULL,

    card_number_in_collection INTEGER NOT NULL,

    release_date DATE,

    CONSTRAINT chk_card_print_number
        CHECK (
            card_number_in_collection > 0
        ),

    CONSTRAINT uq_print_collection_number
        UNIQUE (
            collection_id,
            card_number_in_collection
        ),

    CONSTRAINT fk_print_card
        FOREIGN KEY (card_id)
        REFERENCES tbl_cards(id),

    CONSTRAINT fk_print_collection
        FOREIGN KEY (collection_id)
        REFERENCES tbl_collections(id)
);

-- =====================================================
-- CARD VARIANTS
-- =====================================================

CREATE TABLE tbl_card_variants (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    card_print_id INTEGER NOT NULL,

    language_code CHAR(2) NOT NULL DEFAULT 'EN',

    notes TEXT,

    CONSTRAINT fk_variant_print
        FOREIGN KEY (card_print_id)
        REFERENCES tbl_card_prints(id)
        ON DELETE CASCADE
);

-- =====================================================
-- VARIANT ATTRIBUTES
-- =====================================================

CREATE TABLE tbl_card_variant_attributes (
    card_variant_id INTEGER NOT NULL,

    variant_type_id SMALLINT NOT NULL,

    PRIMARY KEY (
        card_variant_id,
        variant_type_id
    ),

    CONSTRAINT fk_variant_attribute_variant
        FOREIGN KEY (card_variant_id)
        REFERENCES tbl_card_variants(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_variant_attribute_type
        FOREIGN KEY (variant_type_id)
        REFERENCES tbl_variant_types(id)
);

-- =====================================================
-- INDEXES
-- =====================================================

CREATE INDEX idx_species_pokedex
    ON tbl_pokemon_species (pokedex_number);

CREATE INDEX idx_species_evolution
    ON tbl_pokemon_species (evolves_from_species_id);

CREATE INDEX idx_cards_species
    ON tbl_cards (pokemon_species_id);

CREATE INDEX idx_attacks_card
    ON tbl_attacks (card_id);

CREATE INDEX idx_damage_modifiers_card
    ON tbl_card_damage_modifiers (card_id);

CREATE INDEX idx_card_prints_card
    ON tbl_card_prints (card_id);

CREATE INDEX idx_card_prints_collection
    ON tbl_card_prints (collection_id);

CREATE INDEX idx_card_variants_print
    ON tbl_card_variants (card_print_id);

COMMIT;