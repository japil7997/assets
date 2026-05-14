local MoramOverlay = Core.class(Sprite)
local Database = require("data/database")
local Font = require("utils/Font")

-- UI 헬퍼 함수 (필요 시 shared UI 유틸로 통합 가능)
local function addBox(parent, x, y, w, h, fill)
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

local function addText(parent, text, x, y, color)
    local field = TextField.new(Font:get(28), text or "")
    field:setTextColor(color or 0x202030)
    field:setPosition(math.floor(x), math.floor(y))
    field:setScale(1.0)
    parent:addChild(field)
    return field
end

function MoramOverlay:init(callbacks)
    self.callbacks = callbacks or {}
    self.tab = 1
    self.sw = application:getContentWidth()
    self.sh = application:getContentHeight()
    self:build()
end

function MoramOverlay:build()
    local sw, sh = self.sw, self.sh
    self:addChild(Pixel.new(0x090A12, 0.82, sw, sh * 0.76))

    local book = addBox(self, sw * 0.06, sh * 0.07, sw * 0.88, sh * 0.62, 0xF6E7BC)
    local spine = Pixel.new(0x7A4A22, 1, 8, sh * 0.62)
    spine:setPosition(sw * 0.44, 0)
    book:addChild(spine)

    local title = addText(book, "모람", 22, 42, 0x3B2415)
    title:setScale(1.1)
    addText(book, "A/B: 선택/뒤로  방향키: 탭 전환", 22, sh * 0.56, 0x5A4630):setScale(0.55)

    self.book = book
    self:renderPage()
end

function MoramOverlay:renderPage()
    if self.content and self.content:getParent() then
        self.content:getParent():removeChild(self.content)
    end

    local sw, sh = self.sw, self.sh
    local content = Sprite.new()
    self.book:addChild(content)
    self.content = content

    local tabs = {"신수", "물품", "지도", "이야기"}
    local tabName = tabs[self.tab] or tabs[1]
    addText(content, "◀ " .. tabName .. " ▶", sw * 0.48, 42, 0x3B2415):setScale(0.85)

    if self.tab == 1 then
        addText(content, "기록된 신수", 24, 95, 0x3B2415):setScale(0.75)
        local dexRows = Database:getMonsterDexList("gyeongju")
        for i = 1, math.min(6, #dexRows) do
            local monster = dexRows[i]
            local mark = (monster.caughtCount or 0) > 0 and "★봉인" or ((monster.seenCount or 0) > 0 and "○목격" or "???")
            addText(content, string.format("%02d %s  %s  %s", i, monster.name, monster.primaryType or "?", mark), 24, 140 + (i - 1) * 42, 0x2B2018):setScale(0.55)
        end
    elseif self.tab == 2 then
        addText(content, "모람 물품", 24, 95, 0x3B2415):setScale(1.55)
        local items = Database:getInventory()
        if #items == 0 then
            addText(content, "기록된 물품이 없습니다.", 24, 145, 0x2B2018):setScale(1.25)
        end
        for i = 1, math.min(6, #items) do
            local item = items[i]
            addText(content, item.name .. " x" .. tostring(item.amount), 24, 140 + (i - 1) * 42, 0x2B2018):setScale(1.25)
        end
    elseif self.tab == 3 then
        local place, distance = nil, 0
        if self.callbacks.getNearestPlace then
            place, distance = self.callbacks.getNearestPlace()
        end
        addText(content, "근처 장소", 24, 95, 0x3B2415):setScale(1.55)
        if place then
            addText(content, place.name, 24, 145, 0x2B2018):setScale(1.35)
            addText(content, string.format("%s / %.0fm", place.category, distance or 0), 24, 195, 0x2B2018):setScale(1.2)
        else
            addText(content, "장소 신호 없음", 24, 145, 0x2B2018):setScale(1.25)
        end
    else
        addText(content, "이야기", 24, 95, 0x3B2415):setScale(1.55)
        local statusText = self.callbacks.getStoryStatus and self.callbacks.getStoryStatus() or "스토리 없음"
        addText(content, statusText, 24, 145, 0x2B2018):setScale(1.25)
        addText(content, "반응하는 페이지를 따라가세요.", 24, 195, 0x2B2018):setScale(1.15)
    end
end

function MoramOverlay:nextTab()
    self.tab = self.tab + 1
    if self.tab > 4 then self.tab = 1 end
    self:renderPage()
end

function MoramOverlay:prevTab()
    self.tab = self.tab - 1
    if self.tab < 1 then self.tab = 4 end
    self:renderPage()
end

return MoramOverlay
