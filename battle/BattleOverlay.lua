local BattleOverlay = Core.class(Sprite)
local Database = require("data/database")
local Font = require("utils/Font")
local Utils = require("utils/utils")

-- 1. 상성 및 색상 상수
local TYPE_CHART = {
    star = { shadow = 1.35, memory = 1.20, market = 0.80 },
    stone = { flame = 1.30, flower = 1.20, water = 0.70 },
    water = { flame = 1.35, stone = 1.25, flower = 0.75 },
    flame = { flower = 1.35, shadow = 1.15, water = 0.70 },
    memory = { shadow = 1.30, star = 0.80, market = 1.15 },
    market = { memory = 1.20, stone = 0.85, star = 1.10 },
    flower = { water = 1.25, stone = 0.75, flame = 0.70 },
    shadow = { star = 1.25, memory = 1.15, flame = 0.85 }
}

local TYPE_COLORS = {
    star = 0xFFE66D, stone = 0xA8A090, water = 0x58A8F0, flame = 0xF08030,
    memory = 0xB8A0F0, market = 0xF8B850, flower = 0x78C850, shadow = 0x705898
}

-- 2. 전투용 UI 헬퍼 함수
local function addBattleBox(parent, x, y, w, h, fill)
    local box = Sprite.new()
    box:addChild(Pixel.new(fill or 0xF8F8D8, 1, w, h))
    local border = Shape.new()
    border:setLineStyle(3, 0x202030, 1)
    border:beginPath()
    border:moveTo(0, 0); border:lineTo(w, 0); border:lineTo(w, h); border:lineTo(0, h); border:lineTo(0, 0)
    border:endPath()
    box:addChild(border)
    box:setPosition(x, y)
    parent:addChild(box)
    return box
end

local function addBattleText(parent, text, x, y, color)
    -- 폰트 사이즈를 14 -> 28로 키우고 스케일은 1.0으로 조정하여 선명하게 만듦
    local field = TextField.new(Font:get(28), text or "")
    field:setTextColor(color or 0x202030)
    field:setPosition(math.floor(x), math.floor(y)) -- 정수 좌표 배치
    field:setScale(1.0)
    parent:addChild(field)
    return field
end

local function addBlockMonster(parent, x, y, color, scale, spritePath)
    local s = scale or 1
    local body = Sprite.new()
    
    -- 그림자
    local shadow = Pixel.new(0x000000, 0.20, 78 * s, 16 * s)
    shadow:setAnchorPoint(0.5, 0.5)
    shadow:setPosition(0, 42 * s)
    body:addChild(shadow)

    -- 이미지 로드 시도
    local charImg
    if spritePath and spritePath ~= "" then
        -- Utils.createFixedSizeBitmap은 이미지가 없으면 픽셀 박스를 반환함
        charImg = Utils.createFixedSizeBitmap(spritePath, 128 * s, 128 * s)
    else
        -- 기존 픽셀 기반 몬스터 (Placeholder)
        charImg = Sprite.new()
        local core = Pixel.new(color, 1, 56 * s, 56 * s)
        core:setAnchorPoint(0.5, 0.5)
        charImg:addChild(core)
        local shine = Pixel.new(0xFFFFFF, 0.70, 15 * s, 15 * s)
        shine:setAnchorPoint(0.5, 0.5)
        shine:setPosition(-13 * s, -13 * s)
        charImg:addChild(shine)
    end
    
    charImg:setAnchorPoint(0.5, 0.5)
    body:addChild(charImg)
    body:setPosition(x, y)
    parent:addChild(body)
    return body
end

local function typeMultiplier(attacker, defender)
    if Database and Database.getTypeMultiplier then
        local dbValue = Database:getTypeMultiplier(attacker, defender)
        if dbValue then return dbValue end
    end
    local row = TYPE_CHART[attacker or "memory"]
    if row and row[defender or "memory"] then return row[defender] end
    return 1
end

local function typeMessage(mult)
    if mult >= 1.25 then return " 효과가 뛰어난다!" end
    if mult <= 0.80 then return " 효과가 별로다..." end
    return ""
end

-- 3. BattleOverlay 클래스 정의
function BattleOverlay:init(encounter, callbacks)
    self.encounter = encounter
    self.callbacks = callbacks or {}
    self.selected = 1
    self.focusBonus = 0
    self.stats = encounter.stats or {}

    local partner = _G.Player:getPartner()
    self.partner = partner
    self.playerElement = partner and partner.element or "memory"
    self.playerName = partner and partner.name or "조사원"
    self.playerSkills = partner and partner.skills or {}
    self.playerAttack = partner and partner.attack or 11

    self.wildElement = self.stats.element or "memory"
    self.wildSkills = Database:getMonsterSkills(encounter.monster.code)
    self.maxHp = self.stats.hp or encounter.monster.base_hp or 24
    self.wildHp = self.maxHp
    self.playerMaxHp = partner and partner.maxHp or 24
    self.playerHp = partner and partner.hp or self.playerMaxHp
    self.messageLock = 0
    self.mode = "main"
    self.bagItems = {}
    self.selectedBag = 1
    self.selectedSkill = 1
    self.lastKeys = {}
    self.t = 0
    self.sw = application:getContentWidth()
    self.sh = application:getContentHeight()
    self:build()
end

function BattleOverlay:build()
    local monster = self.encounter.monster
    local fieldH = self.sh * 0.56
    self:addChild(Pixel.new(0xE8F0C8, 0.98, self.sw, self.sh * 0.76))
    local band = Pixel.new(0xB8D878, 1, self.sw, fieldH * 0.42)
    band:setPosition(0, fieldH * 0.34)
    self:addChild(band)

    addBattleText(self, monster.name, self.sw * 0.07, self.sh * 0.10)
    addBattleText(self, "Lv 3", self.sw * 0.07, self.sh * 0.155)
    addBattleBox(self, self.sw * 0.07, self.sh * 0.19, self.sw * 0.34, 15, 0xFFFFFF)
    self.wildHpBar = Pixel.new(0x38B860, 1, self.sw * 0.27, 7)
    self.wildHpBar:setPosition(self.sw * 0.105, self.sh * 0.197)
    self:addChild(self.wildHpBar)

    self.enemyBaseX = self.sw * 0.72
    local wildColor = TYPE_COLORS[self.wildElement] or 0xF8D048
    local partnerColor = TYPE_COLORS[self.playerElement] or 0x58A8F0
    
    -- 야생 신수 (스프라이트 경로 추가)
    self.enemyView = addBlockMonster(self, self.enemyBaseX, self.sh * 0.25, wildColor, 1.25, monster.sprite_path)
    
    -- 파트너 신수 (스프라이트 경로 추가)
    local partnerSprite = self.partner and self.partner.sprite_path or nil
    addBlockMonster(self, self.sw * 0.25, self.sh * 0.50, partnerColor, 1.05, partnerSprite)

    addBattleText(self, self.playerName, self.sw * 0.54, self.sh * 0.40)
    addBattleBox(self, self.sw * 0.54, self.sh * 0.43, self.sw * 0.34, 15, 0xFFFFFF)
    self.playerHpBar = Pixel.new(0x38B860, 1, self.sw * 0.27, 7)
    self.playerHpBar:setPosition(self.sw * 0.575, self.sh * 0.437)
    self:addChild(self.playerHpBar)

    -- 메세지 박스 (txtwind.png 사용)
    local msgTex = Texture.new("images/UI/txtwind.png", true, {filter = Texture.NEAREST})
    local msgBg = Bitmap.new(msgTex)
    local msgW, msgH = self.sw * 0.58, self.sh * 0.16
    msgBg:setScale(msgW / msgBg:getWidth(), msgH / msgBg:getHeight())
    msgBg:setPosition(self.sw * 0.04, self.sh * 0.58)
    self:addChild(msgBg)
    
    self.messageText = addBattleText(self, "야생 " .. monster.name .. " 출현!", self.sw * 0.04 + 20, self.sh * 0.58 + 40)

    self.optionBox = addBattleBox(self, self.sw * 0.62, self.sh * 0.58, self.sw * 0.34, self.sh * 0.16, 0xF8F8D8)
    self.options = {"술법", "모람", "봉인", "도주"}
    self.cursor = addBattleText(self.optionBox, ">", 10, 35)
    addBattleText(self.optionBox, "술법", 32, 35)
    addBattleText(self.optionBox, "모람", self.sw * 0.17, 35)
    addBattleText(self.optionBox, "봉인", 32, 92)
    addBattleText(self.optionBox, "도주", self.sw * 0.17, 92)
    self:updateCursor()
end

-- (메서드 생략: openBag, closeBag, renderBag, updateBagCursor, pressed, update, 
--  moveSelection, updateCursor, choose, useSelectedItem, openSkills, closeSkills, 
--  renderSkills, updateSkillCursor, useSelectedSkill, run, attackWild, 
--  getCaptureBonus, updateHpBars, setMessage)
-- ... 위 MapScene.lua에 있던 BattleOverlay 관련 메서드들을 그대로 옮겨옵니다 ...

function BattleOverlay:openBag()
    self.mode = "bag"
    self.selectedBag = 1
    if self.callbacks.getInventory then
        self.bagItems = self.callbacks.getInventory() or {}
    end
    self:renderBag()
end

function BattleOverlay:closeBag()
    self.mode = "main"
    if self.bagBox and self.bagBox:getParent() then
        self.bagBox:getParent():removeChild(self.bagBox)
    end
    self.bagBox = nil
end

function BattleOverlay:renderBag()
    if self.bagBox and self.bagBox:getParent() then
        self.bagBox:getParent():removeChild(self.bagBox)
    end

    self.bagBox = addBattleBox(self, self.sw * 0.10, self.sh * 0.12, self.sw * 0.80, self.sh * 0.48, 0xF8F8D8)
    addBattleText(self.bagBox, "모 람", 18, 42)

    if #self.bagItems == 0 then
        addBattleText(self.bagBox, "비어있음", 18, 105)
        return
    end

    self.bagCursor = addBattleText(self.bagBox, ">", 18, 95)
    for i = 1, math.min(5, #self.bagItems) do
        local item = self.bagItems[i]
        local t = addBattleText(self.bagBox, item.name .. " x" .. tostring(item.amount), 48, 95 + ((i - 1) * 46))
        t:setScale(0.65) -- 리스트 항목은 큰 폰트를 약간 줄여서 배치
    end
    self:updateBagCursor()
end

function BattleOverlay:updateBagCursor()
    if self.bagCursor then
        self.bagCursor:setPosition(18, 95 + ((self.selectedBag - 1) * 46))
    end
end

function BattleOverlay:pressed(keys, key)
    return keys[key] and not self.lastKeys[key]
end

function BattleOverlay:update(activeKeys)
    activeKeys = activeKeys or {}
    self.t = self.t + 0.08
    self.enemyView:setX(self.enemyBaseX + math.sin(self.t * 3) * 2)
    self.enemyView:setY((self.sh * 0.25) + math.sin(self.t) * 3)
    if self.messageLock > 0 then
        self.messageLock = self.messageLock - 1
        self.lastKeys = {left=activeKeys.left, right=activeKeys.right, up=activeKeys.up, down=activeKeys.down, menu=activeKeys.menu, jump=activeKeys.jump}
        return
    end
    if self.mode == "bag" then
        if self:pressed(activeKeys, "up") then
            self.selectedBag = math.max(1, self.selectedBag - 1)
            self:updateBagCursor()
        end
        if self:pressed(activeKeys, "down") then
            self.selectedBag = math.min(#self.bagItems, self.selectedBag + 1)
            self:updateBagCursor()
        end
        if self:pressed(activeKeys, "menu") then self:useSelectedItem() end
        if self:pressed(activeKeys, "jump") then self:closeBag() end
        self.lastKeys = {left=activeKeys.left, right=activeKeys.right, up=activeKeys.up, down=activeKeys.down, menu=activeKeys.menu, jump=activeKeys.jump}
        return
    end

    if self.mode == "skills" then
        if self:pressed(activeKeys, "up") then
            self.selectedSkill = math.max(1, self.selectedSkill - 1)
            self:updateSkillCursor()
        end
        if self:pressed(activeKeys, "down") then
            self.selectedSkill = math.min(#self.playerSkills, self.selectedSkill + 1)
            self:updateSkillCursor()
        end
        if self:pressed(activeKeys, "menu") then self:useSelectedSkill() end
        if self:pressed(activeKeys, "jump") then self:closeSkills() end
        self.lastKeys = {left=activeKeys.left, right=activeKeys.right, up=activeKeys.up, down=activeKeys.down, menu=activeKeys.menu, jump=activeKeys.jump}
        return
    end

    if self:pressed(activeKeys, "left") then self:moveSelection(-1, 0) end
    if self:pressed(activeKeys, "right") then self:moveSelection(1, 0) end
    if self:pressed(activeKeys, "up") then self:moveSelection(0, -1) end
    if self:pressed(activeKeys, "down") then self:moveSelection(0, 1) end
    if self:pressed(activeKeys, "menu") then self:choose() end
    if self:pressed(activeKeys, "jump") then self:run() end
    self.lastKeys = {left=activeKeys.left, right=activeKeys.right, up=activeKeys.up, down=activeKeys.down, menu=activeKeys.menu, jump=activeKeys.jump}
end

function BattleOverlay:moveSelection(dx, dy)
    local col = ((self.selected - 1) % 2) + 1
    local row = math.floor((self.selected - 1) / 2) + 1
    col = math.max(1, math.min(2, col + dx))
    row = math.max(1, math.min(2, row + dy))
    self.selected = (row - 1) * 2 + col
    self:updateCursor()
end

function BattleOverlay:updateCursor()
    local x = (self.selected == 2 or self.selected == 4) and (self.sw * 0.17 - 22) or 10
    local y = (self.selected > 2) and 92 or 35
    self.cursor:setPosition(x, y)
end

function BattleOverlay:choose()
    local option = self.options[self.selected]
    if option == "술법" then
        self:openSkills()
    elseif option == "모람" then
        self:openBag()
    elseif option == "봉인" then
        if self.callbacks.capture then self.callbacks.capture(self:getCaptureBonus()) end
    elseif option == "도주" then
        self:run()
    end
end

function BattleOverlay:useSelectedItem()
    local item = self.bagItems[self.selectedBag]
    if not item then return end

    if self.callbacks.consumeItem and not self.callbacks.consumeItem(item.code) then
        self:setMessage("남은 " .. item.name .. "이(가) 없다.")
        self:closeBag()
        return
    end

    item.amount = math.max(0, (item.amount or 1) - 1)

    if item.itemType == "capture" then
        self:closeBag()
        if self.callbacks.capture then self.callbacks.capture(self:getCaptureBonus() + (item.effectValue or 0)) end
    elseif item.itemType == "heal" then
        self.playerHp = math.min(self.playerMaxHp, self.playerHp + (item.effectValue or 0))
        self:updateHpBars()
        self:closeBag()
        self:setMessage(item.name .. " 사용. 기운이 회복되었다.")
    elseif item.itemType == "buff" then
        self.focusBonus = math.min(0.35, self.focusBonus + (item.effectValue or 0))
        self:closeBag()
        self:setMessage(item.name .. " 사용. 봉인력이 올랐다.")
    elseif item.itemType == "escape" then
        self:closeBag()
        self:run()
    else
        self:closeBag()
        self:setMessage(item.name .. " 사용.")
    end
end

function BattleOverlay:openSkills()
    self.mode = "skills"
    self.selectedSkill = 1
    self:renderSkills()
end

function BattleOverlay:closeSkills()
    self.mode = "main"
    if self.skillBox and self.skillBox:getParent() then
        self.skillBox:getParent():removeChild(self.skillBox)
    end
    self.skillBox = nil
end

function BattleOverlay:renderSkills()
    if self.skillBox and self.skillBox:getParent() then
        self.skillBox:getParent():removeChild(self.skillBox)
    end
    self.skillBox = addBattleBox(self, self.sw * 0.10, self.sh * 0.12, self.sw * 0.80, self.sh * 0.48, 0xF8F8D8)
    addBattleText(self.skillBox, "술법 선택", 18, 42)
    if #self.playerSkills == 0 then
        addBattleText(self.skillBox, "사용 가능한 술법이 없다.", 18, 105)
        return
    end
    self.skillCursor = addBattleText(self.skillBox, ">", 18, 95)
    for i = 1, math.min(5, #self.playerSkills) do
        local skill = self.playerSkills[i]
        local t = addBattleText(self.skillBox, skill.name .. "  위력:" .. tostring(skill.power), 48, 95 + ((i - 1) * 46))
        t:setScale(0.65)
    end
    self:updateSkillCursor()
end

function BattleOverlay:updateSkillCursor()
    if self.skillCursor then
        self.skillCursor:setPosition(18, 95 + ((self.selectedSkill - 1) * 46))
    end
end

function BattleOverlay:useSelectedSkill()
    local skill = self.playerSkills[self.selectedSkill]
    if not skill then return end
    self:closeSkills()
    self:attackWild(skill)
end

function BattleOverlay:run()
    if self.callbacks.run then self.callbacks.run() end
end

function BattleOverlay:attackWild(skill)
    skill = skill or (self.playerSkills and self.playerSkills[1]) or nil
    local skillName = skill and skill.name or "기본 공격"
    local skillPower = skill and skill.power or 0
    local skillElement = skill and skill.skillType or self.playerElement

    local rarity = self.encounter.monster.rarity
    local wildDefense = self.stats.defense or 8
    local playerMult = typeMultiplier(skillElement, self.wildElement)
    local basePower = self.playerAttack + math.floor(skillPower / 2)
    local damage = math.floor((basePower + math.random(0, 4) - math.floor(wildDefense / 6)) * playerMult)
    if rarity == "rare" then damage = damage - 1 end
    if rarity == "epic" or rarity == "guardian" then damage = damage - 2 end
    if damage < 2 then damage = 2 end

    self.wildHp = math.max(0, self.wildHp - damage)
    self.focusBonus = math.min(0.20, self.focusBonus + 0.04)
    self:updateHpBars()
    self:setMessage(self.playerName .. "의 " .. skillName .. "!" .. typeMessage(playerMult))
    self.enemyView:setX(self.enemyBaseX + 10)

    if self.wildHp <= 0 then
        self.messageLock = 30
        if self.callbacks.defeated then self.callbacks.defeated() end
        return
    end

    local wildSkill = self.wildSkills and self.wildSkills[math.min(#self.wildSkills, 2)] or nil
    local wildAttack = self.stats.attack or 8
    if wildSkill and wildSkill.power and wildSkill.power > 0 then
        wildAttack = math.floor((wildAttack + wildSkill.power) / 2)
    end
    local wildMult = typeMultiplier(self.wildElement, self.playerElement)
    local counter = math.max(1, math.floor((math.floor(wildAttack / 7) + math.random(0, 3)) * wildMult))
    self.playerHp = math.max(0, self.playerHp - counter)
    self:updateHpBars()

    if self.playerHp <= 0 then
        self:setMessage(self.playerName .. "이(가) 쓰러졌다...")
        self.messageLock = 30
        if self.callbacks.partnerFainted then self.callbacks.partnerFainted() end
    end
end

function BattleOverlay:getCaptureBonus()
    local hpRatio = self.wildHp / self.maxHp
    local hpBonus = (1 - hpRatio) * 0.32
    return self.focusBonus + hpBonus
end

function BattleOverlay:updateHpBars()
    local wildRatio = self.wildHp / self.maxHp
    local playerRatio = self.playerHp / self.playerMaxHp
    self.wildHpBar:setScaleX(math.max(0.04, wildRatio))
    self.playerHpBar:setScaleX(math.max(0.04, playerRatio))
end

function BattleOverlay:setMessage(text)
    self.messageText:setText(text)
    self.messageLock = 14
end

return BattleOverlay
