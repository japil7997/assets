local Player = {}

-- 위치 정보
Player.lat = 35.8427
Player.lon = 129.2180
Player.worldX = 0
Player.worldY = 0
Player.speed = 250*1.3

-- 인벤토리 및 파트너
Player.partner = nil
Player.inventory = {} -- 포획한 신수들 저장
Player.maxInventory = 6

function Player:init(lat, lon)
    if lat then self.lat = lat end
    if lon then self.lon = lon end
end

function Player:update(keys, maxW, maxH, OSM)
    local dt = 1/60
    local vx, vy = 0, 0
    if keys.left then vx = vx - self.speed end
    if keys.right then vx = vx + self.speed end
    if keys.up then vy = vy - self.speed end
    if keys.down then vy = vy + self.speed end

    if vx ~= 0 and vy ~= 0 then
        vx, vy = vx * 0.7071, vy * 0.7071
    end

    if OSM then
        local dLat, dLon = OSM:unproject(vx * dt, vy * dt)
        self.lat = self.lat + dLat
        self.lon = self.lon + dLon
    end
end

function Player:updateScreenPosition(OSM, mapW, mapH)
    if not OSM then return end
    local px, py = OSM:project(self.lat, self.lon)
    self.worldX = px + mapW / 2
    self.worldY = py + mapH / 2
end

--------------------------------------------------
-- 🐾 파트너 및 포획 시스템
--------------------------------------------------

function Player:setPartner(monsterCode, seed, db)
    if not seed then return end
    local monster = nil
    for _, m in ipairs(seed.monsters) do
        if m.code == monsterCode then monster = m; break end
    end
    if not monster then return end

    local stats = seed.monsterStats[monsterCode] or {}
    local skills = {}
    if seed.monsterSkillsets[monsterCode] then
        for _, scode in ipairs(seed.monsterSkillsets[monsterCode]) do
            for _, sk in ipairs(seed.monsterSkills) do
                if sk.code == scode then table.insert(skills, sk); break end
            end
        end
    end

    self.partner = {
        code = monster.code,
        name = monster.name,
        sprite_path = monster.sprite_path,
        element = stats.element or "memory",
        level = 1,
        exp = 0,
        nextExp = 100,
        hp = stats.hp or 30,
        maxHp = stats.hp or 30,
        attack = stats.attack or 10,
        defense = stats.defense or 10,
        spirit = stats.spirit or 10,
        speed = stats.speed or 10,
        skills = skills
    }
    print("🐾 파트너 설정: " .. self.partner.name)
end

-- 신수 포획 (인벤토리 추가)
function Player:addMonster(monsterData)
    if #self.inventory >= self.maxInventory then
        print("📦 인벤토리가 가득 찼습니다!")
        return false
    end
    table.insert(self.inventory, monsterData)
    print("✨ 도감 등록: " .. monsterData.name)
    return true
end

-- 경험치 획득 및 레벨업
function Player:addExp(amount)
    if not self.partner then return end
    self.partner.exp = self.partner.exp + amount
    print("📈 경험치 획득: " .. amount)
    
    if self.partner.exp >= self.partner.nextExp then
        self:levelUp()
    end
end

function Player:levelUp()
    local p = self.partner
    p.level = p.level + 1
    p.exp = p.exp - p.nextExp
    p.nextExp = math.floor(p.nextExp * 1.5)
    
    -- 스탯 상승
    p.maxHp = math.floor(p.maxHp * 1.1)
    p.hp = p.maxHp
    p.attack = math.floor(p.attack * 1.1)
    p.defense = math.floor(p.defense * 1.1)
    
    print("🌟 레벨 업! Lv." .. p.level)
end

function Player:healPartner()
    if self.partner then self.partner.hp = self.partner.maxHp end
end

return Player
