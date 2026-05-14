local IntroScene = Core.class(Sprite)
local Font = require("utils/Font")

function IntroScene:init(data)
    print("IntroScene: 시작")
    
    -- 1. 배경 (검정색)
    local bg = Pixel.new(0x000000, 1, _G.screenW, _G.screenH)
    self:addChild(bg)

    -- 타이틀: 큰 폰트(72) 사용
    local titleField = TextField.new(Font:get(72), "령잡이")
    titleField:setTextColor(0xFFFFFF)
    titleField:setPosition(_G.screenW/2 - 100, _G.screenH * 0.3)
    titleField:setScale(1.2) -- 72px x 1.2 = 약 86px 크기
    self:addChild(titleField)

    -- 서브타이틀: 28px 사용
    local subField = TextField.new(Font:get(28), "잊힌 신수를 찾아서")
    subField:setTextColor(0xAAAAAA)
    subField:setPosition(_G.screenW/2 - 95, _G.screenH * 0.38)
    self:addChild(subField)

    -- 시작 안내: 24px 사용
    self.msg = TextField.new(Font:get(24), "화면을 터치하거나 A버튼을 누르세요")
    self.msg:setTextColor(0xFFFFFF)
    self.msg:setPosition(_G.screenW/2 - 145, _G.screenH * 0.75)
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