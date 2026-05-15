local Utils = {}

-- 이미지 크기를 강제로 맞추어 생성하는 함수
function Utils.createFixedSizeBitmap(path, w, h)
    if not path then
        print("경고: 이미지 경로가 nil입니다.")
        return Pixel.new(0xff00ff, 1, w, h) -- 마젠타 박스로 표시
    end

    local success, tex = pcall(Texture.new, path)
    if not success then
        -- 이미지가 없을 경우를 대비한 녹색 박스 반환 (에러 방지)
        print("경고: 이미지를 찾을 수 없음 -> " .. tostring(path))
        local pixel = Pixel.new(0x00ff00, 1, w, h)
        return pixel
    end
    
    local bmp = Bitmap.new(tex)
    local sw = w / bmp:getWidth()
    local sh = h / bmp:getHeight()
    bmp:setScale(sw, sh)
    return bmp
end

return Utils