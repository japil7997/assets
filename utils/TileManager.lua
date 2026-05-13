local TileManager = {}

TileManager.tiles = {}
TileManager.radius = 1
TileManager.TILE_SIZE = 0.01

function TileManager:init(OSM, renderer, parent)
    self.OSM = OSM
    self.renderer = renderer
    self.parent = parent
end

function TileManager:getTile(lat, lon)
    return math.floor(lat / self.TILE_SIZE),
           math.floor(lon / self.TILE_SIZE)
end

function TileManager:update(lat, lon)
    local cx, cy = self:getTile(lat, lon)
    local needed = {}

    for dx = -self.radius, self.radius do
        for dy = -self.radius, self.radius do
            local tx = cx + dx
            local ty = cy + dy
            local key = tx.."_"..ty
            needed[key] = true

            if not self.tiles[key] then
                self:loadTile(tx, ty)
            end
        end
    end

    for key, tile in pairs(self.tiles) do
        if not needed[key] then
            self:unloadTile(key)
        end
    end
end

function TileManager:loadTile(tx, ty)
    local key = tx.."_"..ty

    local lat = tx * self.TILE_SIZE
    local lon = ty * self.TILE_SIZE

    self.OSM:fetchAll(lat, lon, self.TILE_SIZE, function(data)
        if not data then return end

        local container = Sprite.new()
        self.parent:addChild(container)

        for _, road in ipairs(data.roads or {}) do
            self.renderer.drawNeonRoad(container, road, 5000, self.OSM)
        end

        for _, b in ipairs(data.buildings or {}) do
            self.renderer.drawNeonBuilding(container, b, 0x00ffff, 5000, self.OSM)
        end

        self.tiles[key] = { container = container }
    end)
end

function TileManager:unloadTile(key)
    local tile = self.tiles[key]
    if tile then
        if tile.container and tile.container:getParent() then
            tile.container:getParent():removeChild(tile.container)
        end
        self.tiles[key] = nil
    end
end

return TileManager