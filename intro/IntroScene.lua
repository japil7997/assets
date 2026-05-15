local IntroScene = Core.class(Sprite)
local Font = require("utils/Font")

function IntroScene:init(data)
    local sw = application:getContentWidth()
    local sh = application:getContentHeight()

    self.bg = Pixel.new(0x000000, 1, sw, sh)
    self:addChild(self.bg)

    self.prologueLines = {
        "먼 옛날, 인간과 신수가\n공존하던 시대...",
        "악의 근원 '야차왕'을 봉인하기 위해",
        "전설의 책 <모람>은\n산산조각나 흩어졌다.",
        "",
        "기록을 잃은 신수들은 야생화되었고",
        "사람들은 점차 그들을 잊어갔다.",
        "",
        "천년의 시간이 흐른 지금...",
        "다시 어둠의 기운이\n경주를 덮쳐오고 있다.",
        "",
        "당신은 흩어진 <모람>의 조각을 모아",
        "이 땅의 역사를 복원해야 한다."
    }
    
    self.currentLine = 1
    self.fadeState = "in" 
    self.fadeTimer = 0
    
    -- 여러 줄을 담을 컨테이너
    self.textContainer = Sprite.new()
    self.textContainer:setPosition(sw/2, sh/2)
    self:addChild(self.textContainer)

    self.skipMsg = TextField.new(Font:get(22), "화면을 터치하여 스킵")
    self.skipMsg:setTextColor(0x444444)
    self.skipMsg:setAnchorPoint(0.5, 1)
    self.skipMsg:setPosition(sw/2, sh - 60)
    self:addChild(self.skipMsg)

    self:addEventListener(Event.TOUCHES_BEGIN, self.skipStory, self)
end

-- 텍스트를 컨테이너에 중앙 정렬하여 띄우는 함수
function IntroScene:setMultiLineText(text)
    -- removeChildren() 대신 호환성 높은 방식으로 자식들 제거
    while self.textContainer:getNumChildren() > 0 do
        self.textContainer:removeChildAt(1)
    end
    
    if text == "" then return end

    local lines = {}
    for s in text:gmatch("[^\r\n]+") do
        table.insert(lines, s)
    end

    local font = Font:get(32)
    local lineHeight = 45
    local totalHeight = #lines * lineHeight
    local startY = -totalHeight / 2 + lineHeight / 2

    for i, line in ipairs(lines) do
        local tf = TextField.new(font, line)
        tf:setTextColor(0xFFFFFF)
        tf:setAnchorPoint(0.5, 0.5)
        tf:setPosition(0, startY + (i-1) * lineHeight)
        self.textContainer:addChild(tf)
    end
end

function IntroScene:skipStory()
    if self.currentLine <= #self.prologueLines then
        self.currentLine = #self.prologueLines + 1
        self:showTitle()
    end
end

function IntroScene:showTitle()
    local sw = application:getContentWidth()
    local sh = application:getContentHeight()
    
    self.textContainer:setVisible(false)
    self.skipMsg:setVisible(false)

    -- 타이틀 연출 (명확한 중앙 배치)
    local titleContainer = Sprite.new()
    titleContainer:setPosition(sw/2, sh * 0.35)
    self:addChild(titleContainer)

    local title = TextField.new(Font:get(80), "령잡이")
    title:setTextColor(0xFFFFFF)
    title:setAnchorPoint(0.5, 0.5)
    titleContainer:addChild(title)

    local subTitle = TextField.new(Font:get(32), "잊힌 신수를 찾아서")
    subTitle:setTextColor(0xAAAAAA)
    subTitle:setAnchorPoint(0.5, 0.5)
    subTitle:setPosition(0, 60)
    titleContainer:addChild(subTitle)

    self.startMsg = TextField.new(Font:get(28), "터치하여 시작")
    self.startMsg:setTextColor(0xFFFFFF)
    self.startMsg:setAnchorPoint(0.5, 0.5)
    self.startMsg:setPosition(sw/2, sh * 0.75)
    self:addChild(self.startMsg)

    self:removeEventListener(Event.TOUCHES_BEGIN, self.skipStory, self)
    self:addEventListener(Event.TOUCHES_BEGIN, self.onStart, self)
end

function IntroScene:onStart(e)
    _G.sceneManager:changeScene(require("MapScene"))
end

function IntroScene:update()
    if self.currentLine <= #self.prologueLines then
        self.fadeTimer = self.fadeTimer + 1
        
        if self.fadeState == "in" then
            self:setMultiLineText(self.prologueLines[self.currentLine])
            local alpha = self.textContainer:getAlpha() + 0.02
            self.textContainer:setAlpha(alpha)
            if alpha >= 1 then self.fadeState = "stay"; self.fadeTimer = 0 end
        elseif self.fadeState == "stay" then
            local stayTime = (self.prologueLines[self.currentLine] == "") and 10 or 120
            if self.fadeTimer > stayTime then 
                self.fadeState = "out" 
            end
        elseif self.fadeState == "out" then
            local alpha = self.textContainer:getAlpha() - 0.02
            self.textContainer:setAlpha(alpha)
            if alpha <= 0 then 
                self.currentLine = self.currentLine + 1
                if self.currentLine > #self.prologueLines then
                    self:showTitle()
                else
                    self.fadeState = "in"
                end
            end
        end
    elseif self.startMsg then
        local alpha = math.sin(os.clock() * 4) * 0.5 + 0.5
        self.startMsg:setAlpha(alpha)
    end
end

function IntroScene:destroy()
end

return IntroScene