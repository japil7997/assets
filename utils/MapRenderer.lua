local MapRenderer = {}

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

-- 도로 스타일 설정
local sc = 2
MapRenderer.ROAD_CONFIG = {
    trunk       = { width = 36*sc, color = 0xFF00FF, order = 4, glow = 0xFF00FF },
    primary     = { width = 30*sc, color = 0x00FFFF, order = 3, glow = 0x00FFFF },
    secondary   = { width = 24*sc, color = 0x7FFF00, order = 2, glow = 0x7FFF00 },
    tertiary    = { width = 18*sc, color = 0xFFFF00, order = 1, glow = 0xFFFF00 },
    default     = { width = 15*sc, color = 0xAAAAAA, order = 0, glow = 0xAAAAAA }
}

-- 건물 네온 컬러 팔레트
MapRenderer.BUILDING_COLORS = {
    { core = 0xFFFFFF, glow = 0x0000FF },
    { core = 0xFFFFFF, glow = 0xFF00FF },
    { core = 0xFFFFFF, glow = 0x00FF00 },
    { core = 0xFFFFFF, glow = 0xFF4500 },
    { core = 0xFFFFFF, glow = 0x9400D3 },
    { core = 0xFFFFFF, glow = 0x00FFFF },
}

-- 네온 도로 그리기
function MapRenderer.drawNeonRoad(parent, road, mapW, OSM)
    if not (road.geometry and #road.geometry >= 2) then return end
    local config = MapRenderer.ROAD_CONFIG[road.type] or MapRenderer.ROAD_CONFIG.default
    local off = mapW / 2

    local glowShape = Shape.new()
    glowShape:setLineStyle(config.width + 10*sc, config.glow, 0.2, true, "round", "round")
    
    local bridgeShape = Shape.new()
    bridgeShape:setLineStyle(config.width * 0.5, config.color, 0.8, true, "miter", "none")

    local coreShape = Shape.new()
    coreShape:setLineStyle(config.width * 0.3, 0xFFFFFF, 1.0, true, "miter", "none")

    local function drawPath(s)
        local sx, sy = OSM:project(road.geometry[1].lat, road.geometry[1].lon)
        s:beginPath()
        s:moveTo(sx + off, sy + off)
        for i = 2, #road.geometry do
            local px, py = OSM:project(road.geometry[i].lat, road.geometry[i].lon)
            s:lineTo(px + off, py + off)
        end
        s:endPath()
    end

    drawPath(glowShape)
    drawPath(bridgeShape)
    drawPath(coreShape)
    
    parent:addChild(glowShape)
    parent:addChild(bridgeShape)
    parent:addChild(coreShape)
end

-- 네온 건물 그리기
-- 네온 건물 그리기 (수정 버전)
function MapRenderer.drawNeonBuilding(parent, b, neonColor, mapW, OSM)
    if not (b.geometry and #b.geometry >= 3) then return nil end
    local off = mapW / 2
    local polyPoints = {}
    
    -- [보정] neonColor가 숫자일 경우와 테이블일 경우를 모두 대응
    local finalCore = 0xFFFFFF
    local finalGlow = 0x00FFFF
    
    if type(neonColor) == "table" then
        finalCore = neonColor.core or 0xFFFFFF
        finalGlow = neonColor.glow or 0x00FFFF
    else
        finalGlow = neonColor or 0x00FFFF
    end
    
    -- [추가] 건물 그림자/두께 레이어 (깊이감)
    local depth = 10 
    local shadow = Shape.new()
    shadow:setFillStyle(Shape.SOLID, 0x000000, 0.5)
    shadow:beginPath()
    
    -- 건물 본체 레이어
    local glowShape = Shape.new()
    -- ✅ 수정된 finalGlow 사용
    glowShape:setLineStyle(18, finalGlow, 0.4, true, "round", "round")
    
    local coreShape = Shape.new()
    -- ✅ 수정된 finalCore 사용
    coreShape:setLineStyle(4, finalCore, 0.9, true, "round", "round")
    coreShape:setFillStyle(Shape.SOLID, 0x050505, 0.95)

    -- 경로 그리기 함수
    local function drawPath(s, dx, dy)
        local sx, sy = OSM:project(b.geometry[1].lat, b.geometry[1].lon)
        s:moveTo(sx + off + dx, sy + off + dy)
        for i, geo in ipairs(b.geometry) do
            local px, py = OSM:project(geo.lat, geo.lon)
            s:lineTo(px + off + dx, py + off + dy)
        end
    end

    shadow:beginPath(); drawPath(shadow, depth, depth); shadow:endPath()
    glowShape:beginPath(); drawPath(glowShape, 0, 0); glowShape:endPath()
    coreShape:beginPath(); drawPath(coreShape, 0, 0); coreShape:endPath()
    
    -- 좌표 데이터 수집 (충돌용)
    for _, geo in ipairs(b.geometry) do
        local px, py = OSM:project(geo.lat, geo.lon)
        table.insert(polyPoints, {x = px + off, y = py + off})
    end
    
    parent:addChild(shadow)
    parent:addChild(glowShape)
    parent:addChild(coreShape)
    
    return polyPoints
end
-- 주인공 발밑 네온 아우라 생성 함수
function MapRenderer.createPlayerAura(playerSprite)
    local auraContainer = Sprite.new()
    
    -- 1. 바깥쪽 Glow (빨간색 반투명 원)
    -- Pixel.new(색상, 투명도, 가로, 세로)
    local glow = Pixel.new(0xFF0000, 0.4, 100, 100)
    glow:setAnchorPoint(0.5, 0.5)
    -- 텍스처를 원형으로 변경 (Gideros에서 지원하는 경우)
    -- 만약 아래 두 줄에서 에러가 나면 그냥 사각형 네온으로 보일 텐데, 
    -- 그럴 땐 이미지를 쓰는 게 정신건강에 좋습니다.
    pcall(function() glow:setDimensions(100, 100) end) 

    -- 2. 안쪽 심지 (하얀색 작은 원)
    local core = Pixel.new(0xFFFFFF, 0.8, 80, 80)
    core:setAnchorPoint(0.5, 0.5)
    
    auraContainer:addChild(glow)
    auraContainer:addChild(core)
    
    -- 플레이어 스프라이트의 가장 아래쪽 레이어에 추가
    playerSprite:addChildAt(auraContainer, 1)
    
    return auraContainer
end

-- 구역(Landuse/Natural) 그리기 함수
function MapRenderer.drawArea(parent, area, mapW, OSM)
    if not (area.geometry and #area.geometry >= 3) then return end
    local off = mapW / 2
    
    -- 구역별 색상 설정
    local color = 0x222222 -- 기본: 진한 회색
    if area.type == "park" or area.type == "grass" then color = 0x002200 -- 어두운 녹색
    elseif area.type == "water" then color = 0x001133 -- 어두운 남색
    elseif area.type == "residential" then color = 0x1A1A1A -- 약간 밝은 회색
    end

    local shape = Shape.new()
    shape:setFillStyle(Shape.SOLID, color, 0.5) -- 반투명하게 깔기
    shape:beginPath()
    
    local sx, sy = OSM:project(area.geometry[1].lat, area.geometry[1].lon)
    shape:moveTo(sx + off, sy + off)
    for i = 2, #area.geometry do
        local px, py = OSM:project(area.geometry[i].lat, area.geometry[i].lon)
        shape:lineTo(px + off, py + off)
    end
    shape:endPath()
    parent:addChild(shape)
end

-- 건물 위 홀로그램 생성 함수
function MapRenderer.addHologram(parent, x, y, color)
    local holoContainer = Sprite.new()
    
    -- 1. 하단 광선 (Beam)
    local beam = Pixel.new(color, 0.2, 2, 140)
    beam:setAnchorPoint(0.5, 1)
    holoContainer:addChild(beam)
    
    -- 2. 메인 심볼 (네온 다이아몬드 아이콘)
    local symbol = Shape.new()
    
    -- [A] 바깥쪽 글로우 라인
    symbol:setLineStyle(4, color, 0.4)
    symbol:beginPath()
    symbol:moveTo(0, -165)  -- 상
    symbol:lineTo(25, -140) -- 우
    symbol:lineTo(0, -115)  -- 하
    symbol:lineTo(-25, -140)-- 좌
    symbol:closePath()
    symbol:endPath()
    
    -- [B] 안쪽 선명한 코어 라인 (분할된 디자인)
    symbol:setLineStyle(2, 0xffffff, 0.9)
    symbol:beginPath()
    -- 위쪽 삼각형
    symbol:moveTo(0, -160)
    symbol:lineTo(15, -145)
    symbol:lineTo(-15, -145)
    symbol:closePath()
    -- 아래쪽 삼각형
    symbol:moveTo(0, -120)
    symbol:lineTo(15, -135)
    symbol:lineTo(-15, -135)
    symbol:closePath()
    symbol:endPath()

    -- 3. 회전하는 고리 (Orbital Ring) - 입체감 추가
    local ring = Shape.new()
    ring:setLineStyle(1, color, 0.6)
    ring:beginPath()
    for i = 0, 360, 30 do
        local angle = math.rad(i)
        local rx, ry = math.cos(angle) * 35, math.sin(angle) * 10
        if i == 0 then ring:moveTo(rx, ry - 140) else ring:lineTo(rx, ry - 140) end
    end
    ring:endPath()

    holoContainer:addChild(symbol)
    holoContainer:addChild(ring)
    
    holoContainer:setPosition(x, y)
    parent:addChild(holoContainer)

    return {
        view = holoContainer,
        symbol = symbol,
        ring = ring,
        timer = math.random() * 10,
        baseY = y
    }
end
function MapRenderer.createAdvancedScanlines(width, height)
    local scanlineLayer = Sprite.new()
    local lineSpacing = 4 -- 줄 간격
    local opacity = 0.15  -- 투명도 (너무 진하면 가독성이 떨어짐)

    -- 1. 어두운 가로줄 (기본 스캔라인)
    local darkLines = Shape.new()
    darkLines:setLineStyle(1, 0x000000, opacity)
    for i = 0, height, lineSpacing do
        darkLines:moveTo(0, i)
        darkLines:lineTo(width, i)
    end
    darkLines:endPath()
    --scanlineLayer:addChild(darkLines)

    -- 2. 움직이는 하이라이트 바 (위에서 아래로 내려오는 밝은 띠)
    local highlightBar = Pixel.new(0xFFFFFF, 0.05, width, 40)
    highlightBar:setBlendMode(Sprite.ADD) -- 빛나는 효과
    
    scanlineLayer:addChild(highlightBar)

    -- 관리를 위한 데이터 반환
    return {
        view = scanlineLayer,
        bar = highlightBar,
        h = height,
        timer = 0
    }
end

function MapRenderer.addLandmarkHologram(parent, x, y, type)
    local holoContainer = Sprite.new()
    local color = 0xFFFFFF
    local symbol = Shape.new()
    
    if type == "townhall" then
        color = 0xFFD700 -- 골드
        symbol:setLineStyle(3, color, 0.9)
        symbol:beginPath()
        -- 관청 느낌의 피라미드 구조
        symbol:moveTo(0, -170); symbol:lineTo(25, -130); symbol:lineTo(-25, -130); symbol:closePath()
        symbol:moveTo(-20, -130); symbol:lineTo(-20, -110); symbol:lineTo(20, -110); symbol:lineTo(20, -130)
        symbol:endPath()
    elseif type == "park" then
        color = 0x00FF7F -- 에메랄드 그린
        symbol:setLineStyle(3, color, 0.9)
        symbol:beginPath()
        -- 공원 느낌의 원형 결합 마크
        for i = 1, 3 do
            local radius = 10 + (i * 5)
            drawCirclePath(symbol, 0, -140, radius)
        end
        symbol:endPath()
    end

    local beam = Pixel.new(color, 0.2, 4, 140)
    beam:setAnchorPoint(0.5, 1)
    
    holoContainer:addChild(beam)
    holoContainer:addChild(symbol)
    holoContainer:setPosition(x, y)
    parent:addChild(holoContainer)

    return { view = holoContainer, timer = math.random()*10, baseY = y }
end
return MapRenderer
