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
local BattleOverlay = require("battle/BattleOverlay")
local MoramOverlay = require("ui/MoramOverlay")
local DialogueBox = require("ui/DialogueBox")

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

local function typeMessage(mult)
    if mult >= 1.25 then return " 효과가 뛰어난다!" end
    if mult <= 0.80 then return " 효과가 별로다..." end
    return ""
end

-- BattleOverlay 관련 로직 삭제됨 (battle/BattleOverlay.lua로 이동)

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

    self.storyText = TextField.new(Font:get(28), "")
    self.storyText:setTextColor(0xFFFFFF)
    self.storyText:setScale(0.85) -- 약간 줄여서 깔끔하게 표시
    self.storyText:setPosition(math.floor(18), math.floor(28))
    self.uiLayer:addChild(self.storyText)

    self.encounterText = TextField.new(Font:get(28), "")
    self.encounterText:setTextColor(0xFFF2A8)
    self.encounterText:setScale(0.85)
    self.encounterText:setPosition(math.floor(18), math.floor(68))
    self.uiLayer:addChild(self.encounterText)

    -- 대화창 추가
    self.dialogueBox = DialogueBox.new(sw * 0.9, 180)
    self.dialogueBox:setPosition(sw / 2, sh - 40)
    self.uiLayer:addChild(self.dialogueBox)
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
    
    self.moramOverlay = MoramOverlay.new({
        getNearestPlace = function()
            return self.encounters:getNearestPlace(_G.Player.lat, _G.Player.lon)
        end,
        getStoryStatus = function()
            return self.story:getStatusText()
        end
    })
    self.uiLayer:addChild(self.moramOverlay)
end

function MapScene:closeMoram()
    if self.moramOverlay and self.moramOverlay:getParent() then
        self.moramOverlay:getParent():removeChild(self.moramOverlay)
    end
    self.moramOverlay = nil
end

function MapScene:updateMoramInput()
    local keys = _G.activeKeys or {}
    local jumpDown = keys.jump == true

    if keys.left and not self.lastLeftDown then
        self.moramOverlay:prevTab()
    elseif keys.right and not self.lastRightDown then
        self.moramOverlay:nextTab()
    end

    if jumpDown and not self.lastJumpDown then
        self:closeMoram()
    end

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
    
    if self.dialogueBox then
        self.dialogueBox:update()
    end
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

    local title = TextField.new(Font:get(36), "야생 신수 출현!")
    title:setTextColor(0xFFFFFF)
    title:setScale(1.1)
    title:setPosition(math.floor(sw * 0.10), math.floor(sh * 0.31))
    layer:addChild(title)

    local name = TextField.new(Font:get(36), encounter.monster.name .. " 나타났다!")
    name:setTextColor(0xFFE66D)
    name:setScale(1.1)
    name:setPosition(math.floor(sw * 0.10), math.floor(sh * 0.39))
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
    
    if message then
        self.dialogueBox:setText(message, true)
        -- 3초 뒤에 대화창 숨기기
        Timer.delayedCall(3000, function()
            if self.dialogueBox then self.dialogueBox:hide() end
        end)
    end
end

function MapScene:showEncounter(encounter)
    if self.activeMonsterView then return end

    local monster = encounter.monster
    local place = encounter.place
    local msg = string.format("%s 근처에서 %s 출현!", place.name, monster.name)
    self.dialogueBox:setText(msg, true)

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
