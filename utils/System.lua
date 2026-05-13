local System = {}

function System:init()
    -- 화면 설정
    _G.screenW = application:getContentWidth()
    _G.screenH = application:getContentHeight()
    _G.centerX, _G.centerY = _G.screenW / 2, _G.screenH / 2

    -- 키 입력 시스템
    _G.activeKeys = {}
    local keyMap = {
        [KeyCode.LEFT] = "left", [KeyCode.RIGHT] = "right",
        [KeyCode.UP] = "up", [KeyCode.DOWN] = "down",
        [KeyCode.Z] = "menu", [KeyCode.X] = "jump"
    }

    stage:addEventListener(Event.KEY_DOWN, function(e)
        if keyMap[e.keyCode] then _G.activeKeys[keyMap[e.keyCode]] = true end
    end)
    stage:addEventListener(Event.KEY_UP, function(e)
        if keyMap[e.keyCode] then _G.activeKeys[keyMap[e.keyCode]] = nil end
    end)
    
    print("[System] 기반 설비 완료")
end

return System