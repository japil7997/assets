local StorySystem = Core.class()

function StorySystem:init(seed)
    self.seed = seed
    self.currentChapterOrder = 1
    self.completedChapterOrder = 0
end

function StorySystem:getCurrentChapter()
    for _, chapter in ipairs(self.seed.storyChapters) do
        if chapter.order == self.currentChapterOrder then
            return chapter
        end
    end
    return nil
end

function StorySystem:getStage()
    return self.currentChapterOrder
end

function StorySystem:isCurrentPlace(placeCode)
    local chapter = self:getCurrentChapter()
    return chapter and chapter.placeCode == placeCode
end

function StorySystem:completeCurrentChapter()
    local chapter = self:getCurrentChapter()
    if not chapter then return nil end

    self.completedChapterOrder = math.max(self.completedChapterOrder, chapter.order)
    self.currentChapterOrder = chapter.order + 1
    return chapter
end

function StorySystem:getStatusText()
    local chapter = self:getCurrentChapter()
    if not chapter then
        return "경주 스토리 완료"
    end
    return string.format("%d장 %s", chapter.order, chapter.title)
end

return StorySystem
