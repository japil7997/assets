local DialogueBox = Core.class(Sprite)
local Font = require("utils/Font")

function DialogueBox:init(width, height)
    self.width = width or application:getContentWidth() * 0.9
    self.height = height or 200

    self.bg = Sprite.new()
    self:addChild(self.bg)

    local mainFill = Pixel.new(0x1a4d5c, 0.95, self.width, self.height)
    mainFill:setAnchorPoint(0.5, 1)
    self.bg:addChild(mainFill)

    local border = Shape.new()
    border:setLineStyle(4, 0xd4af37, 1)
    border:beginPath()
    local hw, hh = self.width / 2, self.height
    border:moveTo(-hw, -hh)
    border:lineTo(hw, -hh)
    border:lineTo(hw, 0)
    border:lineTo(-hw, 0)
    border:lineTo(-hw, -hh)
    border:endPath()
    self.bg:addChild(border)

    self.nameBg = Pixel.new(0xd4af37, 1, 180, 42)
    self.nameBg:setPosition(-hw + 10, -hh - 38)
    self.bg:addChild(self.nameBg)

    self.nameField = TextField.new(Font:get(24), "")
    self.nameField:setTextColor(0x3B2415)
    self.nameField:setPosition(-hw + 25, -hh - 8)
    self.bg:addChild(self.nameField)

    self.font = Font:get(30)
    self.textField = TextField.new(self.font, "")
    self.textField:setTextColor(0xfaf3e0)
    self.textField:setPosition(-hw + 35, -hh + 50)
    self.bg:addChild(self.textField)

    self.nextIcon = TextField.new(Font:get(24), "▼")
    self.nextIcon:setTextColor(0xd4af37)
    self.nextIcon:setPosition(hw - 45, -35)
    self.nextIcon:setVisible(false)
    self.bg:addChild(self.nextIcon)

    -- tempField는 반드시 scene에 추가해야 getWidth()가 정상 동작
    self.tempField = TextField.new(self.font, "")
    self.tempField:setAlpha(0)
    self.tempField:setPosition(-hw + 35, -hh - 9999)
    self.bg:addChild(self.tempField)

    self.pages = {}
    self.currentPage = 0
    self.fullText = ""
    self.charIndex = 0      -- 현재까지 출력된 글자 수
    self.totalChars = 0     -- 전체 글자 수 (캐싱)
    self.isTyping = false
    self.typingTimer = 0
    self.TYPING_INTERVAL = 2  -- N프레임마다 1글자 (2 = 30글자/초, 3 = 20글자/초)
    self.lastRawText = ""

    self:setVisible(false)

    -- ★ 핵심: ENTER_FRAME을 DialogueBox 자신이 직접 리스닝
    --   → 외부에서 update()를 호출하지 않아도 항상 타이핑 동작
    self:addEventListener(Event.ENTER_FRAME, self._onEnterFrame, self)
end

-- 내부 프레임 루프 (외부 의존 없음)
function DialogueBox:_onEnterFrame()
    if not self:isVisible() then return end

    if not self.isTyping then
        -- ▼ 깜빡임
        if self.nextIcon:isVisible() then
            local alpha = 0.5 + math.sin(os.clock() * 8) * 0.5
            self.nextIcon:setAlpha(alpha)
        end
        return
    end

    self.typingTimer = self.typingTimer + 1
    if self.typingTimer < self.TYPING_INTERVAL then return end
    self.typingTimer = 0

    self.charIndex = self.charIndex + 1

    if self.charIndex <= self.totalChars then
        self.textField:setText(self:_utf8sub(self.fullText, self.charIndex))
    else
        -- 타이핑 완료
        self.isTyping = false
        self.textField:setText(self.fullText)
        self.nextIcon:setVisible(true)  -- 마지막 페이지 포함 항상 표시
    end
end

-- 대화 시작
function DialogueBox:showDialogue(name, pages, onComplete)
    if type(pages) == "string" then pages = { pages } end
    if not pages or #pages == 0 then return end

    local firstPageText = pages[1]
    if self:isVisible() and self.lastRawText == firstPageText then return end

    self.lastRawText = firstPageText
    self.nameField:setText(name or "시스템")
    self.pages = pages
    self.currentPage = 1
    self.onComplete = onComplete

    self:setVisible(true)
    self:_startPage(1)
end

function DialogueBox:_startPage(pageIdx)
    local rawText = self.pages[pageIdx] or ""
    self.textField:setText("")
    self.nextIcon:setVisible(false)

    self.fullText = self:_wrapText(rawText, self.width - 80)
    self.totalChars = self:_utf8len(self.fullText)
    self.charIndex = 0
    self.typingTimer = 0
    self.isTyping = true
end

-- 탭/키 입력: 타이핑 중이면 즉시 완성, 완성이면 다음 페이지/닫기
function DialogueBox:next()
    if not self:isVisible() then return end

    if self.isTyping then
        self.isTyping = false
        self.charIndex = self.totalChars
        self.textField:setText(self.fullText)
        self.nextIcon:setVisible(true)
    else
        if self.currentPage < #self.pages then
            self.currentPage = self.currentPage + 1
            self:_startPage(self.currentPage)
        else
            self:hide()
            if self.onComplete then self.onComplete() end
        end
    end
end

-- 줄바꿈 처리
function DialogueBox:_wrapText(text, maxWidth)
    if not text or text == "" then return "" end

    local wrapped = ""
    local currentLine = ""
    local i = 1

    while i <= #text do
        local b = string.byte(text, i)
        local charLen = 1
        if b >= 240 then charLen = 4
        elseif b >= 224 then charLen = 3
        elseif b >= 192 then charLen = 2
        end
        local char = string.sub(text, i, i + charLen - 1)
        i = i + charLen

        if char == "\n" then
            wrapped = wrapped .. currentLine .. "\n"
            currentLine = ""
        else
            local testLine = currentLine .. char
            self.tempField:setText(testLine)
            local w = self.tempField:getWidth()

            local exceeded
            if w > 0 then
                exceeded = w > maxWidth
            else
                exceeded = self:_utf8len(testLine) > 16
            end

            if exceeded then
                wrapped = wrapped .. currentLine .. "\n"
                currentLine = char
            else
                currentLine = testLine
            end
        end
    end
    return wrapped .. currentLine
end

-- UTF-8 글자 수 (바이트가 아님)
function DialogueBox:_utf8len(str)
    if not str then return 0 end
    local _, count = string.gsub(str, "[^\128-\191]", "")
    return count
end

-- UTF-8 앞 n글자 추출
function DialogueBox:_utf8sub(str, n)
    if not str or str == "" then return "" end
    local bytePos = 1
    for _ = 1, n do
        local b = string.byte(str, bytePos)
        if not b then break end
        local len = 1
        if b >= 240 then len = 4 elseif b >= 224 then len = 3 elseif b >= 192 then len = 2 end
        bytePos = bytePos + len
    end
    return string.sub(str, 1, bytePos - 1)
end

function DialogueBox:hide()
    self:setVisible(false)
    self.isTyping = false
    self.lastRawText = ""
    self.textField:setText("")
    self.nextIcon:setVisible(false)
end

-- 하위 호환
function DialogueBox:update() end  -- 외부 호출 무시 (자체 루프로 처리)

function DialogueBox:setText(text)
    if not text or text == "" then
        self:hide()
    else
        self:showDialogue("시스템", text)
    end
end

return DialogueBox
