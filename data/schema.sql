PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS meta (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS osm_cache (
    cache_key TEXT PRIMARY KEY,
    data_json TEXT NOT NULL,
    timestamp INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS regions (
    id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    theme TEXT NOT NULL,
    description TEXT,
    center_lat REAL NOT NULL,
    center_lon REAL NOT NULL,
    unlock_order INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS places (
    id INTEGER PRIMARY KEY,
    region_id INTEGER NOT NULL,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    category TEXT NOT NULL,
    lat REAL NOT NULL,
    lon REAL NOT NULL,
    radius_m INTEGER NOT NULL DEFAULT 120,
    description TEXT,
    osm_id TEXT,
    FOREIGN KEY (region_id) REFERENCES regions(id)
);

CREATE INDEX IF NOT EXISTS idx_places_region ON places(region_id);
CREATE INDEX IF NOT EXISTS idx_places_geo ON places(lat, lon);
CREATE INDEX IF NOT EXISTS idx_places_category ON places(category);

CREATE TABLE IF NOT EXISTS monsters (
    id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    region_id INTEGER,
    primary_type TEXT NOT NULL,
    secondary_type TEXT,
    rarity TEXT NOT NULL,
    capture_rate REAL NOT NULL,
    concept TEXT,
    role TEXT,
    temperament TEXT,
    description TEXT NOT NULL,
    sprite_path TEXT,
    base_hp INTEGER NOT NULL DEFAULT 10,
    base_attack INTEGER NOT NULL DEFAULT 5,
    base_defense INTEGER NOT NULL DEFAULT 5,
    base_spirit INTEGER NOT NULL DEFAULT 5,
    base_speed INTEGER NOT NULL DEFAULT 5,
    element_key TEXT,
    growth_curve TEXT NOT NULL DEFAULT 'normal',
    habitat_tag TEXT,
    FOREIGN KEY (region_id) REFERENCES regions(id)
);

CREATE INDEX IF NOT EXISTS idx_monsters_region ON monsters(region_id);
CREATE INDEX IF NOT EXISTS idx_monsters_rarity ON monsters(rarity);
CREATE INDEX IF NOT EXISTS idx_monsters_role ON monsters(role);

CREATE TABLE IF NOT EXISTS monster_types (
    code TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    theme TEXT,
    color INTEGER NOT NULL DEFAULT 16777215,
    description TEXT
);

CREATE TABLE IF NOT EXISTS monster_type_matchups (
    attacker_type TEXT NOT NULL,
    defender_type TEXT NOT NULL,
    multiplier REAL NOT NULL DEFAULT 1.0,
    note TEXT,
    PRIMARY KEY (attacker_type, defender_type),
    FOREIGN KEY (attacker_type) REFERENCES monster_types(code),
    FOREIGN KEY (defender_type) REFERENCES monster_types(code)
);

CREATE TABLE IF NOT EXISTS monster_skills (
    id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    skill_type TEXT NOT NULL,
    power INTEGER NOT NULL DEFAULT 0,
    accuracy REAL NOT NULL DEFAULT 1.0,
    spirit_cost INTEGER NOT NULL DEFAULT 0,
    effect_key TEXT,
    description TEXT
);

CREATE TABLE IF NOT EXISTS monster_skillsets (
    monster_id INTEGER NOT NULL,
    skill_id INTEGER NOT NULL,
    unlock_level INTEGER NOT NULL DEFAULT 1,
    slot_order INTEGER NOT NULL DEFAULT 1,
    PRIMARY KEY (monster_id, skill_id),
    FOREIGN KEY (monster_id) REFERENCES monsters(id),
    FOREIGN KEY (skill_id) REFERENCES monster_skills(id)
);

CREATE TABLE IF NOT EXISTS player_monster_dex (
    monster_id INTEGER PRIMARY KEY,
    seen_count INTEGER NOT NULL DEFAULT 0,
    caught_count INTEGER NOT NULL DEFAULT 0,
    first_seen_at INTEGER,
    first_caught_at INTEGER,
    last_seen_place_id INTEGER,
    FOREIGN KEY (monster_id) REFERENCES monsters(id),
    FOREIGN KEY (last_seen_place_id) REFERENCES places(id)
);

CREATE TABLE IF NOT EXISTS monster_spawns (
    id INTEGER PRIMARY KEY,
    monster_id INTEGER NOT NULL,
    region_id INTEGER NOT NULL,
    place_id INTEGER,
    place_category TEXT,
    min_story_stage INTEGER NOT NULL DEFAULT 0,
    weight INTEGER NOT NULL DEFAULT 10,
    time_rule TEXT NOT NULL DEFAULT 'any',
    weather_rule TEXT NOT NULL DEFAULT 'any',
    is_story_spawn INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (monster_id) REFERENCES monsters(id),
    FOREIGN KEY (region_id) REFERENCES regions(id),
    FOREIGN KEY (place_id) REFERENCES places(id)
);

CREATE INDEX IF NOT EXISTS idx_spawns_region ON monster_spawns(region_id);
CREATE INDEX IF NOT EXISTS idx_spawns_place ON monster_spawns(place_id);
CREATE INDEX IF NOT EXISTS idx_spawns_category ON monster_spawns(place_category);

CREATE TABLE IF NOT EXISTS story_chapters (
    id INTEGER PRIMARY KEY,
    region_id INTEGER NOT NULL,
    chapter_key TEXT NOT NULL,
    chapter_order INTEGER NOT NULL,
    title TEXT NOT NULL,
    place_id INTEGER,
    required_monster_id INTEGER,
    synopsis TEXT NOT NULL,
    reward_text TEXT,
    FOREIGN KEY (region_id) REFERENCES regions(id),
    FOREIGN KEY (place_id) REFERENCES places(id),
    FOREIGN KEY (required_monster_id) REFERENCES monsters(id),
    UNIQUE(region_id, chapter_key)
);

CREATE TABLE IF NOT EXISTS quests (
    id INTEGER PRIMARY KEY,
    region_id INTEGER NOT NULL,
    quest_key TEXT NOT NULL UNIQUE,
    title TEXT NOT NULL,
    objective_type TEXT NOT NULL,
    objective_value TEXT NOT NULL,
    required_count INTEGER NOT NULL DEFAULT 1,
    reward_item_code TEXT,
    reward_amount INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (region_id) REFERENCES regions(id)
);

CREATE TABLE IF NOT EXISTS items (
    id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    item_type TEXT NOT NULL,
    effect_value REAL NOT NULL DEFAULT 0,
    description TEXT
);

CREATE INDEX IF NOT EXISTS idx_items_type ON items(item_type);

CREATE TABLE IF NOT EXISTS player_profile (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    nickname TEXT NOT NULL DEFAULT '조사원',
    current_region_id INTEGER,
    lat REAL,
    lon REAL,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    FOREIGN KEY (current_region_id) REFERENCES regions(id)
);

CREATE TABLE IF NOT EXISTS player_monsters (
    id INTEGER PRIMARY KEY,
    monster_id INTEGER NOT NULL,
    nickname TEXT,
    level INTEGER NOT NULL DEFAULT 1,
    caught_place_id INTEGER,
    caught_lat REAL,
    caught_lon REAL,
    caught_at INTEGER NOT NULL,
    FOREIGN KEY (monster_id) REFERENCES monsters(id),
    FOREIGN KEY (caught_place_id) REFERENCES places(id)
);

CREATE TABLE IF NOT EXISTS player_story_progress (
    id INTEGER PRIMARY KEY,
    region_id INTEGER NOT NULL UNIQUE,
    current_chapter_order INTEGER NOT NULL DEFAULT 1,
    completed_chapter_order INTEGER NOT NULL DEFAULT 0,
    updated_at INTEGER NOT NULL,
    FOREIGN KEY (region_id) REFERENCES regions(id)
);

CREATE TABLE IF NOT EXISTS player_inventory (
    item_id INTEGER PRIMARY KEY,
    amount INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (item_id) REFERENCES items(id)
);

CREATE TABLE IF NOT EXISTS encounter_log (
    id INTEGER PRIMARY KEY,
    monster_id INTEGER NOT NULL,
    place_id INTEGER,
    lat REAL NOT NULL,
    lon REAL NOT NULL,
    result TEXT NOT NULL,
    created_at INTEGER NOT NULL,
    FOREIGN KEY (monster_id) REFERENCES monsters(id),
    FOREIGN KEY (place_id) REFERENCES places(id)
);

CREATE INDEX IF NOT EXISTS idx_dex_seen ON player_monster_dex(seen_count);
CREATE INDEX IF NOT EXISTS idx_skillsets_monster ON monster_skillsets(monster_id);
CREATE INDEX IF NOT EXISTS idx_skillsets_skill ON monster_skillsets(skill_id);
