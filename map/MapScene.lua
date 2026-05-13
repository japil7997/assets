local MapScene = Core.class(Sprite)
local Utils = require("utils/utils")
local OSM = require("utils/OSMVector")
local Renderer = require("utils/MapRenderer")
local PostProcessor = require("utils/PostProcessor")
local Database = require("data/database")
local MapManager = require("utils/MapManager")
local GyeongjuSeed = require("data/gyeongju_seed")
local GeoEncounterSystem = require("systems/GeoEncounterSystem")
local StorySystem = require("systems/StorySystem")
local Font = require("utils/Font")

local function drawCirclePath(shape, cx, cy, radius, segments)
    segments = segments or 32
    for i = 0, segments do
        local angle = (math.pi * 2 * i) / segments
        local x = cx + math.cos(angle) * radius
        local y = cy + math.sin(angle) * radius
        if i == 0 then
            shape:moveTo(x, y)
        else
            shape:lineTo(x, y)
        end
    end
    if shape.closePath then shape:closePath() end
end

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

local BattleOverlay = Core.class(Sprite)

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
    local field = TextField.new(Font:get(14), text or "")
    field:setTextColor(color or 0x202030)
    field:setPosition(x, y)
    field:setScale(2.05)
    parent:addChild(field)
    return field
end

local function addBlockMonster(parent, x, y, color, scale)
    local s = scale or 1
    local body = Sprite.new()
    local shadow = Pixel.new(0x000000, 0.20, 78 * s, 16 * s)
    shadow:setAnchorPoint(0.5, 0.5)
    shadow:setPosition(0, 42 * s)
    body:addChild(shadow)
    local core = Pixel.new(color, 1, 56 * s, 56 * s)
    core:setAnchorPoint(0.5, 0.5)
    body:addChild(core)
    local shine = Pixel.new(0xFFFFFF, 0.70, 15 * s, 15 * s)
    shine:setAnchorPoint(0.5, 0.5)
    shine:setPosition(-13 * s, -13 * s)
    body:addChild(shine)
    body:setPosition(x, y)
    parent:addChild(body)
    return body
end

function BattleOverlay:init(encounter, callbacks)
    self.encounter = encounter
    self.callbacks = callbacks or {}
    self.selected = 1
    self.focusBonus = 0
    self.stats = encounter.stats or {}

    -- 파트너 신수 정보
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
    self.enemyView = addBlockMonster(self, self.enemyBaseX, self.sh * 0.25, wildColor, 1.25)
    addBlockMonster(self, self.sw * 0.25, self.sh * 0.50, partnerColor, 1.05)

    addBattleText(self, self.playerName, self.sw * 0.54, self.sh * 0.40)
    addBattleBox(self, self.sw * 0.54, self.sh * 0.43, self.sw * 0.34, 15, 0xFFFFFF)
    self.playerHpBar = Pixel.new(0x38B860, 1, self.sw * 0.27, 7)
    self.playerHpBar:setPosition(self.sw * 0.575, self.sh * 0.437)
    self:addChild(self.playerHpBar)

    local msg = addBattleBox(self, self.sw * 0.04, self.sh * 0.58, self.sw * 0.56, self.sh * 0.16, 0xF8F8D8)
    self.messageText = addBattleText(msg, "야생 " .. monster.name .. " 출현!", 14, 40)

    self.optionBox = addBattleBox(self, self.sw * 0.62, self.sh * 0.58, self.sw * 0.34, self.sh * 0.16, 0xF8F8D8)
    self.options = {"술법", "모람", "봉인", "도주"}
    self.cursor = addBattleText(self.optionBox, ">", 10, 35)
    addBattleText(self.optionBox, "술법", 32, 35)
    addBattleText(self.optionBox, "모람", self.sw * 0.17, 35)
    addBattleText(self.optionBox, "봉인", 32, 92)
    addBattleText(self.optionBox, "도주", self.sw * 0.17, 92)
    self:updateCursor()
end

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
        addBattleText(self.bagBox, item.name .. " x" .. tostring(item.amount), 48, 95 + ((i - 1) * 46)):setScale(1.25)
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
        self:setMessage("No " .. item.name .. " left.")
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
        self:setMessage("Used " .. item.name .. ". HP restored.")
    elseif item.itemType == "buff" then
        self.focusBonus = math.min(0.35, self.focusBonus + (item.effectValue or 0))
        self:closeBag()
        self:setMessage("Used " .. item.name .. ". Binding rose.")
    elseif item.itemType == "escape" then
        self:closeBag()
        self:run()
    else
        self:closeBag()
        self:setMessage("Used " .. item.name .. ".")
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
        addBattleText(self.skillBox, skill.name .. "  위력:" .. tostring(skill.power), 48, 95 + ((i - 1) * 46)):setScale(1.25)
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

function MapScene:init(data)
    application:setBackgroundColor(0x0A0F1F)

    -- 1. 위치 및 지도 설정
    self.currentLat = (data and data.lat) or _G.Player.lat
    self.currentLon = (data and data.lon) or _G.Player.lon
    
    OSM:setReference(self.currentLat, self.currentLon)
    
    self.mapW, self.mapH = 5000, 5000
    _G.Player.worldX, _G.Player.worldY = self.mapW / 2, self.mapH / 2

    -- 2. 상태 관리 및 [추가] 타일 메모리
    self.lastLoadWorldX = self.mapW / 2
    self.lastLoadWorldY = self.mapH / 2
    self.loadThreshold = 2600 
    self.isUpdating = false
    self.isMapLoaded = false
    self.loadedTiles = {} -- 이미 로드된 타일 키 저장용 테이블

    -- 3. 데이터 저장소
    self.buildingsData = {}
    self.holograms = {}
    self.poiMarkers = {}
    self.lastMenuDown = false
    self.lastJumpDown = false
    self.lastBookDown = false
    self.moramTab = 1

    -- 4. 레이어 구성
    self:setupLayers()
    
    -- 5. 캐릭터 생성
    self:createPlayerVisual()
    
    -- 6. 초기 UI 및 첫 지도 로드
    self:setupUI()
    self:setupGameSystems()
    self:updateMapArea(self.currentLat, self.currentLon)

    self:addEventListener(Event.ENTER_FRAME, self.onEnterFrame, self)
end

----------------------------------------------------------------
-- 레이어 및 UI 초기화 (기존 동일)
----------------------------------------------------------------

function MapScene:setupLayers()
    self.bgContainer = Sprite.new()
    self:addChild(self.bgContainer)

    self.worldContainer = Sprite.new()
    self:addChild(self.worldContainer)

    self.roadLayer = Sprite.new()
    self.worldContainer:addChild(self.roadLayer)

    self.buildingLayer = Sprite.new()
    self.worldContainer:addChild(self.buildingLayer)

    self.poiLayer = Sprite.new()
    self.worldContainer:addChild(self.poiLayer)

    self.monsterLayer = Sprite.new()
    self.worldContainer:addChild(self.monsterLayer)

    self.bookLayer = Sprite.new()
    self.worldContainer:addChild(self.bookLayer)
end

function MapScene:createPlayerVisual()
    local pok, playerBmp = pcall(function()
        return Utils.createFixedSizeBitmap("assets/images/player.png", 256, 256)
    end)
    
    self.player = Sprite.new()
    local charImg = pok and playerBmp or Pixel.new(0xff0000, 1, 60, 60)
    charImg:setAnchorPoint(0.5, 0.5)

    local posGuide = Pixel.new(0x00FFFF, 0.4, 40, 40)
    posGuide:setAnchorPoint(0.5, 0.5)
    
    self.player:addChild(posGuide)
    self.player:addChild(charImg)
    self.worldContainer:addChild(self.player)
    
    self.player:setPosition(_G.Player.worldX, _G.Player.worldY)
end

function MapScene:createFloatingBook()
    if self.floatingBook then return end

    local book = Sprite.new()
    local shadow = Pixel.new(0x000000, 0.20, 62, 14)
    shadow:setAnchorPoint(0.5, 0.5)
    shadow:setPosition(0, 44)
    book:addChild(shadow)

    local leftPage = Pixel.new(0xF4E6B8, 1, 34, 44)
    leftPage:setAnchorPoint(1, 0.5)
    leftPage:setPosition(-1, 0)
    book:addChild(leftPage)

    local rightPage = Pixel.new(0xFFF4CC, 1, 34, 44)
    rightPage:setAnchorPoint(0, 0.5)
    rightPage:setPosition(1, 0)
    book:addChild(rightPage)

    local spine = Pixel.new(0x7A4A22, 1, 6, 50)
    spine:setAnchorPoint(0.5, 0.5)
    book:addChild(spine)

    local sigil = Pixel.new(0x58A8F0, 0.85, 12, 12)
    sigil:setAnchorPoint(0.5, 0.5)
    sigil:setPosition(15, -6)
    book:addChild(sigil)

    book:setVisible(false)
    self.bookLayer:addChild(book)
    self.floatingBook = book
    self.bookTimer = 0
end

function MapScene:setupUI()
    self.uiLayer = Sprite.new()
    self:addChild(self.uiLayer)

    local sw, sh = application:getContentWidth(), application:getContentHeight()
    self.scanlineData = Renderer.createAdvancedScanlines(sw, sh)
    self:addChild(self.scanlineData.view)

    self.pad = _G.UI:createVirtualPad(_G.activeKeys)
    self.uiLayer:addChild(self.pad)

    self.storyText = TextField.new(Font:get(16), "")
    self.storyText:setTextColor(0xFFFFFF)
    self.storyText:setScale(1.45)
    self.storyText:setPosition(18, 28)
    self.uiLayer:addChild(self.storyText)

    self.encounterText = TextField.new(Font:get(16), "")
    self.encounterText:setTextColor(0xFFF2A8)
    self.encounterText:setScale(1.45)
    self.encounterText:setPosition(18, 68)
    self.uiLayer:addChild(self.encounterText)
end

function MapScene:setupGameSystems()
    math.randomseed(os.time())
    self.encounters = GeoEncounterSystem.new(GyeongjuSeed)
    self.story = StorySystem.new(GyeongjuSeed)
    self.storyText:setText(self.story:getStatusText())
    self:drawSeedPlaces()
    self:createFloatingBook()

    -- 파트너 신수 초기 설정 (역마리)
    if not _G.Player.partner then
        _G.Player:setPartner("yeokmari", GyeongjuSeed, Database)
    end
end

function MapScene:drawSeedPlaces()
    for _, place in ipairs(GyeongjuSeed.places) do
        local x, y = OSM:project(place.lat, place.lon)
        local worldX = x + (self.mapW / 2)
        local worldY = y + (self.mapH / 2)

        local marker = Sprite.new()
        local ring = Shape.new()
        ring:setLineStyle(3, 0xFFE66D, 0.75)
        ring:beginPath()
        drawCirclePath(ring, 0, 0, 24)
        ring:endPath()

        local dot = Pixel.new(0xFFE66D, 0.95, 14, 14)
        dot:setAnchorPoint(0.5, 0.5)

        marker:addChild(ring)
        marker:addChild(dot)
        marker:setPosition(worldX, worldY)
        self.poiLayer:addChild(marker)
        table.insert(self.poiMarkers, marker)
    end
end

function MapScene:openMoram()
    if self.moramOverlay then return end

    local sw, sh = application:getContentWidth(), application:getContentHeight()
    local overlay = Sprite.new()
    overlay:addChild(Pixel.new(0x090A12, 0.82, sw, sh * 0.76))

    local book = addBattleBox(overlay, sw * 0.06, sh * 0.07, sw * 0.88, sh * 0.62, 0xF6E7BC)
    local spine = Pixel.new(0x7A4A22, 1, 8, sh * 0.62)
    spine:setPosition(sw * 0.44, 0)
    book:addChild(spine)

    local title = addBattleText(book, "모람", 22, 42, 0x3B2415)
    title:setScale(2.15)
    addBattleText(book, "A/B: 선택/뒤로  방향키: 탭 전환", 22, sh * 0.56, 0x5A4630):setScale(1.15)

    self.moramOverlay = overlay
    self.moramBook = book
    self.uiLayer:addChild(overlay)
    self:renderMoramPage()
end

function MapScene:closeMoram()
    if self.moramOverlay and self.moramOverlay:getParent() then
        self.moramOverlay:getParent():removeChild(self.moramOverlay)
    end
    self.moramOverlay = nil
    self.moramBook = nil
    self.moramContent = nil
end

function MapScene:renderMoramPage()
    if not self.moramBook then return end
    if self.moramContent and self.moramContent:getParent() then
        self.moramContent:getParent():removeChild(self.moramContent)
    end

    local sw, sh = application:getContentWidth(), application:getContentHeight()
    local content = Sprite.new()
    self.moramBook:addChild(content)
    self.moramContent = content

    local tabs = {"신수", "물품", "지도", "이야기"}
    local tabName = tabs[self.moramTab] or tabs[1]
    addBattleText(content, "◀ " .. tabName .. " ▶", sw * 0.48, 42, 0x3B2415):setScale(1.75)

    if self.moramTab == 1 then
        addBattleText(content, "기록된 신수", 24, 95, 0x3B2415):setScale(1.55)
        local dexRows = Database:getMonsterDexList("gyeongju")
        for i = 1, math.min(6, #dexRows) do
            local monster = dexRows[i]
            local mark = (monster.caughtCount or 0) > 0 and "★봉인" or ((monster.seenCount or 0) > 0 and "○목격" or "???")
            addBattleText(content, string.format("%02d %s  %s  %s", i, monster.name, monster.primaryType or "?", mark), 24, 140 + (i - 1) * 42, 0x2B2018):setScale(1.15)
        end
    elseif self.moramTab == 2 then
        addBattleText(content, "모람 물품", 24, 95, 0x3B2415):setScale(1.55)
        local items = Database:getInventory()
        if #items == 0 then
            addBattleText(content, "기록된 물품이 없습니다.", 24, 145, 0x2B2018):setScale(1.25)
        end
        for i = 1, math.min(6, #items) do
            local item = items[i]
            addBattleText(content, item.name .. " x" .. tostring(item.amount), 24, 140 + (i - 1) * 42, 0x2B2018):setScale(1.25)
        end
    elseif self.moramTab == 3 then
        local place, distance = self.encounters and self.encounters:getNearestPlace(_G.Player.lat, _G.Player.lon)
        addBattleText(content, "근처 장소", 24, 95, 0x3B2415):setScale(1.55)
        if place then
            addBattleText(content, place.name, 24, 145, 0x2B2018):setScale(1.35)
            addBattleText(content, string.format("%s / %.0fm", place.category, distance or 0), 24, 195, 0x2B2018):setScale(1.2)
        else
            addBattleText(content, "장소 신호 없음", 24, 145, 0x2B2018):setScale(1.25)
        end
    else
        addBattleText(content, "이야기", 24, 95, 0x3B2415):setScale(1.55)
        addBattleText(content, self.story and self.story:getStatusText() or "스토리 없음", 24, 145, 0x2B2018):setScale(1.25)
        addBattleText(content, "반응하는 페이지를 따라가세요.", 24, 195, 0x2B2018):setScale(1.15)
    end
end

function MapScene:updateMoramInput()
    local keys = _G.activeKeys or {}
    local menuDown = keys.menu == true
    local jumpDown = keys.jump == true

    if keys.left and not self.lastLeftDown then
        self.moramTab = self.moramTab - 1
        if self.moramTab < 1 then self.moramTab = 4 end
        self:renderMoramPage()
    elseif keys.right and not self.lastRightDown then
        self.moramTab = self.moramTab + 1
        if self.moramTab > 4 then self.moramTab = 1 end
        self:renderMoramPage()
    end

    if jumpDown and not self.lastJumpDown then
        self:closeMoram()
    end

    self.lastMenuDown = menuDown
    self.lastJumpDown = jumpDown
    self.lastLeftDown = keys.left == true
    self.lastRightDown = keys.right == true
end

function MapScene:updateMapMenuInput()
    local keys = _G.activeKeys or {}
    local bookDown = keys.book == true
    if bookDown and not self.lastBookDown then
        self:openMoram()
    end
    self.lastBookDown = bookDown
end

----------------------------------------------------------------
-- 지도 데이터 처리 (중복 방지 로직 적용)
----------------------------------------------------------------

-- 모바일 성능을 위해 OSM 렌더 레이어는 현재 구역만 유지합니다.
function MapScene:clearLayers()
    local function clearSprite(sprite)
        if not sprite or not sprite.getNumChildren then return end
        while sprite:getNumChildren() > 0 do
            sprite:removeChild(sprite:getChildAt(1))
        end
    end

    clearSprite(self.roadLayer)
    clearSprite(self.buildingLayer)
    for _, holo in ipairs(self.holograms or {}) do
        if holo.view and holo.view:getParent() then
            holo.view:getParent():removeChild(holo.view)
        end
    end
    self.holograms = {}
    self.buildingsData = {}
end

function MapScene:updateMapArea(lat, lon)
    if self.isUpdating then return end
    
    local cacheKey = string.format("osm_v13_%.3f_%.3f", lat, lon)
    
    -- [체크] 이미 로드된 타일이라면 중복 호출 방지
    if self.activeCacheKey == cacheKey then 
        print("이미 로드된 구역입니다: " .. cacheKey)
        return 
    end
    
    local cachedData = Database:load(cacheKey)
    if cachedData then
        self:processMapResult(cachedData, cacheKey)
        return
    end

    self.isUpdating = true
    self.worldContainer:setAlpha(0.6)
    
    local span = 0.009 
    OSM:fetchAll(lat, lon, span, function(result)
        if result and (result.roads or result.buildings) then
            result.lat = lat
            result.lon = lon
            Database:save(cacheKey, result)
            self:processMapResult(result, cacheKey)
        else
            self.isUpdating = false
            self.worldContainer:setAlpha(1.0)
        end
    end)
end

function MapScene:processMapResult(result, cacheKey)
    -- 이미 로드된 타일인지 최종 확인 (비동기 콜백 대비)
    if self.activeCacheKey == cacheKey then 
        self.isUpdating = false
        self.worldContainer:setAlpha(1.0)
        return 
    end

    -- 지도 부하를 줄이기 위해 현재 구역만 다시 그립니다.

    self:clearLayers()

    if result.roads then
        for i, road in ipairs(result.roads) do 
            if i > 90 then break end
            Renderer.drawNeonRoad(self.roadLayer, road, self.mapW, OSM) 
        end
    end
    
    -- 건물 렌더링
    if result.buildings then
        local colors = Renderer.BUILDING_COLORS
        for i, b in ipairs(result.buildings) do 
            if i > 70 then break end
            local color = colors[((i-1) % #colors) + 1]
            local points = Renderer.drawNeonBuilding(self.buildingLayer, b, color, self.mapW, OSM)
            if points then table.insert(self.buildingsData, points) end
        end
    end

    self:processHolograms(result)

    -- 카메라 맞춤
    local sw, sh = application:getContentWidth(), application:getContentHeight()
    self.worldContainer:setPosition((sw/2) - _G.Player.worldX, (sh/2) - _G.Player.worldY)
    
    self.worldContainer:setAlpha(1.0)
    self:ensureSafeSpawn()

    -- [저장] 현재 타일 키를 등록하여 다시 로드하지 않게 함
    self.loadedTiles[cacheKey] = true
    self.activeCacheKey = cacheKey
    self.isMapLoaded = true
    self.isUpdating = false
    print("✅ 새 구역 누적 완료: " .. cacheKey)
end

function MapScene:processHolograms(result)
    local targets = {
        {data = result.convenience, color = 0x00FFFF, type = "shop"},
        {data = result.hospitals,   color = 0xFF4444, type = "hospital"},
        {data = result.townhalls,   color = 0xFFFF00, type = "townhall"},
        {data = result.parks,       color = 0x00FF00, type = "park"}
    }
    for _, target in ipairs(targets) do
        if target.data then
            for _, item in ipairs(target.data) do
                if #self.holograms >= 32 then break end
                local x, y = OSM:project(item.lat, item.lon)
                local worldX = x + (self.mapW / 2)
                local worldY = y + (self.mapH / 2)
                local holo = (target.type == "shop" or target.type == "hospital")
                    and Renderer.addHologram(self.worldContainer, worldX, worldY, target.color)
                    or  Renderer.addLandmarkHologram(self.worldContainer, worldX, worldY, target.type)
                table.insert(self.holograms, holo)
            end
        end
    end
end

----------------------------------------------------------------
-- 게임 루프 (기존 동일)
----------------------------------------------------------------

function MapScene:onEnterFrame()
    if not self.isMapLoaded then return end

    if self.encounterIntro then
        self:updateEncounterIntro()
        return
    end

    if self.battleOverlay then
        self.battleOverlay:update(_G.activeKeys)
        return
    end

    if self.moramOverlay then
        self:updateMoramInput()
        return
    end

    if self.suppressFieldInputFrames and self.suppressFieldInputFrames > 0 then
        self.suppressFieldInputFrames = self.suppressFieldInputFrames - 1
        self.lastMenuDown = (_G.activeKeys and _G.activeKeys.menu) == true
        self.lastBookDown = (_G.activeKeys and _G.activeKeys.book) == true
        self.lastJumpDown = (_G.activeKeys and _G.activeKeys.jump) == true
        return
    end

    _G.Player:update(_G.activeKeys, self.mapW * 10, self.mapH * 10, OSM)
    _G.Player:updateScreenPosition(OSM, self.mapW, self.mapH)
    self.player:setPosition(_G.Player.worldX, _G.Player.worldY)

    if self:checkCollision(_G.Player.worldX, _G.Player.worldY) then
        -- 충돌 처리 로직
    end

    local dx = _G.Player.worldX - self.lastLoadWorldX
    local dy = _G.Player.worldY - self.lastLoadWorldY
    local dist = math.sqrt(dx * dx + dy * dy)

    if dist > (self.loadThreshold * 0.8) and not self.isUpdating then
        self.currentLat = _G.Player.lat
        self.currentLon = _G.Player.lon
        self:updateMapArea(self.currentLat, self.currentLon)
        self.lastLoadWorldX = _G.Player.worldX
        self.lastLoadWorldY = _G.Player.worldY
    end

    local sw, sh = application:getContentWidth(), application:getContentHeight()
    local targetCamX = (sw / 2) - _G.Player.worldX
    local targetCamY = (sh / 2) - _G.Player.worldY
    local curX, curY = self.worldContainer:getPosition()

    self.worldContainer:setPosition(
        curX + (targetCamX - curX) * 0.1,
        curY + (targetCamY - curY) * 0.1
    )

    if self.minimapView then
        local ms = 1.4
        local mSize = 1000
        local tx = (mSize / 2) - (_G.Player.worldX * ms)
        local ty = (mSize / 2) - (_G.Player.worldY * ms)
        local mtx = Matrix.new()
        mtx:setScale(ms, ms)
        mtx:setPosition(tx, ty)
        self.minimapView:setMatrix(mtx)
    end

    self:updateAnimations()
    self:updateFloatingBook()
    self:updateMapMenuInput()
    self:updateEncounterLoop()
end

function MapScene:updateFloatingBook()
    if not self.floatingBook or not self.encounters then return end

    local place, distance = self.encounters:getNearestPlace(_G.Player.lat, _G.Player.lon)
    local active = false
    if place and distance then
        active = distance <= ((place.radius or 120) * 1.35)
        if self.story and self.story:isCurrentPlace(place.code) and distance <= ((place.radius or 120) * 1.9) then
            active = true
        end
    end

    self.floatingBook:setVisible(active)
    if not active then return end

    self.bookTimer = (self.bookTimer or 0) + 0.08
    local x = _G.Player.worldX + 78 + math.sin(self.bookTimer * 1.4) * 8
    local y = _G.Player.worldY - 92 + math.sin(self.bookTimer * 2.1) * 12
    self.floatingBook:setPosition(x, y)
    self.floatingBook:setRotation(math.sin(self.bookTimer) * 5)
end

function MapScene:updateEncounterLoop()
    if not self.encounters or not self.story then return end

    local encounter = self.encounters:tryEncounter(_G.Player.lat, _G.Player.lon, self.story:getStage())
    if encounter then
        self:startEncounterIntro(encounter)
    end
end

function MapScene:startEncounterIntro(encounter)
    if self.encounterIntro or self.battleOverlay then return end
    if Database and Database.recordDexEncounter and encounter and encounter.monster then
        Database:recordDexEncounter(encounter.monster.code, encounter.place and encounter.place.id or 0, "seen")
    end

    local sw, sh = application:getContentWidth(), application:getContentHeight()
    local layer = Sprite.new()
    layer:addChild(Pixel.new(0x000000, 0.68, sw, sh * 0.76))

    local flash = Pixel.new(0xFFFFFF, 0.95, sw, sh * 0.76)
    layer:addChild(flash)

    local title = TextField.new(Font:get(18), "야생 신수 출현!")
    title:setTextColor(0xFFFFFF)
    title:setScale(2.2)
    title:setPosition(sw * 0.10, sh * 0.31)
    layer:addChild(title)

    local name = TextField.new(Font:get(18), encounter.monster.name .. " 나타났다!")
    name:setTextColor(0xFFE66D)
    name:setScale(2.2)
    name:setPosition(sw * 0.10, sh * 0.39)
    layer:addChild(name)

    local bar1 = Pixel.new(0xF8D048, 1, sw * 0.80, 16)
    bar1:setPosition(-sw * 0.80, sh * 0.22)
    layer:addChild(bar1)
    local bar2 = Pixel.new(0x58A8F0, 1, sw * 0.80, 16)
    bar2:setPosition(sw, sh * 0.51)
    layer:addChild(bar2)

    self.uiLayer:addChild(layer)
    self.encounterIntro = {
        encounter = encounter,
        layer = layer,
        flash = flash,
        bar1 = bar1,
        bar2 = bar2,
        timer = 0
    }
end

function MapScene:updateEncounterIntro()
    local intro = self.encounterIntro
    intro.timer = intro.timer + 1
    local sw = application:getContentWidth()
    local shake = (intro.timer % 2 == 0) and 8 or -8
    self.worldContainer:setX(self.worldContainer:getX() + shake)
    intro.flash:setAlpha(math.max(0, 1 - intro.timer / 18))
    intro.bar1:setX(math.min(sw * 0.10, intro.bar1:getX() + sw * 0.08))
    intro.bar2:setX(math.max(sw * 0.10, intro.bar2:getX() - sw * 0.08))

    if intro.timer >= 34 then
        if intro.layer and intro.layer:getParent() then
            intro.layer:getParent():removeChild(intro.layer)
        end
        local encounter = intro.encounter
        self.encounterIntro = nil
        self:startBattle(encounter)
    end
end

function MapScene:startBattle(encounter)
    if self.battleOverlay then return end
    self.encounterText:setText("")
    self.battleOverlay = BattleOverlay.new(encounter, {
        capture = function(focusBonus)
            self:tryCaptureEncounter(focusBonus)
        end,
        getInventory = function()
            return Database:getInventory()
        end,
        consumeItem = function(code)
            return Database:consumeItem(code)
        end,
        run = function()
            self.encounters:clear()
            self:closeBattle("무사히 도주했다.")
        end,
        defeated = function()
            self.encounters:clear()
            if Database and Database.recordDexEncounter and encounter.monster then
                Database:recordDexEncounter(encounter.monster.code, encounter.place and encounter.place.id or 0, "defeated")
            end
            self:closeBattle(encounter.monster.name .. "이(가) 쓰러졌다!")
        end,
        partnerFainted = function()
            self.encounters:clear()
            _G.Player:healPartner()
            self:closeBattle("파트너가 쓰러져 후퇴했다...")
        end
    })
    self.uiLayer:addChild(self.battleOverlay)
end

function MapScene:closeBattle(message)
    if self.battleOverlay and self.battleOverlay:getParent() then
        self.battleOverlay:getParent():removeChild(self.battleOverlay)
    end
    self.battleOverlay = nil
    self.suppressFieldInputFrames = 10
    self.lastMenuDown = true
    self.lastBookDown = true
    self.lastJumpDown = true
    self.encounterText:setText(message or "")
end

function MapScene:showEncounter(encounter)
    if self.activeMonsterView then return end

    local monster = encounter.monster
    local place = encounter.place
    self.encounterText:setText(string.format("%s 출현: %s  A=포획", place.name, monster.name))

    local marker = Sprite.new()
    local glow = Pixel.new(0xFF3D81, 0.35, 90, 90)
    glow:setAnchorPoint(0.5, 0.5)
    marker:addChild(glow)

    local body = Shape.new()
    body:setFillStyle(Shape.SOLID, 0xFFE66D, 0.95)
    body:beginPath()
    drawCirclePath(body, 0, 0, 28)
    body:endPath()
    marker:addChild(body)

    local leftEye = Pixel.new(0x171717, 1, 6, 6)
    leftEye:setAnchorPoint(0.5, 0.5)
    leftEye:setPosition(-9, -4)
    marker:addChild(leftEye)

    local rightEye = Pixel.new(0x171717, 1, 6, 6)
    rightEye:setAnchorPoint(0.5, 0.5)
    rightEye:setPosition(9, -4)
    marker:addChild(rightEye)

    local mx, my = self.player:getPosition()
    marker:setPosition(mx + 110, my - 90)
    self.monsterLayer:addChild(marker)
    self.activeMonsterView = marker
end

function MapScene:tryCaptureEncounter(focusBonus)
    if not self.encounters or not self.encounters.activeEncounter then return end

    local success, encounter, reason = self.encounters:captureActive(focusBonus)
    if not encounter then return end

    if self.activeMonsterView and self.activeMonsterView:getParent() then
        self.activeMonsterView:getParent():removeChild(self.activeMonsterView)
    end
    self.activeMonsterView = nil

    if success then
        if Database and Database.recordDexEncounter then
            Database:recordDexEncounter(encounter.monster.code, encounter.place and encounter.place.id or 0, "captured")
        end
        self:closeBattle(encounter.monster.name .. "을(를) 모람에 봉인했다!")
        if self.story:isCurrentPlace(encounter.place.code) then
            local chapter = self.story:completeCurrentChapter()
            if chapter then
                self.storyText:setText(self.story:getStatusText())
                print("[Story] Complete: " .. chapter.title)
            end
        end
    elseif reason == "guardian_waits" then
        if self.battleOverlay then
            self.battleOverlay:setMessage(encounter.monster.name .. "이(가) 당신을 지켜보고 있다.")
        end
    elseif reason == "broke_free" then
        if self.battleOverlay then
            self.battleOverlay:setMessage(encounter.monster.name .. "이(가) 신수패를 튕겼다!")
        end
    else
        self:closeBattle(encounter.monster.name .. "이(가) 도망쳤다.")
    end
end

function MapScene:updateAnimations()
    if self.scanlineData then
        local d = self.scanlineData
        d.timer = (d.timer + 2) % d.h
        d.bar:setY(d.timer)
    end
    
    for _, h in ipairs(self.holograms) do
        h.timer = h.timer + 0.06
        h.view:setY(h.baseY + math.sin(h.timer) * 12)
        if h.ring then h.ring:setScaleX(math.cos(h.timer * 2)) end
    end
end

function MapScene:checkCollision(tx, ty)
    for _, poly in ipairs(self.buildingsData) do
        local inside = false
        local j = #poly
        for i = 1, #poly do
            if ((poly[i].y > ty) ~= (poly[j].y > ty)) and
               (tx < (poly[j].x - poly[i].x) * (ty - poly[i].y) / (poly[j].y - poly[i].y) + poly[i].x) then
                inside = not inside
            end
            j = i
        end
        if inside then return true end
    end
    return false
end

function MapScene:ensureSafeSpawn()
    local count = 0
    while self:checkCollision(_G.Player.worldX, _G.Player.worldY) and count < 100 do
        _G.Player.worldX = _G.Player.worldX + 50
        count = count + 1
    end
    self.player:setPosition(_G.Player.worldX, _G.Player.worldY)
end

return MapScene
