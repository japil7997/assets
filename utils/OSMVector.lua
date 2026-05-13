local OSMVector = {}
local Database = require("data/Database")
Database:init()

OSMVector.SCALE = 450000

--------------------------------------------------
-- 🔥 기준 좌표 (한 번만 설정)
--------------------------------------------------
function OSMVector:setReference(lat, lon)
    self.REF_LAT = lat
    self.REF_LON = lon
end

--------------------------------------------------
-- 🔥 URL 인코딩
--------------------------------------------------
local function urlencode(str)
    return str:gsub("([^%w%.%-%_%~])", function(c)
        return string.format("%%%02X", string.byte(c))
    end)
end

--------------------------------------------------
-- 🔥 타일 캐시 키
--------------------------------------------------
local function getTileKey(lat, lon)
    local tileX = math.floor(lat * 100)
    local tileY = math.floor(lon * 100)
    return "tile_" .. tileX .. "_" .. tileY
end

--------------------------------------------------
-- 🔥 서버 (백업 포함)
--------------------------------------------------
local SERVERS = {
    "http://overpass-api.de/api/interpreter",
    "http://overpass.kumi.systems/api/interpreter"
}

--------------------------------------------------
-- 🔥 메인 fetch
--------------------------------------------------
function OSMVector:fetchAll(lat, lon, range, callback)
    local cache_key = getTileKey(lat, lon)

    -- ✅ 캐시 먼저
    local cached = Database:load(cache_key)
    if cached and cached.roads then
        print("💾 캐시 로드:", cache_key)
        callback(cached)
        return
    end

    local bbox = string.format("%.6f,%.6f,%.6f,%.6f",
        lat-range, lon-range, lat+range, lon+range)

    local query = "[out:json][timeout:25];("
        .. 'way(' .. bbox .. ')["highway"];'
        .. 'way(' .. bbox .. ')["building"];'
        .. ");out geom;"

    local encoded = urlencode(query)

    --------------------------------------------------
    -- 🔥 서버 순차 시도
    --------------------------------------------------
    local index = 1

    local function tryNext()
        if index > #SERVERS then
            print("❌ 모든 서버 실패")
            callback(nil)
            return
        end

        local url = SERVERS[index] .. "?data=" .. encoded
        print("🌐 요청:", url)

        local loader = UrlLoader.new(url)

        loader:addEventListener(Event.COMPLETE, function(e)
            local json = require("json")

            local ok, data = pcall(json.decode, e.data)
            if not ok or not data or not data.elements then
                print("⚠️ JSON 실패 → 다음 서버")
                index = index + 1
                tryNext()
                return
            end

            local result = {
                roads = {},
                buildings = {}
            }

            for _, el in ipairs(data.elements) do
                local tags = el.tags or {}

                if tags.highway and el.geometry then
                    table.insert(result.roads, {
                        geometry = el.geometry,
                        type = tags.highway
                    })

                elseif tags.building and el.geometry then
                    table.insert(result.buildings, {
                        geometry = el.geometry
                    })
                end
            end

            print("✅ 로드 성공:",
                "roads:", #result.roads,
                "buildings:", #result.buildings
            )

            Database:save(cache_key, result)
            callback(result)
        end)

        loader:addEventListener(Event.ERROR, function()
            print("❗ 서버 실패 → 다음")
            index = index + 1
            tryNext()
        end)
    end

    tryNext()
end

--------------------------------------------------
-- 🔥 좌표 → 화면
--------------------------------------------------
function OSMVector:project(lat, lon)
    local x = (lon - self.REF_LON) * self.SCALE
    local y = (self.REF_LAT - lat) * self.SCALE
    return x, y
end

--------------------------------------------------
-- 🔥 화면 → 좌표
--------------------------------------------------
function OSMVector:unproject(dx, dy)
    local dLon = dx / self.SCALE
    local dLat = -(dy / self.SCALE)
    return dLat, dLon
end

return OSMVector