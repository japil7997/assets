local DialogueBox = Core.class(Sprite)
local Font = require("utils/Font")

function DialogueBox:init(width, height)
    self.width = width or application:getContentWidth() * 0.9
    self.height = height or 200
    
    -- 배경 이미지 로드 (txtwind.png)
    local tex = Texture.new("images/UI/txtwind.png", true, {filter = Texture.NEAREST})
    self.bg = Bitmap.new(tex)
    
    -- 이미지 크기 조정 (9-slice가 아니면 단순히 스케일링)
    -- 실제 이미지 크기를 가져와서 원하는 영역에 맞춤
    local imgW, imgH = self.bg:getWidth(), self.bg:getHeight()
    self.bg:setScale(self.width / imgW, self.height / imgH)
    self.bg:setAnchorPoint(0.5, 1) -- 하단 중앙 기준
    self:addChild(self.bg)
    
    -- 텍스트 필드 설정
    self.textField = TextField.new(Font:get(28), "")
    self.textField:setTextColor(0xFFFFFF)
    self.textField:setAnchorPoint(0, 0)
    
    -- 여백 설정
    local paddingX, paddingY = 40, 40
    self.textField:setPosition(-self.width/2 + paddingX, -self.height + paddingY)
    self:addChild(self.textField)
    
    self:setVisible(false)
end

function DialogueBox:setText(text, typeEffect)
    self:setVisible(true)
    if not typeEffect then
        self.textField:setText(text)
    else
        -- 타이핑 효과 구현
        self.fullText = text
        self.charCount = 0
        self.timer = 0
        self.isTyping = true
        self.textField:setText("")
    end
end

function DialogueBox:update(dt)
    if self.isTyping then
        self.timer = self.timer + 1
        if self.timer % 2 == 0 then
            self.charCount = self.charCount + 1
            local currentText = self:getUTF8Substring(self.fullText, 1, self.charCount)
            self.textField:setText(currentText)
            
            if self.charCount >= self:getUTF8Length(self.fullText) then
                self.isTyping = false
            end
        end
    end
end

-- UTF-8 지원을 위한 간단한 헬퍼 (Gideros 기본 TextField는 UTF-8을 처리하지만 글자 단위 자르기는 주의 필요)
function DialogueBox:getUTF8Length(str)
    local _, count = string.gsub(str, "[^\128-\193]", "")
    return count
end

function DialogueBox:getUTF8Substring(str, startChar, endChar)
    local startIndex = 1
    while startChar > 1 do
        local char = string.byte(str, startIndex)
        if not char then break end
        if char < 128 then startIndex = startIndex + 1
        elseif char < 224 then startIndex = startIndex + 2
        elseif char < 240 then startIndex = startIndex + 3
        else startIndex = startIndex + 4 end
        startChar = startChar - 1
    end
    
    local currentIndex = startIndex
    local count = 0
    local targetCount = endChar - startChar + 1
    while count < targetCount do
        local char = string.byte(str, currentIndex)
        if not char then break end
        if char < 128 then currentIndex = currentIndex + 1
        elseif char < 224 then currentIndex = currentIndex + 2
        elseif char < 240 then currentIndex = currentIndex + 3
        else currentIndex = currentIndex + 4 end
        count = count + 1
    end
    return string.sub(str, startIndex, currentIndex - 1)
end

function DialogueBox:hide()
    self:setVisible(false)
end

return DialogueBox
