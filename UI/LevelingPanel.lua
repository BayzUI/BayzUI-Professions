local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, pcall = type, pairs, ipairs, tonumber, tostring, pcall
local floor, max, min = math.floor, math.max, math.min

local Leveling = ns.Leveling
local Prices = Leveling.Prices
local Theme = ns.Style
local R_SPELL, R_ITEM, R_REAG = ns.R_SPELL, ns.R_ITEM, ns.R_REAG
local PREFIX = "|cffeba86aBayzUI - Professions|r: "

local LANGS = { ko = 1, en = 2, de = 3, fr = 4, es = 5, ru = 6, zhCN = 7, zhTW = 8 }
local TEXT = {
    tab = { "올리기", "Level up", "Hochleveln", "Monter", "Subir", "Прокачка", "冲技能", "衝技能" },
    tabTip = {
        "전문 기술 올리기\n지금 숙련도에서 목표까지 무엇을 몇 개 만들지, 필요한 재료와 경매장 비용을 보여 줍니다.",
        "Level up\nWhat to make, and how many, from your skill to a target, with the materials and their auction cost.",
        "Hochleveln\nWas und wie viel du bis zum Ziel herstellst, mit Materialien und Auktionskosten.",
        "Monter\nQuoi fabriquer et combien jusqu'à l'objectif, avec les composants et leur coût à l'hôtel des ventes.",
        "Subir\nQué fabricar y cuántos hasta el objetivo, con los materiales y su coste en la casa de subastas.",
        "Прокачка\nЧто и сколько делать до цели, с материалами и их ценой на аукционе.",
        "冲技能\n从当前技能到目标要做什么、做多少，以及所需材料和拍卖行花费。",
        "衝技能\n從目前技能到目標要做什麼、做多少，以及所需材料與拍賣場花費。",
    },
    title = { "%s 올리기", "Level up %s", "%s hochleveln", "Monter %s", "Subir %s", "Прокачка: %s", "%s 冲技能", "%s 衝技能" },
    skillBar = { "%d / %d  →  목표 %d", "%d / %d  →  target %d", "%d / %d  →  Ziel %d", "%d / %d  →  objectif %d", "%d / %d  →  objetivo %d", "%d / %d  →  цель %d", "%d / %d  →  目标 %d", "%d / %d  →  目標 %d" },
    skillBarNoCap = { "%d  →  목표 %d", "%d  →  target %d", "%d  →  Ziel %d", "%d  →  objectif %d", "%d  →  objetivo %d", "%d  →  цель %d", "%d  →  目标 %d", "%d  →  目標 %d" },
    notLearned = { "배우지 않음  →  목표 %d", "Not learned  →  target %d", "Nicht erlernt  →  Ziel %d", "Non appris  →  objectif %d", "Sin aprender  →  objetivo %d", "Не изучено  →  цель %d", "未学习  →  目标 %d", "未學習  →  目標 %d" },
    target = { "목표", "Target", "Ziel", "Objectif", "Objetivo", "Цель", "目标", "目標" },
    targetTip = {
        "클릭: 5씩 · Shift+클릭: 25씩",
        "Click: by 5 · Shift-click: by 25",
        "Klick: um 5 · Umschalt-Klick: um 25",
        "Clic : de 5 · Maj-clic : de 25",
        "Clic: de 5 en 5 · Mayús-clic: de 25 en 25",
        "Щелчок: по 5 · Shift-щелчок: по 25",
        "点击：每次 5 · Shift+点击：每次 25",
        "點擊：每次 5 · Shift+點擊：每次 25",
    },
    trainer = { "상급자 제조법 포함", "Trainer recipes", "Lehrer-Rezepte", "Recettes du maître", "Recetas del instructor", "Рецепты учителя", "包括训练师配方", "包括訓練師配方" },
    trainerTip = {
        "아직 배우지 않았어도 상급자에게 배울 수 있는 제조법을 경로에 넣습니다.",
        "Also plans with recipes a trainer teaches that you have not learned yet.",
        "Plant auch mit Lehrer-Rezepten, die du noch nicht kennst.",
        "Prévoit aussi les recettes d'un maître que vous n'avez pas encore apprises.",
        "También usa recetas del instructor que aún no has aprendido.",
        "Учитывает и рецепты учителя, которые вы ещё не изучили.",
        "也使用尚未学会、可向训练师学习的配方。",
        "也使用尚未學會、可向訓練師學習的配方。",
    },
    prof = { "전문 기술", "Profession", "Beruf", "Métier", "Profesión", "Профессия", "专业", "專業" },
    priceAge = { "경매장 시세: %s", "Auction prices: %s", "Auktionspreise: %s", "Prix HV : %s", "Precios de subasta: %s", "Цены аукциона: %s", "拍卖行价格：%s", "拍賣場價格：%s" },
    priceNone = {
        "경매장 시세 없음 · 경매장을 열고 [시세 읽기]",
        "No auction prices · open the auction house and [Read prices]",
        "Keine Auktionspreise · Auktionshaus öffnen und [Preise lesen]",
        "Aucun prix HV · ouvrez l'hôtel des ventes et [Lire les prix]",
        "Sin precios · abre la casa de subastas y [Leer precios]",
        "Нет цен · откройте аукцион и [Считать цены]",
        "没有拍卖价格 · 打开拍卖行后点 [读取价格]",
        "沒有拍賣價格 · 開啟拍賣場後點 [讀取價格]",
    },
    scan = { "시세 읽기", "Read prices", "Preise lesen", "Lire les prix", "Leer precios", "Считать цены", "读取价格", "讀取價格" },
    scanTip = {
        "경매장을 연 상태에서 재료 시세를 읽습니다.",
        "Reads the material prices while the auction house is open.",
        "Liest die Materialpreise bei geöffnetem Auktionshaus.",
        "Lit le prix des composants quand l'hôtel des ventes est ouvert.",
        "Lee los precios de materiales con la casa de subastas abierta.",
        "Считывает цены материалов при открытом аукционе.",
        "在拍卖行打开时读取材料价格。",
        "在拍賣場開啟時讀取材料價格。",
    },
    scanClosed = { "경매장을 연 상태에서 누르세요.", "Open the auction house first.", "Öffne zuerst das Auktionshaus.", "Ouvrez d'abord l'hôtel des ventes.", "Abre primero la casa de subastas.", "Сначала откройте аукцион.", "请先打开拍卖行。", "請先開啟拍賣場。" },
    scanStarted = { "경매장 시세를 읽는 중입니다…", "Reading auction prices…", "Lese Auktionspreise…", "Lecture des prix…", "Leyendo precios…", "Считываю цены…", "正在读取拍卖价格…", "正在讀取拍賣價格…" },
    ago = { "%s 전", "%s ago", "vor %s", "il y a %s", "hace %s", "%s назад", "%s前", "%s前" },
    now = { "방금", "just now", "gerade eben", "à l'instant", "ahora", "только что", "刚刚", "剛剛" },
    unitMin = { "%d분", "%d min", "%d Min.", "%d min", "%d min", "%d мин", "%d分钟", "%d分鐘" },
    unitHour = { "%d시간", "%d h", "%d Std.", "%d h", "%d h", "%d ч", "%d小时", "%d小時" },
    unitDay = { "%d일", "%d d", "%d T.", "%d j", "%d d", "%d д", "%d天", "%d天" },
    summary = { "예상 제작 %d번 · 경매장 %s · 상점 %s", "About %d crafts · auction %s · vendor %s", "Etwa %d Herstellungen · Auktion %s · Händler %s", "Environ %d fabrications · HV %s · marchand %s", "Unas %d fabricaciones · subasta %s · vendedor %s", "Около %d изготовлений · аукцион %s · торговец %s", "约 %d 次制作 · 拍卖 %s · 商人 %s", "約 %d 次製作 · 拍賣 %s · 商人 %s" },
    saved = { " · 보유 재료로 %s 아낌", " · bags save %s", " · Taschen sparen %s", " · sacs : %s économisés", " · bolsas ahorran %s", " · запасы экономят %s", " · 已有材料省 %s", " · 已有材料省 %s" },
    steps = { "단계", "Steps", "Schritte", "Étapes", "Pasos", "Шаги", "步骤", "步驟" },
    shopping = { "장보기", "Shopping list", "Einkaufsliste", "Liste de courses", "Lista de compra", "Список покупок", "购物清单", "購物清單" },
    learnTag = { "배우기", "learn", "lernen", "apprendre", "aprender", "изучить", "学习", "學習" },
    toolTag = { "도구", "tool", "Werkzeug", "outil", "herramienta", "инструмент", "工具", "工具" },
    tipTool = {
        "다음 단계 %s에 필요한 도구입니다. 하나만 만들어 가방에 두면 계속 씁니다.",
        "A tool the next step, %s, needs. Make one and keep it in your bags.",
        "Ein Werkzeug für den nächsten Schritt, %s. Eins herstellen und in den Taschen behalten.",
        "Un outil requis par l'étape suivante, %s. Fabriquez-en un et gardez-le dans vos sacs.",
        "Una herramienta que necesita el siguiente paso, %s. Fabrica una y guárdala en las bolsas.",
        "Инструмент для следующего шага, %s. Создайте один и держите в сумках.",
        "下一步 %s 需要的工具。制作一个放在背包里即可。",
        "下一步 %s 需要的工具。製作一個放在背包裡即可。",
    },
    toolBuy = {
        "필요한 도구: %s (사서 가방에 두세요)",
        "Tool needed: %s (buy one, keep it in your bags)",
        "Benötigtes Werkzeug: %s (kaufen, in den Taschen behalten)",
        "Outil requis : %s (à acheter, à garder dans les sacs)",
        "Herramienta necesaria: %s (cómprala y guárdala en las bolsas)",
        "Нужен инструмент: %s (купите и держите в сумках)",
        "需要工具：%s（购买后放在背包里）",
        "需要工具：%s（購買後放在背包裡）",
    },
    obtainTag = { "도안 구하기", "get recipe", "Rezept besorgen", "obtenir la recette", "conseguir receta", "добыть рецепт", "获取配方", "取得配方" },
    obtainTip = {
        "상급자에게 배울 제조법으로는 오르지 않는 구간이라, 상점·드롭 도안을 구해야 합니다.",
        "No trainer recipe gives skill here: this recipe comes from a vendor or a drop.",
        "Hier gibt kein Lehrer-Rezept Punkte: Rezept vom Händler oder als Beute.",
        "Aucune recette de maître ne monte ici : recette de marchand ou de butin.",
        "Ninguna receta del instructor sube aquí: receta de vendedor o botín.",
        "Здесь рецепты учителя не дают навыка: рецепт у торговца или с добычи.",
        "此段训练师配方无法提升：需从商人或掉落获取配方。",
        "此段訓練師配方無法提升：需從商人或掉落取得配方。",
    },
    train = {
        "%d: 상급자에게서 다음 단계 배우기",
        "%d: train the next rank",
        "%d: nächsten Rang beim Lehrer lernen",
        "%d : apprendre le rang suivant",
        "%d: aprende el siguiente rango",
        "%d: изучите следующий ранг",
        "%d：向训练师学习下一级",
        "%d：向訓練師學習下一級",
    },
    gap = { "%d-%d: 오를 제조법 없음", "%d-%d: no recipe gives skill", "%d-%d: kein Rezept gibt Punkte", "%d-%d : aucune recette", "%d-%d: ninguna receta sube", "%d-%d: нет рецептов", "%d-%d：没有可升级的配方", "%d-%d：沒有可升級的配方" },
    learnProf = {
        "먼저 상급자에게서 전문 기술을 배우세요.",
        "Learn the profession from a trainer first.",
        "Lerne den Beruf zuerst bei einem Lehrer.",
        "Apprenez d'abord le métier auprès d'un maître.",
        "Aprende primero la profesión con un instructor.",
        "Сначала изучите профессию у учителя.",
        "请先向训练师学习这个专业。",
        "請先向訓練師學習這個專業。",
    },
    done = { "목표 숙련도에 도달했습니다.", "Target skill reached.", "Ziel erreicht.", "Objectif atteint.", "Objetivo alcanzado.", "Цель достигнута.", "已达到目标技能。", "已達到目標技能。" },
    gather = {
        "채집으로 오르는 기술입니다. 캐거나 낚으면서 올리세요.",
        "This skill rises by gathering: gather or fish to raise it.",
        "Diese Fertigkeit steigt beim Sammeln.",
        "Cette compétence monte en récoltant.",
        "Esta habilidad sube recolectando.",
        "Этот навык растёт при сборе.",
        "这个技能靠采集提升。",
        "這個技能靠採集提升。",
    },
    miningNote = {
        "채광은 캐면서도 오릅니다. 아래는 제련으로 올리는 길입니다.",
        "Mining also rises by mining; below is the way by smelting.",
        "Bergbau steigt auch beim Abbauen; unten der Weg über Verhütten.",
        "Le minage monte aussi en minant ; ci-dessous, par la fonte.",
        "La minería también sube minando; abajo, fundiendo.",
        "Горное дело растёт и при добыче; ниже — через плавку.",
        "采矿在采矿时也会提升；下面是靠熔炼的路线。",
        "採礦在採礦時也會提升；下面是靠熔煉的路線。",
    },

    turns = { "%s %d부터", "%s from %d", "%s ab %d", "%s dès %d", "%s desde %d", "%s с %d", "%s 自 %d 起", "%s 自 %d 起" },
    canNow = { "지금 %d번 가능", "%d now", "jetzt %d", "%d maintenant", "%d ahora", "сейчас %d", "现在可做 %d 次", "現在可做 %d 次" },
    chanceRange = { "확률 %d%%→%d%%", "chance %d%%→%d%%", "Chance %d%%→%d%%", "chance %d%%→%d%%", "prob. %d%%→%d%%", "шанс %d%%→%d%%", "几率 %d%%→%d%%", "機率 %d%%→%d%%" },
    orange = { "주황", "orange", "orange", "orange", "naranja", "оранжевый", "橙色", "橙色" },
    yellow = { "노랑", "yellow", "gelb", "jaune", "amarillo", "жёлтый", "黄色", "黃色" },
    green = { "초록", "green", "grün", "vert", "verde", "зелёный", "绿色", "綠色" },
    grey = { "회색", "grey", "grau", "gris", "gris", "серый", "灰色", "灰色" },

    grpMake = { "직접 만들기", "Make", "Herstellen", "À fabriquer", "Fabricar", "Сделать", "自己制作", "自己製作" },
    grpAuction = { "경매장에서 사기", "Buy at the auction house", "Im Auktionshaus kaufen", "Acheter à l'HV", "Comprar en subasta", "Купить на аукционе", "在拍卖行购买", "在拍賣場購買" },
    grpVendor = { "상점에서 사기", "Buy from vendors", "Beim Händler kaufen", "Acheter au marchand", "Comprar al vendedor", "Купить у торговца", "向商人购买", "向商人購買" },
    grpUnknown = { "시세 없음 (직접 구하기)", "No price (get them yourself)", "Kein Preis (selbst besorgen)", "Sans prix (à récolter)", "Sin precio (consíguelos)", "Нет цены (добыть самому)", "无价格（自行获取）", "無價格（自行取得）" },
    grpEnough = { "가방·은행에 충분함", "Enough in bags and bank", "Genug in Taschen und Bank", "Assez dans sacs et banque", "Suficiente en bolsas y banco", "Хватает в сумках и банке", "背包和银行里足够", "背包和銀行裡足夠" },
    makeN = { "%d번 만들기", "make %d", "%d herstellen", "fabriquer %d", "fabricar %d", "сделать %d", "制作 %d 次", "製作 %d 次" },
    countHave = { "%d개 (보유 %d)", "%d (have %d)", "%d (hast %d)", "%d (avez %d)", "%d (tienes %d)", "%d (есть %d)", "%d 个（已有 %d）", "%d 個（已有 %d）" },
    needHave = { "필요 %d · 보유 %d", "need %d · have %d", "benötigt %d · hast %d", "besoin %d · avez %d", "necesitas %d · tienes %d", "нужно %d · есть %d", "需要 %d · 已有 %d", "需要 %d · 已有 %d" },
    each = { "개당 %s", "%s each", "je %s", "%s pièce", "%s c/u", "%s за шт.", "单价 %s", "單價 %s" },
    countN = { "%d개", "%d", "%d", "%d", "%d", "%d", "%d 个", "%d 個" },
    noPrice = { "시세 없음", "no price", "kein Preis", "sans prix", "sin precio", "нет цены", "无价格", "無價格" },
    vendor = { "상점", "vendor", "Händler", "marchand", "vendedor", "торговец", "商人", "商人" },
    auction = { "경매장", "auction", "Auktion", "HV", "subasta", "аукцион", "拍卖", "拍賣" },
    total = { "합계 %s", "Total %s", "Summe %s", "Total %s", "Total %s", "Итого %s", "合计 %s", "合計 %s" },
    totalUnknown = { "합계 %s (시세 없는 재료 %d개 빼고)", "Total %s (%d without a price left out)", "Summe %s (%d ohne Preis nicht gezählt)", "Total %s (%d sans prix non comptés)", "Total %s (%d sin precio no incluidos)", "Итого %s (%d без цены не учтены)", "合计 %s（%d 种无价格未计）", "合計 %s（%d 種無價格未計）" },
    next = { "다음: %s ×%d 고르기", "Next: pick %s ×%d", "Weiter: %s ×%d wählen", "Suivant : %s ×%d", "Siguiente: %s ×%d", "Далее: %s ×%d", "下一步：选择 %s ×%d", "下一步：選擇 %s ×%d" },
    craft = { "만들기 ×%d", "Craft ×%d", "Herstellen ×%d", "Fabriquer ×%d", "Fabricar ×%d", "Создать ×%d", "制作 ×%d", "製作 ×%d" },
    craftEnchant = { "마법부여 걸기 (%d번 남음)", "Enchant (%d to go)", "Verzaubern (noch %d)", "Enchanter (encore %d)", "Encantar (faltan %d)", "Зачаровать (ещё %d)", "附魔（还需 %d 次）", "附魔（還需 %d 次）" },
    craftNone = { "만들 제조법 없음", "Nothing to craft", "Nichts herzustellen", "Rien à fabriquer", "Nada que fabricar", "Нечего создавать", "没有可制作的配方", "沒有可製作的配方" },
    craftTip = {
        "누를 때마다 지금 단계의 제조법을 만듭니다. 물건은 남은 개수를 한 번에, 마법부여는 한 번씩 겁니다.",
        "Each press crafts the current step's recipe: items all the step still needs at once, enchants one at a time.",
        "Jeder Druck stellt das Rezept des aktuellen Schritts her: Gegenstände alle noch nötigen auf einmal, Verzauberungen einzeln.",
        "Chaque clic fabrique la recette de l'étape : les objets tous d'un coup, les enchantements un par un.",
        "Cada pulsación fabrica la receta del paso actual: los objetos todos de una vez, los encantamientos uno a uno.",
        "Каждое нажатие создаёт рецепт текущего шага: предметы — все нужные сразу, чары — по одному.",
        "每按一次制作当前步骤的配方：物品一次做完所需数量，附魔每次一次。",
        "每按一次製作目前步驟的配方：物品一次做完所需數量，附魔每次一次。",
    },
    craftTipEnchant = {
        "마법부여는 전문 기술 창의 '선택 대상'에 고른 물건에 겁니다. 고른 것이 없으면 지난번 물건, 그것도 없으면 가방에서 귀속된 가장 싼 물건에 겁니다(착용 장비 제외). 같은 마법부여를 덮어쓸지 묻는 창은 다음 누름이 '예'를 누릅니다.",
        "Enchants go on the item picked as the target in the profession window; without one, on the last item, else on the cheapest bound item in the bags (never worn gear). When the game asks to replace the same enchant, the next press says yes.",
        "Verzauberungen kommen auf den im Berufsfenster gewählten Gegenstand; sonst auf den letzten, sonst auf den billigsten gebundenen Gegenstand in den Taschen (nie getragene Ausrüstung). Fragt das Spiel, dieselbe Verzauberung zu ersetzen, sagt der nächste Druck Ja.",
        "Les enchantements vont sur l'objet choisi comme cible dans la fenêtre de métier ; sinon sur le dernier, sinon sur l'objet lié le moins cher des sacs (jamais l'équipement porté). Quand le jeu demande de remplacer le même enchantement, le clic suivant répond oui.",
        "Los encantamientos van al objeto elegido como objetivo en la ventana de profesión; si no hay, al último, y si no, al objeto ligado más barato de las bolsas (nunca equipo puesto). Si el juego pide reemplazar el mismo encantamiento, la siguiente pulsación dice sí.",
        "Чары накладываются на предмет, выбранный целью в окне профессии; иначе на прошлый, иначе на самый дешёвый привязанный предмет в сумках (не на надетое). Если игра спросит о замене тех же чар, следующее нажатие ответит «да».",
        "附魔施加在专业窗口中选为目标的物品上；没有则用上次的物品，再没有则用背包中最便宜的已绑定物品（不用身上装备）。游戏询问是否替换相同附魔时，下一次按下即确认。",
        "附魔施加在專業視窗中選為目標的物品上；沒有則用上次的物品，再沒有則用背包中最便宜的已綁定物品（不用身上裝備）。遊戲詢問是否替換相同附魔時，下一次按下即確認。",
    },
    craftTarget = { "대상: %s", "Target: %s", "Ziel: %s", "Cible : %s", "Objetivo: %s", "Цель: %s", "目标：%s", "目標：%s" },
    craftNoTarget = {
        "마법부여할 귀속 물건이 가방에 없습니다. 전문 기술 창의 '선택 대상'에서 물건을 고르세요.",
        "No bound item for the enchant in the bags. Pick one as the target in the profession window.",
        "Kein gebundener Gegenstand für die Verzauberung in den Taschen. Wähle im Berufsfenster ein Ziel.",
        "Aucun objet lié à enchanter dans les sacs. Choisissez une cible dans la fenêtre de métier.",
        "No hay objeto ligado para el encantamiento en las bolsas. Elige un objetivo en la ventana de profesión.",
        "В сумках нет привязанного предмета для чар. Выберите цель в окне профессии.",
        "背包中没有可附魔的已绑定物品。请在专业窗口中选择目标。",
        "背包中沒有可附魔的已綁定物品。請在專業視窗中選擇目標。",
    },
    craftAskOther = {
        "다른 마법부여를 덮어쓸지 묻는 창은 직접 눌러 주세요.",
        "The game asks to replace a different enchant: answer it yourself.",
        "Das Spiel fragt, eine andere Verzauberung zu ersetzen: bitte selbst antworten.",
        "Le jeu demande de remplacer un autre enchantement : répondez vous-même.",
        "El juego pide reemplazar otro encantamiento: responde tú.",
        "Игра спрашивает о замене других чар: ответьте сами.",
        "游戏询问是否替换其他附魔：请自行确认。",
        "遊戲詢問是否替換其他附魔：請自行確認。",
    },
    craftNoMats = { "재료가 모자랍니다.", "Not enough reagents.", "Nicht genug Reagenzien.", "Pas assez de composants.", "No hay suficientes componentes.", "Не хватает реагентов.", "材料不足。", "材料不足。" },
    key = { "키: %s", "Key: %s", "Taste: %s", "Touche : %s", "Tecla: %s", "Клавиша: %s", "按键：%s", "按鍵：%s" },
    keyNone = { "단축키 정하기", "Set a key", "Taste festlegen", "Choisir une touche", "Elegir tecla", "Задать клавишу", "设置按键", "設定按鍵" },
    keyWait = { "키를 누르세요", "Press a key", "Taste drücken", "Appuyez sur une touche", "Pulsa una tecla", "Нажмите клавишу", "请按键", "請按鍵" },
    keyTip = {
        "누른 뒤 키를 누르거나 마우스 휠을 굴리면 [만들기] 단축키가 됩니다. 이 창이 전문 기술 창 옆에 열려 있는 동안만 쓰이고, 닫으면 그 키는 원래대로 돌아옵니다. 오른쪽 클릭: 지우기 · Esc: 취소",
        "Click, then press a key or roll the mouse wheel: it presses [Craft]. Only while this window is open beside the profession window; closed, the key does what it did before. Right-click: clear · Esc: cancel",
        "Klicken, dann eine Taste drücken oder das Mausrad drehen: sie drückt [Herstellen]. Nur solange dieses Fenster neben dem Berufsfenster offen ist; danach wieder wie vorher. Rechtsklick: löschen · Esc: abbrechen",
        "Cliquez, puis appuyez sur une touche ou tournez la molette : elle appuie sur [Fabriquer]. Seulement tant que cette fenêtre est ouverte à côté de la fenêtre de métier ; ensuite la touche refait comme avant. Clic droit : effacer · Échap : annuler",
        "Haz clic y pulsa una tecla o gira la rueda: pulsará [Fabricar]. Solo mientras esta ventana esté abierta junto a la de profesión; al cerrarla la tecla vuelve a lo de antes. Clic derecho: borrar · Esc: cancelar",
        "Щёлкните, затем нажмите клавишу или прокрутите колесо: она будет нажимать [Создать]. Только пока это окно открыто рядом с окном профессии; потом клавиша работает как раньше. Правый щелчок: очистить · Esc: отмена",
        "点击后按一个键或滚动鼠标滚轮：该键会按下[制作]。仅在本窗口开在专业窗口旁时生效；关闭后恢复原功能。右键：清除 · Esc：取消",
        "點擊後按一個鍵或滾動滑鼠滾輪：該鍵會按下[製作]。僅在本視窗開在專業視窗旁時生效；關閉後恢復原功能。右鍵：清除 · Esc：取消",
    },
    nextNone = { "고를 제조법 없음", "Nothing to pick", "Nichts zu wählen", "Rien à choisir", "Nada que elegir", "Нечего выбрать", "没有可选配方", "沒有可選配方" },
    nextTip = {
        "전문 기술 창에서 이 제조법을 고르고 만들 개수를 채웁니다.",
        "Picks this recipe in the profession window and fills in the count.",
        "Wählt das Rezept im Berufsfenster und trägt die Anzahl ein.",
        "Sélectionne la recette dans la fenêtre de métier et remplit la quantité.",
        "Elige la receta en la ventana de profesión y rellena la cantidad.",
        "Выбирает рецепт в окне профессии и вписывает количество.",
        "在专业窗口中选择该配方并填入数量。",
        "在專業視窗中選擇該配方並填入數量。",
    },
    needLearn = {
        "%s 은(는) 아직 배우지 않았습니다. %s",
        "%s is not learned yet. %s",
        "%s ist noch nicht erlernt. %s",
        "%s n'est pas encore apprise. %s",
        "%s aún no está aprendida. %s",
        "%s ещё не изучен. %s",
        "尚未学会 %s。%s",
        "尚未學會 %s。%s",
    },
    openWindow = {
        "전문 기술 창을 열면 고를 수 있습니다.",
        "Open the profession window to pick it.",
        "Öffne das Berufsfenster, um es zu wählen.",
        "Ouvrez la fenêtre de métier pour la choisir.",
        "Abre la ventana de profesión para elegirla.",
        "Откройте окно профессии, чтобы выбрать.",
        "打开专业窗口后即可选择。",
        "開啟專業視窗後即可選擇。",
    },
    padSelf = {
        "게임패드 모드에서는 전문 기술 창에서 직접 고르세요.",
        "With the gamepad on, pick it in the profession window yourself.",
        "Mit Gamepad bitte selbst im Berufsfenster wählen.",
        "Avec la manette, choisissez-la vous-même.",
        "Con el mando, elígela tú mismo.",
        "С геймпадом выберите сами в окне профессии.",
        "手柄模式下请在专业窗口中自行选择。",
        "手把模式下請在專業視窗中自行選擇。",
    },

    tipRange = { "숙련 %d-%d · 약 %d개", "Skill %d-%d · about %d crafts", "Fertigkeit %d-%d · etwa %d", "Compétence %d-%d · environ %d", "Habilidad %d-%d · unas %d", "Навык %d-%d · около %d", "技能 %d-%d · 约 %d 次", "技能 %d-%d · 約 %d 次" },
    tipChance = { "오를 확률 %d%% → %d%%", "Skill-up chance %d%% → %d%%", "Chance %d%% → %d%%", "Chance %d%% → %d%%", "Probabilidad %d%% → %d%%", "Шанс %d%% → %d%%", "提升几率 %d%% → %d%%", "提升機率 %d%% → %d%%" },
    tipCost = { "예상 비용 %s", "Expected cost %s", "Erwartete Kosten %s", "Coût prévu %s", "Coste previsto %s", "Ожидаемая цена %s", "预计花费 %s", "預計花費 %s" },
    tipPer = { "한 번에 드는 재료", "Materials per craft", "Material pro Herstellung", "Composants par fabrication", "Materiales por fabricación", "Материалы за раз", "每次所需材料", "每次所需材料" },
    tipStepMats = { "이 단계 재료 (보유)", "Materials for this step (have)", "Material für diesen Schritt (hast)", "Composants de l'étape (avez)", "Materiales del paso (tienes)", "Материалы шага (есть)", "本步骤材料（已有）", "本步驟材料（已有）" },
    tipStepMatsOne = { "이 단계 재료 (가격 · 보유)", "Materials for this step (price · have)", "Material für diesen Schritt (Preis · hast)", "Composants de l'étape (prix · avez)", "Materiales del paso (precio · tienes)", "Материалы шага (цена · есть)", "本步骤材料（价格 · 已有）", "本步驟材料（價格 · 已有）" },
    tipReuse = { "앞 단계에서 만든 것 %d개 사용", "Uses %d made in an earlier step", "Nutzt %d aus einem früheren Schritt", "Utilise %d d'une étape précédente", "Usa %d de un paso anterior", "Использует %d из прошлого шага", "使用之前步骤做出的 %d 个", "使用之前步驟做出的 %d 個" },
    tipLearnAt = { "배우는 곳", "Learn from", "Lernen bei", "Apprendre auprès de", "Aprender de", "Где изучить", "学习地点", "學習地點" },
    tipClick = {
        "클릭: 전문 기술 창에서 고르기 · Shift+클릭: 링크 · 오른쪽 클릭: 배우는 곳 지도에서 찾기",
        "Click: pick in the profession window · Shift-click: link · Right-click: where to learn on the map",
        "Klick: im Berufsfenster wählen · Umschalt-Klick: Link · Rechtsklick: Lernort auf der Karte",
        "Clic : choisir dans la fenêtre · Maj-clic : lien · Clic droit : où l'apprendre sur la carte",
        "Clic: elegir en la ventana · Mayús-clic: enlace · Clic derecho: dónde aprender en el mapa",
        "Щелчок: выбрать в окне · Shift-щелчок: ссылка · Правый щелчок: где изучить на карте",
        "点击：在专业窗口中选择 · Shift+点击：链接 · 右键：在地图上查找学习地点",
        "點擊：在專業視窗中選擇 · Shift+點擊：連結 · 右鍵：在地圖上查找學習地點",
    },
    tipNeed = { "필요 %d · 보유 %d · 살 것 %d", "Need %d · have %d · buy %d", "Benötigt %d · hast %d · kaufen %d", "Besoin %d · avez %d · acheter %d", "Necesitas %d · tienes %d · comprar %d", "Нужно %d · есть %d · купить %d", "需要 %d · 已有 %d · 购买 %d", "需要 %d · 已有 %d · 購買 %d" },
    tipItemPrice = { "단가 %s (%s)", "Unit price %s (%s)", "Stückpreis %s (%s)", "Prix unitaire %s (%s)", "Precio unidad %s (%s)", "Цена за шт. %s (%s)", "单价 %s（%s）", "單價 %s（%s）" },
    tipAuctionAt = { "경매장 시세 %s", "Auction price %s", "Auktionspreis %s", "Prix HV %s", "Precio de subasta %s", "Цена аукциона %s", "拍卖价格 %s", "拍賣價格 %s" },
    tipUses = { "쓰이는 단계", "Used in", "Verwendet in", "Utilisé dans", "Se usa en", "Используется в", "用于", "用於" },
    tipSellers = { "파는 곳 (게임에서 확인)", "Sold by (seen in the game)", "Verkauft von (im Spiel gesehen)", "Vendu par (vu en jeu)", "Lo vende (visto en el juego)", "Продаёт (замечено в игре)", "出售者（游戏中确认）", "販售者（遊戲中確認）" },
    tipFindMap = {
        "오른쪽 클릭: 지도에서 찾기",
        "Right-click: find on the map",
        "Rechtsklick: auf der Karte suchen",
        "Clic droit : chercher sur la carte",
        "Clic derecho: buscar en el mapa",
        "Правый щелчок: найти на карте",
        "右键：在地图上查找",
        "右鍵：在地圖上查找",
    },
    addToCart = {
        "경매장 장바구니에 담기",
        "Add to Auction Cart",
        "In Auktionskorb",
        "Panier HV",
        "Al carrito HV",
        "В корзину аукциона",
        "加入拍卖购物车",
        "加入拍賣購物車",
    },
    addToCartTip = {
        "부족한 경매장 재료를 BayzUI - Bags 경매장 장바구니에 한 번에 담습니다.",
        "Send all missing auction house reagents to the BayzUI - Bags auction cart.",
        "Legt fehlende Auktionsmaterialien in den Auktionskorb von BayzUI - Bags.",
        "Ajoute les composants manquants au panier HV de BayzUI - Bags.",
        "Añade los componentes faltantes al carrito de subastas de BayzUI - Bags.",
        "Добавляет недостающие реагенты в корзину аукциона BayzUI - Bags.",
        "将缺少的拍卖行材料一键添加到 BayzUI - Bags 拍卖购物车。",
        "將缺少的拍賣場材料一鍵加入 BayzUI - Bags 拍賣購物車。",
    },
    findSource = {
        "재료 구하기 위치 보기",
        "Find Reagent Source",
        "Material-Fundort",
        "Source du composant",
        "Ubicación de material",
        "Где добыть реагент",
        "查看材料来源位置",
        "查看材料來源位置",
    },
    findSourceShort = { "위치", "Find", "Ort", "Lieu", "Ver", "Где", "位置", "位置" },
    ahSearchShort = { "경매", "AH", "AH", "HV", "Sub.", "Аук.", "拍卖", "拍賣" },
    ahSearchRowTip = {
        "클릭: 열려 있는 경매장에서 이 재료 검색",
        "Click: search this reagent in the open Auction House",
        "Klick: dieses Material im offenen Auktionshaus suchen",
        "Clic : rechercher ce composant à l'HV ouvert",
        "Clic: buscar este material en la subasta abierta",
        "Щелчок: искать этот реагент на открытом аукционе",
        "点击：在已打开的拍卖行搜索此材料",
        "點擊：在已開啟的拍賣場搜尋此材料",
    },
    chipCrafts = { "제작 %d", "Crafts %d", "Herst. %d", "Fab. %d", "Fab. %d", "Созд. %d", "制作 %d", "製作 %d" },
    chipAH = { "경매 %s", "AH %s", "AH %s", "HV %s", "Sub. %s", "Аук. %s", "拍卖 %s", "拍賣 %s" },
    chipVendor = { "상점 %s", "Vend %s", "Händl. %s", "March. %s", "Vend. %s", "Торг. %s", "商人 %s", "商人 %s" },
    chipSaved = { "절약 %s", "Save %s", "Spar %s", "Écon. %s", "Ahorro %s", "Экон. %s", "省 %s", "省 %s" },
    chipNoPrice = { "시세 없음", "No AH data", "Keine Preise", "Sans prix HV", "Sin precios", "Нет цен", "无价格", "無價格" },
    findSourceTip = {
        "선택한(또는 첫 번째) 부족한 재료의 채집·드롭·낚시 위치를 표시합니다.",
        "Show where to gather or fish the selected (or first) missing reagent.",
        "Zeigt Sammel-, Beute- oder Angelorte für das gewählte (oder erste) fehlende Material.",
        "Affiche où récolter ou pêcher le composant manquant sélectionné (ou le premier).",
        "Muestra dónde recolectar o pescar el componente faltante seleccionado (o el primero).",
        "Показывает, где собрать или выловить выбранный (или первый) недостающий реагент.",
        "显示所选（或第一个）缺少材料的采集、掉落或钓鱼位置。",
        "顯示所選（或第一個）缺少材料的採集、掉落或釣魚位置。",
    },
    findFishTip = {
        "클릭: BayzUI - Fishing에서 낚시 위치 보기",
        "Click: Show fishing spot in BayzUI - Fishing",
        "Klick: Angelplatz in BayzUI - Fishing zeigen",
        "Clic : voir le lieu de pêche dans BayzUI - Fishing",
        "Clic: ver zona de pesca en BayzUI - Fishing",
        "Щелчок: показать место рыбалки в BayzUI - Fishing",
        "点击：在 BayzUI - Fishing 中查看钓鱼位置",
        "點擊：在 BayzUI - Fishing 中查看釣魚位置",
    },
    findMapTip = {
        "클릭: BayzUI - MapFinder에서 획득 위치 보기",
        "Click: Show item source in BayzUI - MapFinder",
        "Klick: Fundort in BayzUI - MapFinder zeigen",
        "Clic : voir la source dans BayzUI - MapFinder",
        "Clic: ver ubicación en BayzUI - MapFinder",
        "Щелчок: показать источник в BayzUI - MapFinder",
        "点击：在 BayzUI - MapFinder 中查看获取位置",
        "點擊：在 BayzUI - MapFinder 中查看取得位置",
    },
    tipHaveAlt = {
        "보유 상세: 내 캐릭터 %d + 부캐 %d",
        "Stock detail: own %d + alts %d",
        "Bestand: eigen %d + Twinks %d",
        "Stock : perso %d + rerolls %d",
        "Inventario: propio %d + alters %d",
        "Запас: свой %d + альты %d",
        "库存详情：当前角色 %d + 小号 %d",
        "庫存詳情：目前角色 %d + 分身 %d",
    },
    noMissing = {
        "위치를 찾을 부족한 재료가 없습니다.",
        "No missing reagents to locate.",
        "Keine fehlenden Materialien.",
        "Aucun composant manquant.",
        "No hay componentes faltantes.",
        "Нет недостающих реагентов.",
        "没有缺少的材料。",
        "沒有缺少的材料。",
    },
}

local function T(key, ...)
    local row = TEXT[key]
    if not row then return key end
    local text = row[LANGS[ns.ACTIVE_LANG] or 2] or row[2]
    if select("#", ...) > 0 then
        local ok, out = pcall(string.format, text, ...)
        return ok and out or text
    end
    return text
end
ns.LevelingText = T

local function money(copper)
    copper = floor((tonumber(copper) or 0) + 0.5)
    if copper >= 10000 then copper = floor(copper / 100 + 0.5) * 100 end
    if GetCoinTextureString then
        local ok, text = pcall(GetCoinTextureString, copper)
        if ok and type(text) == "string" and text ~= "" then return text end
    end
    local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "|cffffd100g|r" end
    if s > 0 then parts[#parts + 1] = s .. "|cffc7c7cfs|r" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "|cffeda55fc|r" end
    return table.concat(parts, " ")
end

local function age(at)
    local now = (GetServerTime and GetServerTime()) or time()
    local d = max(0, now - (tonumber(at) or now))
    if d < 60 then return T("now") end
    local span
    if d < 3600 then span = T("unitMin", floor(d / 60))
    elseif d < 86400 then span = T("unitHour", floor(d / 3600))
    else span = T("unitDay", floor(d / 86400)) end
    return T("ago", span)
end

local COLOR_HEX = { orange = "ff8040", yellow = "ffff00", green = "40bf40", grey = "808080", red = "ff2020" }
local COLOR_RGB = { orange = { 1, 0.5, 0.25 }, yellow = { 1, 1, 0 }, green = { 0.25, 0.75, 0.25 }, grey = { 0.5, 0.5, 0.5 } }
local MUTED = "|cffa7b9c5"
local CYAN = "|cff4bc8e8"

local function recipeName(r) return ns.GetLocalizedRecipeName and ns.GetLocalizedRecipeName(r) or tostring(r[R_SPELL]) end
local function itemName(id) return ns.ItemName and ns.ItemName(id) or ("#" .. tostring(id)) end
local function itemIcon(id) return ns.ItemIcon and ns.ItemIcon(id) or 134400 end
local function iconText(id, size) return "|T" .. tostring(itemIcon(id)) .. ":" .. (size or 12) .. ":" .. (size or 12) .. ":0:0|t" end
local function recipeIcon(r) return ns.ResolveRecipeDisplayIcon and ns.ResolveRecipeDisplayIcon(r) or 134400 end
local function colorWord(c) return "|cff" .. (COLOR_HEX[c] or "ffffff") .. T(c) .. "|r" end
local function pct(p) return floor((tonumber(p) or 0) * 100 + 0.5) end
local function padOn() return ns.GamePad and ns.GamePad.IsActive and ns.GamePad.IsActive() and true or false end
local function browser() return ns.RecipeBrowserWindow or {} end
local function flatButton(parent, w, h, accent, onClick)
    return browser().createRecipeFlatButton(parent, w, h, accent, onClick)
end

local function craftableNow(r)
    local n
    for _, re in ipairs(r[R_REAG] or {}) do
        local can = floor(Leveling.Owned(re[1]) / max(1, re[2]))
        n = n and min(n, can) or can
    end
    return n
end

local function sellersOf(item)
    local share = ns.Share
    if not (share and type(share.GetVendors) == "function" and type(share.SourceName) == "function") then return nil end
    local ok, vendors = pcall(share.GetVendors, item)
    if not ok or type(vendors) ~= "table" then return nil end
    local names, seen = {}, {}
    for _, npcID in ipairs(vendors) do
        local other = false
        if type(share.IsOtherSide) == "function" then
            local okSide, res = pcall(share.IsOtherSide, npcID)
            other = okSide and res == true
        end
        local okName, n = pcall(share.SourceName, "n" .. npcID, ns.ACTIVE_LANG)
        if not other and okName and type(n) == "string" and n ~= "" and not seen[n] then
            seen[n] = true
            names[#names + 1] = n
            if #names >= 4 then break end
        end
    end
    return #names > 0 and table.concat(names, ", ") or nil
end

local Panel = ns.LevelingPanel or {}
ns.LevelingPanel = Panel
local frame
local state = { prof = nil, plan = nil, rank = nil, maxRank = nil, stepOffset = 0, shopOffset = 0, lines = {}, shopLines = {}, selectedShopItem = nil }
local W, ROW_H, MAX_ROWS = 460, 18, 40
local HEADER_H = 30

function Panel.IsShown() return frame and frame:IsShown() or false end

local function makeRow(parent, onClick, onEnter)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(ROW_H)
    row.cur = row:CreateTexture(nil, "BACKGROUND")
    row.cur:SetAllPoints()
    row.cur:SetColorTexture(Theme.accent[1], Theme.accent[2], Theme.accent[3], 0.18)
    row.cur:Hide()
    row.head = row:CreateTexture(nil, "BACKGROUND")
    row.head:SetAllPoints()
    row.head:SetColorTexture(Theme.accent[1], Theme.accent[2], Theme.accent[3], 0.10)
    row.head:Hide()
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.bar = row:CreateTexture(nil, "ARTWORK")
    row.bar:SetPoint("TOPLEFT", 0, 0)
    row.bar:SetPoint("BOTTOMLEFT", 0, 0)
    row.bar:SetWidth(3)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(15, 15)
    row.icon:SetPoint("LEFT", 6, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", -4, 0)
    row.right:SetJustifyH("RIGHT")
    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.text:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", onClick)
    row:SetScript("OnEnter", onEnter)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

local function placeText(row, indent)
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", row, "LEFT", indent, 0)
    row.text:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
end

local function makeBox(parent)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    ns.UIKit:ApplyBackdrop(box)
    box:SetBackdropColor(unpack(Theme.bgSub))
    box:SetBackdropBorderColor(unpack(Theme.border))
    if ns.Skin then ns.Skin.Card(box) end
    box:EnableMouseWheel(true)
    if box.SetClipsChildren then box:SetClipsChildren(true) end
    box.rows = {}
    return box
end

local function addTag(tip)
    tip:AddDoubleLine(" ", "BayzUI - Professions", 0, 0, 0, 0.5, 0.5, 0.5)
    tip:Show()
    if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, tip) end
end

local function remainingCrafts(st)
    if not st or not st.recipe then return 0 end
    local rank = state.rank or st.from
    if rank < st.from or rank >= st.to then return st.crafts or 0 end
    local sum = 0
    for s = rank, st.to - 1 do
        local p = Leveling.Chance(st.recipe, s)
        if p > 0 then sum = sum + 1 / p end
    end
    return max(1, math.ceil(sum - 1e-6))
end

local function currentStep()
    local plan = state.plan
    if not plan then return nil end
    local rank = state.rank
    for _, st in ipairs(plan.steps) do
        if st.recipe and not st.tool and rank and rank >= st.from and rank < st.to then return st.toolStep or st end
    end
    for _, st in ipairs(plan.steps) do
        if st.recipe then return st end
    end
    return nil
end

function Panel.Select(st)
    if not st or not st.recipe then return end
    local r = st.recipe
    if st.kind ~= "learned" then
        local src = ns.GetLocalizedRecipeSourceText and ns.GetLocalizedRecipeSourceText(r) or ""
        print(PREFIX .. T("needLearn", recipeName(r), src))
        return
    end
    if padOn() then print(PREFIX .. T("padSelf")) return end
    local host = _G.ProfessionsFrame
    if not (host and host:IsShown()) then print(PREFIX .. T("openWindow")) return end
    local id, count = r[R_SPELL], remainingCrafts(st)
    local page = host.CraftingPage
    local list = page and page.RecipeList
    local done = false
    if C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo and list and list.SelectRecipe then
        local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, id)
        if ok and type(info) == "table" then done = pcall(list.SelectRecipe, list, info, true) end
    end
    if not done and C_TradeSkillUI and C_TradeSkillUI.OpenRecipe then done = pcall(C_TradeSkillUI.OpenRecipe, id) end
    if not done then print(PREFIX .. T("openWindow")) return end
    if count > 0 then
        C_Timer.After(0.15, function()
            local box = page and page.CreateMultipleInputBox
            if box and box.SetValue then pcall(box.SetValue, box, count) end
        end)
    end
end

local ENCHANT_PROF = 333
local KEY_BUTTON = "BayzUIProfessionLevelingCraftKey"

local function recipeIsEnchant(r)
    local ui, kinds = C_TradeSkillUI, Enum and Enum.TradeskillRecipeType
    if ui and type(ui.GetRecipeSchematic) == "function" and kinds and kinds.Enchant then
        local ok, s = pcall(ui.GetRecipeSchematic, r[R_SPELL], false)
        if ok and type(s) == "table" and s.recipeType ~= nil then return s.recipeType == kinds.Enchant end
    end
    return state.prof == ENCHANT_PROF and (tonumber(r[R_ITEM]) or 0) <= 0
end
Panel.RecipeIsEnchant = recipeIsEnchant

local function windowRecipe()
    local host = _G.ProfessionsFrame
    local form = host and host.CraftingPage and host.CraftingPage.SchematicForm
    if type(form) ~= "table" then return nil end
    local tr = form.transaction
    if not tr and type(form.GetTransaction) == "function" then
        local ok, t = pcall(form.GetTransaction, form)
        tr = ok and t or nil
    end
    if type(tr) ~= "table" or type(tr.GetRecipeID) ~= "function" then return nil end
    local ok, id = pcall(tr.GetRecipeID, tr)
    if not ok then return nil end
    return id, tr
end

local function validLocation(loc)
    if type(loc) ~= "table" or type(loc.IsValid) ~= "function" then return false end
    local ok, v = pcall(loc.IsValid, loc)
    return ok and v == true
end

local function guidOf(loc)
    if not (C_Item and type(C_Item.GetItemGUID) == "function") then return nil end
    local ok, g = pcall(C_Item.GetItemGUID, loc)
    return (ok and type(g) == "string") and g or nil
end

local function sellPrice(loc)
    if not (C_Item and type(C_Item.GetItemID) == "function" and type(C_Item.GetItemInfo) == "function") then return 0 end
    local ok, id = pcall(C_Item.GetItemID, loc)
    if not ok or not id then return 0 end
    local info = { pcall(C_Item.GetItemInfo, id) }
    return tonumber(info[12]) or 0
end

local function enchantTarget(id)
    local wid, tr = windowRecipe()
    if wid == id and tr and type(tr.GetEnchantAllocation) == "function" then
        local ok, item = pcall(tr.GetEnchantAllocation, tr)
        if ok and type(item) == "table" and type(item.GetItemLocation) == "function" then
            local okL, loc = pcall(item.GetItemLocation, item)
            if okL and validLocation(loc) then return loc end
        end
    end
    local ui = C_TradeSkillUI
    if not (ui and type(ui.GetEnchantItems) == "function" and C_Item and type(C_Item.GetItemLocation) == "function"
        and type(C_Item.IsBound) == "function") then
        return nil
    end
    local ok, guids = pcall(ui.GetEnchantItems, id)
    if not ok or type(guids) ~= "table" then return nil end
    local best, bestValue
    for _, guid in ipairs(guids) do
        local okL, loc = pcall(C_Item.GetItemLocation, guid)
        if okL and validLocation(loc) then
            local okE, worn = pcall(loc.IsEquipmentSlot, loc)
            local okB, bound = pcall(C_Item.IsBound, loc)
            if okE and not worn and okB and bound then
                if guid == state.lastTarget then return loc end
                local value = sellPrice(loc)
                if not bestValue or value < bestValue then best, bestValue = loc, value end
            end
        end
    end
    return best
end

local function targetName(loc)
    if not (loc and C_Item and type(C_Item.GetItemName) == "function") then return nil end
    local ok, name = pcall(C_Item.GetItemName, loc)
    return (ok and type(name) == "string") and name or nil
end

local function casting()
    if type(UnitCastingInfo) ~= "function" then return false end
    local name = UnitCastingInfo("player")
    if issecretvalue and issecretvalue(name) then return true end
    return name ~= nil
end

local replaceAsk
local function replaceDialog()
    if type(StaticPopup_FindVisible) ~= "function" then return nil end
    local ok, dialog = pcall(StaticPopup_FindVisible, "REPLACE_ENCHANT")
    if ok and type(dialog) == "table" and dialog.IsShown and dialog:IsShown() then return dialog end
    return nil
end

local function yesButton(dialog)
    local b = dialog.button1 or (dialog.ButtonContainer and dialog.ButtonContainer.Button1)
    if not b and type(dialog.GetName) == "function" then
        local name = dialog:GetName()
        b = name and _G[name .. "Button1"]
    end
    return b
end

function Panel.OnWatchEvent(event, old, new)
    if event == "REPLACE_ENCHANT" then
        local secret = issecretvalue and (issecretvalue(old) or issecretvalue(new))
        local same = not secret and type(old) == "string" and old ~= "" and old == new
        replaceAsk = { same = same and true or false, told = false }
    elseif event == "PLAYER_REGEN_ENABLED" then
        if state.keyPending then Panel.ApplyKey() end
    end
end

local watch = CreateFrame("Frame")
pcall(watch.RegisterEvent, watch, "REPLACE_ENCHANT")
pcall(watch.RegisterEvent, watch, "PLAYER_REGEN_ENABLED")
watch:SetScript("OnEvent", function(_, event, ...) Panel.OnWatchEvent(event, ...) end)

function Panel.Craft()
    local st = currentStep()
    if not st or not st.recipe then return end
    if st.kind ~= "learned" or padOn() then Panel.Select(st) return end
    local host = _G.ProfessionsFrame
    if not (host and host:IsShown()) then print(PREFIX .. T("openWindow")) return end

    local dialog = replaceDialog()
    if dialog then
        local yes = replaceAsk and replaceAsk.same and yesButton(dialog)
        if yes then
            pcall(yes.Click, yes)
        elseif replaceAsk and not replaceAsk.told then
            replaceAsk.told = true
            print(PREFIX .. T("craftAskOther"))
        end
        return
    end
    if casting() then return end
    local ui = C_TradeSkillUI
    if not ui then return end
    local r = st.recipe
    local id = r[R_SPELL]
    if windowRecipe() ~= id then Panel.Select(st) end
    if recipeIsEnchant(r) then
        if type(ui.CraftEnchant) ~= "function" then return end
        local loc = enchantTarget(id)
        if not loc then print(PREFIX .. T("craftNoTarget")) return end
        state.lastTarget = guidOf(loc) or state.lastTarget
        replaceAsk = nil
        pcall(ui.CraftEnchant, id, 1, {}, loc)
        return
    end
    if type(ui.CraftRecipe) ~= "function" then return end
    local count = max(1, remainingCrafts(st))
    if type(ui.GetRecipeInfo) == "function" then
        local ok, info = pcall(ui.GetRecipeInfo, id)
        local can = ok and type(info) == "table" and tonumber(info.numAvailable)
        if can then
            if can < 1 then print(PREFIX .. T("craftNoMats")) return end
            count = min(count, can)
        end
    end
    pcall(ui.CraftRecipe, id, count)
end

function Panel.ApplyKey()
    if not frame or type(SetOverrideBindingClick) ~= "function" or type(ClearOverrideBindings) ~= "function" then return end
    if InCombatLockdown() then state.keyPending = true return end
    state.keyPending = false
    ClearOverrideBindings(frame)
    local key = ns.DB and ns.DB.levelCraftKey
    local host = _G.ProfessionsFrame
    if type(key) == "string" and key ~= "" and frame:IsShown() and host and host:IsShown() and not padOn() then
        SetOverrideBindingClick(frame, true, key, KEY_BUTTON, "LeftButton")
    end
end

local MODIFIER_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true }

local function keyLabel()
    local key = ns.DB and ns.DB.levelCraftKey
    if type(key) ~= "string" or key == "" then return T("keyNone") end
    local shown = key
    if type(GetBindingText) == "function" then
        local ok, text = pcall(GetBindingText, key, "KEY_")
        if ok and type(text) == "string" and text ~= "" then shown = text end
    end
    return T("key", shown)
end

local function withModifiers(key)
    local out = ""
    if IsAltKeyDown() then out = out .. "ALT-" end
    if IsControlKeyDown() then out = out .. "CTRL-" end
    if IsShiftKeyDown() then out = out .. "SHIFT-" end
    return out .. key
end

function Panel.StopKeyCapture(key)
    local b = frame and frame.keyButton
    if not b or not b.capturing then return end
    b.capturing = false
    b:EnableKeyboard(false)
    b:EnableMouseWheel(false)
    if key then
        ns.DB.levelCraftKey = key
        Panel.ApplyKey()
    end
    b:SetText(keyLabel())
end

local function onKeyButtonClick(self, button)
    if button == "RightButton" then
        Panel.StopKeyCapture(nil)
        ns.DB.levelCraftKey = nil
        Panel.ApplyKey()
        self:SetText(keyLabel())
        return
    end
    if self.capturing then Panel.StopKeyCapture(nil) return end
    if InCombatLockdown() then return end
    self.capturing = true
    self:EnableKeyboard(true)
    if self.SetPropagateKeyboardInput then pcall(self.SetPropagateKeyboardInput, self, false) end
    self:EnableMouseWheel(true)
    self:SetText(T("keyWait"))
end

local function onKeyButtonKey(self, key)
    if not self.capturing or MODIFIER_KEYS[key] then return end
    if key == "ESCAPE" then Panel.StopKeyCapture(nil) return end
    Panel.StopKeyCapture(withModifiers(key))
end

local function lineItem(line)
    return line and (line.buy and line.buy.item or line.make and line.make.item) or nil
end

local function onStepClick(self, button)
    local line = self.line
    local st = line and line.step
    if not st or not st.recipe then return end
    if IsModifiedClick and IsModifiedClick("CHATLINK") and browser().linkRecipe then
        browser().linkRecipe(st.recipe, st.recipe[R_ITEM])
        return
    end
    if button == "RightButton" then
        if browser().findRecipeOnMap then browser().findRecipeOnMap(st.recipe) end
        return
    end
    Panel.Select(st)
end

local function onStepEnter(self)
    local line = self.line
    local st = line and line.step
    if not st or not st.recipe then return end
    local r = st.recipe
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(recipeName(r), unpack(Theme.accent))
    if st.tool then
        local forName = st.forStep and st.forStep.recipe and recipeName(st.forStep.recipe) or "?"
        GameTooltip:AddLine(T("tipTool", forName), 1, 0.82, 0, true)
    else
        GameTooltip:AddLine(T("tipRange", st.from, st.to, st.crafts or 0), 0.93, 0.96, 0.97)
    end
    GameTooltip:AddLine(T("tipChance", pct(st.chance), pct(st.lastChance or st.chance)), 0.93, 0.96, 0.97)
    local segs = {}
    for _, seg in ipairs(st.segments or {}) do
        segs[#segs + 1] = colorWord(seg.color) .. " " .. seg.from .. "-" .. seg.to
    end
    if #segs > 0 then GameTooltip:AddLine(table.concat(segs, "  "), 1, 1, 1) end
    GameTooltip:AddLine(T("tipCost", st.unknown and T("noPrice") or money(st.cost)), 0.93, 0.96, 0.97)
    if st.kind ~= "learned" then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(T("tipLearnAt"), unpack(Theme.accent))
        if st.kind == "other" then GameTooltip:AddLine(T("obtainTip"), 1, 0.82, 0, true) end
        local src = ns.GetLocalizedRecipeSourceText and ns.GetLocalizedRecipeSourceText(r) or ""
        if src ~= "" then GameTooltip:AddLine(src, 0.93, 0.96, 0.97, true) end
        if browser().sharedSourceText then
            local ok, seen = pcall(browser().sharedSourceText, r)
            if ok and type(seen) == "string" then GameTooltip:AddLine(seen, 0.93, 0.96, 0.97, true) end
        end
    end
    local crafts = st.crafts or 0

    if crafts <= 1 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(T("tipStepMatsOne"), unpack(Theme.accent))
        for _, re in ipairs(r[R_REAG] or {}) do
            local unit = Prices.Unit(re[1])
            local price = unit and money(unit * re[2]) or T("noPrice")
            GameTooltip:AddDoubleLine(iconText(re[1], 14) .. " " .. itemName(re[1]) .. " ×" .. re[2],
                price .. "  |cffa8bac4" .. tostring(Leveling.Owned(re[1])) .. "|r", 0.93, 0.96, 0.97, 0.93, 0.96, 0.97)
        end
    else
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(T("tipPer"), unpack(Theme.accent))
        for _, re in ipairs(r[R_REAG] or {}) do
            local unit = Prices.Unit(re[1])
            GameTooltip:AddDoubleLine(iconText(re[1], 14) .. " " .. itemName(re[1]) .. " ×" .. re[2],
                unit and money(unit * re[2]) or T("noPrice"), 0.93, 0.96, 0.97, 0.93, 0.96, 0.97)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(T("tipStepMats"), unpack(Theme.accent))
        for _, re in ipairs(r[R_REAG] or {}) do
            GameTooltip:AddDoubleLine(iconText(re[1], 14) .. " " .. itemName(re[1]) .. " ×" .. (re[2] * crafts),
                tostring(Leveling.Owned(re[1])), 0.93, 0.96, 0.97, 0.66, 0.73, 0.77)
        end
    end
    if st.reuse then
        for item, n in pairs(st.reuse) do
            GameTooltip:AddLine(T("tipReuse", n) .. ": " .. itemName(item), 0.29, 0.78, 0.91, true)
        end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(T("tipClick"), 0.29, 0.78, 0.91, true)
    addTag(GameTooltip)
end

local function onShopClick(self, button)
    local item = lineItem(self.line)
    if not item then return end
    if IsModifiedClick and IsModifiedClick("CHATLINK") and browser().linkRecipe then
        browser().linkRecipe(nil, item)
        return
    end
    if button == "RightButton" then
        if ns.ShowReagentSource then
            ns.ShowReagentSource(item, itemName(item))
        elseif browser().launchInMapFinder then
            browser().launchInMapFinder(itemName(item))
        end
        return
    end
    if self.line and self.line.buy and self.line.buy.buy > 0 then
        state.selectedShopItem = item
        if frame and frame:IsShown() then Panel.Draw() end
    end
end

function Panel.CollectMissingAuctionItems()
    local items = {}
    local plan = state.plan
    if not (plan and type(plan.buy) == "table") then return items end
    for _, b in ipairs(plan.buy) do
        local isAH = ns.IsAuctionReagent and ns.IsAuctionReagent(b.item, b.source) or (b.source ~= "vendor")
        if b.buy and b.buy > 0 and isAH then
            items[#items + 1] = {
                itemID = b.item,
                name = itemName(b.item),
                count = b.buy,
                source = "BayzUI-Professions",
            }
        end
    end
    return items
end

function Panel.SendMissingToCart()
    local items = Panel.CollectMissingAuctionItems()
    if ns.SendMissingToAuctionCart then
        return ns.SendMissingToAuctionCart(items)
    end
    return false, "unavailable"
end

function Panel.ShowSelectedReagentSource(explicitItemID)
    local id = tonumber(explicitItemID)
    if not id and state.plan and type(state.plan.buy) == "table" then
        for _, b in ipairs(state.plan.buy) do
            if b.buy > 0 and b.item == state.selectedShopItem then id = b.item break end
        end
        if not id then
            for _, b in ipairs(state.plan.buy) do
                if b.buy > 0 then id = b.item break end
            end
        end
    end
    if not id then
        print(PREFIX .. T("noMissing"))
        return false, "empty"
    end
    if ns.ShowReagentSource then
        return ns.ShowReagentSource(id, itemName(id))
    elseif browser().launchInMapFinder then
        return browser().launchInMapFinder(itemName(id)), "mapfinder_slash"
    end
    return false, "unavailable"
end

local function stepsText(steps)
    local names = {}
    for _, st in ipairs(steps or {}) do
        if st.tool then
            names[#names + 1] = T("toolTag") .. " " .. recipeName(st.recipe)
        elseif st.recipe then
            names[#names + 1] = st.from .. "-" .. st.to .. " " .. recipeName(st.recipe)
        end
        if #names >= 4 then break end
    end
    for _, m in ipairs(steps and steps.made or {}) do
        names[#names + 1] = T("makeN", m.crafts) .. ": " .. itemName(m.item)
    end
    return table.concat(names, "\n")
end

local function onShopEnter(self)
    local line = self.line
    local item = lineItem(line)
    if not item then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

    local QA = ns.QuickCraftAdvisor
    if QA and QA.holdTooltipTag then QA.holdTooltipTag(GameTooltip, true) end
    pcall(GameTooltip.SetItemByID, GameTooltip, item)
    if QA and QA.holdTooltipTag then QA.holdTooltipTag(GameTooltip, false) end
    GameTooltip:AddLine(" ")
    local row = line.buy or line.make
    if line.buy then
        GameTooltip:AddLine(T("tipNeed", row.need, row.have, row.buy), 0.93, 0.96, 0.97)
        if Leveling.OwnedStock then
            local _, ownCnt, altCnt = Leveling.OwnedStock(item)
            if altCnt and altCnt > 0 then
                GameTooltip:AddLine(T("tipHaveAlt", ownCnt, altCnt), 0.29, 0.78, 0.91)
            end
        end
    else
        GameTooltip:AddLine(T("needHave", row.need, row.have) .. " · " .. T("makeN", row.crafts), 0.93, 0.96, 0.97)
    end
    local unit, src, reporters = Prices.Unit(item)
    if unit then
        local srcText = src == "vendor" and T("vendor")
            or (src == "community" and (ns.IS_KO and ("커뮤니티 시세 (" .. (reporters or 1) .. "명)") or ("Community (" .. (reporters or 1) .. ")")))
            or T("auction")
        GameTooltip:AddLine(T("tipItemPrice", money(unit), srcText), 0.93, 0.96, 0.97)
    end
    local ah, at, ahFrom, _, ahReporters = Prices.Auction(item)
    if ah and at and at > 0 then
        if ahFrom == "community" then
            local cTag = ns.IS_KO and ("커뮤니티 시세 (" .. (ahReporters or 1) .. "명)") or ("Community (" .. (ahReporters or 1) .. ")")
            GameTooltip:AddLine(cTag .. " · " .. money(ah) .. " · " .. age(at), 0.56, 0.84, 0.94)
        else
            GameTooltip:AddLine(T("tipAuctionAt", money(ah)) .. " · " .. age(at), 0.66, 0.73, 0.77)
        end
    end
    local sellers = (Prices.Vendor(item) or line.buy and line.buy.source == "vendor") and sellersOf(item)
    if sellers then
        GameTooltip:AddLine(T("tipSellers") .. ": " .. sellers, 0.67, 0.89, 0.42, true)
    end
    local uses = stepsText(row.steps)
    if uses ~= "" then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(T("tipUses"), unpack(Theme.accent))
        GameTooltip:AddLine(uses, 0.93, 0.96, 0.97, true)
    end
    if SlashCmdList and SlashCmdList.BAYZUIMAPFINDER then GameTooltip:AddLine(T("tipFindMap"), 0.29, 0.78, 0.91) end

    if ns.NoteTooltipLines and ns.FlushTooltipTag then
        ns.NoteTooltipLines(GameTooltip)
        ns.FlushTooltipTag(GameTooltip)
        GameTooltip:Show()
        if _G.BayzUITooltipTagSizer and _G.BayzUITooltipTagSizer.Refit then pcall(_G.BayzUITooltipTagSizer.Refit, GameTooltip) end
    else
        addTag(GameTooltip)
    end
end

local function stepDetail(st)
    local parts = {}
    local per = {}
    for _, re in ipairs(st.recipe[R_REAG] or {}) do
        per[#per + 1] = iconText(re[1]) .. itemName(re[1]) .. "×" .. re[2]
    end
    if #per > 0 then parts[#parts + 1] = table.concat(per, " ") end
    for i = 2, #(st.segments or {}) do
        local seg = st.segments[i]
        parts[#parts + 1] = T("turns", colorWord(seg.color), seg.from)
    end
    local now = craftableNow(st.recipe)
    if now then parts[#parts + 1] = T("canNow", now) end
    return table.concat(parts, "  ·  ")
end

local function buildLines(plan, notes)
    local lines = {}
    for _, msg in ipairs(notes) do lines[#lines + 1] = { msg = msg } end
    for _, st in ipairs(plan and plan.steps or {}) do
        for _, item in ipairs(st.buyTools or {}) do lines[#lines + 1] = { note = { toolBuy = item } } end
        if st.recipe then
            lines[#lines + 1] = { step = st }
            lines[#lines + 1] = { step = st, detail = true }
        else
            lines[#lines + 1] = { note = st }
        end
    end
    return lines
end

local function buildShopLines(plan)
    local lines = {}
    if not plan then return lines end
    local groups = {
        { key = "grpMake", rows = {} }, { key = "grpAuction", rows = {}, total = plan.byAuction },
        { key = "grpVendor", rows = {}, total = plan.byVendor }, { key = "grpUnknown", rows = {} },
        { key = "grpEnough", rows = {} },
    }
    for _, m in ipairs(plan.make) do table.insert(groups[1].rows, { make = m }) end
    for _, b in ipairs(plan.buy) do
        local g
        if b.buy <= 0 then g = groups[5]
        elseif not b.unit then g = groups[4]
        elseif b.source == "vendor" then g = groups[3]
        else g = groups[2] end
        table.insert(g.rows, { buy = b })
    end
    for _, g in ipairs(groups) do
        if #g.rows > 0 then
            lines[#lines + 1] = { header = g.key, total = g.total, count = #g.rows }
            for _, row in ipairs(g.rows) do lines[#lines + 1] = row end
        end
    end
    return lines
end

local function visibleRows(box)
    local h = box:GetHeight() or 0
    return max(1, min(MAX_ROWS, floor((h - 6) / ROW_H)))
end

local function ensureRows(box, count, onClick, onEnter)
    for i = #box.rows + 1, count do
        local row = makeRow(box, onClick, onEnter)
        row:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3 - (i - 1) * ROW_H)
        row:SetPoint("RIGHT", box, "RIGHT", -3, 0)
        box.rows[i] = row
    end
end

local function drawSteps()
    local box = frame.stepsBox
    local n = visibleRows(box)
    ensureRows(box, n, onStepClick, onStepEnter)
    local lines = state.lines
    state.stepOffset = max(0, min(state.stepOffset, #lines - n))
    local stepOverflow = #lines > n
    local cur = currentStep()
    for i, row in ipairs(box.rows) do
        row:SetPoint("RIGHT", box, "RIGHT", stepOverflow and -11 or -3, 0)
        local line = (i <= n) and lines[state.stepOffset + i] or nil
        row.line = line
        row.cur:Hide()
        row.head:Hide()
        row.bar:Hide()
        row.icon:Hide()
        if not line then
            row:Hide()
        else
            row:Show()
            local st = line.step
            if st and st.recipe then
                local color = COLOR_RGB[st.color] or COLOR_RGB.orange
                row.bar:SetColorTexture(color[1], color[2], color[3], line.detail and 0.35 or 0.9)
                row.bar:Show()
                if st == cur then row.cur:Show() end
                if line.detail then
                    placeText(row, 26)
                    row.text:SetText(MUTED .. stepDetail(st) .. "|r")
                    row.right:SetText(MUTED .. T("chanceRange", pct(st.chance), pct(st.lastChance or st.chance)) .. "|r")
                else
                    row.icon:SetTexture(recipeIcon(st.recipe))
                    row.icon:Show()
                    placeText(row, 26)
                    local name = "|cff" .. (COLOR_HEX[st.color] or "ffffff") .. recipeName(st.recipe) .. "|r"
                    if st.kind == "trainer" then
                        name = name .. "  " .. CYAN .. T("learnTag") .. "|r"
                    elseif st.kind == "other" then
                        name = name .. "  |cffffd100" .. T("obtainTag") .. "|r"
                    end
                    if st.tool then
                        row.text:SetText("|cffffd100" .. T("toolTag") .. "|r  " .. name)
                    else
                        row.text:SetText(string.format("%d-%d  %s", st.from, st.to, name))
                    end
                    row.right:SetText("×" .. (st.crafts or 0) .. "  " .. (st.unknown and ("|cffff8040" .. T("noPrice") .. "|r") or money(st.cost)))
                end
            else
                placeText(row, 8)
                row.right:SetText("")
                local note = line.note
                if note and note.train then
                    row.text:SetText("|cffffd100" .. T("train", note.at) .. "|r")
                elseif note and note.gap then
                    row.text:SetText("|cff808080" .. T("gap", note.from, note.to) .. "|r")
                elseif note and note.toolBuy then
                    row.icon:SetTexture(itemIcon(note.toolBuy))
                    row.icon:Show()
                    placeText(row, 26)
                    row.text:SetText("|cffffd100" .. T("toolBuy", itemName(note.toolBuy)) .. "|r")
                else
                    row.text:SetText(MUTED .. (line.msg or "") .. "|r")
                end
            end
        end
    end
    if box.scrollBar then box.scrollBar:Sync() end
end

local function ensureShopFindButton(row)
    if row.findBtn then return row.findBtn end
    local btn = flatButton(row, 38, 16, "blue", function()
        local b = row.line and row.line.buy
        if b and b.item then Panel.ShowSelectedReagentSource(b.item) end
    end)
    btn:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    btn:SetText(T("findSourceShort"))
    btn:HookScript("OnEnter", function(self)
        local b = row.line and row.line.buy
        if not b then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(T("findSource"), unpack(Theme.cyan))
        local isFish = ns.IsFishReagent and ns.IsFishReagent(b.item)
        GameTooltip:AddLine(isFish and T("findFishTip") or T("findMapTip"), 0.93, 0.96, 0.97, true)
        addTag(GameTooltip)
    end)
    btn:HookScript("OnLeave", GameTooltip_Hide)
    btn:Hide()
    row.findBtn = btn
    return btn
end

local function ensureShopAhButton(row)
    if row.ahBtn then return row.ahBtn end
    local btn = flatButton(row, 34, 16, "gold", function()
        local b = row.line and row.line.buy
        if b and b.item and ns.SearchAuctionHouse then
            ns.SearchAuctionHouse(itemName(b.item))
        end
    end)
    btn:SetText(T("ahSearchShort"))
    btn:HookScript("OnEnter", function(self)
        local b = row.line and row.line.buy
        if not b then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(itemName(b.item), unpack(Theme.accent))
        GameTooltip:AddLine(T("ahSearchRowTip"), 0.93, 0.96, 0.97, true)
        addTag(GameTooltip)
    end)
    btn:HookScript("OnLeave", GameTooltip_Hide)
    btn:Hide()
    row.ahBtn = btn
    return btn
end

local function drawShop()
    local box = frame.shopBox
    local n = visibleRows(box)
    ensureRows(box, n, onShopClick, onShopEnter)
    local lines = state.shopLines
    state.shopOffset = max(0, min(state.shopOffset, #lines - n))
    local shopOverflow = #lines > n
    for i, row in ipairs(box.rows) do
        row:SetPoint("RIGHT", box, "RIGHT", shopOverflow and -11 or -3, 0)
        local line = (i <= n) and lines[state.shopOffset + i] or nil
        row.line = line
        row.cur:Hide()
        row.head:Hide()
        row.bar:Hide()
        row.icon:Hide()
        if row.findBtn then row.findBtn:Hide() end
        if row.ahBtn then row.ahBtn:Hide() end
        row.right:ClearAllPoints()
        row.right:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        if not line then
            row:Hide()
        elseif line.header then
            row:Show()
            row.head:Show()
            placeText(row, 8)
            row.text:SetText("|cffeba86a" .. T(line.header) .. "|r")
            row.right:SetText(line.total and money(line.total) or (MUTED .. T("countN", line.count) .. "|r"))
        else
            row:Show()
            row.icon:Show()
            placeText(row, 26)
            if line.make then
                local m = line.make
                row.icon:SetTexture(itemIcon(m.item))
                row.text:SetText(itemName(m.item) .. "  " .. MUTED .. T("needHave", m.need, m.have) .. "|r")
                row.right:SetText(CYAN .. T("makeN", m.crafts) .. "|r")
            else
                local b = line.buy
                row.icon:SetTexture(itemIcon(b.item))
                local hex = ns.QualityHex and ns.QualityHex(b.item) or "|cffffffff"
                if b.buy <= 0 then
                    row.text:SetText(hex .. itemName(b.item) .. "|r  " .. MUTED .. T("needHave", b.need, b.have) .. "|r")
                    row.right:SetText("")
                else
                    if state.selectedShopItem == b.item then row.cur:Show() end
                    local findBtn = ensureShopFindButton(row)
                    findBtn:SetText(T("findSourceShort"))
                    findBtn:Show()
                    local ahBtn = ensureShopAhButton(row)
                    ahBtn:ClearAllPoints()
                    ahBtn:SetPoint("RIGHT", findBtn, "LEFT", -3, 0)
                    ahBtn:SetText(T("ahSearchShort"))
                    ahBtn:Show()
                    row.right:ClearAllPoints()
                    row.right:SetPoint("RIGHT", ahBtn, "LEFT", -4, 0)
                    if b.unit then
                        row.text:SetText(hex .. itemName(b.item) .. "|r  " .. MUTED .. T("countHave", b.buy, b.have) .. "|r")
                        row.right:SetText(MUTED .. T("each", money(b.unit)) .. "|r  " .. money(b.cost))
                    else
                        row.text:SetText(hex .. itemName(b.item) .. "|r  " .. MUTED .. T("countHave", b.buy, b.have) .. "|r")
                        row.right:SetText("|cffff8040" .. T("noPrice") .. "|r")
                    end
                end
            end
        end
    end
    if box.scrollBar then box.scrollBar:Sync() end
end

local function drawSkillBar()
    local bar = frame.skillBar
    local rank, maxRank, target = state.rank, state.maxRank, state.target or Leveling.MAX_SKILL
    local top = Leveling.MAX_SKILL
    bar:SetMinMaxValues(0, top)
    bar:SetValue(rank or 0)
    local w = bar:GetWidth() or (W - 28)
    for i, tier in ipairs(Leveling.TIERS) do
        local mark = bar.marks[i]
        mark:ClearAllPoints()
        mark:SetPoint("TOP", bar, "TOPLEFT", w * tier / top, 0)
        mark:SetPoint("BOTTOM", bar, "BOTTOMLEFT", w * tier / top, 0)
    end
    bar.cap:SetShown(maxRank and maxRank > 0 and maxRank < top and true or false)
    if maxRank and maxRank > 0 then
        bar.cap:ClearAllPoints()
        bar.cap:SetPoint("TOP", bar, "TOPLEFT", w * maxRank / top, 2)
        bar.cap:SetPoint("BOTTOM", bar, "BOTTOMLEFT", w * maxRank / top, -2)
    end
    bar.goal:ClearAllPoints()
    bar.goal:SetPoint("TOP", bar, "TOPLEFT", w * target / top, 3)
    bar.goal:SetPoint("BOTTOM", bar, "BOTTOMLEFT", w * target / top, -3)
    if not rank then
        bar.text:SetText(T("notLearned", target))
    elseif maxRank and maxRank > 0 then
        bar.text:SetText(T("skillBar", rank, maxRank, target))
    else
        bar.text:SetText(T("skillBarNoCap", rank, target))
    end
end

function Panel.Draw()
    if not (frame and frame:IsShown()) then return end
    local prof = ns.PROF_BY_ID and ns.PROF_BY_ID[state.prof]
    local profName = prof and ns.GetLocalizedProfessionName(prof) or "?"
    frame.icon:SetTexture(prof and prof.icon or 134400)
    frame.title:SetText(T("title", profName))
    ns.UIKit:FitFontString(frame.title, W - 200, 1)
    drawSkillBar()
    frame.targetValue:SetText(tostring(state.target or "-"))
    frame.trainer:SetChecked(ns.DB.levelTrainer ~= false)
    local at, src = Prices.Status()
    if frame.priceChip then
        if at then
            local who = (src == "tooltip" and " · Tooltip") or (src == "bags" and " · Bags") or ""
            frame.priceChip.label:SetText("|cff7ddc8a" .. age(at) .. "|r|cff9aa7b0" .. who .. "|r")
            frame.priceChip._tip = T("priceAge", age(at)) .. who
            frame.priceChip:SetBackdropBorderColor(0.337, 0.784, 0.588, 0.85)
        else
            frame.priceChip.label:SetText("|cffEA837E" .. T("chipNoPrice") .. "|r")
            frame.priceChip._tip = ns.NoAuctions() and ns.L.ahSearchClosed or T("priceNone")
            frame.priceChip:SetBackdropBorderColor(0.878, 0.388, 0.361, 0.85)
        end
        ns.UIKit:FitFontString(frame.priceChip.label, frame.priceChip:GetWidth() - 8, 1)
    end
    frame.priceText:SetText("")
    frame.scanButton:SetAlpha(Prices.AuctionOpen() and 1 or 0.5)
    local plan = state.plan
    if frame.kpiChips then
        if plan and plan.totalCrafts > 0 then
            local vals = {
                { T("chipCrafts", plan.totalCrafts), "steel" },
                { T("chipAH", money(plan.byAuction)), "gold" },
                { T("chipVendor", money(plan.byVendor)), "blue" },
            }
            if plan.saved > 0 then vals[#vals + 1] = { T("chipSaved", money(plan.saved)), "green" } end
            local cx = 0
            local n = #vals
            local gap = 4
            local cw = math.floor((W - 24 - gap * (n - 1)) / n)
            for idx, chip in ipairs(frame.kpiChips) do
                local v = vals[idx]
                if v then
                    chip:ClearAllPoints()
                    chip:SetPoint("TOPLEFT", frame.summaryBar, "TOPLEFT", cx, 0)
                    chip:SetSize(cw, 18)
                    chip.label:SetText(v[1])
                    ns.UIKit:FitFontString(chip.label, cw - 6, 1)
                    if v[2] == "gold" then chip:SetBackdropBorderColor(0.922, 0.659, 0.416, 0.75)
                    elseif v[2] == "blue" then chip:SetBackdropBorderColor(0.294, 0.784, 0.910, 0.75)
                    elseif v[2] == "green" then chip:SetBackdropBorderColor(0.337, 0.784, 0.588, 0.80)
                    else chip:SetBackdropBorderColor(unpack(Theme.border)) end
                    chip:Show()
                    cx = cx + cw + gap
                else
                    chip:Hide()
                end
            end
        else
            for _, chip in ipairs(frame.kpiChips) do chip:Hide() end
        end
    end
    frame.summary:SetText("")
    drawSteps()
    drawShop()
    if frame.cartButton then
        local missingAH = Panel.CollectMissingAuctionItems()
        frame.cartButton:SetText(T("addToCart"))
        if frame.cartButton.SetDisabledVisual then frame.cartButton:SetDisabledVisual(#missingAH == 0) end
    end
    if frame.sourceButton then
        local anyMissing = false
        for _, b in ipairs(plan and plan.buy or {}) do
            if b.buy > 0 then anyMissing = true break end
        end
        frame.sourceButton:SetText(T("findSource"))
        if frame.sourceButton.SetDisabledVisual then frame.sourceButton:SetDisabledVisual(not anyMissing) end
    end
    if plan and (#plan.buy > 0 or #plan.make > 0) then
        if #plan.unknown > 0 then
            frame.total:SetText(T("totalUnknown", money(plan.total), #plan.unknown))
        else
            frame.total:SetText(T("total", money(plan.total)))
        end
    else
        frame.total:SetText("")
    end
    local st = currentStep()
    if st then
        frame.nextButton:SetText(T("next", recipeName(st.recipe), remainingCrafts(st)))
        frame.nextButton:SetAlpha(1)
    else
        frame.nextButton:SetText(T("nextNone"))
        frame.nextButton:SetAlpha(0.5)
    end
    if st and st.kind == "learned" then
        local n = remainingCrafts(st)
        frame.craftButton:SetText(recipeIsEnchant(st.recipe) and T("craftEnchant", n) or T("craft", n))
        frame.craftButton:SetAlpha(1)
    else
        frame.craftButton:SetText(T("craftNone"))
        frame.craftButton:SetAlpha(0.5)
    end
    if not frame.keyButton.capturing then frame.keyButton:SetText(keyLabel()) end
    if ns.UpdateTabChecks then ns.UpdateTabChecks() end
end

local function defaultTarget()
    return Leveling.MAX_SKILL
end

local function targetFor(prof, from)
    ns.DB.levelTarget = type(ns.DB.levelTarget) == "table" and ns.DB.levelTarget or {}
    local t = tonumber(ns.DB.levelTarget[prof])
    if not t or t <= from then t = defaultTarget() end
    return max(min(from + 1, Leveling.MAX_SKILL), min(Leveling.MAX_SKILL, t))
end

function Panel.Refresh()
    if not (frame and frame:IsShown()) then return end
    local prof = state.prof
    local data = prof and ns.Data and ns.Data[prof]
    state.lines, state.shopLines, state.plan = {}, {}, nil
    if not data then Panel.Draw() return end
    local rank, maxRank = Leveling.SkillOf(prof)
    state.rank, state.maxRank = rank, maxRank
    local from = rank or 1
    state.target = targetFor(prof, from)
    local notes = {}
    if Leveling.GATHERING[prof] then
        state.lines = buildLines(nil, { T("gather") })
        Panel.Draw()
        return
    end
    if not rank then notes[#notes + 1] = T("learnProf") end
    if prof == Leveling.MINING then notes[#notes + 1] = T("miningNote") end
    if from >= state.target then
        notes[#notes + 1] = T("done")
        state.lines = buildLines(nil, notes)
        Panel.Draw()
        return
    end
    local learned = Leveling.LearnedSet(prof)
    local plan = Leveling.BuildPlan(data.recipes, {
        from = from, to = state.target, maxRank = rank and maxRank or nil,
        usable = Leveling.UsableFn(learned, ns.DB.levelTrainer ~= false, true),
        price = Prices.Unit, owned = Leveling.Owned,
    })
    state.plan = plan
    state.lines = buildLines(plan, notes)
    state.shopLines = buildShopLines(plan)
    Panel.Draw()
end

local pending = false
function Panel.QueueRefresh()
    if pending or not (frame and frame:IsShown()) then return end
    pending = true
    C_Timer.After(0.3, function()
        pending = false
        Panel.Refresh()
    end)
end
Prices.OnChanged(Panel.QueueRefresh)

local TOP = HEADER_H + 112

function Panel.Layout()
    if not frame then return end
    local h = frame:GetHeight() or 640
    local bottom = 96
    local avail = max(220, h - TOP - bottom)
    local stepsH = floor(avail * 0.48) - 18
    local shopH = avail - stepsH - 42
    frame.stepsLabel:ClearAllPoints()
    frame.stepsLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -TOP)
    frame.stepsBox:ClearAllPoints()
    frame.stepsBox:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -TOP - 16)
    frame.stepsBox:SetPoint("RIGHT", frame, "RIGHT", -10, 0)
    frame.stepsBox:SetHeight(stepsH)
    frame.shopLabel:ClearAllPoints()
    frame.shopLabel:SetPoint("TOPLEFT", frame.stepsBox, "BOTTOMLEFT", 4, -8)
    if frame.cartButton then
        frame.cartButton:ClearAllPoints()
        frame.cartButton:SetPoint("TOPRIGHT", frame.stepsBox, "BOTTOMRIGHT", 0, -5)
    end
    if frame.sourceButton and frame.cartButton then
        frame.sourceButton:ClearAllPoints()
        frame.sourceButton:SetPoint("RIGHT", frame.cartButton, "LEFT", -4, 0)
    end
    frame.shopBox:ClearAllPoints()
    frame.shopBox:SetPoint("TOPLEFT", frame.stepsBox, "BOTTOMLEFT", 0, -28)
    frame.shopBox:SetPoint("RIGHT", frame, "RIGHT", -10, 0)
    frame.shopBox:SetHeight(shopH)
end

function Panel.Dock()
    local host = browser().resolveHostFrame and browser().resolveHostFrame()
    frame:ClearAllPoints()
    if host and host:IsShown() then
        frame.docked = true
        local right, offset = host:GetRight(), 2
        if right and browser().sideTabs then
            for _, tab in ipairs(browser().sideTabs()) do
                local l = tab:IsShown() and tab:GetLeft()
                local r = l and tab:GetRight()
                if l and r and l >= right - 12 then offset = max(offset, r - right + 2) end
            end
        end
        frame:SetPoint("TOPLEFT", host, "TOPRIGHT", offset, 0)
        local hostH = (host:GetHeight() or 640) * (host:GetEffectiveScale() or 1) / (frame:GetEffectiveScale() or 1)
        frame:SetHeight(max(520, min(780, hostH)))
    else
        frame.docked = false
        local pos = ns.DB.levelPos
        if type(pos) == "table" and pos[1] then
            frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        else
            frame:SetPoint("CENTER", UIParent, "CENTER", 260, 0)
        end
        frame:SetHeight(640)
    end
    Panel.Layout()
end

local function showProfMenu(owner)
    local menu = frame.profMenu
    if menu:IsShown() then menu:Hide() return end
    for _, b in ipairs(menu.buttons) do b:Hide() end
    local list, ranks = {}, {}
    for _, p in ipairs(ns.PROFESSIONS or {}) do
        if ns.Data[p.id] and not Leveling.GATHERING[p.id] then
            list[#list + 1] = p
            ranks[p.id] = Leveling.SkillOf(p.id)
        end
    end
    table.sort(list, function(a, b)
        local la, lb = ranks[a.id] and 1 or 0, ranks[b.id] and 1 or 0
        if la ~= lb then return la > lb end
        return ns.GetLocalizedProfessionName(a) < ns.GetLocalizedProfessionName(b)
    end)
    for i, p in ipairs(list) do
        local b = menu.buttons[i]
        if not b then
            b = flatButton(menu, 170, 20, false)
            b:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * 22)
            menu.buttons[i] = b
        end
        local rank = ranks[p.id]
        b:SetText(rank and (ns.GetLocalizedProfessionName(p) .. "  " .. MUTED .. rank .. "|r")
            or ("|cff808080" .. ns.GetLocalizedProfessionName(p) .. "|r"))
        b:SetScript("OnClick", function()
            menu:Hide()
            state.prof, state.stepOffset, state.shopOffset = p.id, 0, 0
            Panel.Refresh()
        end)
        b:Show()
    end
    menu:SetSize(182, 12 + #list * 22)
    menu:ClearAllPoints()
    menu:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -2)
    menu:Show()
end

function Panel.Build()
    if frame then return frame end
    frame = CreateFrame("Frame", "BayzUIProfessionLevelingFrame", UIParent, "BackdropTemplate")
    frame:SetSize(W, 640)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:Hide()
    ns.UIKit:ApplyBackdrop(frame)
    frame:SetBackdropColor(unpack(Theme.bg))
    frame:SetBackdropBorderColor(unpack(Theme.border))
    if ns.Skin then ns.Skin.Window(frame) end
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) if not self.docked then self:StartMoving() end end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if not self.docked then
            local point, _, relPoint, x, y = self:GetPoint()
            ns.DB.levelPos = { point, relPoint, x, y }
        end
    end)

    local band = frame:CreateTexture(nil, "ARTWORK")
    band:SetPoint("TOPLEFT", 1, -1)
    band:SetPoint("TOPRIGHT", -1, -1)
    band:SetHeight(HEADER_H)
    band:SetColorTexture(Theme.bgSub[1], Theme.bgSub[2], Theme.bgSub[3], 0.98)
    local line = frame:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", band, "BOTTOMLEFT")
    line:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT")
    line:SetHeight(2)
    line:SetColorTexture(unpack(Theme.accent))
    if ns.Skin then ns.Skin.Header(frame, line, band) end
    frame.icon = frame:CreateTexture(nil, "OVERLAY")
    frame.icon:SetSize(20, 20)
    frame.icon:SetPoint("LEFT", band, "LEFT", 8, 0)
    frame.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.title:SetPoint("LEFT", frame.icon, "RIGHT", 8, 0)
    frame.title:SetTextColor(unpack(Theme.accent))
    local close = browser().createCloseButton and browser().createCloseButton(frame, 22)
        or CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetSize(22, 22)
    close:SetPoint("RIGHT", band, "RIGHT", -5, 0)
    close:SetScript("OnClick", function()
        ns.DB.levelOpen = false
        frame:Hide()
    end)
    local profButton = flatButton(frame, 110, 20, false)
    profButton:SetPoint("RIGHT", close, "LEFT", -4, 0)
    profButton:SetText(T("prof") .. " ▼")
    profButton:SetScript("OnClick", function(self) showProfMenu(self) end)
    frame.profButton = profButton
    local menu = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    ns.UIKit:ApplyBackdrop(menu)
    menu:SetBackdropColor(0.071, 0.094, 0.122, 0.97)
    menu:SetBackdropBorderColor(unpack(Theme.border))
    if ns.Skin then ns.Skin.Card(menu) end
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:Hide()
    menu.buttons = {}
    local profMenuDismiss = CreateFrame("Frame")
    profMenuDismiss:SetScript("OnEvent", function()
        if menu:IsShown()
            and not (menu.IsMouseOver and menu:IsMouseOver())
            and not (profButton.IsMouseOver and profButton:IsMouseOver()) then
            menu:Hide()
        end
    end)
    menu:HookScript("OnShow", function() pcall(profMenuDismiss.RegisterEvent, profMenuDismiss, "GLOBAL_MOUSE_DOWN") end)
    menu:HookScript("OnHide", function() pcall(profMenuDismiss.UnregisterEvent, profMenuDismiss, "GLOBAL_MOUSE_DOWN") end)
    frame.profMenu = menu
    frame:HookScript("OnHide", function() menu:Hide() end)

    local bar = CreateFrame("StatusBar", nil, frame, "BackdropTemplate")
    bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -(HEADER_H + 12))
    bar:SetPoint("RIGHT", frame, "RIGHT", -14, 0)
    bar:SetHeight(16)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(0.29, 0.55, 0.25, 0.95)
    ns.UIKit:ApplyBackdrop(bar)
    bar:SetBackdropColor(0.047, 0.067, 0.086, 0.96)
    bar:SetBackdropBorderColor(unpack(Theme.border))
    if ns.Skin then ns.Skin.Input(bar) end
    bar.marks = {}
    for i = 1, #Leveling.TIERS do
        local mark = bar:CreateTexture(nil, "OVERLAY")
        mark:SetWidth(1)
        mark:SetColorTexture(1, 1, 1, 0.35)
        bar.marks[i] = mark
    end
    bar.cap = bar:CreateTexture(nil, "OVERLAY")
    bar.cap:SetWidth(2)
    bar.cap:SetColorTexture(1, 0.82, 0, 0.9)
    bar.goal = bar:CreateTexture(nil, "OVERLAY")
    bar.goal:SetWidth(2)
    bar.goal:SetColorTexture(unpack(Theme.accent))
    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.text:SetPoint("CENTER")
    frame.skillBar = bar

    local y1 = -(HEADER_H + 38)
    local targetLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    targetLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, y1 - 3)
    targetLabel:SetText(T("target"))
    local function stepTarget(delta)
        local by = (IsShiftKeyDown and IsShiftKeyDown()) and 25 or 5
        local from = state.rank or 1
        local t = (state.target or from) + delta * by
        t = max(min(from + 1, Leveling.MAX_SKILL), min(Leveling.MAX_SKILL, t))
        ns.DB.levelTarget = type(ns.DB.levelTarget) == "table" and ns.DB.levelTarget or {}
        ns.DB.levelTarget[state.prof] = t
        state.stepOffset, state.shopOffset = 0, 0
        Panel.Refresh()
    end
    local minus = flatButton(frame, 20, 20, false, function() stepTarget(-1) end)
    minus:SetPoint("LEFT", targetLabel, "RIGHT", 8, 0)
    minus:SetText("-")
    frame.targetValue = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.targetValue:SetPoint("LEFT", minus, "RIGHT", 4, 0)
    frame.targetValue:SetWidth(32)
    local plus = flatButton(frame, 20, 20, false, function() stepTarget(1) end)
    plus:SetPoint("LEFT", frame.targetValue, "RIGHT", 4, 0)
    plus:SetText("+")
    for _, b in ipairs({ minus, plus }) do
        b:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(T("target"), unpack(Theme.accent))
            GameTooltip:AddLine(T("targetTip"), 0.93, 0.96, 0.97, true)
            addTag(GameTooltip)
        end)
        b:HookScript("OnLeave", GameTooltip_Hide)
    end
    local trainer = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    if ns.Skin then ns.Skin.Check(trainer) end
    trainer:SetSize(22, 22)
    trainer:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -150, y1)
    local trainerLabel = trainer.Text or trainer.text or trainer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    trainerLabel:ClearAllPoints()
    trainerLabel:SetPoint("LEFT", trainer, "RIGHT", 0, 1)
    trainerLabel:SetFontObject("GameFontHighlightSmall")
    trainerLabel:SetText(T("trainer"))
    trainerLabel:SetWidth(128)
    trainerLabel:SetJustifyH("LEFT")
    trainer:SetScript("OnClick", function(self)
        ns.DB.levelTrainer = self:GetChecked() and true or false
        Panel.Refresh()
    end)
    trainer:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(T("trainer"), unpack(Theme.accent))
        GameTooltip:AddLine(T("trainerTip"), 0.93, 0.96, 0.97, true)
        addTag(GameTooltip)
    end)
    trainer:SetScript("OnLeave", GameTooltip_Hide)
    frame.trainer, frame.trainerLabel = trainer, trainerLabel

    local y2 = y1 - 26
    frame.priceText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.priceText:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, y2 - 4)
    frame.priceText:Hide()
    local function makeChip(parent, w, h)
        local c = CreateFrame("Frame", nil, parent, "BackdropTemplate")
        c:SetSize(w, h)
        ns.UIKit:ApplyBackdrop(c, 1, 1)
        c:SetBackdropColor(0.071, 0.094, 0.122, 0.92)
        c:SetBackdropBorderColor(unpack(Theme.border))
        c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        c.label:SetPoint("CENTER")
        return c
    end
    local priceChip = makeChip(frame, W - 126, 20)
    priceChip:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, y2)
    priceChip:EnableMouse(true)
    priceChip:SetScript("OnEnter", function(self)
        if not self._tip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self._tip, 0.93, 0.96, 0.97, 1, true)
        addTag(GameTooltip)
    end)
    priceChip:SetScript("OnLeave", GameTooltip_Hide)
    frame.priceChip = priceChip
    local scanButton = flatButton(frame, 96, 20, false, function()
        local how = Prices.Scan()
        print(PREFIX .. (how and T("scanStarted") or T("scanClosed")))
        Panel.QueueRefresh()
    end)
    scanButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, y2)
    scanButton:SetText(T("scan"))
    scanButton:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(T("scan"), unpack(Theme.accent))
        GameTooltip:AddLine(T("scanTip"), 0.93, 0.96, 0.97, true)
        addTag(GameTooltip)
    end)
    scanButton:HookScript("OnLeave", GameTooltip_Hide)
    frame.scanButton = scanButton

    local summaryBar = CreateFrame("Frame", nil, frame)
    summaryBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, y2 - 24)
    summaryBar:SetSize(W - 24, 18)
    frame.summaryBar = summaryBar
    frame.kpiChips = {}
    for i = 1, 4 do
        local c = makeChip(summaryBar, 90, 18)
        c:Hide()
        frame.kpiChips[i] = c
    end
    frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.summary:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, y2 - 26)
    frame.summary:Hide()

    frame.stepsLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.stepsLabel:SetText(T("steps"))
    frame.stepsBox = makeBox(frame)
    frame.stepsBox:SetScript("OnMouseWheel", function(_, delta)
        state.stepOffset = state.stepOffset - delta * 4
        drawSteps()
    end)
    if ns.GamePad and ns.GamePad.AttachRowListBar then
        frame.stepsBox.scrollBar = ns.GamePad.AttachRowListBar(frame.stepsBox, {
            topOffset = -3, bottomOffset = 3, rightOffset = -2, wheelStep = 4, color = Theme.accent,
            getState = function() return state.stepOffset or 0, visibleRows(frame.stepsBox), #(state.lines or {}) end,
            setOffset = function(v) state.stepOffset = v; drawSteps() end,
        })
    end
    frame.shopLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.shopLabel:SetText(T("shopping"))
    local cartButton = flatButton(frame, 152, 20, "gold", function() Panel.SendMissingToCart() end)
    cartButton:SetText(T("addToCart"))
    cartButton:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(T("addToCart"), unpack(Theme.accent))
        GameTooltip:AddLine(T("addToCartTip"), 0.93, 0.96, 0.97, true)
        addTag(GameTooltip)
    end)
    cartButton:HookScript("OnLeave", GameTooltip_Hide)
    frame.cartButton = cartButton

    local sourceButton = flatButton(frame, 140, 20, "blue", function() Panel.ShowSelectedReagentSource() end)
    sourceButton:SetText(T("findSource"))
    sourceButton:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(T("findSource"), unpack(Theme.cyan))
        GameTooltip:AddLine(T("findSourceTip"), 0.93, 0.96, 0.97, true)
        addTag(GameTooltip)
    end)
    sourceButton:HookScript("OnLeave", GameTooltip_Hide)
    frame.sourceButton = sourceButton

    frame.shopBox = makeBox(frame)
    frame.shopBox:SetScript("OnMouseWheel", function(_, delta)
        state.shopOffset = state.shopOffset - delta * 3
        drawShop()
    end)
    if ns.GamePad and ns.GamePad.AttachRowListBar then
        frame.shopBox.scrollBar = ns.GamePad.AttachRowListBar(frame.shopBox, {
            topOffset = -3, bottomOffset = 3, rightOffset = -2, wheelStep = 3, color = Theme.accent,
            getState = function() return state.shopOffset or 0, visibleRows(frame.shopBox), #(state.shopLines or {}) end,
            setOffset = function(v) state.shopOffset = v; drawShop() end,
        })
    end

    frame.total = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.total:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 72)
    frame.total:SetPoint("RIGHT", frame, "RIGHT", -14, 0)
    frame.total:SetJustifyH("LEFT")
    local nextButton = flatButton(frame, W - 24, 26, false, function() Panel.Select(currentStep()) end)
    nextButton:SetPoint("BOTTOM", frame, "BOTTOM", 0, 38)
    nextButton:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(T("tab"), unpack(Theme.accent))
        GameTooltip:AddLine(T("nextTip"), 0.93, 0.96, 0.97, true)
        addTag(GameTooltip)
    end)
    nextButton:HookScript("OnLeave", GameTooltip_Hide)
    frame.nextButton = nextButton

    local KEY_W = 118
    local craftButton = flatButton(frame, W - 24 - KEY_W - 6, 26, true, function() Panel.Craft() end)
    craftButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 8)
    craftButton:HookScript("OnEnter", function(self)
        local st = currentStep()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(st and st.recipe and recipeName(st.recipe) or T("tab"), unpack(Theme.accent))
        GameTooltip:AddLine(T("craftTip"), 0.93, 0.96, 0.97, true)
        if st and st.recipe and recipeIsEnchant(st.recipe) then
            GameTooltip:AddLine(T("craftTipEnchant"), 0.66, 0.73, 0.77, true)
            local name = targetName(enchantTarget(st.recipe[R_SPELL]))
            if name then GameTooltip:AddLine(T("craftTarget", name), 0.29, 0.78, 0.91) end
        end
        local key = ns.DB.levelCraftKey
        if type(key) == "string" and key ~= "" then GameTooltip:AddLine(keyLabel(), 0.29, 0.78, 0.91) end
        addTag(GameTooltip)
    end)
    craftButton:HookScript("OnLeave", GameTooltip_Hide)
    frame.craftButton = craftButton
    local keyButton = flatButton(frame, KEY_W, 26, false)
    keyButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 8)
    keyButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    keyButton:SetScript("OnClick", onKeyButtonClick)
    keyButton:SetScript("OnKeyDown", onKeyButtonKey)
    keyButton:SetScript("OnMouseWheel", function(self, delta)
        if self.capturing then Panel.StopKeyCapture(withModifiers(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")) end
    end)
    keyButton:EnableMouseWheel(false)
    -- OnKeyDown을 달면 게임이 키보드 입력을 켠다. 꺼 두지 않으면 창이 떠 있는 동안 ESC를 비롯한 모든 키를 삼킨다.
    keyButton:EnableKeyboard(false)
    keyButton:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(keyLabel(), unpack(Theme.accent))
        GameTooltip:AddLine(T("keyTip"), 0.93, 0.96, 0.97, true)
        addTag(GameTooltip)
    end)
    keyButton:HookScript("OnLeave", GameTooltip_Hide)
    keyButton:SetText(keyLabel())
    frame.keyButton = keyButton

    local keyTarget = CreateFrame("Button", KEY_BUTTON, frame)
    keyTarget:SetSize(1, 1)
    keyTarget:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    keyTarget:EnableMouse(false)
    keyTarget:SetScript("OnClick", function() Panel.Craft() end)

    frame:SetScript("OnShow", function() Panel.Refresh() Panel.ApplyKey() end)
    frame:SetScript("OnHide", function()
        Panel.StopKeyCapture(nil)
        Panel.ApplyKey()
        if ns.UpdateTabChecks then ns.UpdateTabChecks() end
    end)
    frame:SetScript("OnSizeChanged", function() Panel.Layout() if frame:IsShown() then Panel.Draw() end end)

    local events = {
        "TRADE_SKILL_LIST_UPDATE", "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "BAG_UPDATE_DELAYED",
        "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT", "LEARNED_SPELL_IN_TAB", "NEW_RECIPE_LEARNED",
    }
    for _, event in ipairs(events) do pcall(frame.RegisterEvent, frame, event) end
    frame:SetScript("OnEvent", function() Panel.QueueRefresh() end)

    table.insert(UISpecialFrames, "BayzUIProfessionLevelingFrame")
    if ns.GamePad and ns.GamePad.RegisterWindow then pcall(ns.GamePad.RegisterWindow, frame) end
    Panel.Layout()
    return frame
end

local function isCrafting(id) return ns.Data[id] and not Leveling.GATHERING[id] end

local function pickProfession()
    local host = browser().resolveHostFrame and browser().resolveHostFrame()
    if host and host:IsShown() and browser().resolveCurrentTradeSkillLine then
        local line = browser().resolveCurrentTradeSkillLine()
        if line and isCrafting(line) and Leveling.SkillOf(line) then return line end
    end
    if state.prof and ns.Data[state.prof] then return state.prof end
    local fallback
    for _, p in ipairs(ns.PROFESSIONS or {}) do
        if isCrafting(p.id) then
            local rank = Leveling.SkillOf(p.id)
            if rank and rank < Leveling.MAX_SKILL then return p.id end
            if rank and not fallback then fallback = p.id end
        end
    end
    return fallback or 197
end

function ns.ToggleLeveling(skillLine)
    if ns.EnsureRecipeData then ns.EnsureRecipeData() end
    Panel.Build()
    if frame:IsShown() and not skillLine then
        ns.DB.levelOpen = false
        frame:Hide()
        return
    end
    state.prof = skillLine or pickProfession()
    state.stepOffset, state.shopOffset = 0, 0
    ns.DB.levelUsed, ns.DB.levelOpen = true, true
    Panel.Dock()
    frame:Show()
    Panel.Refresh()
end

function Panel.OnHostShown()
    if not ns.DB or not ns.DB.levelOpen then return end
    if browser().isLinkedTradeSkill and browser().isLinkedTradeSkill() then return end
    C_Timer.After(0.35, function()
        if browser().isLinkedTradeSkill and browser().isLinkedTradeSkill() then return end
        local host = browser().resolveHostFrame and browser().resolveHostFrame()
        if not (host and host:IsShown()) then return end
        if ns.EnsureRecipeData then ns.EnsureRecipeData() end
        Panel.Build()
        local line = browser().resolveCurrentTradeSkillLine and browser().resolveCurrentTradeSkillLine()
        if line and isCrafting(line) and Leveling.SkillOf(line) then state.prof = line end
        if not state.prof then state.prof = pickProfession() end
        state.stepOffset, state.shopOffset = 0, 0
        Panel.Dock()
        frame:Show()
        Panel.Refresh()
    end)
end

function Panel.OnHostHidden()
    if frame and frame:IsShown() and frame.docked then frame:Hide() end
    if frame then Panel.ApplyKey() end
end
