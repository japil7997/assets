local BattleOverlay = Core.class(Sprite)
local Font = require("utils/Font")
local Utils = require("utils/utils")
local DialogueBox = require("ui/DialogueBox")

-- 1. 상성 및 설정
local TYPE_CHART = {
    memory = { dark = 1.5, spirit = 0.5 },
    dark = { spirit = 1.5, memory = 0.5 },
    spirit = { memory = 1.5, dark = 0.5 },
    holy = { memory = 1.1, spirit = 1.1, dark = 1.1 }
}

local TYPE_COLORS = {
    memory = 0xB8A0F0, spirit = 0x58A8F0, dark = 0x705898, holy = 0xFFE66D
}

function BattleOverlay:init(data)
    self.player = _G.Player
    self.enemy = data.monster
    self.onEnd = data.onEnd
    
    self.sw = application:getContentWidth()
    self.sh = application:getContentHeight()
    
    -- 배경 (반투명 어둠)
    local bg = Pixel.new(0x000000, 0.85, self.sw, self.sh)
    self:addChild(bg)
    
    self:buildUI()
    self:startBattle()
end

function BattleOverlay:buildUI()
    -- 1. 대화창 (하단)
    self.dialogueBox = DialogueBox.new(self.sw * 0.95, 160)
    self.dialogueBox:setPosition(self.sw/2, self.sh - 100)
    self:addChild(self.dialogueBox)
    
    -- [추가] 대화창 터치 시 다음으로 넘기기
    self.dialogueBox:addEventListener(Event.TOUCHES_BEGIN, function(e)
        if self.dialogueBox:isVisible() and self.dialogueBox:hitTestPoint(e.touch.x, e.touch.y) then
            self.dialogueBox:next()
            e:stopPropagation()
        end
    end)
    
    -- 2. 신수 표시 구역
    self.playerSprite = self:createMonsterSprite(self.player.partner, self.sw * 0.25, self.sh * 0.55, 1.2)
    self.enemySprite = self:createMonsterSprite(self.enemy, self.sw * 0.75, self.sh * 0.3, 1.2)
    
    -- 3. 체력바 UI
    self.playerBar = self:createHPBar(self.player.partner, self.sw * 0.1, self.sh * 0.65)
    self.enemyBar = self:createHPBar(self.enemy, self.sw * 0.6, self.sh * 0.15)
end

function BattleOverlay:createMonsterSprite(mon, x, y, scale)
    local container = Sprite.new()
    local img = Utils.createFixedSizeBitmap(mon.sprite_path, 160 * scale, 160 * scale)
    img:setAnchorPoint(0.5, 0.5)
    container:addChild(img)
    container:setPosition(x, y)
    self:addChild(container)
    return container
end

function BattleOverlay:createHPBar(mon, x, y)
    local container = Sprite.new()
    local w, h = 240, 45
    
    -- 배경
    local bg = Pixel.new(0x333333, 1, w, h)
    container:addChild(bg)
    
    -- 이름 및 레벨
    local nameTxt = TextField.new(Font:get(22), mon.name .. " Lv." .. (mon.level or 1))
    nameTxt:setTextColor(0xFFFFFF)
    nameTxt:setPosition(5, -5)
    container:addChild(nameTxt)
    
    -- 게이지
    local barWidth = w - 10
    local fill = Pixel.new(0x44FF44, 1, barWidth, 10)
    fill:setPosition(5, 25)
    container:addChild(fill)
    
    container:setPosition(x, y)
    self:addChild(container)
    
    return { container = container, fill = fill, maxWidth = barWidth, mon = mon, nameTxt = nameTxt }
end

function BattleOverlay:updateBars()
    local function updateBar(bar)
        local ratio = math.max(0, bar.mon.hp / (bar.mon.maxHp or 30))
        bar.fill:setWidth(bar.maxWidth * ratio)
        if ratio < 0.2 then bar.fill:setColor(0xFF4444)
        elseif ratio < 0.5 then bar.fill:setColor(0xFFFF44)
        else bar.fill:setColor(0x44FF44) end
    end
    updateBar(self.playerBar)
    updateBar(self.enemyBar)
end

function BattleOverlay:startBattle()
    self.dialogueBox:showDialogue("알림", { "야생의 " .. self.enemy.name .. "이(가) 나타났다!" }, function()
        self:showMenu()
    end)
end

function BattleOverlay:showMenu()
    self.menuLayer = Sprite.new()
    self:addChild(self.menuLayer)
    
    local options = {
        { name = "공격", action = function() self:showSkills() end },
        { name = "기록(Capture)", action = function() self:tryCapture() end },
        { name = "물품(Item)", action = function() self:showItems() end },
        { name = "도망", action = function() self:endBattle("무사히 도망쳤다.") end }
    }
    
    local btnW, btnH = 200, 60
    for i, opt in ipairs(options) do
        local btn = Sprite.new()
        local bg = Pixel.new(0x222222, 0.9, btnW, btnH)
        btn:addChild(bg)
        local txt = TextField.new(Font:get(24), opt.name)
        txt:setTextColor(0xFFFFFF)
        txt:setAnchorPoint(0.5, 0.5)
        txt:setPosition(btnW/2, btnH/2)
        btn:addChild(txt)
        
        btn:setPosition(self.sw - btnW - 20, self.sh - 350 + (i-1) * (btnH + 15))
        btn:addEventListener(Event.TOUCHES_BEGIN, function(e)
            if btn:hitTestPoint(e.touch.x, e.touch.y) then
                self.menuLayer:removeFromParent()
                opt.action()
            end
        end)
        self.menuLayer:addChild(btn)
    end
end

function BattleOverlay:showSkills()
    self.skillLayer = Sprite.new()
    self:addChild(self.skillLayer)
    
    local skills = self.player.partner.skills
    local btnW, btnH = 220, 60
    
    for i, sk in ipairs(skills) do
        local btn = Sprite.new()
        local color = TYPE_COLORS[sk.element] or 0x666666
        local bg = Pixel.new(color, 0.8, btnW, btnH)
        btn:addChild(bg)
        local txt = TextField.new(Font:get(22), sk.name)
        txt:setTextColor(0xFFFFFF)
        txt:setAnchorPoint(0.5, 0.5)
        txt:setPosition(btnW/2, btnH/2)
        btn:addChild(txt)
        
        btn:setPosition(20 + ((i-1)%2) * (btnW + 10), self.sh - 350 + math.floor((i-1)/2) * (btnH + 10))
        btn:addEventListener(Event.TOUCHES_BEGIN, function(e)
            if btn:hitTestPoint(e.touch.x, e.touch.y) then
                self.skillLayer:removeFromParent()
                self:useSkill(sk)
            end
        end)
        self.skillLayer:addChild(btn)
    end
end

function BattleOverlay:useSkill(skill)
    local msg = { self.player.partner.name .. "의 " .. skill.name .. "!" }
    
    -- 데미지 계산 (상성 포함)
    local multiplier = 1.0
    if TYPE_CHART[skill.element] and TYPE_CHART[skill.element][self.enemy.element] then
        multiplier = TYPE_CHART[skill.element][self.enemy.element]
    end
    
    if multiplier > 1.1 then table.insert(msg, "효과가 굉장했다!")
    elseif multiplier < 0.9 then table.insert(msg, "효과가 별로인 듯하다...") end
    
    local dmg = math.floor(skill.power * (self.player.partner.attack / 10) * multiplier)
    self.enemy.hp = self.enemy.hp - dmg
    self:updateBars()
    
    self.dialogueBox:showDialogue(self.player.partner.name, msg, function()
        if self.enemy.hp <= 0 then
            self:victory()
        else
            self:enemyTurn()
        end
    end)
end

function BattleOverlay:tryCapture()
    local ratio = self.enemy.hp / self.enemy.maxHp
    local chance = 0.3 + (1 - ratio) * 0.5 + (self._captureBonus or 0)
    self._captureBonus = 0 -- 사용 후 초기화
    
    self.dialogueBox:showDialogue("기록", { "모람에 " .. self.enemy.name .. "의 정보를 각인 중..." }, function()
        if math.random() < (chance) then
            self.player:addMonster(self.enemy)
            self:endBattle(self.enemy.name .. "의 기록을 완료했다!", true)
        else
            self.dialogueBox:showDialogue("실패", { "기록에 실패했다! 신수가 거세게 저항한다." }, function()
                self:enemyTurn()
            end)
        end
    end)
end

function BattleOverlay:enemyTurn()
    local sk = { name = "몸통박치기", power = 10 }
    local dmg = math.floor(sk.power * 1.0) -- 적 데미지는 단순화
    self.player.partner.hp = self.player.partner.hp - dmg
    self:updateBars()
    
    self.dialogueBox:showDialogue(self.enemy.name, { self.enemy.name .. "의 " .. sk.name .. "!", dmg .. "의 피해를 입었다." }, function()
        if self.player.partner.hp <= 0 then
            self:endBattle("파트너가 쓰러졌다...", false)
        else
            self:showMenu()
        end
    end)
end

function BattleOverlay:victory()
    local exp = 50 -- 고정 경험치
    self.player:addExp(exp)
    self:endBattle(self.enemy.name .. "에게 승리했다!\n경험치 " .. exp .. "를 획득했다.", true)
end

function BattleOverlay:showItems()
    self.itemLayer = Sprite.new()
    self:addChild(self.itemLayer)
    
    local items = Database:getInventory()
    local btnW, btnH = 220, 60
    
    if #items == 0 then
        self.dialogueBox:showDialogue("알림", { "사용 가능한 물품이 없습니다." }, function()
            self.itemLayer:removeFromParent()
            self:showMenu()
        end)
        return
    end

    for i, it in ipairs(items) do
        local btn = Sprite.new()
        local bg = Pixel.new(0x333333, 0.9, btnW, btnH)
        btn:addChild(bg)
        local txt = TextField.new(Font:get(20), it.name .. " x" .. it.amount)
        txt:setTextColor(0xFFFFFF)
        txt:setAnchorPoint(0.5, 0.5)
        txt:setPosition(btnW/2, btnH/2)
        btn:addChild(txt)
        
        btn:setPosition(20 + ((i-1)%2) * (btnW + 10), self.sh - 350 + math.floor((i-1)/2) * (btnH + 10))
        btn:addEventListener(Event.TOUCHES_BEGIN, function(e)
            if btn:hitTestPoint(e.touch.x, e.touch.y) then
                self.itemLayer:removeFromParent()
                self:useItem(it)
            end
        end)
        self.itemLayer:addChild(btn)
    end
end

function BattleOverlay:useItem(item)
    Database:consumeItem(item.code)
    local msg = { item.name .. "을(를) 사용했다!" }
    
    if item.code == "red_medicine" then
        local heal = 20
        self.player.partner.hp = math.min(self.player.partner.maxHp, self.player.partner.hp + heal)
        table.insert(msg, "파트너의 기운이 " .. heal .. "만큼 회복되었다.")
    elseif item.code == "soul_paper" then
        self._captureBonus = (self._captureBonus or 0) + 0.2
        table.insert(msg, "신수의 저항이 약해진 것 같다! (포획 확률 증가)")
    end
    
    self:updateBars()
    self.dialogueBox:showDialogue("물품", msg, function()
        self:enemyTurn()
    end)
end

function BattleOverlay:endBattle(msg, success)
    self.dialogueBox:showDialogue("결과", { msg }, function()
        if self.onEnd then self.onEnd(success) end
    end)
end

function BattleOverlay:update(keys)
    -- 대화창 타이핑 효과 업데이트
    if self.dialogueBox then self.dialogueBox:update() end

    -- [추가] 키보드 입력 처리 (Z, Space, Enter)
    if keys and (keys[KeyCode.Z] or keys[KeyCode.SPACE] or keys[KeyCode.ENTER]) then
        if not self._lastActionKey then
            if self.dialogueBox and self.dialogueBox:isVisible() then
                self.dialogueBox:next()
            end
            self._lastActionKey = true
        end
    else
        self._lastActionKey = false
    end
end

return BattleOverlay
