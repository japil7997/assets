local UI = {}

function UI:createVirtualPad(activeKeys)
    local container = Sprite.new()

    local sw = application:getContentWidth()
    local sh = application:getContentHeight()

    local bottomBand = sh * 0.24
    --local btnSize = math.min(math.min(sw, sh) * 0.10, bottomBand * 0.30)
	local btnSize = math.min(math.min(sw, sh) * 0.50, bottomBand * 0.35)
    local gap = btnSize * 0.2
    local margin = btnSize * 0.45

    --------------------------------------------------
    -- 🔥 공통 버튼 생성 (이미지 기반)
    --------------------------------------------------
    local function createBtn(img, x, y, key)
        local tex = Texture.new(img, true, {filter = Texture.NEAREST})
        local btn = Bitmap.new(tex)
        btn:setAnchorPoint(0.5, 0.5)

        local scale = btnSize / btn:getWidth()
        btn:setScale(scale)

        btn:setPosition(x, y)
        container:addChild(btn)

        local function press()
            activeKeys[key] = true
            btn:setScale(scale * 0.9)
        end

        local function release()
            activeKeys[key] = nil
            btn:setScale(scale)
        end

        btn:addEventListener(Event.TOUCHES_BEGIN, function(e)
            for i=1,#e.touches do
                local t = e.touches[i]
                if btn:hitTestPoint(t.x, t.y) then
                    press()
                end
            end
        end)

        btn:addEventListener(Event.TOUCHES_END, release)
    end

    --------------------------------------------------
    -- 🔥 방향키 (4개)
    --------------------------------------------------
    local lx = margin + btnSize + gap
    local ly = sh - (bottomBand * 0.50)

    createBtn("assets/images/up.png",    lx, ly - btnSize*0.5 - gap, "up")
    createBtn("assets/images/down.png",  lx, ly + btnSize*0.5 + gap, "down")
    createBtn("assets/images/left.png",  lx - btnSize*0.5 - gap, ly, "left")
    createBtn("assets/images/right.png", lx + btnSize*0.5 + gap, ly, "right")

    --------------------------------------------------
    -- 🔥 A / B 버튼
    --------------------------------------------------
    local rx = sw - margin - btnSize
    local ry = ly

    createBtn("assets/images/btn_a.png", rx, ry, "menu")
    createBtn("assets/images/btn_b.png", rx - btnSize - gap, ry + btnSize * 0.35, "jump")
    createBtn("assets/images/btn_a1.png", rx - (btnSize + gap) * 0.55, ry - btnSize * 0.72, "book")

    --------------------------------------------------
    -- 🔥 디버그 버튼 (선택)
    --------------------------------------------------
    local dbgY = btnSize * 0.8
    local startX = sw / 2 - btnSize

    -- Debug buttons are hidden on mobile so the virtual controls stay under the lower quarter.
    -- createBtn("assets/images/btn_debug.png", startX, dbgY, "debug_battle")
    -- createBtn("assets/images/btn_debug.png", startX + btnSize + gap, dbgY, "debug_shop")

    return container
end

return UI
