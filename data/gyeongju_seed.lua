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
    { id = 6, code = "hwangridan", name = "황리단길", category = "market", lat = 35.8370, lon = 129.2098, radius = 200, description = "오래된 담장과 새 가게의 기운이 섞인 거리." },
    { id = 7, code = "woljeonggyo", name = "월정교", category = "heritage", lat = 35.8293, lon = 129.2176, radius = 160, description = "밤마다 다리 밑으로 달빛 몬스터가 지난다." },
    { id = 8, code = "gyeongju_museum", name = "국립경주박물관", category = "museum", lat = 35.8294, lon = 129.2286, radius = 200, description = "금관과 오래된 기록의 기억형 몬스터가 깃든다." },
    { id = 9, code = "bunhwangsa", name = "분황사", category = "temple", lat = 35.8408, lon = 129.2344, radius = 160, description = "벽돌탑 주변에서 작은 돌결 몬스터가 맴돈다." },
    { id = 10, code = "hwangnyongsa", name = "황룡사지", category = "heritage", lat = 35.8386, lon = 129.2335, radius = 220, description = "사라진 거대 탑의 울림이 남은 터." },
    { id = 11, code = "bomun_lake", name = "보문호", category = "nature", lat = 35.8486, lon = 129.2819, radius = 300, description = "호수의 물결과 벚꽃 숨결이 교차한다." },
    { id = 12, code = "gyeongju_world_area", name = "보문관광단지", category = "market", lat = 35.8388, lon = 129.2820, radius = 260, description = "관광객의 활기가 장터형 몬스터를 부른다." },
    { id = 13, code = "namsan", name = "경주 남산", category = "nature", lat = 35.7896, lon = 129.2229, radius = 420, description = "숲길과 바위 불상이 숨은령의 둥지다." },
    { id = 14, code = "poseokjeong", name = "포석정", category = "heritage", lat = 35.8097, lon = 129.2117, radius = 160, description = "물길 위로 오래된 노래가 흐른다." },
    { id = 15, code = "oreung", name = "오릉", category = "heritage", lat = 35.8177, lon = 129.2080, radius = 200, description = "건국 설화의 기운이 잠든 왕릉." },
    { id = 16, code = "yangdong", name = "양동마을", category = "heritage", lat = 36.0024, lon = 129.2539, radius = 300, description = "한옥 처마 아래 기억형 몬스터가 숨어 있다." },
    { id = 17, code = "gampo_port", name = "감포항", category = "coast", lat = 35.8062, lon = 129.5014, radius = 260, description = "경주의 바다와 만나는 물결 몬스터 구역." },
    { id = 18, code = "munmu_tomb", name = "문무대왕릉", category = "coast", lat = 35.7360, lon = 129.4849, radius = 220, description = "바다를 지키는 왕의 전설이 남은 곳." },
    { id = 19, code = "gyeongju_station_old", name = "옛 경주역", category = "station", lat = 35.8429, lon = 129.2175, radius = 180, description = "조사단의 첫 호출이 시작되는 거점." },
    { id = 20, code = "gyochon", name = "교촌마을", category = "heritage", lat = 35.8299, lon = 129.2155, radius = 180, description = "한옥과 골목의 기억이 머무는 마을." }
}

GyeongjuSeed.monsters = {
    { id = 1, code = "cheomseongmong", name = "첨성몽", type = "별빛", rarity = "guardian", captureRate = 0.08, categories = {"observatory"}, description = "첨성대 꼭대기에서 별자리를 꿈꾸는 경주의 대표 숨은령.", temperament = "조용하지만 호기심이 많다.", sprite_path = "assets/images/monsters/cheomseongmong.png" },
    { id = 2, code = "neungdori", name = "능돌이", type = "돌결", rarity = "common", captureRate = 0.65, categories = {"heritage"}, description = "왕릉 둘레의 작은 돌에서 태어난 둥근 몬스터.", temperament = "느긋하고 잘 굴러다닌다." },
    { id = 3, code = "wolbitgae", name = "월빛개", type = "물결", rarity = "uncommon", captureRate = 0.45, categories = {"heritage", "nature"}, description = "월지 수면에 비친 달빛을 따라 걷는 작은 빛짐승.", temperament = "밤 산책을 좋아한다." },
    { id = 4, code = "tapssak", name = "탑싹", type = "돌결", rarity = "common", captureRate = 0.62, categories = {"temple", "heritage"}, description = "석탑 틈에서 싹처럼 돋아나는 돌결 몬스터.", temperament = "높은 곳을 보면 들뜬다." },
    { id = 5, code = "jongari", name = "종아리", type = "불심", rarity = "uncommon", captureRate = 0.42, categories = {"temple"}, description = "절의 종소리가 작게 뭉쳐 태어난 울림 몬스터.", temperament = "큰 소리보다 여운을 좋아한다." },
    { id = 6, code = "geumgwana", name = "금관아", type = "기억", rarity = "rare", captureRate = 0.28, categories = {"museum"}, description = "금관 장식의 반짝임을 따라 움직이는 기억형 몬스터.", temperament = "품위 있고 까다롭다." },
    { id = 7, code = "hwangri", name = "황리", type = "장터", rarity = "common", captureRate = 0.67, categories = {"market"}, description = "황리단길의 간판 빛과 간식 냄새를 좋아하는 거리 몬스터.", temperament = "사람 많은 곳을 좋아한다." },
    { id = 8, code = "beotkkotbi", name = "벚꽃비", type = "꽃숨", rarity = "uncommon", captureRate = 0.44, categories = {"nature"}, description = "보문호 바람에 흩날린 꽃잎에서 피어난 몬스터.", temperament = "봄 기운에 강하다." },
    { id = 9, code = "namsanbawi", name = "남산바위", type = "돌결", rarity = "rare", captureRate = 0.25, categories = {"nature", "temple"}, description = "남산의 바위 불상 곁에서 긴 시간을 버틴 묵직한 몬스터.", temperament = "천천히 마음을 연다." },
    { id = 10, code = "poseokmuri", name = "포석물이", type = "물결", rarity = "common", captureRate = 0.60, categories = {"heritage"}, description = "포석정 물길을 따라 빙글빙글 도는 물결 몬스터.", temperament = "놀이를 좋아한다." },
    { id = 11, code = "oryong", name = "오룡", type = "그림자", rarity = "rare", captureRate = 0.22, categories = {"heritage"}, description = "오릉의 오래된 건국 설화에서 모습을 얻은 그림자 몬스터.", temperament = "낯선 이를 오래 관찰한다." },
    { id = 12, code = "hanoksol", name = "한옥솔", type = "기억", rarity = "uncommon", captureRate = 0.40, categories = {"heritage"}, description = "한옥 처마와 소나무 향을 품은 마을 몬스터.", temperament = "조용한 골목을 좋아한다." },
    { id = 13, code = "gamposae", name = "감포새", type = "물결", rarity = "common", captureRate = 0.64, categories = {"coast"}, description = "감포항의 파도와 배 그림자 사이를 날아다닌다.", temperament = "바닷바람에 장난친다." },
    { id = 14, code = "munmupa", name = "문무파", type = "물결", rarity = "epic", captureRate = 0.14, categories = {"coast"}, description = "문무대왕릉 근처 파도에서 드물게 나타나는 수호 몬스터.", temperament = "강한 결심을 알아본다." },
    { id = 15, code = "seokgulbit", name = "석굴빛", type = "불심", rarity = "epic", captureRate = 0.13, categories = {"temple"}, description = "석굴암 새벽빛의 조각이 모여 태어난 몬스터.", temperament = "새벽에 가장 선명하다." },
    { id = 16, code = "bunhwangbyeok", name = "분황벽", type = "돌결", rarity = "uncommon", captureRate = 0.43, categories = {"temple"}, description = "분황사 벽돌탑의 결을 닮은 네모난 몬스터.", temperament = "차곡차곡 쌓는 것을 좋아한다." },
    { id = 17, code = "hwangnyongul", name = "황룡울", type = "기억", rarity = "rare", captureRate = 0.24, categories = {"heritage"}, description = "사라진 황룡사 목탑의 울림을 품은 기억 몬스터.", temperament = "잃어버린 것을 찾으려 한다." },
    { id = 18, code = "gyochonrang", name = "교촌랑", type = "장터", rarity = "common", captureRate = 0.66, categories = {"heritage", "market"}, description = "교촌마을 골목에서 길 안내를 해주는 명랑한 몬스터.", temperament = "처음 온 사람에게 친절하다." },
    { id = 19, code = "yeokmari", name = "역마리", type = "기억", rarity = "common", captureRate = 0.68, categories = {"station"}, description = "옛 경주역의 발자국과 여행 가방 기억에서 태어난 동반자.", temperament = "출발을 기다린다.", sprite_path = "assets/images/monsters/yeokmari.png" },
    { id = 20, code = "sillayeong", name = "신라영", type = "별빛", rarity = "epic", captureRate = 0.12, categories = {"heritage", "observatory"}, description = "경주의 별 조각을 모두 모으면 모습을 드러내는 왕도의 숨은령.", temperament = "플레이어의 기록을 시험한다." }
}

GyeongjuSeed.storyChapters = {
    { id = 1, key = "prologue", order = 1, title = "옛 역의 호출", placeCode = "gyeongju_station_old", monsterCode = "yeokmari", synopsis = "옛 경주역 근처에서 조사단의 신호가 잡힌다. 역마리를 만나 별 기록 실종 사건을 듣는다.", reward = "기본 포획 도구 5개" },
    { id = 2, key = "royal_tombs", order = 2, title = "왕릉의 낮은 숨", placeCode = "daereungwon", monsterCode = "neungdori", synopsis = "대릉원에서 능돌이가 굴러온다. 왕릉의 그림자가 별 조각 하나를 감추고 있다.", reward = "돌결 몬스터 출몰률 증가" },
    { id = 3, key = "moon_pond", order = 3, title = "월지의 물별", placeCode = "donggung_wolji", monsterCode = "wolbitgae", synopsis = "동궁과 월지의 물결 위에서 월빛개가 사라진 별 조각을 비춘다.", reward = "물결 몬스터 도감 개방" },
    { id = 4, key = "buddha_light", order = 4, title = "불국토의 새벽빛", placeCode = "bungeuksa", monsterCode = "seokgulbit", synopsis = "불국사와 석굴암의 빛 문장을 맞추면 석굴빛이 모습을 드러낸다.", reward = "희귀 몬스터 힌트 개방" },
    { id = 5, key = "star_keeper", order = 5, title = "별을 되찾은 첨성대", placeCode = "cheomseongdae", monsterCode = "cheomseongmong", synopsis = "첨성대에서 별 조각을 올려놓으면 첨성몽이 깨어나 경주의 밤하늘을 복원한다.", reward = "경주 지역 스토리 완료" }
}

GyeongjuSeed.monsterStats = {
    cheomseongmong = { element = "star", concept = "star guardian, observatory spirit", role = "guardian", hp = 42, attack = 17, defense = 19, spirit = 28, speed = 12, growth = "slow", habitat = "observatory" },
    neungdori = { element = "stone", concept = "round tomb stone spirit", role = "tank", hp = 30, attack = 10, defense = 18, spirit = 8, speed = 7, growth = "fast", habitat = "royal_tomb" },
    wolbitgae = { element = "water", concept = "moonlight water beast", role = "speed", hp = 24, attack = 13, defense = 9, spirit = 17, speed = 21, growth = "normal", habitat = "pond_night" },
    tapssak = { element = "stone", concept = "sprouting stone pagoda", role = "balanced", hp = 26, attack = 12, defense = 15, spirit = 10, speed = 9, growth = "fast", habitat = "temple" },
    jongari = { element = "flame", concept = "temple bell echo", role = "spirit", hp = 23, attack = 9, defense = 10, spirit = 21, speed = 13, growth = "normal", habitat = "temple" },
    geumgwana = { element = "memory", concept = "gold crown memory", role = "rare_spirit", hp = 28, attack = 12, defense = 13, spirit = 26, speed = 15, growth = "slow", habitat = "museum" },
    hwangri = { element = "market", concept = "busy culture street sprite", role = "support", hp = 25, attack = 11, defense = 9, spirit = 13, speed = 18, growth = "fast", habitat = "market" },
    beotkkotbi = { element = "flower", concept = "spring blossom shower", role = "speed_spirit", hp = 22, attack = 10, defense = 8, spirit = 18, speed = 23, growth = "normal", habitat = "lake" },
    namsanbawi = { element = "stone", concept = "old mountain rock guardian", role = "tank", hp = 38, attack = 15, defense = 24, spirit = 12, speed = 5, growth = "slow", habitat = "mountain" },
    poseokmuri = { element = "water", concept = "curving stone waterway", role = "trickster", hp = 25, attack = 12, defense = 9, spirit = 14, speed = 17, growth = "fast", habitat = "heritage_water" },
    oryong = { element = "shadow", concept = "founding myth shadow dragon", role = "rare_attacker", hp = 31, attack = 22, defense = 13, spirit = 18, speed = 14, growth = "slow", habitat = "royal_tomb" },
    hanoksol = { element = "memory", concept = "hanok pine memory", role = "support", hp = 27, attack = 9, defense = 14, spirit = 20, speed = 10, growth = "normal", habitat = "village" },
    gamposae = { element = "water", concept = "sea wind port bird", role = "speed", hp = 23, attack = 14, defense = 8, spirit = 11, speed = 24, growth = "fast", habitat = "coast" },
    munmupa = { element = "water", concept = "king's sea wave guardian", role = "epic_attacker", hp = 40, attack = 25, defense = 17, spirit = 20, speed = 13, growth = "slow", habitat = "coast_guardian" },
    seokgulbit = { element = "flame", concept = "stone grotto dawn light", role = "epic_spirit", hp = 34, attack = 13, defense = 18, spirit = 29, speed = 11, growth = "slow", habitat = "mountain_temple" },
    bunhwangbyeok = { element = "stone", concept = "brick pagoda block", role = "defender", hp = 29, attack = 11, defense = 20, spirit = 9, speed = 6, growth = "normal", habitat = "temple" },
    hwangnyongul = { element = "memory", concept = "lost giant pagoda resonance", role = "rare_spirit", hp = 30, attack = 14, defense = 12, spirit = 25, speed = 12, growth = "slow", habitat = "temple_site" },
    gyochonrang = { element = "market", concept = "friendly village guide", role = "support", hp = 26, attack = 10, defense = 11, spirit = 15, speed = 16, growth = "fast", habitat = "village" },
    yeokmari = { element = "memory", concept = "old station travel memory", role = "starter", hp = 24, attack = 11, defense = 10, spirit = 12, speed = 19, growth = "fast", habitat = "station" },
    sillayeong = { element = "star", concept = "royal star memory", role = "epic_balanced", hp = 39, attack = 21, defense = 18, spirit = 24, speed = 16, growth = "slow", habitat = "heritage_observatory" }
}

GyeongjuSeed.monsterTypes = {
    { code = "star", name = "별빛", theme = "천문, 왕도, 수호", color = 0xFFE66D, description = "오래된 별자리와 왕도의 기억을 다루는 타입." },
    { code = "stone", name = "돌결", theme = "왕릉, 석탑, 산바위", color = 0xA8A090, description = "단단한 유적과 석재의 결을 품은 타입." },
    { code = "water", name = "물결", theme = "월지, 호수, 바다", color = 0x58A8F0, description = "흐름, 달빛, 파도와 이어지는 타입." },
    { code = "flame", name = "불심", theme = "절, 종소리, 새벽빛", color = 0xF08030, description = "불국토의 빛과 의식을 다루는 타입." },
    { code = "memory", name = "기억", theme = "박물관, 역, 사라진 탑", color = 0xB8A0F0, description = "잊힌 기록과 장소의 감정을 읽는 타입." },
    { code = "market", name = "장터", theme = "골목, 관광, 사람의 활기", color = 0xF8B850, description = "사람이 모이는 거리의 활기를 쓰는 타입." },
    { code = "flower", name = "꽃숨", theme = "벚꽃, 숲, 계절", color = 0x78C850, description = "계절 바람과 생기를 머금은 타입." },
    { code = "shadow", name = "그림자", theme = "설화, 왕릉, 밤", color = 0x705898, description = "전설의 어두운 여운과 밤의 기척을 다루는 타입." }
}

GyeongjuSeed.typeMatchups = {
    { attacker = "star", defender = "shadow", multiplier = 1.35, note = "별빛은 설화의 그림자를 드러낸다." },
    { attacker = "star", defender = "memory", multiplier = 1.20, note = "별자리는 흩어진 기록을 이어 준다." },
    { attacker = "star", defender = "market", multiplier = 0.80, note = "사람의 소란은 별빛 집중을 흐린다." },
    { attacker = "stone", defender = "flame", multiplier = 1.30, note = "돌결은 불심의 열기를 받쳐 낸다." },
    { attacker = "stone", defender = "flower", multiplier = 1.20, note = "묵직한 돌결은 꽃숨의 흐름을 누른다." },
    { attacker = "stone", defender = "water", multiplier = 0.70, note = "물결은 돌 틈을 천천히 깎는다." },
    { attacker = "water", defender = "flame", multiplier = 1.35, note = "물결은 불심의 열기를 식힌다." },
    { attacker = "water", defender = "stone", multiplier = 1.25, note = "오래 흐른 물은 돌결을 바꾼다." },
    { attacker = "water", defender = "flower", multiplier = 0.75, note = "꽃숨은 물결을 머금어 버틴다." },
    { attacker = "flame", defender = "flower", multiplier = 1.35, note = "불심은 꽃숨을 태우기보다 정화한다." },
    { attacker = "flame", defender = "shadow", multiplier = 1.15, note = "빛은 그림자의 경계를 밀어낸다." },
    { attacker = "flame", defender = "water", multiplier = 0.70, note = "물결 앞에서는 불심이 잦아든다." },
    { attacker = "memory", defender = "shadow", multiplier = 1.30, note = "기억은 그림자의 정체를 밝힌다." },
    { attacker = "memory", defender = "star", multiplier = 0.80, note = "별빛은 기억보다 오래된 질서를 가진다." },
    { attacker = "memory", defender = "market", multiplier = 1.15, note = "기억은 거리의 흐름을 읽는다." },
    { attacker = "market", defender = "memory", multiplier = 1.20, note = "현재의 활기는 낡은 기억을 깨운다." },
    { attacker = "market", defender = "stone", multiplier = 0.85, note = "장터의 기세도 돌결 앞에서는 약해진다." },
    { attacker = "market", defender = "star", multiplier = 1.10, note = "사람의 소원은 별빛을 흔든다." },
    { attacker = "flower", defender = "water", multiplier = 1.25, note = "꽃숨은 물결을 흡수해 피어난다." },
    { attacker = "flower", defender = "stone", multiplier = 0.75, note = "돌결은 뿌리내릴 틈을 적게 준다." },
    { attacker = "flower", defender = "flame", multiplier = 0.70, note = "불심 앞에서 꽃숨은 조심스러워진다." },
    { attacker = "shadow", defender = "star", multiplier = 1.25, note = "그림자는 별빛의 빈틈을 파고든다." },
    { attacker = "shadow", defender = "memory", multiplier = 1.15, note = "그림자는 기억을 왜곡한다." },
    { attacker = "shadow", defender = "flame", multiplier = 0.85, note = "불심의 빛은 그림자를 얕게 만든다." }
}

GyeongjuSeed.monsterSkills = {
    { id = 1, code = "memory_tap", name = "기억 톡", skillType = "memory", power = 10, accuracy = 1.00, spiritCost = 0, effectKey = "focus_up", description = "상대의 장소 기억을 두드려 집중을 올린다." },
    { id = 2, code = "star_mark", name = "별자리 표식", skillType = "star", power = 18, accuracy = 0.95, spiritCost = 2, effectKey = "bind_bonus", description = "별빛 표식을 남겨 수록 확률을 올린다." },
    { id = 3, code = "stone_roll", name = "능돌 구르기", skillType = "stone", power = 16, accuracy = 0.95, spiritCost = 1, effectKey = "defense_up", description = "돌결 기운으로 부딪히며 방어를 다진다." },
    { id = 4, code = "moon_ripple", name = "월지 물결", skillType = "water", power = 17, accuracy = 0.95, spiritCost = 1, effectKey = "speed_down", description = "달빛 물결로 상대의 움직임을 흐린다." },
    { id = 5, code = "bell_echo", name = "종울림", skillType = "flame", power = 15, accuracy = 0.90, spiritCost = 2, effectKey = "spirit_hit", description = "종소리의 여운으로 정신 피해를 준다." },
    { id = 6, code = "crown_flash", name = "금관섬", skillType = "memory", power = 22, accuracy = 0.88, spiritCost = 3, effectKey = "rare_hit", description = "금관의 반짝임으로 순간적인 기억 충격을 준다." },
    { id = 7, code = "market_dash", name = "골목질주", skillType = "market", power = 14, accuracy = 1.00, spiritCost = 1, effectKey = "speed_up", description = "복잡한 골목의 활기로 빠르게 파고든다." },
    { id = 8, code = "petal_wind", name = "꽃잎바람", skillType = "flower", power = 15, accuracy = 0.96, spiritCost = 1, effectKey = "heal_small", description = "꽃숨 바람으로 작은 회복을 만든다." },
    { id = 9, code = "shadow_watch", name = "그림자주시", skillType = "shadow", power = 19, accuracy = 0.90, spiritCost = 2, effectKey = "accuracy_down", description = "상대를 오래 관찰해 빈틈을 만든다." },
    { id = 10, code = "wave_guard", name = "파도수호", skillType = "water", power = 21, accuracy = 0.90, spiritCost = 3, effectKey = "guard", description = "파도 장벽으로 다음 피해를 낮춘다." },
    { id = 11, code = "dawn_light", name = "새벽빛", skillType = "flame", power = 23, accuracy = 0.88, spiritCost = 3, effectKey = "cleanse", description = "석굴에 드는 새벽빛으로 강한 의식 피해를 준다." },
    { id = 12, code = "royal_starfall", name = "왕도성락", skillType = "star", power = 26, accuracy = 0.82, spiritCost = 4, effectKey = "guardian_hit", description = "왕도의 별 조각을 떨어뜨리는 희귀 술법." }
}

GyeongjuSeed.monsterSkillsets = {
    cheomseongmong = {"memory_tap", "star_mark", "royal_starfall"},
    neungdori = {"memory_tap", "stone_roll"},
    wolbitgae = {"memory_tap", "moon_ripple"},
    tapssak = {"memory_tap", "stone_roll"},
    jongari = {"memory_tap", "bell_echo"},
    geumgwana = {"memory_tap", "crown_flash"},
    hwangri = {"memory_tap", "market_dash"},
    beotkkotbi = {"memory_tap", "petal_wind"},
    namsanbawi = {"memory_tap", "stone_roll"},
    poseokmuri = {"memory_tap", "moon_ripple"},
    oryong = {"memory_tap", "shadow_watch"},
    hanoksol = {"memory_tap", "crown_flash"},
    gamposae = {"memory_tap", "moon_ripple"},
    munmupa = {"memory_tap", "wave_guard"},
    seokgulbit = {"memory_tap", "dawn_light"},
    bunhwangbyeok = {"memory_tap", "stone_roll"},
    hwangnyongul = {"memory_tap", "crown_flash"},
    gyochonrang = {"memory_tap", "market_dash"},
    yeokmari = {"memory_tap", "market_dash"},
    sillayeong = {"memory_tap", "star_mark", "royal_starfall"}
}

GyeongjuSeed.items = {
    { id = 1, code = "blank_page", name = "Blank Page", itemType = "capture", effectValue = 0.08, description = "A page used to bind a willing spirit into the fantasy book." },
    { id = 2, code = "star_leaf", name = "Star Leaf", itemType = "capture", effectValue = 0.18, description = "A rare page that resonates with old constellations." },
    { id = 3, code = "yakgwa", name = "Yakgwa", itemType = "heal", effectValue = 12, description = "Restores player HP during battle." },
    { id = 4, code = "ink_charm", name = "Ink Charm", itemType = "buff", effectValue = 0.12, description = "Raises the next book binding chance." },
    { id = 5, code = "return_incense", name = "Return Incense", itemType = "escape", effectValue = 1, description = "Closes the book and leaves battle safely." }
}

GyeongjuSeed.initialInventory = {
    blank_page = 10,
    star_leaf = 2,
    yakgwa = 4,
    ink_charm = 3,
    return_incense = 2
}

return GyeongjuSeed
