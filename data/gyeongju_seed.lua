local GyeongjuSeed = {}

GyeongjuSeed.region = {
    id = 1,
    code = "gyeongju",
    name = "경주",
    theme = "신라, 별, 왕릉, 불국토",
    centerLat = 35.8342,
    centerLon = 129.2140,
    description = "천년 왕국의 기억과 별빛이 겹쳐진 첫 번째 조사 지역."
}

GyeongjuSeed.places = {
    { id = 1, code = "cheomseongdae", name = "첨성대", category = "observatory", lat = 35.8347, lon = 129.2187, radius = 180, description = "별의 기록이 사라진 사건의 중심지." },
    { id = 2, code = "daereungwon", name = "대릉원", category = "heritage", lat = 35.8379, lon = 129.2105, radius = 240, description = "왕릉의 그림자가 낮게 숨 쉬는 고분군." },
    { id = 3, code = "donggung_wolji", name = "동궁과 월지", category = "heritage", lat = 35.8346, lon = 129.2266, radius = 220, description = "달빛과 물결이 별 조각을 비추는 연못." },
    { id = 4, code = "bungeuksa", name = "불국사", category = "temple", lat = 35.7900, lon = 129.3320, radius = 260, description = "돌계단과 종소리에 불심 몬스터가 모인다." },
    { id = 5, code = "seokguram", name = "석굴암", category = "temple", lat = 35.7940, lon = 129.3493, radius = 220, description = "새벽빛이 가장 먼저 닿는 산중 석굴." },
    { id = 19, code = "gyeongju_station_old", name = "옛 경주역", category = "station", lat = 35.8429, lon = 129.2175, radius = 180, description = "조사단의 첫 호출이 시작되는 거점." }
}

-- 4대 핵심 속성 정의
GyeongjuSeed.monsterTypes = {
    { code = "memory", name = "기억", color = 0xB8A0F0, description = "잊힌 기록과 장소의 감정을 읽는 타입. [어둠]에게 강함." },
    { code = "spirit", name = "영혼", color = 0x58A8F0, description = "강렬한 생명 에너지와 울림을 다루는 타입. [기억]에게 강함." },
    { code = "dark", name = "어둠", color = 0x705898, description = "단단한 침묵과 그림자의 힘을 다루는 타입. [영혼]에게 강함." },
    { code = "holy", name = "신성", color = 0xFFE66D, description = "전설적인 별빛의 힘을 다루는 희귀 타입." }
}

GyeongjuSeed.monsters = {
    { id = 1, code = "cheomseongmong", name = "첨성몽", rarity = "guardian", captureRate = 0.1, categories = {"observatory"}, description = "별자리를 꿈꾸는 수호 신수.", sprite_path = "assets/images/monsters/cheomseongmong.png" },
    { id = 2, code = "neungdori", name = "능돌이", rarity = "common", captureRate = 0.6, categories = {"heritage"}, description = "왕릉의 돌에서 태어난 몬스터.", sprite_path = "assets/images/monsters/neungdori.png" },
    { id = 3, code = "wolbitgae", name = "월빛개", rarity = "uncommon", captureRate = 0.4, categories = {"heritage"}, description = "달빛을 따라 걷는 빛짐승.", sprite_path = "assets/images/monsters/wolbitgae.png" },
    { id = 15, code = "seokgulbit", name = "석굴빛", rarity = "epic", captureRate = 0.15, categories = {"temple"}, description = "석굴암의 새벽빛 조각.", sprite_path = "assets/images/monsters/seokgulbit.png" },
    { id = 19, code = "yeokmari", name = "역마리", rarity = "starter", captureRate = 1.0, categories = {"station"}, description = "당신의 첫 번째 파트너.", sprite_path = "assets/images/monsters/yeokmari.png" }
}

GyeongjuSeed.monsterStats = {
    cheomseongmong = { element = "holy", hp = 60, attack = 25, defense = 25, spirit = 35, speed = 15 },
    neungdori = { element = "dark", hp = 35, attack = 12, defense = 22, spirit = 10, speed = 8 },
    wolbitgae = { element = "spirit", hp = 28, attack = 18, defense = 12, spirit = 20, speed = 25 },
    seokgulbit = { element = "spirit", hp = 45, attack = 15, defense = 22, spirit = 32, speed = 12 },
    yeokmari = { element = "memory", hp = 30, attack = 15, defense = 14, spirit = 16, speed = 20 }
}

GyeongjuSeed.monsterSkills = {
    { code = "kick", name = "발차기", element = "dark", power = 40, accuracy = 1.0, description = "단단한 발로 가격한다." },
    { code = "light_dash", name = "빛의 돌진", element = "spirit", power = 50, accuracy = 0.95, description = "빠르게 돌진하여 부딪힌다." },
    { code = "memory_trace", name = "기억의 잔상", element = "memory", power = 45, accuracy = 1.0, description = "기억의 파편으로 공격한다." },
    { code = "starlight", name = "성광", element = "holy", power = 80, accuracy = 0.9, description = "눈부신 별빛을 쏟아낸다." }
}

GyeongjuSeed.monsterSkillsets = {
    yeokmari = {"memory_trace", "kick"},
    neungdori = {"kick"},
    wolbitgae = {"light_dash", "memory_trace"},
    seokgulbit = {"starlight", "light_dash"},
    cheomseongmong = {"starlight", "memory_trace"}
}

GyeongjuSeed.storyChapters = {
    { id = 1, key = "prologue", order = 1, title = "옛 역의 호출", placeCode = "gyeongju_station_old", monsterCode = "yeokmari", synopsis = "역장님을 만나 조각난 모람과 역마리에 대한 이야기를 듣는다." }
}

GyeongjuSeed.npcs = {
    { 
        code = "station_master", 
        name = "역장님", 
        lat = 35.8429, lon = 129.2175, 
        greeting = "어서 오게. 자네가 본부에서 보낸 조사원인가?",
        dialogue = {
            "이곳 옛 경주역은 이제 별빛을 잃은 자들의 쉼터가 되었지.",
            "사라진 별의 조각을 찾으려면 이 '역마리'와 함께하게나.",
            "자, 이제 조사를 시작해보게."
        }
    },
    { 
        code = "researcher_miru", 
        name = "미루 연구원", 
        lat = 35.8379, lon = 129.2105, 
        greeting = "아, 조사원님! 마침 잘 오셨어요.",
        dialogue = {
            "대릉원의 고분들 사이에서 이상한 에너지가 감지되고 있어요.",
            "능돌이들이 평소보다 사나워진 것 같은데, 조사가 필요합니다."
        }
    },
    { 
        code = "byeol_i", 
        name = "별이", 
        lat = 35.8347, lon = 129.2187, 
        greeting = "안녕! 넌 별을 찾으러 온 거야?",
        dialogue = {
            "첨성대 꼭대기에서 아주 반짝이는 걸 봤어.",
            "하지만 무서운 가디언이 지키고 있어서 가까이 갈 수 없었어."
        }
    }
}

return GyeongjuSeed
