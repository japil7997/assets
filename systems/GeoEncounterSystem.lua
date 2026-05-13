local GeoEncounterSystem = Core.class()

local function degToRad(value)
    return value * math.pi / 180
end

local function contains(list, value)
    if not list then return false end
    for _, item in ipairs(list) do
        if item == value then return true end
    end
    return false
end

function GeoEncounterSystem:init(seed)
    self.seed = seed
    self.lastEncounterAt = 0
    self.cooldownSeconds = 14
    self.resolvedCooldownSeconds = 24
    self.lastResolvedAt = 0
    self.lastResolvedPlaceCode = nil
    self.activeEncounter = nil
    self.captureBonusByCategory = 0.10
end

function GeoEncounterSystem:distanceMeters(lat1, lon1, lat2, lon2)
    local radius = 6371000
    local dLat = degToRad(lat2 - lat1)
    local dLon = degToRad(lon2 - lon1)
    local a = math.sin(dLat / 2) * math.sin(dLat / 2)
        + math.cos(degToRad(lat1)) * math.cos(degToRad(lat2))
        * math.sin(dLon / 2) * math.sin(dLon / 2)
    local c = 2 * math.asin(math.min(1, math.sqrt(a)))
    return radius * c
end

function GeoEncounterSystem:getNearestPlace(lat, lon)
    local bestPlace = nil
    local bestDistance = nil

    for _, place in ipairs(self.seed.places) do
        local distance = self:distanceMeters(lat, lon, place.lat, place.lon)
        if not bestDistance or distance < bestDistance then
            bestPlace = place
            bestDistance = distance
        end
    end

    return bestPlace, bestDistance
end

function GeoEncounterSystem:getCandidates(place, storyStage)
    local candidates = {}
    if not place then return candidates end

    for _, monster in ipairs(self.seed.monsters) do
        if contains(monster.categories, place.category) then
            local weight = self:getRarityWeight(monster.rarity)
            if monster.rarity == "guardian" and storyStage < 5 then
                weight = 0
            end
            if weight > 0 then
                table.insert(candidates, { monster = monster, weight = weight })
            end
        end
    end

    return candidates
end

function GeoEncounterSystem:getRarityWeight(rarity)
    if rarity == "common" then return 55 end
    if rarity == "uncommon" then return 28 end
    if rarity == "rare" then return 12 end
    if rarity == "epic" then return 4 end
    if rarity == "guardian" then return 1 end
    return 10
end

function GeoEncounterSystem:pickWeighted(candidates)
    local total = 0
    for _, candidate in ipairs(candidates) do
        total = total + candidate.weight
    end
    if total <= 0 then return nil end

    local roll = math.random() * total
    local cursor = 0
    for _, candidate in ipairs(candidates) do
        cursor = cursor + candidate.weight
        if roll <= cursor then
            return candidate.monster
        end
    end

    return candidates[#candidates].monster
end

function GeoEncounterSystem:tryEncounter(lat, lon, storyStage)
    local now = os.time()
    if self.activeEncounter then return self.activeEncounter end
    if now - self.lastEncounterAt < self.cooldownSeconds then return nil end

    local place, distance = self:getNearestPlace(lat, lon)
    if not place or distance > (place.radius or 120) then return nil end
    if self.lastResolvedPlaceCode == place.code and now - self.lastResolvedAt < self.resolvedCooldownSeconds then
        return nil
    end

    local candidates = self:getCandidates(place, storyStage or 1)
    local monster = self:pickWeighted(candidates)
    if not monster then return nil end

    self.lastEncounterAt = now
    self.activeEncounter = {
        monster = monster,
        stats = self.seed.monsterStats and self.seed.monsterStats[monster.code] or nil,
        place = place,
        distance = distance,
        appearedAt = now
    }
    return self.activeEncounter
end

function GeoEncounterSystem:captureActive(extraBonus)
    if not self.activeEncounter then
        return false, nil, "no_encounter"
    end

    local encounter = self.activeEncounter
    local chance = encounter.monster.captureRate or 0.35
    if contains(encounter.monster.categories, encounter.place.category) then
        chance = chance + self.captureBonusByCategory
    end
    chance = chance + (extraBonus or 0)
    if chance > 0.95 then chance = 0.95 end

    local success = math.random() < chance
    if success then
        self.activeEncounter = nil
        self.lastResolvedAt = os.time()
        self.lastResolvedPlaceCode = encounter.place and encounter.place.code or nil
        return true, encounter, "captured"
    end

    if encounter.monster.rarity == "guardian" then
        return false, encounter, "guardian_waits"
    end

    local fleeChance = 0.18
    if encounter.monster.rarity == "rare" then fleeChance = 0.12 end
    if encounter.monster.rarity == "epic" then fleeChance = 0.08 end
    if math.random() < fleeChance then
        self.activeEncounter = nil
        self.lastResolvedAt = os.time()
        self.lastResolvedPlaceCode = encounter.place and encounter.place.code or nil
        return false, encounter, "escaped"
    end

    return false, encounter, "broke_free"
end

function GeoEncounterSystem:clear()
    local encounter = self.activeEncounter
    self.activeEncounter = nil
    self.lastEncounterAt = os.time()
    if encounter and encounter.place then
        self.lastResolvedAt = self.lastEncounterAt
        self.lastResolvedPlaceCode = encounter.place.code
    end
end

return GeoEncounterSystem
