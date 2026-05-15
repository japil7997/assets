local MapRenderer = {}

-- [1] 고도화된 컬러 팔레트 (전통과 사이버의 결합)
MapRenderer.PALETTE = {
    bg          = 0x0A0B1A, -- 깊은 밤의 남색
    grid        = 0x1A1C3A, -- 그리드 라인
    road        = 0x1E213D, -- 아스팔트 느낌의 어두운 청회색
    roadBorder  = 0x3D447A, -- 도로 경계선
    roadMark    = 0x58A8F0, -- 도로 중앙 점선 (발광)
    
    building    = 0x15182D, -- 건물 벽면
    roof        = 0x24294A, -- 건물 지붕
    window      = 0xFFE66D, -- 창문 불빛 (노란색)
    window2     = 0x58A8F0, -- 창문 불빛 (하늘색)
    
    park        = 0x0D2B1D, -- 공원 바닥
    tree        = 0x27AE60, -- 나무
    water       = 0x0A2E52, -- 물
    waterGlow   = 0x1A5D96  -- 물가 하이라이트
}

-- 도로 스타일 설정
local sc = 1.5
MapRenderer.ROAD_CONFIG = {
    trunk       = { width = 40*sc, color = MapRenderer.PALETTE.road, border = 0x58A8F0, hasLine = true },
    primary     = { width = 32*sc, color = MapRenderer.PALETTE.road, border = 0x3D447A, hasLine = true },
    secondary   = { width = 24*sc, color = MapRenderer.PALETTE.road, border = 0x3D447A, hasLine = false },
    tertiary    = { width = 18*sc, color = MapRenderer.PALETTE.road, border = 0x2D335A, hasLine = false },
    default     = { width = 14*sc, color = MapRenderer.PALETTE.road, border = 0x2D335A, hasLine = false }
}

-- [2] 마을다운 도로 그리기 (최적화 버전)
function MapRenderer.drawTownRoad(parent, road, mapW, OSM)
    if not (road.geometry and #road.geometry >= 2) then return end
    local config = MapRenderer.ROAD_CONFIG[road.type] or MapRenderer.ROAD_CONFIG.default
    local off = mapW / 2

    -- 도로 테두리 (한 번만 그려서 부하 감소)
    local borderShape = Shape.new()
    borderShape:setLineStyle(config.width + 4, config.border, 0.6, true, "round", "round")

    -- 도로 본체
    local roadShape = Shape.new()
    roadShape:setLineStyle(config.width, config.color, 1.0, true, "round", "round")
    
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

    drawPath(borderShape)
    drawPath(roadShape)
    
    parent:addChild(borderShape)
    parent:addChild(roadShape)

    -- 중앙 점선 (주요 도로만)
    if config.hasLine then
        local lineShape = Shape.new()
        lineShape:setLineStyle(2, MapRenderer.PALETTE.roadMark, 0.5)
        lineShape:beginPath()
        local sx, sy = OSM:project(road.geometry[1].lat, road.geometry[1].lon)
        lineShape:moveTo(sx + off, sy + off)
        for i = 2, #road.geometry do
            local px, py = OSM:project(road.geometry[i].lat, road.geometry[i].lon)
            lineShape:lineTo(px + off, py + off)
        end
        lineShape:endPath()
        parent:addChild(lineShape)
    end
end

-- [3] 2.5D 건물 그리기 (창문 및 두께 포함)
function MapRenderer.drawTownBuilding(parent, b, mapW, OSM)
    if not (b.geometry and #b.geometry >= 3) then return nil end
    local off = mapW / 2
    local polyPoints = {}
    local p = MapRenderer.PALETTE
    
    -- 건물의 높이감
    local height = 15
    local shadowOff = 8

    -- 1. 그림자
    local shadow = Shape.new()
    shadow:setFillStyle(Shape.SOLID, 0x000000, 0.3)
    shadow:beginPath()
    
    -- 2. 벽면 (두께)
    local wall = Shape.new()
    wall:setFillStyle(Shape.SOLID, p.building, 1.0)
    wall:setLineStyle(1, p.roadBorder, 0.3)
    wall:beginPath()
    
    -- 3. 지붕
    local roof = Shape.new()
    roof:setFillStyle(Shape.SOLID, p.roof, 1.0)
    roof:setLineStyle(2, p.roadMark, 0.4)
    roof:beginPath()

    local function getPt(geo, dx, dy)
        local px, py = OSM:project(geo.lat, geo.lon)
        return px + off + (dx or 0), py + off + (dy or 0)
    end

    -- 경로 생성
    local firstX, firstY = getPt(b.geometry[1])
    
    -- 지붕 경로
    roof:moveTo(firstX, firstY - height)
    for i = 2, #b.geometry do
        roof:lineTo(getPt(b.geometry[i], 0, -height))
    end
    roof:closePath()

    -- 벽면 경로
    wall:moveTo(firstX, firstY)
    for i = 2, #b.geometry do
        local px, py = getPt(b.geometry[i])
        wall:lineTo(px, py)
    end
    for i = #b.geometry, 1, -1 do
        local px, py = getPt(b.geometry[i])
        wall:lineTo(px, py - height)
    end
    wall:closePath()

    -- 그림자 경로
    shadow:moveTo(firstX + shadowOff, firstY + shadowOff)
    for i = 2, #b.geometry do
        shadow:lineTo(getPt(b.geometry[i], shadowOff, shadowOff))
    end
    shadow:closePath()

    shadow:endPath(); parent:addChild(shadow)
    wall:endPath(); parent:addChild(wall)
    roof:endPath(); parent:addChild(roof)

    -- [4] 창문 불빛 추가
    if math.random() > 0.3 then
        local windowCount = math.random(1, 3)
        for i=1, windowCount do
            local targetIdx = math.random(1, #b.geometry)
            local wx, wy = getPt(b.geometry[targetIdx], 0, -height/2)
            local win = Pixel.new(math.random() > 0.5 and p.window or p.window2, 0.8, 4, 4)
            win:setAnchorPoint(0.5, 0.5)
            win:setPosition(wx, wy)
            parent:addChild(win)
        end
    end
    
    -- 충돌용 포인트 데이터
    for _, geo in ipairs(b.geometry) do
        local px, py = getPt(geo)
        table.insert(polyPoints, {x = px, y = py})
    end
    
    return polyPoints
end

-- [5] 구역 및 환경 요소 (나무, 가로등)
function MapRenderer.drawTownArea(parent, area, mapW, OSM)
    if not (area.geometry and #area.geometry >= 3) then return end
    local off = mapW / 2
    local p = MapRenderer.PALETTE
    
    local color = 0x1A1A1A
    local isPark = false
    if area.type == "park" or area.type == "grass" then 
        color = p.park
        isPark = true
    elseif area.type == "water" then 
        color = p.water
    end

    local shape = Shape.new()
    shape:setFillStyle(Shape.SOLID, color, 1.0)
    shape:setLineStyle(2, color == p.water and p.waterGlow or p.roadBorder, 0.3)
    shape:beginPath()
    
    local sx, sy = OSM:project(area.geometry[1].lat, area.geometry[1].lon)
    shape:moveTo(sx + off, sy + off)
    for i = 2, #area.geometry do
        local px, py = OSM:project(area.geometry[i].lat, area.geometry[i].lon)
        shape:lineTo(px + off, py + off)
    end
    shape:closePath()
    shape:endPath()
    parent:addChild(shape)

    -- 공원이면 나무 심기
    if isPark then
        for i = 1, #area.geometry, 4 do
            local px, py = OSM:project(area.geometry[i].lat, area.geometry[i].lon)
            MapRenderer.drawDigitalTree(parent, px + off + 10, py + off + 10)
        end
    end
end

function MapRenderer.drawDigitalTree(parent, x, y)
    local trunk = Pixel.new(0x3E2723, 1, 4, 12)
    trunk:setAnchorPoint(0.5, 1)
    trunk:setPosition(x, y)
    
    local leaves = Shape.new()
    leaves:setFillStyle(Shape.SOLID, MapRenderer.PALETTE.tree, 0.8)
    leaves:setLineStyle(1, 0xFFFFFF, 0.3)
    leaves:beginPath()
    leaves:moveTo(x, y - 25)
    leaves:lineTo(x + 10, y - 10)
    leaves:lineTo(x - 10, y - 10)
    leaves:closePath()
    leaves:endPath()
    
    parent:addChild(trunk)
    parent:addChild(leaves)
end

-- [6] 그리드 배경 생성
function MapRenderer.createGridBackground(width, height)
    local bg = Sprite.new()
    local p = MapRenderer.PALETTE
    
    -- 기본 배경색
    local base = Pixel.new(p.bg, 1, width, height)
    bg:addChild(base)
    
    -- 그리드 라인
    local grid = Shape.new()
    grid:setLineStyle(1, p.grid, 0.3)
    grid:beginPath()
    local step = 100
    for i = 0, width, step do
        grid:moveTo(i, 0); grid:lineTo(i, height)
    end
    for i = 0, height, step do
        grid:moveTo(0, i); grid:lineTo(width, i)
    end
    grid:endPath()
    bg:addChild(grid)
    
    return bg
end

function MapRenderer.createAdvancedScanlines(width, height)
    local scanlineLayer = Sprite.new()
    local highlightBar = Pixel.new(0xFFFFFF, 0.03, width, 60)
    highlightBar:setBlendMode(Sprite.ADD)
    scanlineLayer:addChild(highlightBar)
    return { view = scanlineLayer, bar = highlightBar, h = height, timer = 0 }
end

function MapRenderer.addHologram(parent, x, y, color)
    local holoContainer = Sprite.new()
    local beam = Pixel.new(color, 0.15, 2, 80)
    beam:setAnchorPoint(0.5, 1)
    holoContainer:addChild(beam)
    
    local symbol = Shape.new()
    symbol:setLineStyle(2, color, 0.8)
    symbol:beginPath()
    symbol:moveTo(0, -100); symbol:lineTo(10, -90); symbol:lineTo(0, -80); symbol:lineTo(-10, -90); symbol:closePath()
    symbol:endPath()
    
    holoContainer:addChild(symbol)
    holoContainer:setPosition(x, y)
    parent:addChild(holoContainer)
    return { view = holoContainer, timer = math.random()*10, baseY = y }
end

function MapRenderer.addLandmarkHologram(parent, x, y, type)
    local holoContainer = Sprite.new()
    local color = type == "townhall" and 0xFFD700 or 0x00FF7F
    local beam = Pixel.new(color, 0.2, 3, 100)
    beam:setAnchorPoint(0.5, 1)
    holoContainer:addChild(beam)
    
    local symbol = TextField.new(nil, type == "townhall" and "🏛️" or "🌳")
    symbol:setAnchorPoint(0.5, 0.5)
    symbol:setPosition(0, -110)
    symbol:setScale(1.2)
    holoContainer:addChild(symbol)
    
    holoContainer:setPosition(x, y)
    parent:addChild(holoContainer)
    return { view = holoContainer, timer = math.random()*10, baseY = y }
end

return MapRenderer
