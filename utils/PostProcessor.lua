local PostProcessor = {}

-- 1. 그리드 배경 생성 (WorldContainer에 추가되어 맵과 함께 움직임)
function PostProcessor.addGrid(parent, mapW, mapH)
    local gridSize = 120 -- 격자 간격 (조금 더 넓게 잡는 게 예쁩니다)
    local gridShape = Shape.new()
    
    gridShape:setLineStyle(1, 0x333333, 1) -- 선 색상 및 투명도
    gridShape:beginPath()
    
    -- 1. 오른쪽 아래 방향 사선 (\)
    -- 맵의 범위를 넘어서도 선이 꽉 차도록 시작점을 넉넉히 잡습니다.
    for i = -mapH, mapW, gridSize do
        gridShape:moveTo(i, 0)
        gridShape:lineTo(i + mapH, mapH)
    end
    
    -- 2. 왼쪽 아래 방향 사선 (/)
    for i = 0, mapW + mapH, gridSize do
        gridShape:moveTo(i, 0)
        gridShape:lineTo(i - mapH, mapH)
    end
    
    gridShape:endPath()
    parent:addChild(gridShape)
end

-- 2. 스캔라인 (화면에 고정)
function PostProcessor.applyScanlines(parent)
    local sw, sh = application:getContentWidth(), application:getContentHeight()
    local scanlineLayer = Sprite.new()
    local lineSpacing = 4 
    
    for i = 0, sh, lineSpacing do
        local line = Pixel.new(0x000000, 0.15, sw, 1)
        line:setPosition(0, i)
        scanlineLayer:addChild(line)
    end
    parent:addChild(scanlineLayer)
end

-- 3. 비네팅 (화면 외곽 어둡게)
function PostProcessor.applyVignette(parent)
    local sw, sh = application:getContentWidth(), application:getContentHeight()
    local vignetSize = 200 
    local vColor = 0x000000
    local vAlpha = 0.5
    
    local vignetLayer = Sprite.new()
    
    -- 상하좌우 배치
    local topV = Pixel.new(vColor, vAlpha, sw, vignetSize)
    local botV = Pixel.new(vColor, vAlpha, sw, vignetSize)
    botV:setPosition(0, sh - vignetSize)
    local leftV = Pixel.new(vColor, vAlpha, vignetSize, sh)
    local rightV = Pixel.new(vColor, vAlpha, vignetSize, sh)
    rightV:setPosition(sw - vignetSize, 0)
    
    vignetLayer:addChild(topV)
    vignetLayer:addChild(botV)
    vignetLayer:addChild(leftV)
    vignetLayer:addChild(rightV)
    
    parent:addChild(vignetLayer)
end

function PostProcessor.addTechBackground(container, width, height)
    -- 1. 베이스 짙은 네온 다크 배경
    local bg = Pixel.new(0x050A10, 1, width, height)
    container:addChild(bg)

    -- 2. 메인 그리드 레이어 (Line은 에러가 잘 안 납니다)
    local grid = Shape.new()
    grid:setLineStyle(1, 0x1A2F45, 0.4) 
    
    local step = 150 -- 그리드 간격 (조금 넓게 잡음)
    for x = 0, width, step do
        grid:moveTo(x, 0)
        grid:lineTo(x, height)
    end
    for y = 0, height, step do
        grid:moveTo(0, y)
        grid:lineTo(width, y)
    end
    grid:endPath()
    container:addChild(grid)

    -- 3. [에러 방지!] Pixel 객체를 사용한 교차점 도트 추가
    -- Shape 메서드 대신 개별 Pixel 객체를 생성해서 배치합니다.
    local dotStep = step * 2 -- 모든 교차점이 아니라 2칸마다 점 찍기
    for x = 0, width, dotStep do
        for y = 0, height, dotStep do
            -- 네온 블루 색상의 2x2 픽셀 점 생성
            local dot = Pixel.new(0x00FFFF, 0.3, 2, 2)
            dot:setPosition(x - 1, y - 1) -- 중앙 정렬
            dot:setBlendMode(Sprite.ADD) -- 빛나는 효과
            container:addChild(dot)
        end
    end
end

return PostProcessor