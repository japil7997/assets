local BattleScene = Core.class(Sprite)

function BattleScene:init(data)
    local BattleSystem = require("battle")
    self.battle = BattleSystem.new(nil)
    self:addChild(self.battle.container)
    
    self.battle:start("ian.png", "player_back.png")
    self:addEventListener(Event.ENTER_FRAME, self.onEnterFrame, self)
end

function BattleScene:onEnterFrame()
    self.battle:update()
    -- B 버튼 누르면 다시 맵으로!
    if self.activeKeys["jump"] then
        SceneManager:changeScene(require("map/MapScene"))
    end
end

return BattleScene