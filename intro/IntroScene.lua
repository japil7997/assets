local IntroScene = Core.class(Sprite)
local Font = require("utils/Font")

function IntroScene:init(data)
    print("IntroScene: 시작")
    
    -- 1. 배경 (검정색)
    local bg = Pixel.new(0x000000, 1, _G.screenW, _G.screenH)
    self:addChild(bg)

    -- 2. 타이틀 텍스트
    self.title = TextField.new(Font:get(32), "령잡이")
    self.title:setScale(2.5)
    self.title:setTextColor(0xFFE66D)
    self.title:setPosition(_G.screenW/2 - self.title:getWidth()/2, _G.screenH/3)
    self:addChild(self.title)

    local subtitle = TextField.new(Font:get(14), "잊힌 신수를 찾아서")
    subtitle:setScale(2)
    subtitle:setTextColor(0xB8A0F0)
    subtitle:setPosition(_G.screenW/2 - subtitle:getWidth()/2, _G.screenH/3 + 80)
    self:addChild(subtitle)

    -- 3. 시작 안내
    self.msg = TextField.new(Font:get(16), "- 터치하여 시작 -")
    self.msg:setScale(2)
    self.msg:setTextColor(0xaaaaaa)
    self.msg:setPosition(_G.screenW/2 - self.msg:getWidth()/2, _G.screenH * 0.7)
    self:addChild(self.msg)

    -- 터치 이벤트 (가상 함수처럼 작동)
    self:addEventListener(Event.MOUSE_DOWN, self.onStart, self)
end

function IntroScene:onStart(e)
    print("메인 게임(MapScene)으로 이동!")
    -- 씬 매니저를 통해 다음 화면으로 전환
    _G.sceneManager:changeScene(require("map/MapScene"))
end

function IntroScene:update()
    -- 타이틀이 살짝 깜빡이는 효과 (간단한 연출)
    local alpha = math.sin(os.clock() * 5) * 0.5 + 0.5
    self.msg:setAlpha(alpha)
end

function IntroScene:destroy()
    -- 이벤트 리스너 제거 등 메모리 정리
    self:removeEventListener(Event.MOUSE_DOWN, self.onStart, self)
end

return IntroScene