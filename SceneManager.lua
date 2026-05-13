local SceneManager = Core.class()

function SceneManager:init()
    -- 객체 내부에서 현재 씬을 관리하도록 합니다.
    self.currentScene = nil
end

function SceneManager:changeScene(sceneModule, data)
    -- 1. 기존 씬 정리
    if self.currentScene then
        if self.currentScene.destroy then 
            self.currentScene:destroy() 
        end
        stage:removeChild(self.currentScene)
        self.currentScene = nil 
    end
    
    -- 2. 새 씬 생성
    local success, result = pcall(function()
        -- sceneModule 자체가 클래스이므로 .new()를 호출
        return sceneModule.new(data)
    end)

    if success then
        self.currentScene = result
        stage:addChild(self.currentScene)
        print("✅ 씬 전환 성공")
    else
        -- 여기서 발생한 에러 메시지가 아까 보신 "attempt to index..." 입니다.
        print("🚨 !!! 씬 생성 에러: " .. tostring(result))
    end
end

-- [참고] 개별 씬에서 ENTER_FRAME을 쓰면 이 전역 루프는 없어도 되지만, 
-- 공통 관리를 위해 남겨두신다면 self.currentScene을 참조하게 수정했습니다.
stage:addEventListener(Event.ENTER_FRAME, function()
    -- 여기서 SceneManager 인스턴스를 통해 접근해야 함 (보통 전역 sceneManager 사용)
    if _G.sceneManager and _G.sceneManager.currentScene and _G.sceneManager.currentScene.update then
        _G.sceneManager.currentScene:update()
    end
end)

return SceneManager