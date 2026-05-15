local UI = {}

function UI:createVirtualPad(activeKeys)
    local container = Sprite.new()

    local sw = application:getContentWidth()
    local sh = application:getContentHeight()

    local bottomBand = sh * 0.28
    local btnSize = math.min(math.min(sw, sh) * 0.45, bottomBand * 0.38)
    
    -- 레트로 배경 (어두운 회색 플라스틱 느낌)
    local bgLayer = Sprite.new()
    container:addChild(bgLayer)
    
    local bgFill = Pixel.new(0x222222, 1, sw, bottomBand)
    bgFill:setAnchorPoint(0, 1)
    bgFill:setPosition(0, sh)
    bgLayer:addChild(bgFill)
    
    -- 도트 느낌의 가이드 라인
    local dotLine = Pixel.new(0x444444, 1, sw, 4)
    dotLine:setPosition(0, sh - bottomBand)
    bgLayer:addChild(dotLine)

    --------------------------------------------------
    -- 🕹️ 절차적 레트로 픽셀 버튼 생성기
    --------------------------------------------------
    local function createRetroPixelBtn(symbol, x, y, key, color)
        local btn = Sprite.new()
        color = color or 0xAAAAAA -- 기본 회색
        
        local s = btnSize
        local p = math.max(2, math.floor(s * 0.08)) -- 픽셀 단위 크기
        
        -- 1. 가장 바깥쪽 검은색 테두리 (Outline)
        local out = Pixel.new(0x000000, 1, s, s)
        out:setAnchorPoint(0.5, 0.5)
        btn:addChild(out)
        
        -- 2. 버튼 몸체 (Body)
        local body = Pixel.new(color, 1, s - p*2, s - p*2)
        body:setAnchorPoint(0.5, 0.5)
        btn:addChild(body)
        
        -- 3. 레트로 하이라이트 (Top & Left)
        local highlight = Pixel.new(0xFFFFFF, 0.4, s - p*2, p)
        highlight:setAnchorPoint(0.5, 0)
        highlight:setPosition(0, -s/2 + p)
        btn:addChild(highlight)
        
        local vHighlight = Pixel.new(0xFFFFFF, 0.4, p, s - p*2)
        vHighlight:setAnchorPoint(0, 0.5)
        vHighlight:setPosition(-s/2 + p, 0)
        btn:addChild(vHighlight)
        
        -- 4. 레트로 쉐도우 (Bottom & Right)
        local shadow = Pixel.new(0x000000, 0.3, s - p*2, p)
        shadow:setAnchorPoint(0.5, 1)
        shadow:setPosition(0, s/2 - p)
        btn:addChild(shadow)
        
        local vShadow = Pixel.new(0x000000, 0.3, p, s - p*2)
        vShadow:setAnchorPoint(1, 0.5)
        vShadow:setPosition(s/2 - p, 0)
        btn:addChild(vShadow)
        
        -- 5. 기호 텍스트 (픽셀 느낌 강조)
        local font = require("utils/Font")
        local field = TextField.new(font:get(36), symbol)
        field:setTextColor(0x000000)
        field:setAlpha(0.7)
        field:setAnchorPoint(0.5, 0.5)
        
        -- 텍스트 아래에 살짝 밝은 그림자 (레트로 양각 느낌)
        local tShad = TextField.new(font:get(36), symbol)
        tShad:setTextColor(0xFFFFFF)
        tShad:setAlpha(0.3)
        tShad:setAnchorPoint(0.5, 0.5)
        tShad:setPosition(2, 2)
        
        btn:addChild(tShad)
        btn:addChild(field)
        
        btn:setPosition(x, y)
        container:addChild(btn)

        -- 터치 이벤트 (눌렀을 때 색 반전 느낌)
        local function press()
            activeKeys[key] = true
            btn:setScale(0.9)
            body:setAlpha(0.7)
        end
        
        local function release()
            activeKeys[key] = false
            btn:setScale(1.0)
            body:setAlpha(1.0)
        end

        btn:addEventListener(Event.TOUCHES_BEGIN, function(e)
            if btn:hitTestPoint(e.touch.x, e.touch.y) then
                btn.touchId = e.touch.id
                press()
                e:stopPropagation()
            end
        end)
        
        btn:addEventListener(Event.TOUCHES_MOVE, function(e)
            if btn.touchId == e.touch.id then
                if not btn:hitTestPoint(e.touch.x, e.touch.y) then
                    release()
                    btn.touchId = nil
                end
                e:stopPropagation()
            end
        end)
        
        btn:addEventListener(Event.TOUCHES_END, function(e)
            if btn.touchId == e.touch.id then
                release()
                btn.touchId = nil
                e:stopPropagation()
            end
        end)
        
        btn:addEventListener(Event.TOUCHES_CANCEL, function(e)
            if btn.touchId == e.touch.id then
                release()
                btn.touchId = nil
                e:stopPropagation()
            end
        end)
        
        return btn
    end

    -- 방향키 배치 (패드 영역 내부에 콤팩트하게 배치)
    local dpadX = sw * 0.22
    local dpadY = sh - bottomBand * 0.5
    local dist = btnSize * 0.85 -- 간격을 조금 더 좁힘

    -- 십자키
    createRetroPixelBtn("▲", dpadX, dpadY - dist, "up", 0x444444)
    createRetroPixelBtn("▼", dpadX, dpadY + dist, "down", 0x444444)
    createRetroPixelBtn("◀", dpadX - dist, dpadY, "left", 0x444444)
    createRetroPixelBtn("▶", dpadX + dist, dpadY, "right", 0x444444)

    -- 액션 버튼 배치 (겹침 방지)
    local actX = sw * 0.82 -- 조금 더 오른쪽으로
    local actY = sh - bottomBand * 0.5
    
    createRetroPixelBtn("A", actX, actY - dist * 0.6, "menu", 0xFF4444)
    createRetroPixelBtn("B", actX + dist * 0.8, actY + dist * 0.4, "jump", 0xFFFF44)
    -- 설정 버튼(M)을 중앙이 아닌 액션 버튼 왼쪽 하단에 배치
    createRetroPixelBtn("M", actX - dist * 0.8, actY + dist * 0.4, "book", 0x44FF44)

    return container
end

return UI
