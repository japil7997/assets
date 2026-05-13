

local Player = {}

-- 🔥 위치 (핵심: lat/lon 기반)
-- Start position presets
-- Sacheon, current local test position
--Player.lat = 35.074462
--Player.lon = 128.069212

-- Seoul, Gangnam test position
-- Player.lat = 37.497952
-- Player.lon = 127.027619

-- Gyeongju, Cheomseongdae test position for the Gyeongju monster/story seed
Player.lat = 35.8347
Player.lon = 129.2187


-- 기존 시스템 호환용 (렌더 좌표)
Player.worldX = 0
Player.worldY = 0

-- 이동 속도 (픽셀 기준)
Player.speed = 250*1.3

-- 내부 상태
Player.vx = 0
Player.vy = 0

--------------------------------------------------
-- 초기화
--------------------------------------------------
function Player:init(lat, lon)
    if lat then self.lat = lat end
    if lon then self.lon = lon end
end

--------------------------------------------------
-- 업데이트 (MapScene에서 그대로 호출 가능)
--------------------------------------------------
-- keys: _G.activeKeys
-- maxW, maxH: 기존 호환용 (안 씀)
-- OSM: 반드시 전달해야 함
function Player:update(keys, maxW, maxH, OSM)
    local dt = 1/60 -- 기존 코드 호환 (delta 안 쓰는 구조라 고정)

    self.vx = 0
    self.vy = 0

    if keys.left then self.vx = self.vx - self.speed end
    if keys.right then self.vx = self.vx + self.speed end
    if keys.up then self.vy = self.vy - self.speed end
    if keys.down then self.vy = self.vy + self.speed end

    -- 대각선 속도 보정
    if self.vx ~= 0 and self.vy ~= 0 then
        self.vx = self.vx * 0.7071
        self.vy = self.vy * 0.7071
    end

    local dx = self.vx * dt
    local dy = self.vy * dt

    --------------------------------------------------
    -- 🔥 핵심: px → lat/lon 변환
    --------------------------------------------------
    if OSM then
        local dLat, dLon = OSM:unproject(dx, dy)
        self.lat = self.lat + dLat
        self.lon = self.lon + dLon
    else
        -- fallback (디버그용)
        self.worldX = self.worldX + dx
        self.worldY = self.worldY + dy
    end
end

--------------------------------------------------
-- 🔥 화면 좌표 계산 (반드시 이걸 사용)
--------------------------------------------------
function Player:updateScreenPosition(OSM, mapW, mapH)
    if not OSM then return end

    local px, py = OSM:project(self.lat, self.lon)

    local cx = mapW / 2
    local cy = mapH / 2

    self.worldX = px + cx
    self.worldY = py + cy
end

--------------------------------------------------
-- 파트너 신수 시스템
--------------------------------------------------
Player.partner = nil

function Player:setPartner(monsterCode, seed, db)
    if not seed then return end

    local monster = nil
    for _, m in ipairs(seed.monsters) do
        if m.code == monsterCode then
            monster = m
            break
        end
    end
    if not monster then return end

    local stats = seed.monsterStats and seed.monsterStats[monsterCode] or {}

    -- 스킬 로드 (DB 우선, fallback으로 seed 직접 참조)
    local skills = {}
    if db and db.getMonsterSkills then
        skills = db:getMonsterSkills(monsterCode)
    end
    if #skills == 0 and seed.monsterSkillsets and seed.monsterSkillsets[monsterCode] then
        for _, skillCode in ipairs(seed.monsterSkillsets[monsterCode]) do
            for _, sk in ipairs(seed.monsterSkills or {}) do
                if sk.code == skillCode then
                    table.insert(skills, {
                        code = sk.code,
                        name = sk.name,
                        skillType = sk.skillType,
                        power = sk.power or 0,
                        accuracy = sk.accuracy or 1.0,
                        spiritCost = sk.spiritCost or 0,
                        effectKey = sk.effectKey,
                        description = sk.description
                    })
                    break
                end
            end
        end
    end

    self.partner = {
        code = monster.code,
        name = monster.name,
        type = monster.type,
        rarity = monster.rarity,
        element = stats.element or "memory",
        level = 1,
        maxHp = stats.hp or 24,
        hp = stats.hp or 24,
        attack = stats.attack or 11,
        defense = stats.defense or 10,
        spirit = stats.spirit or 12,
        speed = stats.speed or 19,
        skills = skills
    }
    print("🐾 파트너 설정: " .. self.partner.name)
end

function Player:getPartner()
    return self.partner
end

function Player:healPartner()
    if self.partner then
        self.partner.hp = self.partner.maxHp
    end
end

return Player
