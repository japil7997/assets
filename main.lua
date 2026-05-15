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

-- 4. 씬 전환 (인트로부터 시작)
_G.sceneManager:changeScene(require("intro/IntroScene"))