local _, ns = ...

ns.FavorCrates = {
    currency = 3402,

    crates = {
        { 248682, 1, 248765, 91899, "초급 약초", "Apprentice Herbs", { { 2447, 20, "평온초", "Peacebloom" }, { 765, 20, "은엽수잎", "Silverleaf" }, { 2449, 10, "뱀뿌리", "Earthroot" }, { 785, 10, "마법초 꽃잎", "Mageroyal" }, { 2450, 10, "찔레가시", "Briarthorn" } }, 5, 250, 10 },
        { 248683, 1, 248765, 91899, "초급 광석", "Apprentice Ore", { { 2770, 20, "구리 광석", "Copper Ore" }, { 2771, 20, "주석 광석", "Tin Ore" } }, 5, 250, 10 },
        { 248684, 1, 248765, 91899, "초급 직물", "Apprentice Textiles", { { 2589, 40, "리넨 옷감", "Linen Cloth" }, { 2318, 20, "얇은 가죽", "Light Leather" } }, 5, 250, 10 },
        { 248685, 1, 248765, 91899, "초급 진귀품", "Apprentice Curiosities", { { 10940, 20, "이상한 가루", "Strange Dust" }, { 10939, 4, "상급 마법의 정수", "Greater Magic Essence" }, { 10978, 6, "희미하게 빛나는 작은 결정", "Small Glimmering Shard" }, { 11084, 2, "희미하게 빛나는 큰 결정", "Large Glimmering Shard" } }, 5, 250, 10 },
        { 248686, 2, 248766, 91900, "수습 약초", "Journeyman Herbs", { { 3820, 10, "갈래물풀", "Stranglekelp" }, { 2453, 10, "생채기풀", "Bruiseweed" }, { 3355, 10, "야생 철쭉", "Wild Steelbloom" }, { 3369, 10, "무덤이끼", "Grave Moss" }, { 3356, 10, "왕꽃잎풀", "Kingsblood" } }, 10, 0, 10 },
        { 248687, 2, 248766, 91900, "수습 광석", "Journeyman Ore", { { 2775, 10, "은 광석", "Silver Ore" }, { 2772, 20, "철 광석", "Iron Ore" } }, 10, 0, 10 },
        { 248688, 2, 248766, 91900, "수습 직물", "Journeyman Textiles", { { 2592, 20, "양모 옷감", "Wool Cloth" }, { 4306, 40, "비단 옷감", "Silk Cloth" }, { 2319, 20, "일반 가죽", "Medium Leather" } }, 10, 0, 10 },
        { 248689, 2, 248766, 91900, "수습 진귀품", "Journeyman Curiosities", { { 11083, 20, "영혼 가루", "Soul Dust" }, { 11082, 4, "상급 별의 정수", "Greater Astral Essence" }, { 11138, 6, "붉게 빛나는 작은 결정", "Small Glowing Shard" }, { 11139, 2, "붉게 빛나는 큰 결정", "Large Glowing Shard" } }, 10, 0, 10 },
        { 248690, 3, 248767, 91901, "대지의 숙련가 약초", "Earthly Expert Herbs", { { 3357, 20, "생명의 뿌리", "Liferoot" }, { 3818, 10, "미명초", "Fadeleaf" }, { 3821, 10, "황금가시", "Goldthorn" }, { 3358, 10, "카드가의 수염", "Khadgar's Whisker" } }, 15, 0, 20 },
        { 248691, 3, 248767, 91901, "만개하는 숙련가 약초", "Flowering Expert Herbs", { { 3819, 10, "겨울서리풀", "Wintersbite" }, { 4625, 10, "화염초", "Firebloom" }, { 8831, 20, "보라 연꽃", "Purple Lotus" }, { 8836, 10, "아서스의 눈물", "Arthas' Tears" } }, 15, 0, 20 },
        { 248692, 3, 248767, 91901, "숙련 광석", "Expert Ore", { { 2776, 10, "금 광석", "Gold Ore" }, { 3858, 20, "미스릴 광석", "Mithril Ore" } }, 15, 0, 20 },
        { 248693, 3, 248767, 91901, "숙련 직물", "Expert Textiles", { { 4338, 40, "마법 옷감", "Mageweave Cloth" }, { 4234, 20, "질긴 가죽", "Heavy Leather" } }, 15, 0, 20 },
        { 248694, 3, 248767, 91901, "숙련 진귀품", "Expert Curiosities", { { 11137, 20, "환상 가루", "Vision Dust" }, { 11135, 4, "상급 신비의 정수", "Greater Mystic Essence" }, { 11177, 6, "찬란하게 빛나는 작은 결정", "Small Radiant Shard" }, { 11178, 2, "찬란하게 빛나는 큰 결정", "Large Radiant Shard" } }, 15, 0, 20 },
        { 248695, 4, 248768, 91902, "대지의 전문가 약초", "Earthly Artisan Herbs", { { 13464, 10, "황금 산삼", "Golden Sansam" }, { 8838, 20, "태양풀", "Sungrass" }, { 8839, 10, "실명초", "Blindweed" }, { 8845, 10, "유령버섯", "Ghost Mushroom" }, { 8846, 10, "그롬의 피", "Gromsblood" } }, 20, 0, 35 },
        { 248696, 4, 248768, 91902, "만개하는 전문가 약초", "Flowering Artisan Herbs", { { 13463, 20, "꿈풀", "Dreamfoil" }, { 13465, 20, "은초롱이", "Mountain Silversage" }, { 13466, 20, "역병초", "Plaguebloom" }, { 13467, 20, "얼음송이", "Icecap" } }, 20, 0, 35 },
        { 248697, 4, 248768, 91902, "전문 광석", "Artisan Ore", { { 7911, 10, "진은 광석", "Truesilver Ore" }, { 10620, 20, "토륨 광석", "Thorium Ore" }, { 11370, 20, "검은무쇠 광석", "Dark Iron Ore" } }, 20, 0, 35 },
        { 248698, 4, 248768, 91902, "전문 직물", "Artisan Textiles", { { 14047, 40, "룬무늬 옷감", "Runecloth" }, { 4304, 20, "두꺼운 가죽", "Thick Leather" }, { 8170, 20, "튼튼한 가죽", "Rugged Leather" } }, 20, 0, 35 },
        { 248699, 4, 248768, 91902, "전문 진귀품", "Artisan Curiosities", { { 11176, 20, "꿈가루", "Dream Dust" }, { 11175, 4, "상급 황천의 정수", "Greater Nether Essence" }, { 14343, 6, "눈부신 작은 결정", "Small Brilliant Shard" }, { 14344, 2, "눈부신 큰 결정", "Large Brilliant Shard" } }, 20, 0, 35 },
        { 248702, 1, 248770, 91904, "초급 원단", "Apprentice Fabrics", { { 4231, 2, "얇은 경화 가죽", "Cured Light Hide" }, { 2996, 20, "리넨 두루마리", "Bolt of Linen Cloth" } }, 10, 500, 10 },
        { 248703, 1, 248770, 91904, "초급 주괴", "Apprentice Ingots", { { 2840, 20, "구리 주괴", "Copper Bar" }, { 3576, 20, "주석 주괴", "Tin Bar" }, { 2841, 10, "청동 주괴", "Bronze Bar" } }, 10, 500, 10 },
        { 248704, 1, 248770, 91904, "초급 부품", "Apprentice Parts", { { 4359, 16, "구리 나사 한줌", "Handful of Copper Bolts" }, { 4361, 16, "구리관", "Copper Tube" }, { 4363, 4, "구리 변조기", "Copper Modulator" } }, 10, 500, 10 },
        { 248705, 2, 248771, 91905, "수습 원단", "Journeyman Fabrics", { { 2997, 6, "양모 두루마리", "Bolt of Woolen Cloth" }, { 4305, 10, "비단 두루마리", "Bolt of Silk Cloth" }, { 4233, 2, "일반 경화 가죽", "Cured Medium Hide" } }, 20, 0, 10 },
        { 248706, 2, 248771, 91905, "수습 주괴", "Journeyman Ingots", { { 2842, 10, "은괴", "Silver Bar" }, { 3575, 20, "철 주괴", "Iron Bar" } }, 20, 0, 10 },
        { 248707, 2, 248771, 91905, "수습 부품", "Journeyman Parts", { { 4371, 8, "청동관", "Bronze Tube" }, { 4375, 7, "청동 회전 장치", "Whirring Bronze Gizmo" }, { 4382, 4, "청동 골격", "Bronze Framework" }, { 10558, 45, "황금 동력핵", "Gold Power Core" } }, 20, 0, 10 },
        { 248708, 3, 248772, 91906, "숙련 원단", "Expert Fabrics", { { 4339, 8, "마법 두루마리", "Bolt of Mageweave" }, { 4236, 2, "질긴 경화 가죽", "Cured Heavy Hide" } }, 30, 0, 20 },
        { 248709, 3, 248772, 91906, "숙련 주괴", "Expert Ingots", { { 3860, 20, "미스릴 주괴", "Mithril Bar" }, { 3859, 15, "강철 주괴", "Steel Bar" }, { 3577, 10, "금괴", "Gold Bar" } }, 30, 0, 20 },
        { 248710, 3, 248772, 91906, "숙련 부품", "Expert Parts", { { 4387, 8, "철제 버팀대", "Iron Strut" }, { 10559, 5, "미스릴관", "Mithril Tube" }, { 10560, 12, "유동성 제동장치", "Unstable Trigger" }, { 10561, 5, "미스릴 형틀", "Mithril Casing" } }, 30, 0, 20 },
        { 248711, 4, 248773, 91907, "전문 원단", "Artisan Fabrics", { { 14048, 8, "룬무늬 두루마리", "Bolt of Runecloth" }, { 8172, 2, "두꺼운 경화 가죽", "Cured Thick Hide" } }, 40, 0, 35 },
        { 248712, 4, 248773, 91907, "전문 주괴", "Artisan Ingots", { { 11371, 2, "검은무쇠 주괴", "Dark Iron Bar" }, { 6037, 10, "진은 주괴", "Truesilver Bar" }, { 12359, 20, "토륨 주괴", "Thorium Bar" } }, 40, 0, 35 },
        { 248713, 4, 248773, 91907, "전문 부품", "Artisan Parts", { { 15994, 5, "토륨 부품", "Thorium Widget" }, { 18631, 5, "진은 변환기", "Truesilver Transformer" }, { 16000, 2, "토륨관", "Thorium Tube" } }, 40, 0, 35 },
    },

    intake = {
        Horde = { 256386, 1413, "도키미" },
        Alliance = { 256390, 1433, "마시 베이커" },
    },
}
