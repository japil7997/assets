-- 1. 클래스 로드
local SceneManagerClass = require("SceneManager")

-- 2. 객체 생성
_G.sceneManager = SceneManagerClass.new()

-- 3. 필요한 모듈들 로드
local System = require("utils/System")
System:init()

_G.Utils = require("utils/utils")
_G.Player = require("player/player")
_G.UI = require("ui/ui")

-- 4. 씬 전환 (안전한 로드 방식)
local MapScene = require("map/MapScene")

-- [체크] 만약 MapScene이 boolean(true)이라면 파일 끝에 return이 없는 것임
if type(MapScene) == "boolean" then
    print("🚨 에러: MapScene.lua 끝에 'return MapScene'이 빠져있습니다!")
    -- 파일 끝에 return이 없어도 전역 변수로 선언되어 있다면 시도
    if _G.MapScene then 
        _G.sceneManager:changeScene(_G.MapScene) 
    end
else
    _G.sceneManager:changeScene(MapScene)
end