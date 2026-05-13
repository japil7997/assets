----------------------------------------------------------------
-- TileRenderer.lua
-- OSM 도로/건물 데이터를 받아서 타일셋 스프라이트로 배경을 그린다.
-- 기존 네온 레이어 아래(bgContainer)에 붙여 사용.
--
-- 사용법 (MapScene.lua):
--   local TileRenderer = require("utils/TileRenderer")
--   ...
--   -- setupLayers() 안에서:
--   self.tileLayer = Sprite.new()
--   self.bgContainer:addChild(self.tileLayer)
--   self.tileRenderer = TileRenderer.new(self.tileLayer, self.mapW, self.mapH, OSM)
--
--   -- processMapResult() 안에서:
--   self.tileRenderer:renderFromOSM(result)
--
--   -- onEnterFrame() 안에서 물 애니메이션:
--   self.tileRenderer:update()
----------------------------------------------------------------

local TileRenderer = {}
TileRenderer.__index = TileRenderer

----------------------------------------------------------------
-- 타일 크기 (픽셀, Gideros 월드 단위)
-- OSMVector.SCALE = 450000 기준으로
-- 경주 도로 폭 약 10m → 프로젝션에서 약 4.5px
-- 타일 하나를 32px로 잡으면 실제 7m 정도 → 적당함
----------------------------------------------------------------
local TILE = 32

----------------------------------------------------------------
-- 타일셋 이미지별 프레임 좌표 (sx, sy, sw, sh) @16px 기준
-- 실제 파일 크기: Grass 176x112, Water 64x16, Hills 176x144
-- Fences 64x64, Wooden House 112x80, Tilled_Dirt 176x112
-- Doors 16x64, Roof 112x80, Walls 80x48
----------------------------------------------------------------
local TS = {
    -- Grass.png (11x7 타일)
    GRASS          = { img="grass",  sx=0,   sy=0,  sw=16, sh=16 },
    GRASS_DARK     = { img="grass",  sx=16,  sy=0,  sw=16, sh=16 },
    GRASS_LIGHT    = { img="grass",  sx=32,  sy=0,  sw=16, sh=16 },
    GRASS_TALL     = { img="grass",  sx=0,   sy=16, sw=16, sh=16 }, -- 인카운터용
    GRASS_CORNER_TL= { img="grass",  sx=48,  sy=0,  sw=16, sh=16 },
    GRASS_CORNER_TR= { img="grass",  sx=64,  sy=0,  sw=16, sh=16 },
    GRASS_CORNER_BL= { img="grass",  sx=48,  sy=16, sw=16, sh=16 },
    GRASS_CORNER_BR= { img="grass",  sx=64,  sy=16, sw=16, sh=16 },

    -- Tilled_Dirt.png → 포장도로/인도 대용
    PATH           = { img="dirt",   sx=0,   sy=0,  sw=16, sh=16 },
    PATH_H         = { img="dirt",   sx=16,  sy=0,  sw=16, sh=16 },
    PATH_V         = { img="dirt",   sx=0,   sy=16, sw=16, sh=16 },
    PATH_CENTER    = { img="dirt",   sx=32,  sy=16, sw=16, sh=16 },

    -- Water.png (4x1 타일, 애니메이션용)
    WATER_1        = { img="water",  sx=0,   sy=0,  sw=16, sh=16 },
    WATER_2        = { img="water",  sx=16,  sy=0,  sw=16, sh=16 },
    WATER_3        = { img="water",  sx=32,  sy=0,  sw=16, sh=16 },
    WATER_4        = { img="water",  sx=48,  sy=0,  sw=16, sh=16 },

    -- Hills.png → 공원/녹지
    HILL           = { img="hills",  sx=0,   sy=0,  sw=16, sh=16 },
    HILL_DARK      = { img="hills",  sx=16,  sy=0,  sw=16, sh=16 },
    HILL_LIGHT     = { img="hills",  sx=32,  sy=0,  sw=16, sh=16 },
    TREE           = { img="hills",  sx=0,   sy=16, sw=16, sh=16 },
    TREE_TOP       = { img="hills",  sx=16,  sy=16, sw=16, sh=16 },

    -- Wooden House & Roof → 건물
    ROOF_L         = { img="roof",   sx=0,   sy=0,  sw=16, sh=16 },
    ROOF_C         = { img="roof",   sx=16,  sy=0,  sw=16, sh=16 },
    ROOF_R         = { img="roof",   sx=32,  sy=0,  sw=16, sh=16 },
    WALL           = { img="walls",  sx=0,   sy=0,  sw=16, sh=16 },
    WALL_WIN       = { img="walls",  sx=16,  sy=0,  sw=16, sh=16 },
    WALL_DARK      = { img="walls",  sx=32,  sy=0,  sw=16, sh=16 },

    -- Fences.png
    FENCE_H        = { img="fences", sx=0,   sy=0,  sw=16, sh=16 },
    FENCE_V        = { img="fences", sx=16,  sy=0,  sw=16, sh=16 },
    FENCE_CORNER   = { img="fences", sx=32,  sy=0,  sw=16, sh=16 },

    -- Doors.png (1x4 세로)
    DOOR           = { img="doors",  sx=0,   sy=0,  sw=16, sh=16 },
}

----------------------------------------------------------------
-- 도로 타입 → 타일 종류 매핑
----------------------------------------------------------------
local ROAD_TILE = {
    trunk     = TS.PATH_CENTER,
    primary   = TS.PATH_CENTER,
    secondary = TS.PATH_H,
    tertiary  = TS.PATH_H,
    default   = TS.PATH,
}

----------------------------------------------------------------
-- new() : TileRenderer 인스턴스 생성
-- parent  : 타일을 붙일 Gideros Sprite
-- mapW/H  : MapScene.mapW / mapH (기본 5000, 5000)
-- OSM     : OSMVector 모듈 참조
----------------------------------------------------------------
function TileRenderer.new(parent, mapW, mapH, OSM)
    local self = setmetatable({}, TileRenderer)
    self.parent = parent
    self.mapW   = mapW
    self.mapH   = mapH
    self.OSM    = OSM
    self.imgs   = {}        -- 로드된 Texture 캐시
    self.waterTiles = {}    -- 애니메이션용 Bitmap 목록
    self.waterFrame = 1
    self.waterTimer = 0
    self:_loadTextures()
    self:_drawBaseTerrain()
    return self
end

----------------------------------------------------------------
-- 텍스처 로드 (Gideros Texture / Bitmap)
----------------------------------------------------------------
local IMG_FILES = {
    grass  = "assets/images/Tilesets/Grass.png",
    water  = "assets/images/Tilesets/Water.png",
    hills  = "assets/images/Tilesets/Hills.png",
    fences = "assets/images/Tilesets/Fences.png",
    roof   = "assets/images/Tilesets/Wooden_House_Roof_Tilset.png",
    walls  = "assets/images/Tilesets/Wooden_House_Walls_Tilset.png",
    doors  = "assets/images/Tilesets/Doors.png",
    dirt   = "assets/images/Tilesets/Tilled_Dirt.png",
    house  = "assets/images/Tilesets/Wooden House.png",
}

function TileRenderer:_loadTextures()
    for key, path in pairs(IMG_FILES) do
        local ok, tex = pcall(Texture.new, path, true) -- true = filterable
        if ok and tex then
            self.imgs[key] = tex
        else
            print("[TileRenderer] 텍스처 로드 실패: " .. path)
        end
    end
end

----------------------------------------------------------------
-- 기본 지형 (전체 맵을 잔디로 채운다)
-- 맵이 5000x5000이라 타일 전체를 다 그리면 너무 많으므로
-- 화면 2배 크기 범위만 Pixel로 채우고, 위에 Texture를 입힌다.
----------------------------------------------------------------
function TileRenderer:_drawBaseTerrain()
    -- 전체 배경: 단색 잔디색 (타일이 없을 때 폴백)
    local bg = Pixel.new(0x3a7d44, 1, self.mapW, self.mapH)
    bg:setAnchorPoint(0, 0)
    self.parent:addChild(bg)
    self.bgFill = bg
end

----------------------------------------------------------------
-- OSM 결과 받아서 타일 배치
-- MapScene:processMapResult() 에서 호출
----------------------------------------------------------------
function TileRenderer:renderFromOSM(result)
    local off = self.mapW / 2  -- 월드 좌표 오프셋

    -- 1. 도로 → 흙길 타일 스트립
    if result.roads then
        for _, road in ipairs(result.roads) do
            self:_drawRoadTiles(road, off)
        end
    end

    -- 2. 건물 → 건물 타일 블록
    if result.buildings then
        for _, b in ipairs(result.buildings) do
            self:_drawBuildingTiles(b, off)
        end
    end

    -- 3. 물 영역
    if result.waterways then
        for _, w in ipairs(result.waterways) do
            self:_drawWaterTiles(w, off)
        end
    end

    -- 4. 공원/녹지
    if result.parks then
        for _, p in ipairs(result.parks) do
            self:_drawParkTiles(p, off)
        end
    end
end

----------------------------------------------------------------
-- 도로 타일 스트립
-- road.geometry = { {lat, lon}, {lat, lon}, ... }
----------------------------------------------------------------
function TileRenderer:_drawRoadTiles(road, off)
    if not (road.geometry and #road.geometry >= 2) then return end

    local tileDef = ROAD_TILE[road.type] or ROAD_TILE.default
    local tex = self.imgs[tileDef.img]
    if not tex then return end

    -- 각 세그먼트를 따라 타일 찍기
    for i = 1, #road.geometry - 1 do
        local ax, ay = self.OSM:project(road.geometry[i].lat,   road.geometry[i].lon)
        local bx, by = self.OSM:project(road.geometry[i+1].lat, road.geometry[i+1].lon)
        ax, ay = ax + off, ay + off
        bx, by = bx + off, by + off

        local dx, dy = bx - ax, by - ay
        local len    = math.sqrt(dx*dx + dy*dy)
        local steps  = math.max(1, math.floor(len / TILE))
        local angle  = math.atan2(dy, dx)

        for s = 0, steps do
            local t  = s / steps
            local wx = ax + dx * t
            local wy = ay + dy * t
            self:_placeTile(tileDef, wx - TILE/2, wy - TILE/2, angle)
        end
    end
end

----------------------------------------------------------------
-- 건물 AABB → 지붕/벽 타일 채우기
----------------------------------------------------------------
function TileRenderer:_drawBuildingTiles(b, off)
    if not (b.geometry and #b.geometry >= 3) then return end

    -- AABB 계산
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    for _, g in ipairs(b.geometry) do
        local px, py = self.OSM:project(g.lat, g.lon)
        px, py = px + off, py + off
        if px < minX then minX = px end
        if py < minY then minY = py end
        if px > maxX then maxX = px end
        if py > maxY then maxY = py end
    end

    local w = maxX - minX
    local h = maxY - minY
    if w < TILE or h < TILE then return end -- 너무 작은 건물 스킵

    -- 지붕 한 줄 (상단)
    local cols = math.floor(w / TILE)
    for c = 0, cols - 1 do
        local tx = minX + c * TILE
        if c == 0 then
            self:_placeTile(TS.ROOF_L, tx, minY)
        elseif c == cols - 1 then
            self:_placeTile(TS.ROOF_R, tx, minY)
        else
            self:_placeTile(TS.ROOF_C, tx, minY)
        end
    end

    -- 벽 채우기 (지붕 아래)
    local rows = math.floor((h - TILE) / TILE)
    for r = 0, rows - 1 do
        for c = 0, cols - 1 do
            local tx = minX + c * TILE
            local ty = minY + TILE + r * TILE
            -- 가운데 열에 가끔 창문
            if c > 0 and c < cols-1 and r == 0 and (c % 2 == 1) then
                self:_placeTile(TS.WALL_WIN, tx, ty)
            else
                self:_placeTile(TS.WALL, tx, ty)
            end
        end
    end

    -- 문 (하단 중앙)
    local doorX = minX + math.floor(cols / 2) * TILE
    local doorY = minY + h - TILE
    self:_placeTile(TS.DOOR, doorX, doorY)
end

----------------------------------------------------------------
-- 물 타일 (애니메이션 대상으로 목록에 추가)
----------------------------------------------------------------
function TileRenderer:_drawWaterTiles(w, off)
    if not (w.geometry and #w.geometry >= 2) then return end

    local WATER_FRAMES = { TS.WATER_1, TS.WATER_2, TS.WATER_3, TS.WATER_4 }

    for i = 1, #w.geometry - 1 do
        local ax, ay = self.OSM:project(w.geometry[i].lat,   w.geometry[i].lon)
        local bx, by = self.OSM:project(w.geometry[i+1].lat, w.geometry[i+1].lon)
        ax, ay = ax + off, ay + off
        bx, by = bx + off, by + off
        local dx, dy = bx - ax, by - ay
        local steps  = math.max(1, math.floor(math.sqrt(dx*dx+dy*dy) / TILE))

        for s = 0, steps do
            local t  = s / steps
            local wx = ax + dx * t - TILE/2
            local wy = ay + dy * t - TILE/2

            -- 물 너비 채우기 (3타일)
            for row = -1, 1 do
                local bmp = self:_placeTile(WATER_FRAMES[1], wx, wy + row * TILE)
                if bmp then
                    table.insert(self.waterTiles, {
                        bmp     = bmp,
                        frames  = WATER_FRAMES,
                        phase   = math.random(1, 4),  -- 프레임 오프셋 (랜덤)
                    })
                end
            end
        end
    end
end

----------------------------------------------------------------
-- 공원 타일 (AABB 채우기)
----------------------------------------------------------------
function TileRenderer:_drawParkTiles(p, off)
    if not (p.lat and p.lon) then return end
    local px, py = self.OSM:project(p.lat, p.lon)
    px, py = px + off, py + off

    local radius = (p.radius or 100)
    local r = math.floor(radius / TILE)
    for dy = -r, r do
        for dx = -r, r do
            if dx*dx + dy*dy <= r*r then
                local tx = px + dx * TILE
                local ty = py + dy * TILE
                -- 가장자리는 나무, 안쪽은 언덕잔디
                local dist = math.sqrt(dx*dx + dy*dy)
                if dist > r * 0.7 then
                    self:_placeTile(TS.TREE, tx, ty)
                else
                    self:_placeTile(TS.HILL, tx, ty)
                end
            end
        end
    end
end

----------------------------------------------------------------
-- 타일 하나 배치 → Bitmap 반환
-- tileDef: TS 테이블의 엔트리 {img, sx, sy, sw, sh}
-- x, y   : 월드 좌표 (좌상단 기준)
-- angle  : (옵션) 도로 회전용 라디안
----------------------------------------------------------------
function TileRenderer:_placeTile(tileDef, x, y, angle)
    local tex = tileDef and self.imgs[tileDef.img]
    if not tex then
        -- 폴백: 단색 Pixel
        local fallback = Pixel.new(0x2d5a1b, 0.6, TILE, TILE)
        fallback:setAnchorPoint(0, 0)
        fallback:setPosition(x, y)
        self.parent:addChild(fallback)
        return fallback
    end

    -- TextureRegion으로 타일셋 일부 잘라내기
    local region = TextureRegion.new(tex,
        tileDef.sx, tileDef.sy,
        tileDef.sw, tileDef.sh)

    local bmp = Bitmap.new(region)

    -- 16px 원본 → TILE px (기본 32px = 2배)
    local sc = TILE / 16
    bmp:setScale(sc, sc)
    bmp:setAnchorPoint(0, 0)
    bmp:setPosition(x, y)

    if angle and angle ~= 0 then
        bmp:setAnchorPoint(0.5, 0.5)
        bmp:setPosition(x + TILE/2, y + TILE/2)
        bmp:setRotation(math.deg(angle))
    end

    self.parent:addChild(bmp)
    return bmp
end

----------------------------------------------------------------
-- update() : onEnterFrame에서 호출 → 물 애니메이션
----------------------------------------------------------------
function TileRenderer:update()
    self.waterTimer = self.waterTimer + 1
    if self.waterTimer < 18 then return end  -- ~3 fps
    self.waterTimer = 0
    self.waterFrame = (self.waterFrame % 4) + 1

    for _, entry in ipairs(self.waterTiles) do
        local frameIdx = ((self.waterFrame + entry.phase - 1) % 4) + 1
        local tileDef  = entry.frames[frameIdx]
        local tex      = self.imgs[tileDef.img]
        if tex then
            local region = TextureRegion.new(tex,
                tileDef.sx, tileDef.sy,
                tileDef.sw, tileDef.sh)
            entry.bmp:setTextureRegion(region)
        end
    end
end

return TileRenderer