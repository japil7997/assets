local MapManager = {}

function MapManager.init(scene)
    scene.buildingsData = {}
    scene.holograms = {}
    scene.isUpdating = false
    scene.isMapLoaded = false
end

-- 레이어 초기화
function MapManager.clearLayers(scene)
    while scene.roadLayer:getNumChildren() > 0 do scene.roadLayer:removeChildAt(1) end
    while scene.buildingLayer:getNumChildren() > 0 do scene.buildingLayer:removeChildAt(1) end
    
    if scene.holograms then
        for _, h in ipairs(scene.holograms) do
            if h.view and h.view:getParent() then h.view:getParent():removeChild(h.view) end
        end
        scene.holograms = {}
    end
    scene.buildingsData = {}
end

-- 지도 데이터 프로세싱
function MapManager.processMapResult(scene, result, OSM, Renderer)
    MapManager.clearLayers(scene)

    if result.roads then
        for _, road in ipairs(result.roads) do 
            Renderer.drawNeonRoad(scene.roadLayer, road, scene.mapW, OSM) 
        end
    end
    
    if result.buildings then
        local colors = Renderer.BUILDING_COLORS
        for i, b in ipairs(result.buildings) do 
            local color = colors[((i-1) % #colors) + 1]
            local points = Renderer.drawNeonBuilding(scene.buildingLayer, b, color, scene.mapW, OSM)
            if points then table.insert(scene.buildingsData, points) end
        end
    end
    
    scene.isMapLoaded = true
    scene.isUpdating = false
end

return MapManager