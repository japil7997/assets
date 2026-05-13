-- 한글 폰트 관리 모듈
local Font = {}

-- 기본 폰트 사이즈
Font.SIZE_SMALL = 14
Font.SIZE_NORMAL = 18
Font.SIZE_LARGE = 24
Font.SIZE_TITLE = 32

-- 캐시 (사이즈별로 한 번만 로드)
Font._cache = {}

function Font:get(size)
    size = size or self.SIZE_NORMAL
    if self._cache[size] then
        return self._cache[size]
    end

    local ok, font = pcall(TTFont.new, "assets/fonts/NanumGothic-Bold.ttf", size, "", true)
    if ok and font then
        self._cache[size] = font
        return font
    end

    -- fallback: 폰트 파일 없을 때 nil 반환 (시스템 기본 폰트 사용)
    print("⚠️ [Font] 한글 폰트 로드 실패 (size=" .. size .. ")")
    return nil
end

-- 편의 함수: 바로 TextField 생성
function Font:newText(text, size, color)
    size = size or self.SIZE_NORMAL
    local font = self:get(size)
    local field = TextField.new(font, text or "")
    if color then field:setTextColor(color) end
    return field
end

return Font
