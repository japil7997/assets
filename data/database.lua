local sqlite3 = nil
local ok, lib = pcall(require, "lsqlite3") 
if ok then sqlite3 = lib else
    local ok2, lib2 = pcall(require, "sqlite3")
    if ok2 then sqlite3 = lib2 end
end

local Database = { active = false, db = nil }

local function execSafe(db, sql)
    local ok, err = pcall(function() return db:exec(sql) end)
    if not ok then print("[DB] exec failed: " .. tostring(err)) end
    return ok
end

local function bindAndStep(stmt, values)
    local unpackValues = unpack or table.unpack
    stmt:bind_values(unpackValues(values))
    local result = stmt:step()
    stmt:reset()
    return result
end

function Database:init()
    if self.db and self.active then return end 
    if not sqlite3 then return end

    local path = "|D|osm_cache_v2.db" 
    local open_ok, db = pcall(sqlite3.open, path)
    
    if open_ok and db then
        self.db = db
        -- [중요] PRAGMA 설정 최적화
        self.db:exec("PRAGMA journal_mode = DELETE;") -- WAL 대신 DELETE 모드로 변경하면 파일 크기 변화가 즉시 보입니다.
        self.db:exec("PRAGMA synchronous = FULL;")    -- 쓰기 안정성 강화

        local create_query = [[
            CREATE TABLE IF NOT EXISTS osm_cache (
                cache_key TEXT PRIMARY KEY,
                data_json TEXT,
                timestamp INTEGER
            );
        ]]
        if pcall(function() self.db:exec(create_query) end) then
            self.active = true
            self:setupGameTables()
            self:seedGyeongjuGameData()
            print("🗄️ [DB] DB 초기화 완료 (DELETE Mode)")
        end
    end
end

function Database:save(key, dataTable)
    if not self.active or not dataTable then return end

    local json = require("json")
    local ok_enc, dataStr = pcall(json.encode, dataTable)
    
    -- 데이터가 너무 작으면(에러 데이터 등) 저장 방지
    if not ok_enc or #dataStr < 500 then 
        print("🚨 [DB] 저장 거부: 데이터가 유효하지 않음 (Size: " .. (#dataStr or 0) .. ")")
        return 
    end

    -- 트랜잭션 시작 (강제 저장 보장)
    self.db:exec("BEGIN TRANSACTION;")

    local query = "INSERT OR REPLACE INTO osm_cache (cache_key, data_json, timestamp) VALUES (?, ?, ?)"
    local stmt = self.db:prepare(query)
    
    if stmt then
        stmt:bind_values(key, dataStr, os.time())
        local res = stmt:step()
        stmt:finalize()
        
        -- 트랜잭션 종료 및 즉시 기록
        self.db:exec("COMMIT;")
        
        if res == sqlite3.DONE then
            print(string.format("💾 [DB] 파일 기록 완료: %s (%.2f KB)", key, #dataStr/1024))
        end
    else
        self.db:exec("ROLLBACK;")
        print("🚨 [DB] Prepare 에러: " .. self.db:errmsg())
    end
end

function Database:load(key)
    if not self.active then self:init() end
    if not self.active then return nil end

    local query = "SELECT data_json FROM osm_cache WHERE cache_key = ?"
    local stmt = self.db:prepare(query)
    if not stmt then return nil end

    stmt:bind_values(key)
    local result = nil
    if stmt:step() == sqlite3.ROW then
        local dataStr = stmt:get_value(0)
        local ok_dec, decoded = pcall(require("json").decode, dataStr)
        if ok_dec then result = decoded end
    end
    stmt:finalize()
    
    if result then print("✅ [DB] 캐시 복구 성공: " .. key) end
    return result
end

function Database:setupGameTables()
    if not self.db then return end

    execSafe(self.db, [[
        CREATE TABLE IF NOT EXISTS regions (
            id INTEGER PRIMARY KEY,
            code TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            theme TEXT,
            description TEXT,
            center_lat REAL NOT NULL,
            center_lon REAL NOT NULL,
            unlock_order INTEGER NOT NULL DEFAULT 0
        );
    ]])

    execSafe(self.db, [[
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
            osm_id TEXT
        );
    ]])

    execSafe(self.db, [[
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
            habitat_tag TEXT
        );
    ]])

    local alters = {
        "ALTER TABLE monsters ADD COLUMN concept TEXT;",
        "ALTER TABLE monsters ADD COLUMN role TEXT;",
        "ALTER TABLE monsters ADD COLUMN base_attack INTEGER NOT NULL DEFAULT 5;",
        "ALTER TABLE monsters ADD COLUMN base_defense INTEGER NOT NULL DEFAULT 5;",
        "ALTER TABLE monsters ADD COLUMN base_spirit INTEGER NOT NULL DEFAULT 5;",
        "ALTER TABLE monsters ADD COLUMN base_speed INTEGER NOT NULL DEFAULT 5;",
        "ALTER TABLE monsters ADD COLUMN element_key TEXT;",
        "ALTER TABLE monsters ADD COLUMN growth_curve TEXT NOT NULL DEFAULT 'normal';",
        "ALTER TABLE monsters ADD COLUMN habitat_tag TEXT;"
    }
    for _, sql in ipairs(alters) do pcall(function() self.db:exec(sql) end) end

    execSafe(self.db, [[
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
            is_story_spawn INTEGER NOT NULL DEFAULT 0
        );
    ]])

    execSafe(self.db, [[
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
            UNIQUE(region_id, chapter_key)
        );
    ]])

    execSafe(self.db, "CREATE INDEX IF NOT EXISTS idx_monsters_region ON monsters(region_id);")
    execSafe(self.db, "CREATE INDEX IF NOT EXISTS idx_monsters_role ON monsters(role);")
    execSafe(self.db, "CREATE INDEX IF NOT EXISTS idx_spawns_region ON monster_spawns(region_id);")

    execSafe(self.db, [[
        CREATE TABLE IF NOT EXISTS monster_types (
            code TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            theme TEXT,
            color INTEGER NOT NULL DEFAULT 16777215,
            description TEXT
        );
    ]])

    execSafe(self.db, [[
        CREATE TABLE IF NOT EXISTS monster_type_matchups (
            attacker_type TEXT NOT NULL,
            defender_type TEXT NOT NULL,
            multiplier REAL NOT NULL DEFAULT 1.0,
            note TEXT,
            PRIMARY KEY (attacker_type, defender_type)
        );
    ]])

    execSafe(self.db, [[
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
    ]])

    execSafe(self.db, [[
        CREATE TABLE IF NOT EXISTS monster_skillsets (
            monster_id INTEGER NOT NULL,
            skill_id INTEGER NOT NULL,
            unlock_level INTEGER NOT NULL DEFAULT 1,
            slot_order INTEGER NOT NULL DEFAULT 1,
            PRIMARY KEY (monster_id, skill_id)
        );
    ]])

    execSafe(self.db, [[
        CREATE TABLE IF NOT EXISTS player_monster_dex (
            monster_id INTEGER PRIMARY KEY,
            seen_count INTEGER NOT NULL DEFAULT 0,
            caught_count INTEGER NOT NULL DEFAULT 0,
            first_seen_at INTEGER,
            first_caught_at INTEGER,
            last_seen_place_id INTEGER
        );
    ]])

    execSafe(self.db, [[
        CREATE TABLE IF NOT EXISTS encounter_log (
            id INTEGER PRIMARY KEY,
            monster_id INTEGER NOT NULL,
            place_id INTEGER,
            lat REAL NOT NULL,
            lon REAL NOT NULL,
            result TEXT NOT NULL,
            created_at INTEGER NOT NULL
        );
    ]])

    execSafe(self.db, "CREATE INDEX IF NOT EXISTS idx_matchups_defender ON monster_type_matchups(defender_type);")
    execSafe(self.db, "CREATE INDEX IF NOT EXISTS idx_skillsets_monster ON monster_skillsets(monster_id);")
    execSafe(self.db, "CREATE INDEX IF NOT EXISTS idx_skillsets_skill ON monster_skillsets(skill_id);")
    execSafe(self.db, "CREATE INDEX IF NOT EXISTS idx_dex_seen ON player_monster_dex(seen_count);")

    execSafe(self.db, [[
        CREATE TABLE IF NOT EXISTS items (
            id INTEGER PRIMARY KEY,
            code TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            item_type TEXT NOT NULL,
            effect_value REAL NOT NULL DEFAULT 0,
            description TEXT
        );
    ]])

    execSafe(self.db, [[
        CREATE TABLE IF NOT EXISTS player_inventory (
            item_id INTEGER PRIMARY KEY,
            amount INTEGER NOT NULL DEFAULT 0
        );
    ]])

    execSafe(self.db, "CREATE INDEX IF NOT EXISTS idx_items_type ON items(item_type);")
end

function Database:seedGyeongjuGameData()
    if not self.active or not self.db then return end

    local ok_seed, seed = pcall(require, "data/gyeongju_seed")
    if not ok_seed or not seed then
        print("[DB] Gyeongju seed load failed: " .. tostring(seed))
        return
    end

    self.db:exec("BEGIN TRANSACTION;")

    local regionStmt = self.db:prepare([[
        INSERT OR REPLACE INTO regions
        (id, code, name, theme, description, center_lat, center_lon, unlock_order)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?);
    ]])
    if regionStmt then
        bindAndStep(regionStmt, {
            seed.region.id, seed.region.code, seed.region.name, seed.region.theme,
            seed.region.description, seed.region.centerLat, seed.region.centerLon, 1
        })
        regionStmt:finalize()
    end

    local placeByCode = {}
    local placeStmt = self.db:prepare([[
        INSERT OR REPLACE INTO places
        (id, region_id, code, name, category, lat, lon, radius_m, description, osm_id)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
    ]])
    if placeStmt then
        for _, place in ipairs(seed.places or {}) do
            placeByCode[place.code] = place.id
            bindAndStep(placeStmt, {
                place.id, seed.region.id, place.code, place.name, place.category,
                place.lat, place.lon, place.radius or 120, place.description or "", ""
            })
        end
        placeStmt:finalize()
    end

    local typeStmt = self.db:prepare([[
        INSERT OR REPLACE INTO monster_types
        (code, name, theme, color, description)
        VALUES (?, ?, ?, ?, ?);
    ]])
    if typeStmt then
        for _, monsterType in ipairs(seed.monsterTypes or {}) do
            bindAndStep(typeStmt, {
                monsterType.code, monsterType.name, monsterType.theme or "",
                monsterType.color or 0xFFFFFF, monsterType.description or ""
            })
        end
        typeStmt:finalize()
    end

    local matchupStmt = self.db:prepare([[
        INSERT OR REPLACE INTO monster_type_matchups
        (attacker_type, defender_type, multiplier, note)
        VALUES (?, ?, ?, ?);
    ]])
    if matchupStmt then
        for _, matchup in ipairs(seed.typeMatchups or {}) do
            bindAndStep(matchupStmt, {
                matchup.attacker, matchup.defender, matchup.multiplier or 1.0, matchup.note or ""
            })
        end
        matchupStmt:finalize()
    end

    local monsterByCode = {}
    local monsterStmt = self.db:prepare([[
        INSERT OR REPLACE INTO monsters
        (id, code, name, region_id, primary_type, secondary_type, rarity, capture_rate,
         concept, role, temperament, description, sprite_path, base_hp, base_attack,
         base_defense, base_spirit, base_speed, element_key, growth_curve, habitat_tag)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
    ]])
    if monsterStmt then
        for _, monster in ipairs(seed.monsters or {}) do
            monsterByCode[monster.code] = monster.id
            local stats = (seed.monsterStats and seed.monsterStats[monster.code]) or {}
            bindAndStep(monsterStmt, {
                monster.id, 
                monster.code, 
                monster.name, 
                seed.region.id, 
                stats.element or monster.type or "memory", -- primary_type
                "", -- secondary_type
                monster.rarity or "common", 
                monster.captureRate or 0.5, 
                stats.concept or "", 
                stats.role or "",
                monster.temperament or "neutral", 
                monster.description or "", 
                monster.sprite_path or "",
                stats.hp or monster.base_hp or 10,
                stats.attack or monster.base_power or 5,
                stats.defense or 5,
                stats.spirit or 5,
                stats.speed or 5,
                stats.element or "memory",
                stats.growth or "normal",
                stats.habitat or ""
            })
        end
        monsterStmt:finalize()
    end

    local spawnStmt = self.db:prepare([[
        INSERT OR REPLACE INTO monster_spawns
        (id, monster_id, region_id, place_id, place_category, min_story_stage, weight, time_rule, weather_rule, is_story_spawn)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
    ]])
    if spawnStmt then
        local spawnId = 1
        for _, monster in ipairs(seed.monsters or {}) do
            local stats = (seed.monsterStats and seed.monsterStats[monster.code]) or {}
            for _, category in ipairs(monster.categories or {}) do
                local weight = 10
                if monster.rarity == "common" then weight = 55
                elseif monster.rarity == "uncommon" then weight = 28
                elseif monster.rarity == "rare" then weight = 12
                elseif monster.rarity == "epic" then weight = 4
                elseif monster.rarity == "guardian" then weight = 1 end
                bindAndStep(spawnStmt, {
                    spawnId, monster.id, seed.region.id, 0, category, 0,
                    weight, "any", "any", stats.role == "guardian" and 1 or 0
                })
                spawnId = spawnId + 1
            end
        end
        spawnStmt:finalize()
    end

    local storyStmt = self.db:prepare([[
        INSERT OR REPLACE INTO story_chapters
        (id, region_id, chapter_key, chapter_order, title, place_id, required_monster_id, synopsis, reward_text)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
    ]])
    if storyStmt then
        for _, chapter in ipairs(seed.storyChapters or {}) do
            bindAndStep(storyStmt, {
                chapter.id, seed.region.id, chapter.key, chapter.order, chapter.title,
                placeByCode[chapter.placeCode] or 0, monsterByCode[chapter.monsterCode] or 0,
                chapter.synopsis or "", chapter.reward or ""
            })
        end
        storyStmt:finalize()
    end

    local skillIdByCode = {}
    local skillStmt = self.db:prepare([[
        INSERT OR REPLACE INTO monster_skills
        (id, code, name, skill_type, power, accuracy, spirit_cost, effect_key, description)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
    ]])
    if skillStmt then
        for _, skill in ipairs(seed.monsterSkills or {}) do
            skillIdByCode[skill.code] = skill.id
            bindAndStep(skillStmt, {
                skill.id, skill.code, skill.name, skill.skillType or "physical",
                skill.power or 0, skill.accuracy or 1.0, skill.spiritCost or 0,
                skill.effectKey or "", skill.description or ""
            })
        end
        skillStmt:finalize()
    end

    local skillsetStmt = self.db:prepare([[
        INSERT OR REPLACE INTO monster_skillsets
        (monster_id, skill_id, unlock_level, slot_order)
        VALUES (?, ?, ?, ?);
    ]])
    if skillsetStmt then
        for monsterCode, skillCodes in pairs(seed.monsterSkillsets or {}) do
            local monsterId = monsterByCode[monsterCode]
            if monsterId then
                for slot, skillCode in ipairs(skillCodes) do
                    local skillId = skillIdByCode[skillCode]
                    if skillId then
                        bindAndStep(skillsetStmt, { monsterId, skillId, 1, slot })
                    end
                end
            end
        end
        skillsetStmt:finalize()
    end

    local itemStmt = self.db:prepare([[
        INSERT OR REPLACE INTO items
        (id, code, name, item_type, effect_value, description)
        VALUES (?, ?, ?, ?, ?, ?);
    ]])
    if itemStmt then
        local items = {
            { 1, "red_medicine", "빨간 보약", "heal", 20, "파트너의 체력을 회복합니다." },
            { 2, "soul_paper", "영혼의 부적", "capture", 0.2, "신수 포획 확률을 높입니다." }
        }
        for _, it in ipairs(items) do
            bindAndStep(itemStmt, { it[1], it[2], it[3], it[4], it[5], it[6] })
        end
        itemStmt:finalize()
    end

    -- 초기 인벤토리 지급
    self.db:exec([[
        INSERT OR REPLACE INTO player_inventory (item_id, amount) VALUES (1, 3);
        INSERT OR REPLACE INTO player_inventory (item_id, amount) VALUES (2, 5);
    ]])

    self.db:exec("COMMIT;")
    print("[DB] Gyeongju monster dex, types, matchups, skills, spawns, story, book items, and inventory seeded")
end

function Database:getInventory()
    if not self.active or not self.db then return {} end

    local inventory = {}
    local stmt = self.db:prepare([[
        SELECT i.id, i.code, i.name, i.item_type, i.effect_value, i.description, p.amount
        FROM player_inventory p
        JOIN items i ON i.id = p.item_id
        WHERE p.amount > 0
        ORDER BY i.id ASC;
    ]])
    if not stmt then return inventory end

    while stmt:step() == sqlite3.ROW do
        table.insert(inventory, {
            id = stmt:get_value(0),
            code = stmt:get_value(1),
            name = stmt:get_value(2),
            itemType = stmt:get_value(3),
            effectValue = tonumber(stmt:get_value(4)) or 0,
            description = stmt:get_value(5),
            amount = tonumber(stmt:get_value(6)) or 0
        })
    end
    stmt:finalize()
    return inventory
end

function Database:consumeItem(code)
    if not self.active or not self.db then return false end

    local check = self.db:prepare([[
        SELECT p.amount
        FROM player_inventory p
        JOIN items i ON i.id = p.item_id
        WHERE i.code = ?;
    ]])
    if not check then return false end

    check:bind_values(code)
    local amount = 0
    if check:step() == sqlite3.ROW then
        amount = tonumber(check:get_value(0)) or 0
    end
    check:finalize()
    if amount <= 0 then return false end

    if amount == 1 then
        -- 마지막 하나면 행 삭제
        local del = self.db:prepare([[
            DELETE FROM player_inventory
            WHERE item_id = (SELECT id FROM items WHERE code = ?);
        ]])
        if del then
            del:bind_values(code)
            del:step()
            del:finalize()
        end
    else
        local stmt = self.db:prepare([[
            UPDATE player_inventory
            SET amount = amount - 1
            WHERE item_id = (SELECT id FROM items WHERE code = ?)
              AND amount > 0;
        ]])
        if not stmt then return false end
        stmt:bind_values(code)
        stmt:step()
        stmt:finalize()
    end
    return true
end

function Database:getTypeMultiplier(attackerType, defenderType)
    if not self.active or not self.db then return nil end
    if not attackerType or not defenderType then return nil end

    local stmt = self.db:prepare([[
        SELECT multiplier
        FROM monster_type_matchups
        WHERE attacker_type = ? AND defender_type = ?;
    ]])
    if not stmt then return nil end

    stmt:bind_values(attackerType, defenderType)
    local multiplier = nil
    if stmt:step() == sqlite3.ROW then
        multiplier = tonumber(stmt:get_value(0))
    end
    stmt:finalize()
    return multiplier
end

function Database:getMonsterSkills(monsterCode)
    if not self.active or not self.db then return {} end

    local skills = {}
    local stmt = self.db:prepare([[
        SELECT s.code, s.name, s.skill_type, s.power, s.accuracy, s.spirit_cost, s.effect_key, s.description
        FROM monsters m
        JOIN monster_skillsets ms ON ms.monster_id = m.id
        JOIN monster_skills s ON s.id = ms.skill_id
        WHERE m.code = ?
        ORDER BY ms.slot_order ASC;
    ]])
    if not stmt then return skills end

    stmt:bind_values(monsterCode)
    while stmt:step() == sqlite3.ROW do
        table.insert(skills, {
            code = stmt:get_value(0),
            name = stmt:get_value(1),
            skillType = stmt:get_value(2),
            power = tonumber(stmt:get_value(3)) or 0,
            accuracy = tonumber(stmt:get_value(4)) or 1.0,
            spiritCost = tonumber(stmt:get_value(5)) or 0,
            effectKey = stmt:get_value(6),
            description = stmt:get_value(7)
        })
    end
    stmt:finalize()
    return skills
end

function Database:getMonsterDexList(regionCode)
    if not self.active or not self.db then return {} end

    local rows = {}
    local sql = [[
        SELECT m.code, m.name, m.primary_type, m.rarity, m.role,
               COALESCE(d.seen_count, 0), COALESCE(d.caught_count, 0)
        FROM monsters m
        JOIN regions r ON r.id = m.region_id
        LEFT JOIN player_monster_dex d ON d.monster_id = m.id
        WHERE r.code = ?
        ORDER BY m.id ASC;
    ]]
    local stmt = self.db:prepare(sql)
    if not stmt then return rows end

    stmt:bind_values(regionCode or "gyeongju")
    while stmt:step() == sqlite3.ROW do
        table.insert(rows, {
            code = stmt:get_value(0),
            name = stmt:get_value(1),
            primaryType = stmt:get_value(2),
            rarity = stmt:get_value(3),
            role = stmt:get_value(4),
            seenCount = tonumber(stmt:get_value(5)) or 0,
            caughtCount = tonumber(stmt:get_value(6)) or 0
        })
    end
    stmt:finalize()
    return rows
end

function Database:recordDexEncounter(monsterCode, placeId, result)
    if not self.active or not self.db or not monsterCode then return end

    local monsterId = nil
    local stmt = self.db:prepare("SELECT id FROM monsters WHERE code = ?;")
    if stmt then
        stmt:bind_values(monsterCode)
        if stmt:step() == sqlite3.ROW then monsterId = stmt:get_value(0) end
        stmt:finalize()
    end
    if not monsterId then return end

    local now = os.time()
    local caughtAdd = result == "captured" and 1 or 0
    local seenAdd = caughtAdd > 0 and 0 or 1
    local exists = false
    local firstCaughtAt = 0
    local check = self.db:prepare("SELECT first_caught_at FROM player_monster_dex WHERE monster_id = ?;")
    if check then
        check:bind_values(monsterId)
        if check:step() == sqlite3.ROW then
            exists = true
            firstCaughtAt = check:get_value(0) or 0
        end
        check:finalize()
    end

    if exists then
        local update = self.db:prepare([[
            UPDATE player_monster_dex
            SET seen_count = seen_count + ?,
                caught_count = caught_count + ?,
                first_caught_at = ?,
                last_seen_place_id = ?
            WHERE monster_id = ?;
        ]])
        if update then
            local newFirstCaughtAt = firstCaughtAt
            if newFirstCaughtAt == 0 and caughtAdd > 0 then newFirstCaughtAt = now end
            bindAndStep(update, { seenAdd, caughtAdd, newFirstCaughtAt, placeId or 0, monsterId })
            update:finalize()
        end
    else
        local insert = self.db:prepare([[
            INSERT INTO player_monster_dex
            (monster_id, seen_count, caught_count, first_seen_at, first_caught_at, last_seen_place_id)
            VALUES (?, ?, ?, ?, ?, ?);
        ]])
        if insert then
            bindAndStep(insert, {
                monsterId, math.max(1, seenAdd), caughtAdd, now, caughtAdd > 0 and now or 0, placeId or 0
            })
            insert:finalize()
        end
    end
end

function Database:clearCache()
    if not self.active or not self.db then return end
    self.db:exec("DELETE FROM osm_cache;")
    print("🧹 [DB] OSM 지도 캐시가 초기화되었습니다.")
end

Database:init()
return Database
