local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local LocaleRegistry = ns.LocaleRegistry or {}
ns.LocaleRegistry = LocaleRegistry
local CLIENT_LANG = ns.CLIENT_LANG

local L_EN = {
    settings = "Settings",
    settingsTip = "Settings\nLanguage, tab position, icon size, support",
    language = "Language",
    langAuto = "Auto (game language)",
    langKo = "한국어",
    langEn = "English",
    langDe = "Deutsch",
    langFr = "Français",
    langEs = "Español",
    langRu = "Русский",
    langZhCN = "简体中文",
    langZhTW = "繁體中文",
    langNote = "Selecting a language with a different script than your game client may cause missing characters.",
    tabPosLabel = "Tab position",
    posLeftL = "Left",
    posBottomL = "Bottom",
    posRightL = "Right",
    iconSizeLabel = "Tab icon size: %d",
    iconSizeRange = "Icon size must be between %d and %d (e.g. /bzpr icon 30).",
    donate = "Support",
    donateText = "If this addon helps you, consider buying me a coffee!\nCopy the address below with Ctrl+C and paste it in your browser.",
    notLearned = "Not learned",
    missingTitle = "Missing recipes",
    hideLearned = "Hide learned",
    alreadyLearned = "Already learned",
    seenSold = "Sold in the game",
    seenDrop = "Dropped in the game",
    seenTrainer = "Taught in the game",
    learnedMark = "(learned)",
    needSkill = "Requires skill %d",
    currentTip = "Missing recipes\nShows recipes you have not learned yet for the open profession.",
    openProfFirst = "Open one of your professions first, then click this tab.",
    search = "Search",
    expandAll = "Expand All",
    collapseAll = "Collapse All",
    onlyNew = "Forever new only",
    cap = "Skill 225 or less",
    reagents = "Reagents:",
    skill = "Skill:",
    trainer = "Learned from a trainer",
    book = "Learned from a recipe item (vendor/drop/quest)",
    newTag = "New in Forever",
    makes = "Creates: %d",
    craftBagCount = "Craftable (%d)",
    craftBankPlus = "Bank+ (%d)",
    craftBankShort = "Bank+ %d",
    noRecipes = "No recipes match.",
    hoverHint = "Hover the icon for details.",
    tabTip = "%s (not learned)\nShow recipes",
    count = "%d recipes",
    source = "WoW Forever Profession Recipe Guide",
    recipeBook = "Learned from %s", recipeBookUnknown = "Learned from %s · acquisition source unconfirmed",
    help = "/bzpr (/bzpr) : open window (same as the game key)   /bzpr list : recipe window   /bzpr left|bottom|side : tab position   /bzpr lang auto|ko|en|de|fr|es|ru|cn|tw   /bzpr reset : reset settings",
    posSide = "Tabs moved to the right of the window.",
    posLeft = "Tabs moved to the left of the window.",
    posBottom = "Tabs moved below the window.",
    resetDone = "Settings reset.",
    filter = "Filter",
    canLearnOnly = "Learnable now only",
    searchAll = "Search all professions",
    results = "%d / %d",
    reagentTooltip = "Show recipes that use an item in its tooltip",
    usedIn = "Reagent for",
    usedInLine = "%s: %d",
    shiftForList = "Shift: list recipes",
    andMore = "  and %d more",
    hideOtherFaction = "Hide other faction's recipes",
    hideUnknownSource = "Hide recipes with no known source",
    unknownMark = "(source unknown)",
    unknownSource = "Source not confirmed in the game yet",
    allianceOnly = "Alliance only",
    hordeOnly = "Horde only",
    otherCat = "Other",
    quickActionLabel = "One-click item action (Disenchant / Lockpick / Scroll)",
    quickAlt = "Alt",
    quickCtrl = "Ctrl",
    quickShift = "Shift",
    quickOff = "Off",
    cannotDisenchant = "Cannot be disenchanted",
    requiresSpell = "Requires %s",
    requiresCount = "Requires %d %s.",
    clickToCast = "Press |A:NPE_LeftClick:18:18|a to cast |cff0090ff%s|r",
    clickToUse = "Press |A:NPE_LeftClick:18:18|a to use |cff0090ff%s|r",
    findOnMap = "Find on Map",
    findOnMapTip = "Search the recipe vendor, trainer, quest, or drop source on the World Map.\nRight-clicking a recipe or reagent also searches on the map.",
    rightClickFindMap = "Right-click: Find source on World Map",
    noMapSource = "%s: no spot to show on the map. Source: %s",
    waypointSet = "Waypoint set: %s",
    rightClickFindReagent = "Right-click: Find reagent on World Map",
    resetSettings = "Reset Settings",
    tabPosDesc = "Choose where unlearned profession tabs attach on the profession window.",
    reagentTooltipDesc = "Displays which profession recipes use an item as a reagent in its item tooltip.",
    quickActionDesc = "Hold the selected modifier key and click an item in your bag to Disenchant, Pick Lock, or decipher scrolls.",
}

local L_KO = setmetatable({
    settings = "설정",
    settingsTip = "설정\n언어, 탭 위치, 아이콘 크기, 후원",
    language = "언어",
    langAuto = "자동 (게임 언어)",
    langNote = "다른 언어 게임 클라이언트에서는 일부 글꼴이 깨질 수 있습니다.",
    tabPosLabel = "전문기술 창 탭 부착 위치",
    posLeftL = "왼쪽",
    posBottomL = "아래",
    posRightL = "오른쪽",
    iconSizeLabel = "탭 아이콘 크기: %d",
    iconSizeRange = "아이콘 크기는 %d~%d 사이로 입력하세요. (예: /bzpr icon 30)",
    donate = "후원하기",
    donateText = "애드온이 도움이 되셨다면 커피 한 잔 후원 부탁드려요!\n아래 주소를 Ctrl+C로 복사해서 브라우저에 붙여넣으세요.",
    notLearned = "배우지 않음",
    craftBagCount = "제작 가능 (%d)",
    craftBankPlus = "은행 포함 제작 가능 (%d)",
    craftBankShort = "은행+%d",
    missingTitle = "안 배운 제조법",
    hideLearned = "배운 것 숨기기",
    alreadyLearned = "이미 배움",
    seenSold = "판매 (게임에서 확인)",
    seenDrop = "드롭 (게임에서 확인)",
    seenTrainer = "교관 (게임에서 확인)",
    learnedMark = "(배움)",
    needSkill = "숙련 %d 필요",
    currentTip = "안 배운 제조법\n지금 열려 있는 전문 기술에서 아직 배우지 않은 제조법을 보여줍니다.",
    openProfFirst = "먼저 배운 전문 기술(요리, 응급치료 등) 탭을 연 다음 눌러 주세요.",
    search = "검색",
    expandAll = "모두 펼치기",
    collapseAll = "모두 접기",
    onlyNew = "포에버 신규만",
    cap = "숙련 225 이하만",
    reagents = "재료:",
    skill = "숙련:",
    trainer = "전문 기술 전문가에게 배움",
    book = "제조법 아이템으로 배움 (판매·획득·퀘스트)",
    newTag = "포에버 신규",
    makes = "제작 수량: %d",
    noRecipes = "조건에 맞는 제조법이 없습니다.",
    hoverHint = "아이콘에 마우스를 올리면 자세한 정보가 보입니다.",
    tabTip = "%s (배우지 않음)\n제작 목록 보기",
    count = "%d개",
    source = "WoW Forever 전문 기술 제조법 도감",
    recipeBook = "%s으로 습득", recipeBookUnknown = "%s으로 습득 · 입수처 미확인",
    help = "/bzpr (/bzpr) : 창 열기 (게임 단축키와 같은 창)   /bzpr list|목록 : 도안 창   /bzpr left|bottom|side : 탭 위치   /bzpr quick alt|ctrl|shift|off   /bzpr lang auto|ko|en|de|fr|es|ru|cn|tw   /bzpr reset : 설정 초기화",
    posSide = "탭을 창 오른쪽에 붙였습니다.",
    posLeft = "탭을 창 왼쪽에 붙였습니다.",
    posBottom = "탭을 창 아래에 붙였습니다.",
    resetDone = "설정을 초기화했습니다.",
    filter = "필터",
    canLearnOnly = "지금 배울 수 있는 것만",
    searchAll = "모든 전문 기술에서 검색",
    results = "%d / %d개",
    reagentTooltip = "아이템 툴팁에 사용처(제조법 목록) 표시",
    usedIn = "제조법 재료",
    usedInLine = "%s: %d개",
    shiftForList = "Shift: 제조법 목록 보기",
    andMore = "  외 %d개",
    hideOtherFaction = "다른 진영 제조법 숨기기",
    hideUnknownSource = "획득처 모르는 제조법 숨기기",
    unknownMark = "(획득처 미확인)",
    unknownSource = "획득처 미확인 · 아직 게임에서 배우는 곳이 확인되지 않음",
    allianceOnly = "얼라이언스 전용",
    hordeOnly = "호드 전용",
    otherCat = "기타",
    quickActionLabel = "가방 아이템 빠른 실행 키 (마력 추출 · 자물쇠 따기 · 두루마리 해독)",
    quickOff = "끄기",
    cannotDisenchant = "마력 추출 불가",
    requiresSpell = "%s 필요",
    requiresCount = "%d개 필요: %s.",
    clickToCast = "|A:NPE_LeftClick:18:18|a 클릭하여 |cff0090ff%s|r 시전",
    clickToUse = "|A:NPE_LeftClick:18:18|a 클릭하여 |cff0090ff%s|r 사용",
    findOnMap = "지도에서 찾기",
    findOnMapTip = "클릭하면 도안 판매 상인·전문가·퀘스트·획득처를 월드맵에서 검색합니다.\n목록의 제조법이나 재료를 우클릭해도 지도에서 바로 찾을 수 있습니다.",
    rightClickFindMap = "우클릭: 월드맵에서 획득처 찾기",
    noMapSource = "%s: 지도에 표시할 위치가 없습니다. 획득처: %s",
    waypointSet = "웨이포인트를 찍었습니다: %s",
    rightClickFindReagent = "우클릭: 월드맵에서 재료 획득처 찾기",
    resetSettings = "설정 초기화",
    tabPosDesc = "전문기술 창 테두리에 미습득 전문기술 탭을 붙일 방향을 선택합니다.",
    reagentTooltipDesc = "가방·상점 등의 아이템 툴팁에 해당 재료가 쓰이는 전문기술 제조법 수와 상세 목록(Shift)을 표시합니다.",
    quickActionDesc = "지정한 보조키를 누른 상태로 가방의 장비·잠긴 상자·두루마리를 클릭하면 마력 추출·자물쇠 따기·해독을 즉시 실행합니다.",
}, { __index = L_EN })

local L_DE = setmetatable({
    settings = "Einstellungen",
    settingsTip = "Einstellungen\nSprache, Reiterposition, Symbolgröße, Unterstützung",
    language = "Sprache",
    langAuto = "Automatisch (Spielsprache)",
    langNote = "Bei Auswahl einer Sprache mit anderem Schriftsystem können Zeichen im Spielclient fehlen.",
    tabPosLabel = "Reiterposition",
    posLeftL = "Links",
    posBottomL = "Unten",
    posRightL = "Rechts",
    iconSizeLabel = "Reitersymbolgröße: %d",
    donate = "Unterstützen",
    donateText = "Wenn dir dieses Addon hilft, unterstütze es gerne mit einem Kaffee!\nKopiere die Adresse unten mit Strg+C in deinen Browser.",
    notLearned = "Nicht erlernt",
    missingTitle = "Fehlende Rezepte",
    hideLearned = "Erlernte ausblenden",
    alreadyLearned = "Bereits erlernt",
    seenSold = "Im Spiel verkauft",
    seenDrop = "Im Spiel erbeutet",
    seenTrainer = "Im Spiel gelehrt",
    learnedMark = "(erlernt)",
    needSkill = "Benötigt Fertigkeit %d",
    currentTip = "Fehlende Rezepte\nZeigt noch nicht erlernte Rezepte des geöffneten Berufs.",
    openProfFirst = "Öffne zuerst einen deiner Berufe und klicke dann auf diesen Reiter.",
    search = "Suchen",
    expandAll = "Alle ausklappen",
    collapseAll = "Alle einklappen",
    onlyNew = "Nur neu in Forever",
    cap = "Fertigkeit bis 225",
    reagents = "Reagenzien:",
    skill = "Fertigkeit:",
    trainer = "Vom Lehrer erlernbar",
    book = "Durch Rezeptgegenstand (Händler/Beute/Quest)",
    newTag = "Neu in Forever",
    makes = "Stellt her: %d",
    noRecipes = "Keine passenden Rezepte gefunden.",
    hoverHint = "Für Details Maus über das Symbol bewegen.",
    tabTip = "%s (nicht erlernt)\nRezepte anzeigen",
    count = "%d Rezepte",
    source = "WoW Forever Berufsrezept-Kompendium",
    recipeBook = "Erlernt durch %s", recipeBookUnknown = "Erlernt durch %s · Fundort unbestätigt",
    posSide = "Reiter an die rechte Fensterseite verschoben.",
    posLeft = "Reiter an die linke Fensterseite verschoben.",
    posBottom = "Reiter unter das Fenster verschoben.",
    resetDone = "Einstellungen zurückgesetzt.",
    filter = "Filter",
    canLearnOnly = "Nur jetzt erlernbare",
    searchAll = "Alle Berufe durchsuchen",
    results = "%d / %d",
    reagentTooltip = "Im Gegenstands-Tooltip Rezepte anzeigen, die ihn verwenden",
    usedIn = "Reagenz für",
    usedInLine = "%s: %d",
    shiftForList = "Umschalt: Rezepte auflisten",
    andMore = "  und %d weitere",
    hideOtherFaction = "Rezepte der anderen Fraktion ausblenden",
    hideUnknownSource = "Rezepte ohne bekannte Quelle ausblenden",
    unknownMark = "(Quelle unbekannt)",
    unknownSource = "Quelle im Spiel noch nicht bestätigt",
    allianceOnly = "Nur Allianz",
    hordeOnly = "Nur Horde",
    otherCat = "Sonstiges",
    quickActionLabel = "Ein-Klick-Aktion (Entzaubern / Schlossknacken / Schriftrolle)",
    quickOff = "Aus",
    cannotDisenchant = "Kann nicht entzaubert werden",
    requiresSpell = "Benötigt %s",
    requiresCount = "Benötigt %d %s.",
    clickToCast = "Drückt |A:NPE_LeftClick:18:18|a, um |cff0090ff%s|r zu wirken",
    clickToUse = "Drückt |A:NPE_LeftClick:18:18|a, um |cff0090ff%s|r einzusetzen",
    findOnMap = "Auf Karte suchen",
    rightClickFindMap = "Rechtsklick: Quelle auf der Weltkarte suchen",
    noMapSource = "%s: kein Ort auf der Karte. Quelle: %s",
    waypointSet = "Wegpunkt gesetzt: %s",
    rightClickFindReagent = "Rechtsklick: Reagenz auf der Weltkarte suchen",
    resetSettings = "Zurücksetzen",
}, { __index = L_EN })

local L_FR = setmetatable({
    settings = "Paramètres",
    settingsTip = "Paramètres\nLangue, position des onglets, taille d'icône, soutien",
    language = "Langue",
    langAuto = "Auto (langue du jeu)",
    langNote = "Choisir une langue avec un alphabet différent du client peut empêcher l'affichage de certains caractères.",
    tabPosLabel = "Position des onglets",
    posLeftL = "Gauche",
    posBottomL = "Bas",
    posRightL = "Droite",
    iconSizeLabel = "Taille des icônes : %d",
    donate = "Soutenir",
    donateText = "Si cet addon vous aide, pensez à m'offrir un café !\nCopiez l'adresse ci-dessous avec Ctrl+C dans votre navigateur.",
    notLearned = "Non appris",
    missingTitle = "Recettes manquantes",
    hideLearned = "Masquer apprises",
    alreadyLearned = "Déjà appris",
    seenSold = "Vendu en jeu",
    seenDrop = "Butin en jeu",
    seenTrainer = "Enseigné en jeu",
    learnedMark = "(appris)",
    needSkill = "Compétence %d requise",
    currentTip = "Recettes manquantes\nAffiche les recettes non apprises du métier ouvert.",
    openProfFirst = "Ouvrez d'abord l'un de vos métiers, puis cliquez sur cet onglet.",
    search = "Rechercher",
    expandAll = "Tout déplier",
    collapseAll = "Tout replier",
    onlyNew = "Nouveautés Forever",
    cap = "Compétence 225 ou moins",
    reagents = "Composants :",
    skill = "Compétence :",
    trainer = "Appris auprès d'un maître",
    book = "Appris via une recette (marchand/butin/quête)",
    newTag = "Nouveau sur Forever",
    makes = "Crée : %d",
    noRecipes = "Aucune recette ne correspond.",
    hoverHint = "Survolez l'icône pour plus de détails.",
    tabTip = "%s (non appris)\nVoir les recettes",
    count = "%d recettes",
    source = "Guide des recettes de métiers WoW Forever",
    recipeBook = "Appris avec %s", recipeBookUnknown = "Appris avec %s · source non confirmée",
    posSide = "Onglets déplacés à droite de la fenêtre.",
    posLeft = "Onglets déplacés à gauche de la fenêtre.",
    posBottom = "Onglets déplacés sous la fenêtre.",
    resetDone = "Paramètres réinitialisés.",
    filter = "Filtre",
    canLearnOnly = "Apprenables maintenant",
    searchAll = "Chercher dans tous les métiers",
    results = "%d / %d",
    reagentTooltip = "Afficher les recettes utilisant un objet dans son infobulle",
    usedIn = "Composant pour",
    usedInLine = "%s : %d",
    shiftForList = "Maj : lister les recettes",
    andMore = "  et %d de plus",
    hideOtherFaction = "Masquer les recettes de l'autre faction",
    hideUnknownSource = "Masquer les recettes sans source connue",
    unknownMark = "(source inconnue)",
    unknownSource = "Source pas encore confirmée en jeu",
    allianceOnly = "Alliance uniquement",
    hordeOnly = "Horde uniquement",
    otherCat = "Autre",
    quickActionLabel = "Action en un clic (Désenchanter / Crochetage / Parchemin)",
    quickOff = "Désactivé",
    cannotDisenchant = "Ne peut pas être désenchanté",
    requiresSpell = "Requiert %s",
    requiresCount = "%d exemplaires de %s requis.",
    clickToCast = "Appuyez sur |A:NPE_LeftClick:18:18|a pour lancer |cff0090ff%s|r",
    clickToUse = "Appuyez sur |A:NPE_LeftClick:18:18|a pour utiliser |cff0090ff%s|r",
    findOnMap = "Carte",
    rightClickFindMap = "Clic droit : chercher la source sur la carte",
    noMapSource = "%s : aucun lieu à afficher sur la carte. Source : %s",
    waypointSet = "Point de passage placé : %s",
    rightClickFindReagent = "Clic droit : chercher le composant sur la carte",
    resetSettings = "Réinitialiser",
}, { __index = L_EN })

local L_ES = setmetatable({
    settings = "Opciones",
    settingsTip = "Opciones\nIdioma, posición de pestañas, tamaño de icono, apoyo",
    language = "Idioma",
    langAuto = "Auto (idioma del juego)",
    langNote = "Seleccionar un idioma con otro alfabeto puede hacer que algunos caracteres no se muestren.",
    tabPosLabel = "Posición de pestañas",
    posLeftL = "Izquierda",
    posBottomL = "Abajo",
    posRightL = "Derecha",
    iconSizeLabel = "Tamaño de icono: %d",
    donate = "Apoyar",
    donateText = "¡Si este addon te ayuda, considera invitarme a un café!\nCopia el enlace con Ctrl+C y pégalo en tu navegador.",
    notLearned = "No aprendido",
    missingTitle = "Recetas faltantes",
    hideLearned = "Ocultar aprendidas",
    alreadyLearned = "Ya aprendido",
    seenSold = "Vendido en el juego",
    seenDrop = "Botín en el juego",
    seenTrainer = "Enseñado en el juego",
    learnedMark = "(aprendido)",
    needSkill = "Requiere habilidad %d",
    currentTip = "Recetas faltantes\nMuestra las recetas que aún no has aprendido en la profesión abierta.",
    openProfFirst = "Abre primero una de tus profesiones y luego pulsa esta pestaña.",
    search = "Buscar",
    expandAll = "Expandir todo",
    collapseAll = "Contraer todo",
    onlyNew = "Solo nuevas de Forever",
    cap = "Habilidad 225 o menos",
    reagents = "Componentes:",
    skill = "Habilidad:",
    trainer = "Aprendido de un instructor",
    book = "Aprendido de objeto de receta (vendedor/botín/misión)",
    newTag = "Nuevo en Forever",
    makes = "Crea: %d",
    noRecipes = "No hay recetas que coincidan.",
    hoverHint = "Pasa el ratón por el icono para ver detalles.",
    tabTip = "%s (no aprendido)\nVer recetas",
    count = "%d recetas",
    source = "Guía de recetas de profesiones de WoW Forever",
    recipeBook = "Se aprende con %s", recipeBookUnknown = "Se aprende con %s · fuente sin confirmar",
    posSide = "Pestañas movidas a la derecha de la ventana.",
    posLeft = "Pestañas movidas a la izquierda de la ventana.",
    posBottom = "Pestañas movidas debajo de la ventana.",
    resetDone = "Opciones restablecidas.",
    filter = "Filtro",
    canLearnOnly = "Solo aprendibles ahora",
    searchAll = "Buscar en todas las profesiones",
    results = "%d / %d",
    reagentTooltip = "Mostrar recetas que usan un objeto en su descripción",
    usedIn = "Componente para",
    usedInLine = "%s: %d",
    shiftForList = "Mayús: listar recetas",
    andMore = "  y %d más",
    hideOtherFaction = "Ocultar recetas de la otra facción",
    hideUnknownSource = "Ocultar recetas sin fuente conocida",
    unknownMark = "(fuente desconocida)",
    unknownSource = "Fuente aún no confirmada en el juego",
    allianceOnly = "Solo Alianza",
    hordeOnly = "Solo Horda",
    otherCat = "Otros",
    quickActionLabel = "Acción con un clic (Desencantar / Ganzúa / Pergamino)",
    quickOff = "Desactivado",
    cannotDisenchant = "No se puede desencantar",
    requiresSpell = "Requiere %s",
    requiresCount = "Necesita %d %s.",
    clickToCast = "Pulsa |A:NPE_LeftClick:18:18|a para lanzar |cff0090ff%s|r",
    clickToUse = "Pulsa |A:NPE_LeftClick:18:18|a para usar |cff0090ff%s|r",
    findOnMap = "Ver en mapa",
    rightClickFindMap = "Clic derecho: buscar origen en el mapa",
    noMapSource = "%s: no hay ningún lugar que mostrar en el mapa. Origen: %s",
    waypointSet = "Punto de ruta marcado: %s",
    rightClickFindReagent = "Clic derecho: buscar componente en el mapa",
    resetSettings = "Restablecer",
}, { __index = L_EN })

local L_RU = setmetatable({
    settings = "Настройки",
    settingsTip = "Настройки\nЯзык, позиция вкладок, размер значков, поддержка",
    language = "Язык",
    langAuto = "Авто (язык игры)",
    langNote = "При выборе языка с другим алфавитом некоторые символы могут не отображаться в клиенте.",
    tabPosLabel = "Позиция вкладок",
    posLeftL = "Слева",
    posBottomL = "Снизу",
    posRightL = "Справа",
    iconSizeLabel = "Размер значков вкладок: %d",
    donate = "Поддержать",
    donateText = "Если аддон вам полезен, вы можете угостить автора кофе!\nСкопируйте ссылку ниже (Ctrl+C) и откройте в браузере.",
    notLearned = "Не изучено",
    missingTitle = "Неизученные рецепты",
    hideLearned = "Скрыть изученные",
    alreadyLearned = "Уже изучено",
    seenSold = "Продаётся в игре",
    seenDrop = "Добыча в игре",
    seenTrainer = "Обучение в игре",
    learnedMark = "(изучено)",
    needSkill = "Требуется навык %d",
    currentTip = "Неизученные рецепты\nПоказывает ещё не изученные рецепты открытой профессии.",
    openProfFirst = "Сначала откройте вкладку изученной профессии, затем нажмите сюда.",
    search = "Поиск",
    expandAll = "Развернуть все",
    collapseAll = "Свернуть все",
    onlyNew = "Только новые Forever",
    cap = "Навык 225 и ниже",
    reagents = "Реагенты:",
    skill = "Навык:",
    trainer = "Изучается у тренера",
    book = "Изучается по рецепту (торговец/добыча/задание)",
    newTag = "Новое в Forever",
    makes = "Создаёт: %d",
    noRecipes = "Подходящих рецептов нет.",
    hoverHint = "Наведите курсор на значок для подробностей.",
    tabTip = "%s (не изучено)\nПоказать рецепты",
    count = "%d рец.",
    source = "Справочник рецептов профессий WoW Forever",
    recipeBook = "Изучается с помощью %s", recipeBookUnknown = "Изучается с помощью %s · источник не подтверждён",
    posSide = "Вкладки перемещены вправо от окна.",
    posLeft = "Вкладки перемещены влево от окна.",
    posBottom = "Вкладки перемещены под окно.",
    resetDone = "Настройки сброшены.",
    filter = "Фильтр",
    canLearnOnly = "Доступные сейчас",
    searchAll = "Искать во всех профессиях",
    results = "%d / %d",
    reagentTooltip = "Показывать рецепты в подсказке предмета-реагента",
    usedIn = "Реагент для",
    usedInLine = "%s: %d",
    shiftForList = "Shift: список рецептов",
    andMore = "  и ещё %d",
    hideOtherFaction = "Скрыть рецепты другой фракции",
    hideUnknownSource = "Скрыть рецепты без известного источника",
    unknownMark = "(источник неизвестен)",
    unknownSource = "Источник в игре ещё не подтверждён",
    allianceOnly = "Только Альянс",
    hordeOnly = "Только Орда",
    otherCat = "Прочее",
    quickActionLabel = "Действие в 1 клик (Распыление / Взлом / Свиток)",
    quickOff = "Выкл.",
    cannotDisenchant = "Нельзя распылить",
    requiresSpell = "Требуется: %s",
    requiresCount = "Требуется %d: %s.",
    clickToCast = "Нажмите |A:NPE_LeftClick:18:18|a, чтобы применить |cff0090ff%s|r",
    clickToUse = "Нажмите |A:NPE_LeftClick:18:18|a, чтобы использовать |cff0090ff%s|r",
    findOnMap = "На карте",
    rightClickFindMap = "ПКМ: найти источник на карте мира",
    noMapSource = "%s: нет места для показа на карте. Источник: %s",
    waypointSet = "Путевая точка установлена: %s",
    rightClickFindReagent = "ПКМ: найти реагент на карте мира",
    resetSettings = "Сбросить",
}, { __index = L_EN })

local L_ZHCN = setmetatable({
    settings = "设置",
    settingsTip = "设置\n语言、标签位置、图标大小、赞助支持",
    language = "语言",
    langAuto = "自动（游戏语言）",
    langNote = "在其他语言客户端中手动切换不同字体的语言时，部分文字可能无法正常显示。",
    tabPosLabel = "标签位置",
    posLeftL = "左侧",
    posBottomL = "底部",
    posRightL = "右侧",
    iconSizeLabel = "标签图标大小: %d",
    donate = "赞助支持",
    donateText = "如果这个插件对你有帮助，欢迎请作者喝杯咖啡！\n按 Ctrl+C 复制下方链接并粘贴到浏览器打开。",
    notLearned = "未学习",
    missingTitle = "未学配方",
    hideLearned = "隐藏已学",
    alreadyLearned = "已学会",
    seenSold = "游戏中出售",
    seenDrop = "游戏中掉落",
    seenTrainer = "游戏中传授",
    learnedMark = "(已学)",
    needSkill = "需要技能 %d",
    currentTip = "未学配方\n显示当前打开的专业中尚未学习的配方。",
    openProfFirst = "请先打开一个已学专业标签页，然后再点击此标签。",
    search = "搜索",
    expandAll = "全部展开",
    collapseAll = "全部折叠",
    onlyNew = "仅限 Forever 新增",
    cap = "仅技能 225 以下",
    reagents = "材料:",
    skill = "技能:",
    trainer = "由专业训练师传授",
    book = "通过配方物品学习（商人/掉落/任务）",
    newTag = "Forever 新增",
    makes = "制作数量: %d",
    noRecipes = "没有符合条件的配方。",
    hoverHint = "鼠标悬停在图标上查看详情。",
    tabTip = "%s (未学习)\n查看配方列表",
    count = "%d 个配方",
    source = "WoW Forever 全专业配方图鉴",
    recipeBook = "通过%s学习", recipeBookUnknown = "通过%s学习 · 获取来源尚未确认",
    posSide = "标签已移至窗口右侧。",
    posLeft = "标签已移至窗口左侧。",
    posBottom = "标签已移至窗口底部。",
    resetDone = "设置已重置。",
    filter = "筛选",
    canLearnOnly = "仅显示当前可学",
    searchAll = "搜索所有专业",
    results = "%d / %d",
    reagentTooltip = "在物品鼠标提示中显示使用该材料的配方",
    usedIn = "配方材料",
    usedInLine = "%s: %d个",
    shiftForList = "Shift: 查看配方列表",
    andMore = "  等另外 %d 个",
    hideOtherFaction = "隐藏对立阵营配方",
    hideUnknownSource = "隐藏来源未知的配方",
    unknownMark = "(来源未知)",
    unknownSource = "游戏中尚未确认来源",
    allianceOnly = "联盟专属",
    hordeOnly = "部落专属",
    otherCat = "其他",
    quickActionLabel = "一键物品操作（分解 / 开锁 / 解读卷轴）",
    quickOff = "关闭",
    cannotDisenchant = "无法分解",
    requiresSpell = "需要%s",
    requiresCount = "需要%d %s。",
    clickToCast = "按下|A:NPE_LeftClick:18:18|a施放|cff0090ff%s|r",
    clickToUse = "按下|A:NPE_LeftClick:18:18|a使用|cff0090ff%s|r",
    findOnMap = "在地图查找",
    rightClickFindMap = "右键: 在世界地图查找来源",
    noMapSource = "%s：地图上没有可显示的位置。来源：%s",
    waypointSet = "已设置路径点：%s",
    rightClickFindReagent = "右键: 在世界地图查找材料",
    resetSettings = "重置设置",
}, { __index = L_EN })

local L_ZHTW = setmetatable({
    settings = "設定",
    settingsTip = "設定\n語言、分頁位置、圖示大小、贊助支持",
    language = "語言",
    langAuto = "自動（遊戲語言）",
    langNote = "在其他語言客戶端中手動切換不同字體的語言時，部分文字可能無法正常顯示。",
    tabPosLabel = "分頁位置",
    posLeftL = "左側",
    posBottomL = "底部",
    posRightL = "右側",
    iconSizeLabel = "分頁圖示大小: %d",
    donate = "贊助支持",
    donateText = "如果這個插件對你有幫助，歡迎請作者喝杯咖啡！\n按 Ctrl+C 複製下方連結並貼到瀏覽器開啟。",
    notLearned = "未學習",
    missingTitle = "未學配方",
    hideLearned = "隱藏已學",
    alreadyLearned = "已學會",
    seenSold = "遊戲中販售",
    seenDrop = "遊戲中掉落",
    seenTrainer = "遊戲中傳授",
    learnedMark = "(已學)",
    needSkill = "需要技能 %d",
    currentTip = "未學配方\n顯示目前開啟的專業中尚未學習的配方。",
    openProfFirst = "請先開啟一個已學專業分頁，然後再點擊此分頁。",
    search = "搜尋",
    expandAll = "全部展開",
    collapseAll = "全部收合",
    onlyNew = "僅限 Forever 新增",
    cap = "僅技能 225 以下",
    reagents = "材料:",
    skill = "技能:",
    trainer = "由專業訓練師傳授",
    book = "透過配方物品學習（商人/掉落/任務）",
    newTag = "Forever 新增",
    makes = "製作數量: %d",
    noRecipes = "沒有符合條件的配方。",
    hoverHint = "滑鼠懸停在圖示上查看詳情。",
    tabTip = "%s (未學習)\n查看配方列表",
    count = "%d 個配方",
    source = "WoW Forever 全專業配方圖鑑",
    recipeBook = "透過%s學習", recipeBookUnknown = "透過%s學習 · 取得來源尚未確認",
    posSide = "分頁已移至視窗右側。",
    posLeft = "分頁已移至視窗左側。",
    posBottom = "分頁已移至視窗底部。",
    resetDone = "設定已重置。",
    filter = "篩選",
    canLearnOnly = "僅顯示目前可學",
    searchAll = "搜尋所有專業",
    results = "%d / %d",
    reagentTooltip = "在物品滑鼠提示中顯示使用該材料的配方",
    usedIn = "配方材料",
    usedInLine = "%s: %d個",
    shiftForList = "Shift: 查看配方列表",
    andMore = "  等另外 %d 個",
    hideOtherFaction = "隱藏敵對陣營配方",
    hideUnknownSource = "隱藏來源未知的配方",
    unknownMark = "(來源未知)",
    unknownSource = "遊戲中尚未確認來源",
    allianceOnly = "聯盟專屬",
    hordeOnly = "部落專屬",
    otherCat = "其他",
    quickActionLabel = "一鍵物品操作（分解 / 開鎖 / 解讀卷軸）",
    quickOff = "關閉",
    cannotDisenchant = "無法分解",
    requiresSpell = "需要%s",
    requiresCount = "需要%d%s。",
    clickToCast = "按下|A:NPE_LeftClick:18:18|a施放|cff0090ff%s|r",
    clickToUse = "按下|A:NPE_LeftClick:18:18|a就可以使用|cff0090ff%s|r",
    findOnMap = "在地圖尋找",
    rightClickFindMap = "右鍵: 在世界地圖尋找來源",
    noMapSource = "%s：地圖上沒有可顯示的位置。來源：%s",
    waypointSet = "已設定路徑點：%s",
    rightClickFindReagent = "右鍵: 在世界地圖尋找材料",
    resetSettings = "重置設定",
}, { __index = L_EN })

local LOCALE_TABLES = {
    ko = L_KO,
    en = L_EN,
    de = L_DE,
    fr = L_FR,
    es = L_ES,
    ru = L_RU,
    zhCN = L_ZHCN,
    zhTW = L_ZHTW,
}

ns.L_ACTIVE = LOCALE_TABLES[ns.ACTIVE_LANG] or L_EN
local DONATE_URL = "https://buymeacoffee.com/qqhrqqhr2"

local PROFESSIONS = {
    { id = 171, icon = "Interface\\Icons\\Trade_Alchemy",          ko = "연금술",    en = "Alchemy",        de = "Alchimie",         fr = "Alchimie",         es = "Alquimia",        ru = "Алхимия",        zhCN = "炼金术",   zhTW = "鍊金術" },
    { id = 164, icon = "Interface\\Icons\\Trade_BlackSmithing",    ko = "대장기술",  en = "Blacksmithing",  de = "Schmiedekunst",    fr = "Forge",            es = "Herrería",        ru = "Кузнечное дело", zhCN = "锻造",     zhTW = "鍛造" },
    { id = 333, icon = "Interface\\Icons\\Trade_Engraving",        ko = "마법부여",  en = "Enchanting",     de = "Verzauberkunst",   fr = "Enchantement",     es = "Encantamiento",   ru = "Наложение чар",  zhCN = "附魔",     zhTW = "附魔" },
    { id = 202, icon = "Interface\\Icons\\Trade_Engineering",      ko = "기계공학",  en = "Engineering",    de = "Ingenieurskunst",  fr = "Ingénierie",       es = "Ingeniería",      ru = "Инженерное дело",zhCN = "工程学",   zhTW = "工程學" },
    { id = 165, icon = "Interface\\Icons\\Trade_LeatherWorking",   ko = "가죽세공",  en = "Leatherworking", de = "Lederverarbeitung",fr = "Travail du cuir",  es = "Peletería",       ru = "Кожевничество",  zhCN = "制皮",     zhTW = "製皮" },
    { id = 197, icon = "Interface\\Icons\\Trade_Tailoring",        ko = "재봉술",    en = "Tailoring",      de = "Schneiderei",      fr = "Couture",          es = "Sastrería",       ru = "Портняжное дело",zhCN = "裁缝",     zhTW = "裁縫" },
    { id = 186, icon = "Interface\\Icons\\Trade_Mining",           ko = "채광",      en = "Mining",         de = "Bergbau",          fr = "Minage",           es = "Minería",         ru = "Горное дело",    zhCN = "采矿",     zhTW = "採礦" },
    { id = 185, icon = "Interface\\Icons\\INV_Misc_Food_15",       ko = "요리",      en = "Cooking",        de = "Kochkunst",        fr = "Cuisine",          es = "Cocina",          ru = "Кулинария",      zhCN = "烹饪",     zhTW = "烹飪" },
    { id = 129, icon = "Interface\\Icons\\Spell_Holy_SealOfSacrifice", ko = "응급치료", en = "First Aid",    de = "Erste Hilfe",      fr = "Secourisme",       es = "Primeros auxilios",ru = "Первая помощь", zhCN = "急救",     zhTW = "急救" },
    { id = 182, icon = "Interface\\Icons\\Trade_Herbalism",        ko = "약초채집", en = "Herbalism",      de = "Kräuterkunde",     fr = "Herboristerie",    es = "Herboristería",   ru = "Травничество",   zhCN = "草药学",   zhTW = "草藥學" },
    { id = 393, icon = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",  ko = "무두질",    en = "Skinning",       de = "Kürschnerei",      fr = "Dépeçage",         es = "Desuello",        ru = "Снятие шкур",    zhCN = "剥皮",     zhTW = "剝皮" },
    { id = 356, icon = "Interface\\Icons\\Trade_Fishing",          ko = "낚시",      en = "Fishing",        de = "Angeln",           fr = "Pêche",            es = "Pesca",           ru = "Рыбная ловля",   zhCN = "钓鱼",     zhTW = "釣魚" },
}
local PROF_BY_ID = {}
for _, anchorTarget in ipairs(PROFESSIONS) do PROF_BY_ID[anchorTarget.id] = anchorTarget end

function LocaleRegistry.resolveProfName(anchorTarget)
    if not anchorTarget then return "?" end
    return anchorTarget[ns.ACTIVE_LANG] or anchorTarget.en
end

local CAT_TRANSLATIONS = {
    ["Camping"] = { de = "Lager", fr = "Campement", es = "Acampada", ru = "Лагерь", zhCN = "露营", zhTW = "露營" },
    ["Other"]   = { de = "Sonstiges", fr = "Autre", es = "Otros", ru = "Прочее", zhCN = "其他", zhTW = "其他" },
    ["Miscellaneous"] = { de = "Verschiedenes", fr = "Divers", es = "Miscelánea", ru = "Разное", zhCN = "杂项", zhTW = "雜項" },
    ["Reagents"] = { de = "Reagenzien", fr = "Composants", es = "Componentes", ru = "Реагенты", zhCN = "材料", zhTW = "材料" },
    ["Elixirs"] = { de = "Elixiere", fr = "Élixirs", es = "Elixires", ru = "Эликсиры", zhCN = "药剂", zhTW = "藥劑" },
    ["Potions"] = { de = "Tränke", fr = "Potions", es = "Pociones", ru = "Зелья", zhCN = "药水", zhTW = "藥水" },
    ["Flasks"]  = { de = "Fläschchen", fr = "Flacons", es = "Frascos", ru = "Настои", zhCN = "合剂", zhTW = "精煉藥劑" },
}

function LocaleRegistry.resolveCatName(koName, enName)
    if ns.IS_KO then return koName end
    if ns.ACTIVE_LANG ~= "en" and enName and CAT_TRANSLATIONS[enName] and CAT_TRANSLATIONS[enName][ns.ACTIVE_LANG] then
        return CAT_TRANSLATIONS[enName][ns.ACTIVE_LANG]
    end
    return enName or koName
end

local DEFAULTS = { collapsed = {}, onlyNew = false, cap = false, hideUnknownSource = false, standalonePos = nil, tabPos = "left", hideLearned = true, lang = "auto", canLearnOnly = false, searchAll = false, reagentTooltip = true, craftCostTooltip = true, vendorAhBadges = true, altCooldownAlert = true, recipeVendors = true, hideOtherFaction = true, quickModifier = "ALT", favorites = {}, onlyFavorites = false, onlyProfit = false, onlyCurrency = false, onlyRep = false, craftQueue = {} }
ns.DB = nil
ns.GetSavedDatabase = function() return ns.DB end
ns.GetActiveLocaleTable = function() return ns.L end

local LANG_ALIASES = {
    auto = "auto",
    ko = "ko", kokr = "ko",
    en = "en", enus = "en", engb = "en",
    de = "de", dede = "de",
    fr = "fr", frfr = "fr",
    es = "es", eses = "es", esmx = "es",
    ru = "ru", ruru = "ru",
    cn = "zhCN", zhcn = "zhCN",
    tw = "zhTW", zhtw = "zhTW",
}

function LocaleRegistry.commitLanguage()
    local langCode = ns.DB and ns.DB.lang or "auto"
    if LOCALE_TABLES[langCode] then
        ns.ACTIVE_LANG = langCode
    else
        ns.ACTIVE_LANG = CLIENT_LANG
    end
    ns.IS_KO = (ns.ACTIVE_LANG == "ko")
    ns.LI = ns.IS_KO and 1 or 2
    ns.L_ACTIVE = LOCALE_TABLES[ns.ACTIVE_LANG] or L_EN
end

function LocaleRegistry.bootstrapDB()
    if type(BayzUI_ProfessionsDB) ~= "table" then
        if type(BayzUI_ProfessionsDB) == "table" then
            BayzUI_ProfessionsDB = BayzUI_ProfessionsDB
        else
            BayzUI_ProfessionsDB = { firstLayout = 1, iconSize = 32 }
        end
    end
    BayzUI_ProfessionsDB = BayzUI_ProfessionsDB
    ns.DB = BayzUI_ProfessionsDB
    for entryKey, entryValue in pairs(DEFAULTS) do
        if ns.DB[entryKey] == nil then ns.DB[entryKey] = (type(entryValue) == "table") and {} or entryValue end
    end
    LocaleRegistry.commitLanguage()
    if ns.UpdateQuickModifier then ns.UpdateQuickModifier() end
end

ns.DONATE_URL = DONATE_URL
ns.L_EN = L_EN
ns.LOCALE_TABLES = LOCALE_TABLES
ns.PROFESSIONS = PROFESSIONS
ns.PROF_BY_ID = PROF_BY_ID
ns.GetLocalizedProfessionName = LocaleRegistry.resolveProfName
ns.GetLocalizedCategoryName = LocaleRegistry.resolveCatName
ns.LANG_ALIASES = LANG_ALIASES
ns.ApplyLanguage = LocaleRegistry.commitLanguage
ns.InitDB = LocaleRegistry.bootstrapDB

-- Self-Found characters cannot use the auction house: the same texts without the advice to buy there.
local SELF_FOUND_TEXT = {
    favorNoPrice = true, favorTipHow = true, currencyFavor1 = true, currencyFavorRoutes = true, currencyFavorGoalRoutes = true,
    currencyFavorPriceNote = true, currencyFaire2 = true, currencyFairePlanUnpriced = true, profitNoPrices = true, ahSearchClosed = true,
}
function ns.NoAuctions()
    local info = rawget(_G, "C_PlayerInfo")
    if type(info) ~= "table" or type(info.IsSelfFoundActive) ~= "function" then return false end
    local ok, active = pcall(info.IsSelfFoundActive)
    if not ok or (type(issecretvalue) == "function" and issecretvalue(active)) then return false end
    return active == true
end

ns.L = setmetatable({}, {
    __index = function(_, entryKey)
        local active = ns.L_ACTIVE or L_EN
        if SELF_FOUND_TEXT[entryKey] and ns.NoAuctions() then entryKey = entryKey .. "SF" end
        return active[entryKey] or L_EN[entryKey]
    end,
})
ns.GetActiveLocaleTable = function() return ns.L end

LocaleRegistry.GetLocalizedCategoryName = ns.GetLocalizedCategoryName
LocaleRegistry.GetSavedDatabase = ns.GetSavedDatabase
LocaleRegistry.GetActiveLocaleTable = ns.GetActiveLocaleTable
LocaleRegistry.GetLocalizedProfessionName = ns.GetLocalizedProfessionName

LOCALE_TABLES.de["tabPosDesc"] = "Wähle, wo die Reiter für nicht erlernte Rezepte am Berufsfenster erscheinen."
LOCALE_TABLES.fr["tabPosDesc"] = "Choisissez où les onglets des recettes non apprises se placent sur la fenêtre de profession."
LOCALE_TABLES.es["tabPosDesc"] = "Elige dónde se colocan las pestañas de recetas no aprendidas en la ventana de profesión."
LOCALE_TABLES.ru["tabPosDesc"] = "Выберите расположение вкладок неизученных рецептов в окне профессии."
LOCALE_TABLES.zhCN["tabPosDesc"] = "选择未学习配方标签在专业技能窗口中的位置。"
LOCALE_TABLES.zhTW["tabPosDesc"] = "選擇未學習配方分頁在專業技能視窗中的位置。"
LOCALE_TABLES.de["quickActionDesc"] = "Halte die gewählte Zusatztaste gedrückt und klicke auf einen Gegenstand in der Tasche, um die passende Schnellaktion auszuführen."
LOCALE_TABLES.fr["quickActionDesc"] = "Maintenez la touche choisie et cliquez sur un objet dans vos sacs pour exécuter l'action rapide correspondante."
LOCALE_TABLES.es["quickActionDesc"] = "Mantén pulsada la tecla elegida y haz clic en un objeto de tus bolsas para ejecutar la acción rápida correspondiente."
LOCALE_TABLES.ru["quickActionDesc"] = "Удерживайте выбранную клавишу и нажмите на предмет в сумке, чтобы выполнить соответствующее быстрое действие."
LOCALE_TABLES.zhCN["quickActionDesc"] = "按住所选辅助键并点击背包物品，执行对应的快捷操作。"
LOCALE_TABLES.zhTW["quickActionDesc"] = "按住所選輔助鍵並點擊背包物品，執行對應的快捷操作。"
LOCALE_TABLES.de["reagentTooltipDesc"] = "Zeigt im Gegenstandstooltip, welche Berufsrezepte diesen Gegenstand als Material verwenden."
LOCALE_TABLES.fr["reagentTooltipDesc"] = "Indique dans l'infobulle quels recettes de profession utilisent cet objet comme composant."
LOCALE_TABLES.es["reagentTooltipDesc"] = "Muestra en la descripción qué recetas de profesión usan este objeto como componente."
LOCALE_TABLES.ru["reagentTooltipDesc"] = "Показывает в подсказке предмета, в каких рецептах он используется как материал."
LOCALE_TABLES.zhCN["reagentTooltipDesc"] = "在物品提示中显示哪些专业技能配方会用到此材料。"
LOCALE_TABLES.zhTW["reagentTooltipDesc"] = "在物品提示中顯示哪些專業技能配方會用到此材料。"
LOCALE_TABLES.de["findOnMapTip"] = "Sucht die Bezugsquelle des Rezepts auf der Weltkarte.\nRechtsklick auf ein Rezept oder Material sucht ebenfalls auf der Karte."
LOCALE_TABLES.fr["findOnMapTip"] = "Cherche la source de la recette sur la carte du monde.\nUn clic droit sur une recette ou un composant lance aussi la recherche."
LOCALE_TABLES.es["findOnMapTip"] = "Busca el origen de la receta en el mapa del mundo.\nHaz clic derecho en una receta o un componente para buscarlo también."
LOCALE_TABLES.ru["findOnMapTip"] = "Ищет источник рецепта на карте мира.\nПравый щелчок по рецепту или материалу также запускает поиск на карте."
LOCALE_TABLES.zhCN["findOnMapTip"] = "在世界地图上查找配方的获取来源。\n右键点击配方或材料也可在地图上搜索。"
LOCALE_TABLES.zhTW["findOnMapTip"] = "在世界地圖上查找配方的取得來源。\n右鍵點擊配方或材料也可在地圖上搜尋。"
LOCALE_TABLES.en["findOnMapNoMF"] = "Without BayzUI - Map Finder: a waypoint to the spot written in the source, or the source in chat."
LOCALE_TABLES.ko["findOnMapNoMF"] = "BayzUI - Map Finder가 없으면 획득처에 적힌 좌표로 추적 핀을 찍거나 채팅에 획득처를 보여 줍니다."
LOCALE_TABLES.de["findOnMapNoMF"] = "Ohne BayzUI - Map Finder: ein Wegpunkt zum Ort aus der Quelle oder die Quelle im Chat."
LOCALE_TABLES.fr["findOnMapNoMF"] = "Sans BayzUI - Map Finder : un point de passage vers le lieu indiqué dans la source, ou la source dans le chat."
LOCALE_TABLES.es["findOnMapNoMF"] = "Sin BayzUI - Map Finder: un punto de ruta al lugar indicado en el origen, o el origen en el chat."
LOCALE_TABLES.ru["findOnMapNoMF"] = "Без BayzUI - Map Finder: путевая точка к месту из источника или источник в чате."
LOCALE_TABLES.zhCN["findOnMapNoMF"] = "没有 BayzUI - Map Finder 时：按来源中的坐标设置路径点，或在聊天中显示来源。"
LOCALE_TABLES.zhTW["findOnMapNoMF"] = "沒有 BayzUI - Map Finder 時：依來源中的座標設定路徑點，或在聊天中顯示來源。"
LOCALE_TABLES.de["help"] = "/bzpr : Fenster öffnen   /bzpr list : Rezeptfenster   /bzpr left|bottom|side : Reiterposition   /bzpr lang auto|ko|en|de|fr|es|ru|cn|tw   /bzpr reset : Einstellungen zurücksetzen"
LOCALE_TABLES.fr["help"] = "/bzpr : ouvrir la fenêtre   /bzpr list : fenêtre des recettes   /bzpr left|bottom|side : position des onglets   /bzpr lang auto|ko|en|de|fr|es|ru|cn|tw   /bzpr reset : réinitialiser"
LOCALE_TABLES.es["help"] = "/bzpr : abrir ventana   /bzpr list : ventana de recetas   /bzpr left|bottom|side : posición de pestañas   /bzpr lang auto|ko|en|de|fr|es|ru|cn|tw   /bzpr reset : restablecer ajustes"
LOCALE_TABLES.ru["help"] = "/bzpr : открыть окно   /bzpr list : окно рецептов   /bzpr left|bottom|side : положение вкладок   /bzpr lang auto|ko|en|de|fr|es|ru|cn|tw   /bzpr reset : сброс настроек"
LOCALE_TABLES.zhCN["help"] = "/bzpr：打开窗口   /bzpr list：配方窗口   /bzpr left|bottom|side：标签位置   /bzpr lang auto|ko|en|de|fr|es|ru|cn|tw   /bzpr reset：重置设置"
LOCALE_TABLES.zhTW["help"] = "/bzpr：開啟視窗   /bzpr list：配方視窗   /bzpr left|bottom|side：分頁位置   /bzpr lang auto|ko|en|de|fr|es|ru|cn|tw   /bzpr reset：重置設定"

LOCALE_TABLES.en["recipeLearned"] = "Learned"
LOCALE_TABLES.ko["recipeLearned"] = "배움"
LOCALE_TABLES.de["recipeLearned"] = "Erlernt"
LOCALE_TABLES.fr["recipeLearned"] = "Apprise"
LOCALE_TABLES.es["recipeLearned"] = "Aprendida"
LOCALE_TABLES.ru["recipeLearned"] = "Изучено"
LOCALE_TABLES.zhCN["recipeLearned"] = "已学会"
LOCALE_TABLES.zhTW["recipeLearned"] = "已學會"
LOCALE_TABLES.en["recipeCanLearn"] = "Can learn (requires skill %d)"
LOCALE_TABLES.ko["recipeCanLearn"] = "배울 수 있음 (숙련 %d 필요)"
LOCALE_TABLES.de["recipeCanLearn"] = "Erlernbar (benötigt Fertigkeit %d)"
LOCALE_TABLES.fr["recipeCanLearn"] = "Peut être apprise (compétence %d requise)"
LOCALE_TABLES.es["recipeCanLearn"] = "Se puede aprender (requiere habilidad %d)"
LOCALE_TABLES.ru["recipeCanLearn"] = "Можно изучить (нужен навык %d)"
LOCALE_TABLES.zhCN["recipeCanLearn"] = "可以学习（需要技能 %d）"
LOCALE_TABLES.zhTW["recipeCanLearn"] = "可以學習（需要技能 %d）"
LOCALE_TABLES.en["recipeLowSkill"] = "Skill too low (requires %d, you have %d)"
LOCALE_TABLES.ko["recipeLowSkill"] = "숙련 부족 (숙련 %d 필요, 현재 %d)"
LOCALE_TABLES.de["recipeLowSkill"] = "Fertigkeit zu niedrig (benötigt %d, aktuell %d)"
LOCALE_TABLES.fr["recipeLowSkill"] = "Compétence insuffisante (%d requise, actuelle %d)"
LOCALE_TABLES.es["recipeLowSkill"] = "Habilidad insuficiente (requiere %d, tienes %d)"
LOCALE_TABLES.ru["recipeLowSkill"] = "Недостаточный навык (нужно %d, сейчас %d)"
LOCALE_TABLES.zhCN["recipeLowSkill"] = "技能不足（需要 %d，当前 %d）"
LOCALE_TABLES.zhTW["recipeLowSkill"] = "技能不足（需要 %d，目前 %d）"
LOCALE_TABLES.en["recipeNoProf"] = "No %s (requires skill %d)"
LOCALE_TABLES.ko["recipeNoProf"] = "%s 전문 기술 없음 (숙련 %d 필요)"
LOCALE_TABLES.de["recipeNoProf"] = "Kein %s (benötigt Fertigkeit %d)"
LOCALE_TABLES.fr["recipeNoProf"] = "Pas de %s (compétence %d requise)"
LOCALE_TABLES.es["recipeNoProf"] = "Sin %s (requiere habilidad %d)"
LOCALE_TABLES.ru["recipeNoProf"] = "Нет профессии «%s» (нужен навык %d)"
LOCALE_TABLES.zhCN["recipeNoProf"] = "未学习%s（需要技能 %d）"
LOCALE_TABLES.zhTW["recipeNoProf"] = "未學習%s（需要技能 %d）"
LOCALE_TABLES.en["recipeKnownBy"] = "Known by: %s"
LOCALE_TABLES.ko["recipeKnownBy"] = "배운 캐릭터: %s"
LOCALE_TABLES.de["recipeKnownBy"] = "Bekannt bei: %s"
LOCALE_TABLES.fr["recipeKnownBy"] = "Connue par : %s"
LOCALE_TABLES.es["recipeKnownBy"] = "Conocida por: %s"
LOCALE_TABLES.ru["recipeKnownBy"] = "Знают: %s"
LOCALE_TABLES.zhCN["recipeKnownBy"] = "已学会的角色：%s"
LOCALE_TABLES.zhTW["recipeKnownBy"] = "已學會的角色：%s"
LOCALE_TABLES.en["craftCost"] = "Craft cost"
LOCALE_TABLES.ko["craftCost"] = "제작 비용"
LOCALE_TABLES.de["craftCost"] = "Herstellungskosten"
LOCALE_TABLES.fr["craftCost"] = "Coût de fabrication"
LOCALE_TABLES.es["craftCost"] = "Coste de fabricación"
LOCALE_TABLES.ru["craftCost"] = "Стоимость изготовления"
LOCALE_TABLES.zhCN["craftCost"] = "制作成本"
LOCALE_TABLES.zhTW["craftCost"] = "製作成本"
LOCALE_TABLES.en["craftCostMissing"] = "or more (%d reagents without a price)"
LOCALE_TABLES.ko["craftCostMissing"] = "이상 (시세 없는 재료 %d)"
LOCALE_TABLES.de["craftCostMissing"] = "oder mehr (%d Materialien ohne Preis)"
LOCALE_TABLES.fr["craftCostMissing"] = "ou plus (%d composants sans prix)"
LOCALE_TABLES.es["craftCostMissing"] = "o más (%d componentes sin precio)"
LOCALE_TABLES.ru["craftCostMissing"] = "или больше (%d реагентов без цены)"
LOCALE_TABLES.zhCN["craftCostMissing"] = "或更多（%d 种材料无价格）"
LOCALE_TABLES.zhTW["craftCostMissing"] = "或更多（%d 種材料無價格）"
LOCALE_TABLES.en["craftCostTooltip"] = "Show the craft cost in item tooltips"
LOCALE_TABLES.ko["craftCostTooltip"] = "아이템 툴팁에 제작 비용 표시"
LOCALE_TABLES.de["craftCostTooltip"] = "Herstellungskosten im Gegenstands-Tooltip anzeigen"
LOCALE_TABLES.fr["craftCostTooltip"] = "Afficher le coût de fabrication dans l'infobulle"
LOCALE_TABLES.es["craftCostTooltip"] = "Mostrar el coste de fabricación en la descripción"
LOCALE_TABLES.ru["craftCostTooltip"] = "Показывать стоимость изготовления в подсказке"
LOCALE_TABLES.zhCN["craftCostTooltip"] = "在物品鼠标提示中显示制作成本"
LOCALE_TABLES.zhTW["craftCostTooltip"] = "在物品滑鼠提示中顯示製作成本"
LOCALE_TABLES.en["craftCostTooltipDesc"] = "Shows the material cost per finished item, using reagent prices and the quantity made per craft. Visible on every character."
LOCALE_TABLES.ko["craftCostTooltipDesc"] = "재료 가격과 제작 1회 생산량을 기준으로 완제품 한 개의 제작비를 표시합니다. 모든 캐릭터에서 확인할 수 있습니다."
LOCALE_TABLES.de["craftCostTooltipDesc"] = "Zeigt die Materialkosten pro hergestelltem Gegenstand anhand der Preise und der Herstellungsmenge. Auf jedem Charakter sichtbar."
LOCALE_TABLES.fr["craftCostTooltipDesc"] = "Affiche le coût des composants par objet fabriqué selon leur prix et la quantité produite. Visible sur tous les personnages."
LOCALE_TABLES.es["craftCostTooltipDesc"] = "Muestra el coste de los materiales por objeto fabricado según su precio y la cantidad producida. Visible en todos los personajes."
LOCALE_TABLES.ru["craftCostTooltipDesc"] = "Показывает стоимость реагентов на один изготовленный предмет с учётом цен и количества за изготовление. Видно на всех персонажах."
LOCALE_TABLES.zhCN["craftCostTooltipDesc"] = "按材料价格和单次产量显示每件成品的制作成本。所有角色都会显示。"
LOCALE_TABLES.zhTW["craftCostTooltipDesc"] = "按材料價格和單次產量顯示每件成品的製作成本。所有角色都會顯示。"
LOCALE_TABLES.en["favorites"] = "Favorites"
LOCALE_TABLES.ko["favorites"] = "즐겨찾기"
LOCALE_TABLES.de["favorites"] = "Favoriten"
LOCALE_TABLES.fr["favorites"] = "Favoris"
LOCALE_TABLES.es["favorites"] = "Favoritos"
LOCALE_TABLES.ru["favorites"] = "Избранное"
LOCALE_TABLES.zhCN["favorites"] = "收藏"
LOCALE_TABLES.zhTW["favorites"] = "收藏"
LOCALE_TABLES.en["onlyFavorites"] = "Favorites only"
LOCALE_TABLES.ko["onlyFavorites"] = "즐겨찾기만"
LOCALE_TABLES.de["onlyFavorites"] = "Nur Favoriten"
LOCALE_TABLES.fr["onlyFavorites"] = "Favoris uniquement"
LOCALE_TABLES.es["onlyFavorites"] = "Solo favoritos"
LOCALE_TABLES.ru["onlyFavorites"] = "Только избранное"
LOCALE_TABLES.zhCN["onlyFavorites"] = "仅收藏"
LOCALE_TABLES.zhTW["onlyFavorites"] = "僅收藏"
LOCALE_TABLES.en["favAdd"] = "Add to favorites"
LOCALE_TABLES.ko["favAdd"] = "즐겨찾기에 넣기"
LOCALE_TABLES.de["favAdd"] = "Zu Favoriten hinzufügen"
LOCALE_TABLES.fr["favAdd"] = "Ajouter aux favoris"
LOCALE_TABLES.es["favAdd"] = "Añadir a favoritos"
LOCALE_TABLES.ru["favAdd"] = "Добавить в избранное"
LOCALE_TABLES.zhCN["favAdd"] = "加入收藏"
LOCALE_TABLES.zhTW["favAdd"] = "加入收藏"
LOCALE_TABLES.en["favRemove"] = "Remove from favorites"
LOCALE_TABLES.ko["favRemove"] = "즐겨찾기에서 빼기"
LOCALE_TABLES.de["favRemove"] = "Aus Favoriten entfernen"
LOCALE_TABLES.fr["favRemove"] = "Retirer des favoris"
LOCALE_TABLES.es["favRemove"] = "Quitar de favoritos"
LOCALE_TABLES.ru["favRemove"] = "Убрать из избранного"
LOCALE_TABLES.zhCN["favRemove"] = "取消收藏"
LOCALE_TABLES.zhTW["favRemove"] = "取消收藏"
LOCALE_TABLES.en["favTip"] = "Favorites gather at the top of the list. Click the star in the list or here."
LOCALE_TABLES.ko["favTip"] = "즐겨찾기는 목록 맨 위에 모입니다. 목록이나 여기의 별을 누르면 넣고 뺍니다."
LOCALE_TABLES.de["favTip"] = "Favoriten stehen oben in der Liste. Auf den Stern in der Liste oder hier klicken."
LOCALE_TABLES.fr["favTip"] = "Les favoris sont en haut de la liste. Cliquez sur l'étoile dans la liste ou ici."
LOCALE_TABLES.es["favTip"] = "Los favoritos se agrupan arriba de la lista. Pulsa la estrella en la lista o aquí."
LOCALE_TABLES.ru["favTip"] = "Избранное собирается вверху списка. Нажмите звезду в списке или здесь."
LOCALE_TABLES.zhCN["favTip"] = "收藏的配方集中在列表顶部。点击列表或这里的星标即可加入或取消。"
LOCALE_TABLES.zhTW["favTip"] = "收藏的配方集中在列表頂部。點擊列表或這裡的星標即可加入或取消。"
LOCALE_TABLES.en["loadingInfo"] = "Loading…"
LOCALE_TABLES.ko["loadingInfo"] = "불러오는 중…"
LOCALE_TABLES.de["loadingInfo"] = "Wird geladen…"
LOCALE_TABLES.fr["loadingInfo"] = "Chargement…"
LOCALE_TABLES.es["loadingInfo"] = "Cargando…"
LOCALE_TABLES.ru["loadingInfo"] = "Загрузка…"
LOCALE_TABLES.zhCN["loadingInfo"] = "加载中…"
LOCALE_TABLES.zhTW["loadingInfo"] = "載入中…"
LOCALE_TABLES.en["favorLabel"] = "Merchant's Favor"
LOCALE_TABLES.ko["favorLabel"] = "상인의 호의"
LOCALE_TABLES.de["favorLabel"] = "Gunst der Händler"
LOCALE_TABLES.fr["favorLabel"] = "Faveur marchande"
LOCALE_TABLES.es["favorLabel"] = "Favor mercantil"
LOCALE_TABLES.ru["favorLabel"] = "Расположение торговцев"
LOCALE_TABLES.zhCN["favorLabel"] = "商人的青睐"
LOCALE_TABLES.zhTW["favorLabel"] = "商人的青睞"
LOCALE_TABLES.en["favorHave"] = "have %s / %s"
LOCALE_TABLES.ko["favorHave"] = "보유 %s / %s"
LOCALE_TABLES.de["favorHave"] = "vorhanden %s / %s"
LOCALE_TABLES.fr["favorHave"] = "possédé %s / %s"
LOCALE_TABLES.es["favorHave"] = "tienes %s / %s"
LOCALE_TABLES.ru["favorHave"] = "есть %s / %s"
LOCALE_TABLES.zhCN["favorHave"] = "拥有 %s / %s"
LOCALE_TABLES.zhTW["favorHave"] = "擁有 %s / %s"
LOCALE_TABLES.en["favorEnough"] = "enough"
LOCALE_TABLES.ko["favorEnough"] = "충분"
LOCALE_TABLES.de["favorEnough"] = "genug"
LOCALE_TABLES.fr["favorEnough"] = "suffisant"
LOCALE_TABLES.es["favorEnough"] = "suficiente"
LOCALE_TABLES.ru["favorEnough"] = "достаточно"
LOCALE_TABLES.zhCN["favorEnough"] = "足够"
LOCALE_TABLES.zhTW["favorEnough"] = "足夠"
LOCALE_TABLES.en["favorCrate"] = "crate: %s"
LOCALE_TABLES.ko["favorCrate"] = "보급품: %s"
LOCALE_TABLES.de["favorCrate"] = "Kiste: %s"
LOCALE_TABLES.fr["favorCrate"] = "caisse : %s"
LOCALE_TABLES.es["favorCrate"] = "caja: %s"
LOCALE_TABLES.ru["favorCrate"] = "ящик: %s"
LOCALE_TABLES.zhCN["favorCrate"] = "补给箱：%s"
LOCALE_TABLES.zhTW["favorCrate"] = "補給箱：%s"
LOCALE_TABLES.en["favorCheapest"] = "cheapest crate: %s"
LOCALE_TABLES.ko["favorCheapest"] = "가장 싼 보급품: %s"
LOCALE_TABLES.de["favorCheapest"] = "günstigste Kiste: %s"
LOCALE_TABLES.fr["favorCheapest"] = "caisse la moins chère : %s"
LOCALE_TABLES.es["favorCheapest"] = "caja más barata: %s"
LOCALE_TABLES.ru["favorCheapest"] = "самый дешёвый ящик: %s"
LOCALE_TABLES.zhCN["favorCheapest"] = "最便宜的补给箱：%s"
LOCALE_TABLES.zhTW["favorCheapest"] = "最便宜的補給箱：%s"
LOCALE_TABLES.en["favorUnknown"] = "favor per crate is recorded when you hand one in"
LOCALE_TABLES.ko["favorUnknown"] = "상자 하나에 받는 호의는 반납하면 기록됩니다"
LOCALE_TABLES.de["favorUnknown"] = "Gunst pro Kiste wird bei der Abgabe gespeichert"
LOCALE_TABLES.fr["favorUnknown"] = "la faveur par caisse est notée à la remise"
LOCALE_TABLES.es["favorUnknown"] = "el favor por caja se anota al entregarla"
LOCALE_TABLES.ru["favorUnknown"] = "расположение за ящик запишется при сдаче"
LOCALE_TABLES.zhCN["favorUnknown"] = "上交一次后记录每箱获得的青睐"
LOCALE_TABLES.zhTW["favorUnknown"] = "上交一次後記錄每箱獲得的青睞"
LOCALE_TABLES.en["favorNoPrice"] = "no auction prices yet (read when the auction house opens)"
LOCALE_TABLES.ko["favorNoPrice"] = "경매장 시세가 없습니다 (경매장을 열면 읽습니다)"
LOCALE_TABLES.de["favorNoPrice"] = "noch keine Auktionspreise (beim Öffnen des Auktionshauses)"
LOCALE_TABLES.fr["favorNoPrice"] = "pas encore de prix (lus à l'ouverture de l'hôtel des ventes)"
LOCALE_TABLES.es["favorNoPrice"] = "sin precios de subasta (se leen al abrir la casa de subastas)"
LOCALE_TABLES.ru["favorNoPrice"] = "нет цен аукциона (читаются при открытии аукциона)"
LOCALE_TABLES.zhCN["favorNoPrice"] = "暂无拍卖行价格（打开拍卖行时读取）"
LOCALE_TABLES.zhTW["favorNoPrice"] = "暫無拍賣場價格（打開拍賣場時讀取）"
LOCALE_TABLES.en["favorRoute"] = "Get favor"
LOCALE_TABLES.ko["favorRoute"] = "호의 얻는 법"

LOCALE_TABLES.en["currencyTab"] = "Currency"
LOCALE_TABLES.en["currencyTabTip"] = "Currency\nHow to earn Merchant’s Favor, Darkmoon Prize Tickets, Undermine Reals, and Hyjal Essence."
LOCALE_TABLES.en["currencyDarkmoon"] = "Darkmoon Prize Tickets"
LOCALE_TABLES.en["currencyOpenFavor"] = "Click to open the Currency tab."
LOCALE_TABLES.en["currencyUnknown"] = "Unknown"
LOCALE_TABLES.en["currencyNoPrice"] = "No price"
LOCALE_TABLES.en["currencyWallet"] = "You have %s"
LOCALE_TABLES.en["currencyTarget"] = "Goal %d"
LOCALE_TABLES.en["currencyShort"] = "%d more needed"
LOCALE_TABLES.en["currencyCrateBag"] = "%d crates in bags"
LOCALE_TABLES.en["currencySealedReady"] = "%d sealed crates ready to hand in."
LOCALE_TABLES.en["currencyFavor1"] = "Loot crates from mobs or chests while exploring, including dungeons, or search the auction house for Waylaid Crate."
LOCALE_TABLES.en["currencyFavor2"] = "Open an unidentified crate to reveal its type. In your bags, use the crate on one full stack of the required materials."
LOCALE_TABLES.en["currencyFavor3"] = "Take the sealed crate in your bags to the faction officer above. The crate and Favor belong to that character. Some recipes also require reputation."
LOCALE_TABLES.en["currencyFavorRoutes"] = "Auction house · Lowest cost per Favor"
LOCALE_TABLES.en["currencyFavorGoalRoutes"] = "Auction house · Lowest cost for %d more Favor"
LOCALE_TABLES.en["currencyFavorPriceNote"] = "Empty crate and cheapest full bundle at scanned auction prices. Hover the icon for all bundles.\nBase Favor (white/green) · Apprentice 5/10 · Journeyman 10/20 · Expert 15/30 · Artisan 20/40"
LOCALE_TABLES.en["currencyTurnInMap"] = "Turn-in location"
LOCALE_TABLES.en["currencyFaire1"] = "The two sites alternate monthly. Check the in-game calendar for the location and opening day."
LOCALE_TABLES.en["currencyFaire2"] = "Loot or buy the materials below and bring full bundles to the listed NPC during the Faire. Higher tiers give more tickets."
LOCALE_TABLES.en["currencyFaire3"] = "Visit Gelvas Grimegate: Elwynn Forest (41.5, 68.9) or Mulgore (37.3, 37.7)."
LOCALE_TABLES.en["currencyFaireVenue"] = "Faire grounds · Elwynn Forest (42, 70) or Mulgore (37, 38)"
LOCALE_TABLES.en["currencyFaireRoutes"] = "Materials for ticket turn-ins"
LOCALE_TABLES.en["currencyFairePriceNote"] = "Complete bundles appear first. Check the NPC for the turn-ins available at your current reputation."
LOCALE_TABLES.en["currencyTurnIn"] = "%s · Bags %d / %d · Lv %d+"
LOCALE_TABLES.en["currencyRepLimit"] = "Reputation limit"
LOCALE_TABLES.en["currencyTickets"] = "%d tickets"
LOCALE_TABLES.en["currencyFavorHorde"] = "The Barrens, west of the Crossroads (about 50.1, 29.4)"
LOCALE_TABLES.en["currencyFavorAlliance"] = "Redridge Mountains, Three Corners (about 9.7, 70.9)"
LOCALE_TABLES.en["currencyFindCrate"] = "Find a crate"
LOCALE_TABLES.en["currencyFillCrate"] = "Fill and seal"
LOCALE_TABLES.en["currencyTurnInCrate"] = "Hand in"
LOCALE_TABLES.en["currencyShipping"] = "Shipping Label · 50 Favor + 2,000 reputation, once per character · %s"
LOCALE_TABLES.en["currencyShippingStart"] = "Check your bags after sealing your first crate."
LOCALE_TABLES.en["currencyShippingHeld"] = "Label in bags. Use it to start the quest."
LOCALE_TABLES.en["currencyShippingActive"] = "Quest active. Bring it to the officer."
LOCALE_TABLES.en["currencyShippingDone"] = "Reward claimed"
LOCALE_TABLES.en["currencyFaireCheck"] = "Check the calendar"
LOCALE_TABLES.en["currencyFaireTickets"] = "Collect tickets"
LOCALE_TABLES.en["currencyFaireRedeem"] = "Redeem tickets"
LOCALE_TABLES.en["currencyFaireIntro"] = "First visit, Lv 6+ · Ask the Faire barker in Ironforge or Orgrimmar for a voucher worth 5 tickets. Redeem it with Gelvas."
LOCALE_TABLES.en["currencyFaireIntroActive"] = "Intro quest active · Take the voucher to Gelvas for 5 tickets."
LOCALE_TABLES.en["currencyFaireIntroDone"] = "First visit · 5 tickets claimed"
LOCALE_TABLES.en["currencyCanSeal"] = "Ready to seal"
LOCALE_TABLES.en["currencyCanTurnIn"] = "Bundle complete"
LOCALE_TABLES.en["currencyGainCost"] = "Reward / Estimated cost"
LOCALE_TABLES.ko["currencyTab"] = "화폐"
LOCALE_TABLES.ko["currencyTabTip"] = "화폐\n상인의 호의, 다크문 상품권, 언더마인화, 하이잘 정수를 모으는 방법을 봅니다."
LOCALE_TABLES.ko["currencyDarkmoon"] = "다크문 상품권"
LOCALE_TABLES.ko["currencyOpenFavor"] = "클릭하면 화폐 탭이 열립니다."
LOCALE_TABLES.ko["currencyUnknown"] = "확인 안 됨"
LOCALE_TABLES.ko["currencyNoPrice"] = "시세 없음"
LOCALE_TABLES.ko["currencyWallet"] = "보유 %s"
LOCALE_TABLES.ko["currencyTarget"] = "목표 %d"
LOCALE_TABLES.ko["currencyShort"] = "%d개 부족"
LOCALE_TABLES.ko["currencyCrateBag"] = "가방에 빈 상자 %d개"
LOCALE_TABLES.ko["currencySealedReady"] = "가방에 봉인된 상자 %d개가 있어 바로 반납할 수 있어요."
LOCALE_TABLES.ko["currencyFavor1"] = "필드·던전 몬스터와 보물 상자에서 얻거나 경매장에서 ‘잘못 놓인 보급품’을 검색하세요."
LOCALE_TABLES.ko["currencyFavor2"] = "종류가 없는 상자는 우클릭해 확인하세요. 재료 묶음 하나를 준비한 뒤 상자를 우클릭하고 가방에서 그 재료를 선택하세요."
LOCALE_TABLES.ko["currencyFavor3"] = "도안을 살 캐릭터의 가방에 봉인된 상자를 넣고 위 담당자에게 직접 반납하세요. 일부 도안은 평판도 필요합니다."
LOCALE_TABLES.ko["currencyFavorRoutes"] = "경매장 최저 비용 · 호의 1당"
LOCALE_TABLES.ko["currencyFavorGoalRoutes"] = "경매장 최저 비용 · 부족한 호의 %d"
LOCALE_TABLES.ko["currencyFavorPriceNote"] = "수집된 경매가로 빈 상자와 가장 싼 재료 묶음을 계산합니다. 상자 아이콘에 마우스를 올리면 묶음별 재료를 볼 수 있어요.\n기본 호의 (흰색/녹색) · 초급 5/10 · 수습 10/20 · 숙련 15/30 · 전문 20/40"
LOCALE_TABLES.ko["currencyTurnInMap"] = "반납처 지도"
LOCALE_TABLES.ko["currencyFaire1"] = "축제장은 매달 번갈아 열립니다. 게임 달력에서 이번 달 개장일과 장소를 확인하세요."
LOCALE_TABLES.ko["currencyFaire2"] = "아래 재료를 사냥·제작·경매로 모아 축제 기간에 해당 NPC에게 반납하세요. 단계별로 1·4·8·12·20장을 받습니다."
LOCALE_TABLES.ko["currencyFaire3"] = "겔바스 그림게이트에게 교환하세요. 엘윈 숲 (41.5, 68.9) / 멀고어 (37.3, 37.7)"
LOCALE_TABLES.ko["currencyFaireVenue"] = "축제장 · 엘윈 숲 황금골 남쪽 (42, 70) / 멀고어 썬더 블러프 남서쪽 (37, 38)"
LOCALE_TABLES.ko["currencyFaireRoutes"] = "상품권 반납 재료"
LOCALE_TABLES.ko["currencyFairePriceNote"] = "가방에서 수량이 충족된 재료를 먼저 표시합니다. 현재 평판에서 가능한 반납은 축제장 NPC에게 확인하세요."
LOCALE_TABLES.ko["currencyTurnIn"] = "%s · 보유 %d / %d · %d레벨 이상"
LOCALE_TABLES.ko["currencyRepLimit"] = "평판 제한"
LOCALE_TABLES.ko["currencyTickets"] = "상품권 %d장"
LOCALE_TABLES.ko["currencyFavorHorde"] = "불모의 땅 십자로 서쪽 (약 50.1, 29.4)"
LOCALE_TABLES.ko["currencyFavorAlliance"] = "붉은마루 산맥 남서쪽 삼거리 (약 9.7, 70.9)"
LOCALE_TABLES.ko["currencyFindCrate"] = "상자 구하기"
LOCALE_TABLES.ko["currencyFillCrate"] = "재료 채워 봉인"
LOCALE_TABLES.ko["currencyTurnInCrate"] = "상자 반납"
LOCALE_TABLES.ko["currencyShipping"] = "화물 송장 · 호의 50 + 평판 2,000 (캐릭터당 1회) · %s"
LOCALE_TABLES.ko["currencyShippingStart"] = "첫 상자를 봉인한 뒤 가방을 확인하세요."
LOCALE_TABLES.ko["currencyShippingHeld"] = "가방에 있는 송장을 사용해 퀘스트를 시작하세요."
LOCALE_TABLES.ko["currencyShippingActive"] = "퀘스트 진행 중. 담당자에게 가져가세요."
LOCALE_TABLES.ko["currencyShippingDone"] = "보상 수령 완료"
LOCALE_TABLES.ko["currencyFaireCheck"] = "개장 확인"
LOCALE_TABLES.ko["currencyFaireTickets"] = "상품권 모으기"
LOCALE_TABLES.ko["currencyFaireRedeem"] = "보상 교환"
LOCALE_TABLES.ko["currencyFaireIntro"] = "첫 방문 · 6레벨부터 아이언포지나 오그리마의 축제 안내원에게 교환권을 받아 겔바스에게 건네면 상품권 5장을 받습니다."
LOCALE_TABLES.ko["currencyFaireIntroActive"] = "첫 방문 퀘스트 진행 중 · 겔바스에게 교환권을 건네 상품권 5장을 받으세요."
LOCALE_TABLES.ko["currencyFaireIntroDone"] = "첫 방문 · 상품권 5장 수령 완료"
LOCALE_TABLES.ko["currencyCanSeal"] = "봉인 가능"
LOCALE_TABLES.ko["currencyCanTurnIn"] = "재료 준비 완료"
LOCALE_TABLES.ko["currencyGainCost"] = "획득량 / 예상 비용"

local currencyRewardText = {
    craftCostPerItem = {"Craft cost per item", "제작 시 개당", "Herstellung pro Stück", "Fabrication par unité",
        "Fabricación por unidad", "Стоимость за предмет", "单件制作成本", "單件製作成本"},
    craftCostPerBatch = {"%d per craft for %s", "1회 %d개 제작 %s"},
    currencyEarnTab = {"Earn", "획득 방법"},
    currencyRewardsTab = {"Redemption", "교환 보상"},
    currencyRecipesTab = {"Recipes", "전문기술 도안"},
    currencyDecksTab = {"Darkmoon decks", "다크문 카드"},
    currencyVendorsTab = {"Faire vendors", "축제 상인"},
    currencySpendColumn = {"Cost / Wallet", "필요량 / 보유량"},
    currencyDeckProgress = {"Cards in bags", "가방에 있는 카드"},
    currencyShopColumn = {"Price / Stack", "가격 / 판매 단위"},
    currencyEnough = {"Enough currency", "보유량 충족"},
    currencySkill = {"%s %d", "%s 숙련도 %d"},
    currencyTurnInLevel = {"Redeem at Lv %d+", "%d레벨부터 교환"},
    currencyEquipLevel = {"Equip at Lv %d+", "%d레벨부터 착용"},
    currencyRepRequired = {"Requires %s", "평판 %s 필요"},
    currencyAccountTitle = {"Account-wide profession title", "계정 공유 전문기술 칭호"},
    currencyFavorPlanTip = {"Click an item icon to calculate the crates needed for its price.", "아이템 아이콘을 누르면 구매에 필요한 상자를 계산합니다."},
    currencyUseFavorGoal = {"Click to calculate Merchant's Favor needed.", "클릭하면 필요한 상인의 호의를 계산합니다."},
    currencyFavorOfficerAlliance = {"Tamelyn Aldridge", "테이멀린 올드리지"},
    currencyFavorOfficerHorde = {"Gishah", "기샤"},
    currencyFavorOfficer = {"Faction supply officer", "진영 보급 장교"},
    currencyFavorMountVendorAlliance = {"Huey Sunnydale", "휴이 서니데일"},
    currencyFavorMountVendorHorde = {"Okamache", "오카마체"},
    currencyFavorMountVendor = {"Faction mount vendor", "진영 탈것 상인"},
    currencyFavorScribe = {"Uncertified Scribe", "미인증 서기관"},
    currencyFavorReceipt = {"Use on an empty crate for 50 reputation", "빈 상자에 사용해 평판 50 획득"},
    currencyFavorQuill = {"Rerolls a writ within the same tier", "제작 장인의 주문서를 같은 단계의 다른 주문서로 변경"},
    currencyFavorKodo = {"Lv 60 · Journeyman Riding · Account-wide mount", "60레벨 · 숙련 승마 · 계정 공유 탈것"},
    currencyFavorMinimule = {"Minimule companion", "애완동물 미니뮬"},
    currencyFavorSignpost = {"Quest for the faction's Tradeskill Signpost", "진영별 전문기술 간판 장난감 퀘스트"},
    currencyFaireGelvas = {"Gelvas Grimegate", "겔바스 그림게이트"},
    currencyFaireBagNote = {"Unique · 14 slots", "고유 · 14칸"},
    currencyFaireProfessor = {"Professor Thaddeus Paleo", "학자 타데우스 페일로"},
    currencyFairePaleo = {"Professor Thaddeus Paleo · Elwynn Forest (41.3, 70.0) or Mulgore (36.5, 38.0)", "학자 타데우스 페일로 · 엘윈 숲 (41.3, 70.0) 또는 멀고어 (36.5, 38.0)"},
    currencyFaireDeckSteps = {"Collect Ace through Eight of the same set. Use a card to assemble the deck, then use the deck to start the turn-in quest. Trinkets require level 60 to equip.", "같은 종류의 A와 2~8번을 가방에 모아 아무 카드나 우클릭하세요. 완성된 카드 한 벌을 우클릭해 퀘스트를 받고 반납하면 60레벨 장신구를 받습니다."},
    currencyFaireDeckDrops = {"Cards 2–8 are world drops, commonly from level 45–60 humanoids and undead. Hover a trinket to see the eight cards.", "2~8번은 주로 45~60레벨 인간형·언데드에게서 나오는 월드 드랍입니다. 장신구 아이콘에 마우스를 올리면 낱장별 보유 상태가 나옵니다."},
    currencyFaireAce = {"Ace · %s", "A 획득처 · %s"},
    currencyFaireBeasts = {"The Beast (Upper Blackrock Spire)", "괴수 (검은바위 첨탑 상층)"},
    currencyFaireElementals = {"Hydrospawn, Lord Incendius, Avalanchion, Baron Charr, Princess Tempestria, The Windreaver", "히드로스폰, 불의 군주 인센디우스, 아발란치온, 남작 차르, 공주 템페스트리아, 칼날바람"},
    currencyFairePortals = {"Darkmaster Gandling (Scholomance)", "암흑스승 간들링 (스칼로맨스)"},
    currencyFaireWarlords = {"King Gordok (Dire Maul North)", "왕 고르독 (혈투의 전장 북쪽)"},
    currencyCardCount = {"%d / 8", "%d / 8장"},
    currencyDeckHeld = {"Deck in bags", "완성 카드 한 벌 보유"},
    currencyDeckReady = {"Ready to combine", "조합 가능"},
    currencyFaireFlik = {"Flik", "플릭"},
    currencyFaireStamp = {"Stamp Thunderhorn", "스탬프 썬더혼"},
    currencyFaireSylannia = {"Sylannia", "실란니아"},
    currencyFaireMorja = {"Morja", "몰자"},
    currencyFaireJubling = {"Morja · Place one Dark Iron Ale Mug nearby and hand in another. The egg hatches after one week.", "몰자 · 검은무쇠 에일 맥주잔 하나는 바닥에 놓고 하나는 퀘스트로 반납합니다. 알은 일주일 뒤 부화합니다."},
    currencyShopStack = {"×%d per purchase", "한 번에 %d개"},
    currencyLimitedStock = {"Limited stock", "한정 재고"},
    currencyQuestReward = {"Quest reward", "퀘스트 보상"},
    currencyFairePlanTab = {"1,200-ticket plan", "1,200장 계산"},
    currencyFairePlanOpen = {"Click to plan the cheapest way to 1,200 tickets.", "클릭하면 1,200장까지 필요한 재료를 계산합니다."},
    currencyFairePlanRep = {"Darkmoon Faire reputation · %s", "다크문 유랑단 평판 · %s"},
    currencyFairePlanSteps = {"Buy materials and hand them in in this order", "재료 구매 목록과 반납 순서"},
    currencyFairePlanColumns = {"Tickets / Estimated cost", "획득 상품권 / 예상 비용"},
    currencyFairePlanTotal = {"After turn-ins: %d tickets · Estimated cost %s", "반납 후 상품권 %d장 · 예상 구매 비용 %s"},
    currencyFaireCraftPerTicket = {"Craft per ticket · %s", "제작 시 한 장당 %s"},
    currencyFaireBuyPerTicket = {"Auction per ticket · %s", "경매장 구매 시 한 장당 %s"},
    currencyFairePriceEstimate = {"%s (estimate)", "%s (추정)"},
    currencyFaireBuyoutShort = {"Insufficient listings", "매물 부족"},
    currencyFaireMaterialsShort = {"Missing reagent prices or stock", "재료 시세·재고 부족"},
    currencyFaireStepCost = {"Plan cost %s", "계획 비용 %s"},
    currencyFaireEarnCostBasis = {"Per-ticket prices cover one full turn-in before using bag stock. Crafting prices show material costs.", "장당 비용은 보유 재료 차감 전, 한 번 반납할 수량 기준입니다. 제작 단가는 재료비 기준입니다."},
    currencyFairePlanCostBasis = {"Per-ticket prices use the full step quantity. Crafting prices show material costs. The plan uses your known recipes and bag stock.", "장당 비용은 각 단계의 반납 수량 전량 기준이고, 제작 단가는 재료비 기준입니다. 계획에는 배운 제작법과 가방 재고가 반영됩니다."},
    currencyFaireGoalMet = {"You already have %d tickets. No materials needed.", "상품권 %d장 목표를 달성했습니다. 추가 구매가 필요 없습니다."},
    currencyFairePlanWaiting = {"Waiting for the game to provide your reputation, level and ticket balance.", "게임에서 현재 평판, 레벨, 상품권 보유량을 불러오면 계산합니다."},
    currencyFairePlanLimitTitle = {"Max turns if started now", "지금 바로 시작할 때 반납 가능 횟수"},
    currencyFairePlanLimit = {"Tier %d ×%d", "%d단계 %d회"},
    currencyFairePlanStep = {"Tier %d · %s · %d per turn-in × %d turns = %d", "%d단계 · %s · %d개씩 %d회 · 총 %d개 반납"},
    currencyFairePlanAge = {"Auction listings checked · %s", "경매장 매물 조회 · %s"},
    currencyFairePlanNote = {"Uses your bags, known recipes and scanned buyouts by price and quantity. Hover over a step’s item for the price breakdown. Lower tiers add 100 reputation per turn-in.", "가방 재고, 배운 제작법, 가격별 즉시구매 매물을 반영합니다. 항목 아이콘에 마우스를 올리면 매물 단가와 수량을 볼 수 있습니다. 낮은 단계는 반납당 평판 100으로 계산합니다."},
    currencyFairePlanUnpriced = {"%d items have no listing snapshot. Open the auction house and scan listings for a complete comparison.", "매물 조회 기록이 없는 품목 %d종 · 경매장을 열고 매물 새로고침을 누르면 비교에 포함됩니다."},
    currencyFaireAuctionBuy = {"Auction ×%d", "경매장 구매 %d개"},
    currencyFaireVendorBuy = {"Vendor ×%d", "상인 구매 %d개"},
    currencyFaireUseHeld = {"In bags ×%d", "가방에서 %d개 사용"},
    currencyFairePriceBand = {"  %s each ×%d", "  개당 %s ×%d"},
    currencyFaireCraftAction = {"Craft %s · %d crafts yield %d", "%s 제작 %d회 · %d개 생산"},
    currencyFaireOptimizing = {"Finding the cheapest plan…", "가장 싼 구매·제작 조합 계산 중…"},
    currencyFaireScan = {"Scan listings", "매물 새로고침"},
    currencyFaireScanProgress = {"Checking %d/%d", "매물 조회 %d/%d"},
    currencyFaireScan_closed = {"Open the auction house to scan listings.", "경매장이 열려 있을 때 매물을 조회할 수 있습니다."},
    currencyFaireScan_partial = {"Some auction queries did not finish. Refresh listings to try again.", "일부 매물 조회가 끝나지 않았습니다. 매물 새로고침으로 다시 조회할 수 있습니다."},
    currencyFaireScan_unsupported = {"Detailed auction listings are unavailable on this client.", "이 게임 클라이언트에서 상세 경매 매물을 조회할 수 없습니다."},
    currencyFaireScan_empty = {"There are no eligible turn-ins to check for this character.", "현재 캐릭터가 반납할 수 있는 재료가 없습니다."},
    currencyFairePlanFailed = {"The plan could not be calculated.", "구매·제작 조합을 계산하는 중 오류가 발생했습니다."},
    currencyFaireStockUnavailable = {"The scanned stock and your bags do not cover the remaining tickets.", "조회한 매물과 가방 재고로는 목표 상품권을 채울 수 없습니다."},
    currencyFaireScannedStock = {"%d listed in scan", "스캔 매물 %d개"},
    currencyFaireBundleShort = {"%d more for one turn-in", "1회 반납까지 %d개 부족"},
    currencyFaireCraftBundle = {"Makes %d each · one turn-in takes %d crafts", "제작 1회 %d개 · 반납 1회분 제작 %d회"},
    currencyUndermine = {"Undermine Reals", "빛바랜 언더마인화"},
    currencyUndermineAmount = {"%d Reals", "주화 %d개"},
    currencyUndermineNPC = {"Pix Xizzix", "픽스 시직스"},
    currencyUnderminePlace = {"Pix Xizzix · Booty Bay, Stranglethorn Vale (28.4, 75.8)", "픽스 시직스 · 가시덤불 골짜기 무법항 (28.4, 75.8)"},
    currencyUndermineMap = {"Vendor map", "상인 지도"},
    currencyUndermineBosses = {"Dungeon bosses", "던전 보스"},
    currencyUndermineBossLoot = {"Eligible high-level dungeon bosses award Reals once per boss each day. Most drop one, and some final bosses drop three.", "고레벨 던전의 대상 보스마다 하루 한 번 획득할 수 있습니다. 보통 1개, 일부 최종 보스는 3개를 줍니다."},
    currencyUndermineIntro = {"Show Me the Money!", "돈 가져와, 돈!"},
    currencyUndermineIntroDone = {"Introductory quest completed.", "소개 퀘스트 완료"},
    currencyUndermineIntroText = {"From level 55, take Pix's introductory quest and obtain a Real from a dungeon boss.", "55레벨부터 픽스에게 소개 퀘스트를 받은 뒤 던전 보스에게서 주화 1개를 획득하세요."},
    currencyUndermineWeekly = {"Level 60 weekly quests", "60레벨 주간 퀘스트"},
    currencyUndermineWeeklyNote = {"Check which quest Pix offers before running the dungeons. Each version rewards an Undermine Satchel, which can also contain Reals.", "던전에 가기 전에 픽스가 이번 주에 주는 퀘스트를 확인하세요. 보상인 언더마인 가방에서 주화도 나올 수 있습니다."},
    currencyUndermineActive = {"On quest", "진행 중"},
    currencyUndermineElven = {"In Demand - Ancient Elven Curiosities", "급구 · 고대 엘프 골동품"},
    currencyUndermineElvenBosses = {"Dire Maul East: Alzzin · West: Prince Tortheldrin · North: King Gordok", "혈투의 전장 동쪽 알진 · 서쪽 왕자 토르텔드린 · 북쪽 왕 고르독"},
    currencyUndermineBlackrock = {"In Demand - Blackrock Legal Records", "급구 · 검은바위 법률 기록"},
    currencyUndermineBlackrockBosses = {"Upper Blackrock Spire: Drakkisath · Lower: Wyrmthalak · Blackrock Depths: Dagran Thaurissan", "검은바위 첨탑 상층 드라키사스 · 하층 윔타라크 · 검은바위 나락 제왕 다그란 타우릿산"},
    currencyUndermineTitan = {"In Demand - Titan Relics", "급구 · 티탄 유물"},
    currencyUndermineTitanBosses = {"Sunken Temple: Shade of Eranikus · Blackmaw Hold: Varrox Bleakhoof · Shaper's Terrace: Nanaya", "가라앉은 사원 에라니쿠스의 망령 · 검은턱 요새 바로크스 블리크후프 · 조형사의 테라스 나나야"},
    currencyUnderminePlague = {"In Demand - Plague Records", "급구 · 역병 기록"},
    currencyUnderminePlagueBosses = {"Scholomance: Darkmaster Gandling · Stratholme: Baron Rivendare and Grand Crusader Dathrohan", "스칼로맨스 암흑스승 간들링 · 스트라솔름 남작 리븐데어와 십자군 사령관 다스로한"},
    currencyUndermineCrate = {"Supply crate", "보급품 상자"},
    currencyUndermineIdol = {"Idols", "우상"},
    currencyUndermineTotem = {"Totems", "토템"},
    currencyUndermineLibram = {"Librams", "성서"},
    currencyUndermineRing = {"Ring", "반지"},
    currencyUndermineCloak = {"Cloak", "망토"},
    currencyUndermineBelt = {"Belt", "허리띠"},
    currencyUndermineTrinket = {"Trinkets", "장신구"},
    currencyUndermineTrinketLimit = {"Only one Undermine trinket can be equipped", "언더마인 장신구는 한 개만 착용"},
    currencyUndermineFormula = {"Alchemy recipes", "연금술 조제법"},
    currencyFaireBag = {"Bags", "가방"},
    currencyFairePrizes = {"Prize boxes", "상품 상자"},
    currencyFaireCosmetic = {"Novelty equipment", "치장 장비"},
    currencyFaireSchematic = {"Engineering schematics", "기계공학 설계도"},
    currencyFaireNeck = {"Necklaces", "목걸이"},
    currencyFavorSupplies = {"Reputation and writ supplies", "평판·제작 주문서 도구"},
    currencyFavorTabard = {"Tabards", "휘장"},
    currencyFavorToy = {"Toys", "장난감"},
    currencyFavorPet = {"Companion pets", "애완동물"},
    currencyFavorMount = {"Mounts", "탈것"},
    currencyFavorCertification = {"Profession certifications", "전문기술 인증서"},
}
for key, translation in pairs(currencyRewardText) do
    LOCALE_TABLES.en[key] = translation[1]
    LOCALE_TABLES.ko[key] = translation[2]
end

LOCALE_TABLES.de["favorRoute"] = "Gunst holen"
LOCALE_TABLES.fr["favorRoute"] = "Obtenir faveur"
LOCALE_TABLES.es["favorRoute"] = "Conseguir favor"
LOCALE_TABLES.ru["favorRoute"] = "Как получить"
LOCALE_TABLES.zhCN["favorRoute"] = "获取青睐"
LOCALE_TABLES.zhTW["favorRoute"] = "獲取青睞"
LOCALE_TABLES.en["favorDeliveryQuests"] = "After Shipping Label, complete You’re Hired! (25 Favor) and Special Deliveries (30 Favor). These quests and each Craftsman’s Writ can be completed once. See Quest Progress for the requirements."
LOCALE_TABLES.ko["favorDeliveryQuests"] = "첫 배송장 퀘스트 이후 You’re Hired!(호의 25개)와 Special Deliveries(호의 30개)를 완료할 수 있습니다. 두 퀘스트와 장인 의뢰는 각각 한 번만 완료할 수 있습니다. 조건은 퀘스트 진행 안내에서 확인할 수 있습니다."
LOCALE_TABLES.en["favorTipHow"] = "Buy a waylaid crate at the auction house and fill it with one bundle: it becomes a sealed crate. Hand it to %s for Merchant's Favor."
LOCALE_TABLES.ko["favorTipHow"] = "잘못 놓인 보급품을 경매장에서 사서 재료 묶음 하나로 채우면 봉인된 상자가 됩니다. %s에게 반납하면 상인의 호의를 받습니다."
LOCALE_TABLES.de["favorTipHow"] = "Kaufe eine verlegte Kiste im Auktionshaus und fülle sie mit einem Bündel: sie wird versiegelt. Gib sie %s für Gunst der Händler."
LOCALE_TABLES.fr["favorTipHow"] = "Achetez une caisse égarée aux enchères et remplissez-la d'un lot : elle devient scellée. Remettez-la à %s contre de la Faveur marchande."
LOCALE_TABLES.es["favorTipHow"] = "Compra una caja extraviada en la subasta y llénala con un lote: queda sellada. Entrégala a %s por Favor mercantil."
LOCALE_TABLES.ru["favorTipHow"] = "Купите потерянный ящик на аукционе и заполните его одним набором: он станет запечатанным. Сдайте его %s за расположение торговцев."
LOCALE_TABLES.zhCN["favorTipHow"] = "在拍卖行买一个遗失的补给箱，用一组材料装满后变成密封的箱子。交给%s换取商人的青睐。"
LOCALE_TABLES.zhTW["favorTipHow"] = "在拍賣場買一個遺失的補給箱，用一組材料裝滿後變成密封的箱子。交給%s換取商人的青睞。"
LOCALE_TABLES.en["favorAmount"] = "favor %d"
LOCALE_TABLES.ko["favorAmount"] = "호의 %d"
LOCALE_TABLES.de["favorAmount"] = "Gunst %d"
LOCALE_TABLES.fr["favorAmount"] = "faveur %d"
LOCALE_TABLES.es["favorAmount"] = "favor %d"
LOCALE_TABLES.ru["favorAmount"] = "расп. %d"
LOCALE_TABLES.zhCN["favorAmount"] = "青睐 %d"
LOCALE_TABLES.zhTW["favorAmount"] = "青睞 %d"
LOCALE_TABLES.en["favorPerOne"] = "%s per favor"
LOCALE_TABLES.ko["favorPerOne"] = "1당 %s"
LOCALE_TABLES.de["favorPerOne"] = "%s je Gunst"
LOCALE_TABLES.fr["favorPerOne"] = "%s par faveur"
LOCALE_TABLES.es["favorPerOne"] = "%s por favor"
LOCALE_TABLES.ru["favorPerOne"] = "%s за ед."
LOCALE_TABLES.zhCN["favorPerOne"] = "每点 %s"
LOCALE_TABLES.zhTW["favorPerOne"] = "每點 %s"
LOCALE_TABLES.en["favorTipClick"] = "Click: find %s on the map"
LOCALE_TABLES.ko["favorTipClick"] = "클릭: 지도에서 %s 찾기"
LOCALE_TABLES.de["favorTipClick"] = "Klick: %s auf der Karte suchen"
LOCALE_TABLES.fr["favorTipClick"] = "Clic : trouver %s sur la carte"
LOCALE_TABLES.es["favorTipClick"] = "Clic: buscar a %s en el mapa"
LOCALE_TABLES.ru["favorTipClick"] = "Клик: найти %s на карте"
LOCALE_TABLES.zhCN["favorTipClick"] = "点击：在地图上查找%s"
LOCALE_TABLES.zhTW["favorTipClick"] = "點擊：在地圖上查找%s"
LOCALE_TABLES.en["favorTurnIn"] = "Hand in at %s."
LOCALE_TABLES.ko["favorTurnIn"] = "%s에게 반납합니다."
LOCALE_TABLES.de["favorTurnIn"] = "Abgabe bei %s."
LOCALE_TABLES.fr["favorTurnIn"] = "À remettre à %s."
LOCALE_TABLES.es["favorTurnIn"] = "Se entrega a %s."
LOCALE_TABLES.ru["favorTurnIn"] = "Сдавать: %s."
LOCALE_TABLES.zhCN["favorTurnIn"] = "交给%s。"
LOCALE_TABLES.zhTW["favorTurnIn"] = "交給%s。"
LOCALE_TABLES.en["onlyCurrency"] = "Bought with currency only"
LOCALE_TABLES.ko["onlyCurrency"] = "주화로 사는 것만"
LOCALE_TABLES.de["onlyCurrency"] = "Nur für Währung"
LOCALE_TABLES.fr["onlyCurrency"] = "Achetés avec une monnaie"
LOCALE_TABLES.es["onlyCurrency"] = "Solo con moneda"
LOCALE_TABLES.ru["onlyCurrency"] = "Только за валюту"
LOCALE_TABLES.zhCN["onlyCurrency"] = "仅用货币购买的"
LOCALE_TABLES.zhTW["onlyCurrency"] = "僅用貨幣購買的"
LOCALE_TABLES.en["onlyRep"] = "Needs reputation only"
LOCALE_TABLES.ko["onlyRep"] = "평판이 필요한 것만"
LOCALE_TABLES.de["onlyRep"] = "Nur mit Ruf"
LOCALE_TABLES.fr["onlyRep"] = "Réputation requise"
LOCALE_TABLES.es["onlyRep"] = "Solo con reputación"
LOCALE_TABLES.ru["onlyRep"] = "Только за репутацию"
LOCALE_TABLES.zhCN["onlyRep"] = "仅需要声望的"
LOCALE_TABLES.zhTW["onlyRep"] = "僅需要聲望的"
LOCALE_TABLES.en["repNeed"] = "Reputation"
LOCALE_TABLES.ko["repNeed"] = "평판"
LOCALE_TABLES.de["repNeed"] = "Ruf"
LOCALE_TABLES.fr["repNeed"] = "Réputation"
LOCALE_TABLES.es["repNeed"] = "Reputación"
LOCALE_TABLES.ru["repNeed"] = "Репутация"
LOCALE_TABLES.zhCN["repNeed"] = "声望"
LOCALE_TABLES.zhTW["repNeed"] = "聲望"
LOCALE_TABLES.en["repMet"] = "reached"
LOCALE_TABLES.en["repUnseen"] = "not confirmed"
LOCALE_TABLES.ko["repMet"] = "달성"
LOCALE_TABLES.ko["repUnseen"] = "미확인"
LOCALE_TABLES.de["repMet"] = "erreicht"
LOCALE_TABLES.de["repUnseen"] = "nicht bestätigt"
LOCALE_TABLES.fr["repMet"] = "atteinte"
LOCALE_TABLES.fr["repUnseen"] = "non confirmé"
LOCALE_TABLES.es["repMet"] = "alcanzada"
LOCALE_TABLES.es["repUnseen"] = "sin confirmar"
LOCALE_TABLES.ru["repMet"] = "достигнута"
LOCALE_TABLES.ru["repUnseen"] = "не подтверждено"
LOCALE_TABLES.zhCN["repMet"] = "已达到"
LOCALE_TABLES.zhCN["repUnseen"] = "未确认"
LOCALE_TABLES.zhTW["repMet"] = "已達到"
LOCALE_TABLES.zhTW["repUnseen"] = "未確認"
LOCALE_TABLES.en["repNow"] = "now %s"
LOCALE_TABLES.ko["repNow"] = "지금 %s"
LOCALE_TABLES.de["repNow"] = "jetzt %s"
LOCALE_TABLES.fr["repNow"] = "actuellement %s"
LOCALE_TABLES.es["repNow"] = "ahora %s"
LOCALE_TABLES.ru["repNow"] = "сейчас %s"
LOCALE_TABLES.zhCN["repNow"] = "目前%s"
LOCALE_TABLES.zhTW["repNow"] = "目前%s"
LOCALE_TABLES.en["standing0"] = "Hated"
LOCALE_TABLES.ko["standing0"] = "매우 적대적"
LOCALE_TABLES.de["standing0"] = "Hasserfüllt"
LOCALE_TABLES.fr["standing0"] = "Détesté"
LOCALE_TABLES.es["standing0"] = "Odiado"
LOCALE_TABLES.ru["standing0"] = "Ненависть"
LOCALE_TABLES.zhCN["standing0"] = "仇恨"
LOCALE_TABLES.zhTW["standing0"] = "仇恨"
LOCALE_TABLES.en["standing1"] = "Hostile"
LOCALE_TABLES.ko["standing1"] = "적대적"
LOCALE_TABLES.de["standing1"] = "Feindselig"
LOCALE_TABLES.fr["standing1"] = "Hostile"
LOCALE_TABLES.es["standing1"] = "Hostil"
LOCALE_TABLES.ru["standing1"] = "Враждебность"
LOCALE_TABLES.zhCN["standing1"] = "敌对"
LOCALE_TABLES.zhTW["standing1"] = "敵對"
LOCALE_TABLES.en["standing2"] = "Unfriendly"
LOCALE_TABLES.ko["standing2"] = "약간 적대적"
LOCALE_TABLES.de["standing2"] = "Unfreundlich"
LOCALE_TABLES.fr["standing2"] = "Inamical"
LOCALE_TABLES.es["standing2"] = "Antipático"
LOCALE_TABLES.ru["standing2"] = "Неприязнь"
LOCALE_TABLES.zhCN["standing2"] = "冷淡"
LOCALE_TABLES.zhTW["standing2"] = "冷淡"
LOCALE_TABLES.en["standing3"] = "Neutral"
LOCALE_TABLES.ko["standing3"] = "중립"
LOCALE_TABLES.de["standing3"] = "Neutral"
LOCALE_TABLES.fr["standing3"] = "Neutre"
LOCALE_TABLES.es["standing3"] = "Neutral"
LOCALE_TABLES.ru["standing3"] = "Равнодушие"
LOCALE_TABLES.zhCN["standing3"] = "中立"
LOCALE_TABLES.zhTW["standing3"] = "中立"
LOCALE_TABLES.en["standing4"] = "Friendly"
LOCALE_TABLES.ko["standing4"] = "약간 우호적"
LOCALE_TABLES.de["standing4"] = "Freundlich"
LOCALE_TABLES.fr["standing4"] = "Amical"
LOCALE_TABLES.es["standing4"] = "Amistoso"
LOCALE_TABLES.ru["standing4"] = "Дружелюбие"
LOCALE_TABLES.zhCN["standing4"] = "友善"
LOCALE_TABLES.zhTW["standing4"] = "友好"
LOCALE_TABLES.en["standing5"] = "Honored"
LOCALE_TABLES.ko["standing5"] = "우호적"
LOCALE_TABLES.de["standing5"] = "Wohlwollend"
LOCALE_TABLES.fr["standing5"] = "Honoré"
LOCALE_TABLES.es["standing5"] = "Honorable"
LOCALE_TABLES.ru["standing5"] = "Уважение"
LOCALE_TABLES.zhCN["standing5"] = "尊敬"
LOCALE_TABLES.zhTW["standing5"] = "尊敬"
LOCALE_TABLES.en["standing6"] = "Revered"
LOCALE_TABLES.ko["standing6"] = "매우 우호적"
LOCALE_TABLES.de["standing6"] = "Respektvoll"
LOCALE_TABLES.fr["standing6"] = "Révéré"
LOCALE_TABLES.es["standing6"] = "Reverenciado"
LOCALE_TABLES.ru["standing6"] = "Почтение"
LOCALE_TABLES.zhCN["standing6"] = "崇敬"
LOCALE_TABLES.zhTW["standing6"] = "崇敬"
LOCALE_TABLES.en["standing7"] = "Exalted"
LOCALE_TABLES.ko["standing7"] = "확고한 동맹"
LOCALE_TABLES.de["standing7"] = "Ehrfürchtig"
LOCALE_TABLES.fr["standing7"] = "Exalté"
LOCALE_TABLES.es["standing7"] = "Exaltado"
LOCALE_TABLES.ru["standing7"] = "Превознесение"
LOCALE_TABLES.zhCN["standing7"] = "崇拜"
LOCALE_TABLES.zhTW["standing7"] = "崇拜"
LOCALE_TABLES.en["onlyProfit"] = "Profitable only"
LOCALE_TABLES.ko["onlyProfit"] = "이득 나는 것만"
LOCALE_TABLES.de["onlyProfit"] = "Nur mit Gewinn"
LOCALE_TABLES.fr["onlyProfit"] = "Rentables seulement"
LOCALE_TABLES.es["onlyProfit"] = "Solo rentables"
LOCALE_TABLES.ru["onlyProfit"] = "Только прибыльные"
LOCALE_TABLES.zhCN["onlyProfit"] = "仅显示有利润的"
LOCALE_TABLES.zhTW["onlyProfit"] = "僅顯示有利潤的"
LOCALE_TABLES.en["craftProfit"] = "Craft profit"
LOCALE_TABLES.ko["craftProfit"] = "제작 이득"
LOCALE_TABLES.de["craftProfit"] = "Gewinn"
LOCALE_TABLES.fr["craftProfit"] = "Bénéfice"
LOCALE_TABLES.es["craftProfit"] = "Beneficio"
LOCALE_TABLES.ru["craftProfit"] = "Прибыль"
LOCALE_TABLES.zhCN["craftProfit"] = "制作利润"
LOCALE_TABLES.zhTW["craftProfit"] = "製作利潤"
LOCALE_TABLES.en["craftLoss"] = "Craft loss"
LOCALE_TABLES.ko["craftLoss"] = "제작 손해"
LOCALE_TABLES.de["craftLoss"] = "Verlust"
LOCALE_TABLES.fr["craftLoss"] = "Perte"
LOCALE_TABLES.es["craftLoss"] = "Pérdida"
LOCALE_TABLES.ru["craftLoss"] = "Убыток"
LOCALE_TABLES.zhCN["craftLoss"] = "制作亏损"
LOCALE_TABLES.zhTW["craftLoss"] = "製作虧損"
LOCALE_TABLES.en["profitDetail"] = "(auction sale %s after the 5%% cut, reagents %s)"
LOCALE_TABLES.ko["profitDetail"] = "(경매장 판매 %s, 수수료 5%% 뺌 · 재료 %s)"
LOCALE_TABLES.de["profitDetail"] = "(Auktionsverkauf %s nach 5 %% Gebühr, Materialien %s)"
LOCALE_TABLES.fr["profitDetail"] = "(vente %s après 5 %% de taxe, composants %s)"
LOCALE_TABLES.es["profitDetail"] = "(venta %s tras el 5 %% de comisión, componentes %s)"
LOCALE_TABLES.ru["profitDetail"] = "(продажа %s за вычетом 5%%, реагенты %s)"
LOCALE_TABLES.zhCN["profitDetail"] = "（拍卖售价 %s，已扣5%%手续费 · 材料 %s）"
LOCALE_TABLES.zhTW["profitDetail"] = "（拍賣售價 %s，已扣5%%手續費 · 材料 %s）"
LOCALE_TABLES.en["profitTip"] = "One craft at auction prices"
LOCALE_TABLES.ko["profitTip"] = "경매장 시세로 한 번 만들 때"
LOCALE_TABLES.de["profitTip"] = "Eine Herstellung zu Auktionspreisen"
LOCALE_TABLES.fr["profitTip"] = "Une fabrication aux prix des enchères"
LOCALE_TABLES.es["profitTip"] = "Una fabricación a precios de subasta"
LOCALE_TABLES.ru["profitTip"] = "Одно изготовление по ценам аукциона"
LOCALE_TABLES.zhCN["profitTip"] = "按拍卖行价格制作一次"
LOCALE_TABLES.zhTW["profitTip"] = "按拍賣場價格製作一次"
LOCALE_TABLES.en["profitNoPrices"] = "No auction prices yet. Open the auction house once to read them."
LOCALE_TABLES.ko["profitNoPrices"] = "경매장 시세가 아직 없습니다. 경매장을 한 번 열면 시세를 읽습니다."
LOCALE_TABLES.de["profitNoPrices"] = "Noch keine Auktionspreise. Öffne einmal das Auktionshaus, um sie zu lesen."
LOCALE_TABLES.fr["profitNoPrices"] = "Pas encore de prix des enchères. Ouvrez l'hôtel des ventes une fois pour les lire."
LOCALE_TABLES.es["profitNoPrices"] = "Aún no hay precios de subasta. Abre la casa de subastas una vez para leerlos."
LOCALE_TABLES.ru["profitNoPrices"] = "Цен аукциона пока нет. Откройте аукцион, чтобы их прочитать."
LOCALE_TABLES.zhCN["profitNoPrices"] = "还没有拍卖行价格。打开一次拍卖行即可读取。"
LOCALE_TABLES.zhTW["profitNoPrices"] = "還沒有拍賣場價格。打開一次拍賣場即可讀取。"
LOCALE_TABLES.en["favorNeedLevel"] = "level %d"
LOCALE_TABLES.ko["favorNeedLevel"] = "%d레벨"
LOCALE_TABLES.de["favorNeedLevel"] = "Stufe %d"
LOCALE_TABLES.fr["favorNeedLevel"] = "niveau %d"
LOCALE_TABLES.es["favorNeedLevel"] = "nivel %d"
LOCALE_TABLES.ru["favorNeedLevel"] = "ур. %d"
LOCALE_TABLES.zhCN["favorNeedLevel"] = "%d级"
LOCALE_TABLES.zhTW["favorNeedLevel"] = "%d級"
LOCALE_TABLES.en["favorSortNeed"] = "Cheapest first: crates for the %d favor still needed (crate price · favor)"
LOCALE_TABLES.ko["favorSortNeed"] = "싼 순: 남은 호의 %d를 채우는 상자 값 (상자 1개 값 · 받는 호의)"
LOCALE_TABLES.de["favorSortNeed"] = "Günstigste zuerst: Kisten für die noch fehlende Gunst %d (Kistenpreis · Gunst)"
LOCALE_TABLES.fr["favorSortNeed"] = "Le moins cher d'abord : caisses pour les %d faveurs manquantes (prix d'une caisse · faveur)"
LOCALE_TABLES.es["favorSortNeed"] = "Más barato primero: cajas para los %d de favor que faltan (precio de caja · favor)"
LOCALE_TABLES.ru["favorSortNeed"] = "Сначала дешёвые: ящики на недостающие %d (цена ящика · расп.)"
LOCALE_TABLES.zhCN["favorSortNeed"] = "从便宜到贵：补足剩余 %d 点青睐所需的箱子（单箱价格 · 青睐）"
LOCALE_TABLES.zhTW["favorSortNeed"] = "從便宜到貴：補足剩餘 %d 點青睞所需的箱子（單箱價格 · 青睞）"
LOCALE_TABLES.en["favorSortPer"] = "Cheapest per favor first (crate price · favor)"
LOCALE_TABLES.ko["favorSortPer"] = "호의 1당 값이 싼 순 (상자 1개 값 · 받는 호의)"
LOCALE_TABLES.de["favorSortPer"] = "Günstigste je Gunst zuerst (Kistenpreis · Gunst)"
LOCALE_TABLES.fr["favorSortPer"] = "Le moins cher par faveur d'abord (prix d'une caisse · faveur)"
LOCALE_TABLES.es["favorSortPer"] = "Más barato por favor primero (precio de caja · favor)"
LOCALE_TABLES.ru["favorSortPer"] = "Сначала дешёвые за ед. (цена ящика · расп.)"
LOCALE_TABLES.zhCN["favorSortPer"] = "按每点青睐价格从低到高（单箱价格 · 青睐）"
LOCALE_TABLES.zhTW["favorSortPer"] = "按每點青睞價格從低到高（單箱價格 · 青睞）"

local queueAndProfitText = {
    craftNetProfit = { "Net profit", "제작 순익", "Reingewinn", "Profit net", "Beneficio neto", "Чистая прибыль", "制作净利润", "製作淨利潤" },
    profitSortChip = { "Profitable", "순이익순", "Gewinn", "Rentables", "Rentables", "Прибыльные", "按利润", "按利潤" },
    profitSortTip = {
        "Show only recipes that make a profit at cached auction prices, sorted by highest profit first.",
        "경매장 시세 기준 순이익이 나는 제조법만 모아 순이익이 높은 순서로 정렬합니다.",
    },
    recipesTab = { "Recipes", "제조법", "Rezepte", "Recettes", "Recetas", "Рецепты", "配方", "配方" },
    queueTab = { "Craft Queue", "제작 큐", "Warteschlange", "File", "Cola", "Очередь", "制作队列", "製作佇列" },
    queueTabCount = { "Queue (%d)", "제작 큐 (%d)", "Warteschlange (%d)", "File (%d)", "Cola (%d)", "Очередь (%d)", "队列 (%d)", "佇列 (%d)" },
    queueTabTip = {
        "Craft Queue\nQueue multiple recipes to compute total reagents, subtract owned and alt stock, and send missing items to the auction cart.",
        "제작 큐\n여러 제조법을 담아 총 필요 재료를 합산하고, 내 가방·은행과 부캐 보유량을 차감해 부족한 재료를 한눈에 관리합니다.",
    },
    queueAddLabel = { "Queue", "제작 큐" },
    queueAddedCount = { "Queued: %d", "큐 %d개" },
    queueRecipesTitle = { "Queued Recipes", "제작 대기 목록" },
    queueReagentsTitle = { "Total Reagents", "필요 재료 합계" },
    queueInclAlts = { "Incl. Alts", "부캐 재고 포함" },
    queueOwnOnly = { "Bags & Bank", "내 가방·은행" },
    queueEmpty = {
        "Your Craft Queue is empty.\nUse +1 / +5 / +10 in the Recipes view to add recipes.",
        "제작 큐가 비어 있습니다.\n제조법 화면에서 [+1] [+5] [+10] 버튼으로 제조법을 담아 보세요.",
    },
    queueReagentsEmpty = { "No reagents required.", "필요한 재료가 없습니다." },
    queueClear = { "Clear", "비우기", "Leeren", "Vider", "Vaciar", "Очистить", "清空", "清空" },
    queueClearTip = { "Remove all recipes from the Craft Queue.", "제작 큐에 담긴 모든 제조법을 비웁니다." },
    queueRemoveTip = { "Remove from queue", "제작 큐에서 제거" },
    queueSummary = { "%d recipes · %d crafts", "제조법 %d종 · 총 %d회" },
    queueMissingCost = { "Missing %s", "부족 재료 %s" },
    queueEstProfit = { "Est. profit %s", "예상 순익 %s" },
    queueNeedHave = { "Need %d · Have %d", "필요 %d · 보유 %d" },
    queueHaveAlt = { "Own %d + Alt %d", "내 %d + 부캐 %d" },
    queueMissingShort = { "Need %d", "부족 %d" },
    queueEnough = { "Enough", "충분" },
    queueUsedIn = { "Used in", "사용 제조법" },
    addToAuctionCart = { "Add to Auction Cart", "경매장 장바구니에 담기" },
    addToAuctionCartTip = {
        "Add all missing auction house reagents to the BayzUI - Bags auction cart.",
        "부족한 경매장 재료를 BayzUI - Bags 경매장 장바구니에 한 번에 담습니다.",
    },
    findReagentSource = { "Find Reagent Source", "재료 구하기 위치 보기" },
    findReagentSourceShort = { "Find", "위치" },
    findReagentSourceTip = {
        "Show where to gather or fish the selected (or first) missing reagent.",
        "선택한(또는 첫 번째) 부족한 재료의 채집·드롭·낚시 위치를 표시합니다.",
    },
    findSourceFishTip = { "Click: Show fishing spot in BayzUI - Fishing", "클릭: BayzUI - Fishing에서 낚시 위치 보기" },
    findSourceMapTip = { "Click: Show item source in BayzUI - MapFinder", "클릭: BayzUI - MapFinder에서 획득 위치 보기" },
    auctionCartAdded = { "Added %d missing reagents to the auction cart.", "경매장 장바구니에 부족한 재료 %d종을 담았습니다." },
    auctionCartEmpty = { "No missing auction house reagents to add.", "경매장에서 구매할 부족한 재료가 없습니다." },
    auctionCartNoBags = {
        "BayzUI - Bags is not loaded; cannot add items to the auction cart.",
        "BayzUI - Bags 애드온이 활성화되어 있지 않아 경매장 장바구니에 담을 수 없습니다.",
    },
    reagentSourceNone = {
        "%s: No Fishing or MapFinder addon is loaded to show this reagent's source.",
        "%s: 위치를 표시할 낚시 또는 지도 애드온이 활성화되어 있지 않습니다.",
    },
    reagentNoMissing = { "No missing reagents to locate.", "위치를 찾을 부족한 재료가 없습니다." },
}
local queueLangOrder = { "en", "ko", "de", "fr", "es", "ru", "zhCN", "zhTW" }
for key, translations in pairs(queueAndProfitText) do
    for idx, code in ipairs(queueLangOrder) do
        if translations[idx] then LOCALE_TABLES[code][key] = translations[idx] end
    end
end

local hyjalCurrencyText = {
    currencyHyjal = {
        "Hyjal Essence", "하이잘 정수", "Hyjal-Essenz", "Essence d'Hyjal",
        "Esencia de Hyjal", "Эссенция Хиджала", "海加尔精华", "海加爾精華",
    },
    currencyHyjalAmount = {
        "%d Essence", "정수 %d개", "%d Essenz", "%d essence",
        "%d esencia", "%d эссенц.", "%d 个精华", "%d 個精華",
    },
    currencyHyjalBalanceLabel = {
        "Malleable Essence of Nature: %s", "유연한 자연의 정수: %s", "Formbare Essenz der Natur: %s", "Essence de nature malléable : %s",
        "Esencia de naturaleza maleable: %s", "Податливая эссенция природы: %s", "可塑自然精华：%s", "可塑自然精華：%s",
    },
    currencyHyjalMap = {
        "Vendor map", "상인 지도", "Händlerkarte", "Carte marchand",
        "Ver mapa", "Карта торговца", "商人地图", "商人地圖",
    },
    currencyHyjalStep1Title = {
        "Disenchant raid drops", "공격대 장비 마력 추출", "Schlachtzugsbeute entzaubern", "Désenchanter le butin de raid",
        "Desencantar botín de banda", "Распыление добычи рейда", "分解团队副本装备", "分解團隊副本裝備",
    },
    currencyHyjalStep1Body = {
        "Disenchant items from Hyjal Summit or Barrow Deeps to earn Malleable Essence of Nature. Count includes bags and bank.",
        "하이잘 정상 또는 지하 심굴에서 얻은 장비를 마력 추출하면 유연한 자연의 정수를 획득합니다. 보유량은 가방과 은행 합산 기준입니다.",
        "Entzaubere Gegenstände vom Hyjalgipfel oder aus den Grabhügeltiefen für Formbare Essenz der Natur. Zählt Taschen und Bank.",
        "Désenchantez des objets du sommet d'Hyjal ou des profondeurs des Galeries pour obtenir de l'Essence de nature malléable (sacs et banque).",
        "Desencanta objetos de la Cima Hyjal o las Profundidades del Túmulo para obtener Esencia de naturaleza maleable (bolsas y banco).",
        "Распыляйте предметы с Вершины Хиджала или из Глубин Кургана, чтобы получать Податливую эссенцию природы (сумки и банк).",
        "分解海加尔峰或兽穴深渊掉落的装备可获得可塑自然精华。数量包含背包与银行。",
        "分解海加爾峰或獸穴深淵掉落的裝備可獲得可塑自然精華。數量包含背包與銀行。",
    },
    currencyHyjalStep2Title = {
        "Exchange for T1 patterns", "T1 방어구 도안 교환", "Gegen T1-Muster tauschen", "Échanger contre des patrons T1",
        "Canjear por patrones T1", "Обмен на выкройки T1", "兑换 T1 图样", "兌換 T1 圖樣",
    },
    currencyHyjalStep2Body = {
        "Bring 6 or 8 Essences to Aisarra Nightmeadow in Mount Hyjal (71, 51.2) for Blacksmithing, Leatherworking, or Tailoring patterns.",
        "하이잘 산(71, 51.2)의 아이사라 나이트메도우에게 정수 6개 또는 8개로 대장기술·가죽세공·재봉술 도안을 교환할 수 있습니다.",
        "Tausche 6 oder 8 Essenzen bei Aisarra Nightmeadow im Hyjal (71, 51.2) gegen Schmiede-, Leder- oder Schneidereimuster.",
        "Échangez 6 ou 8 essences auprès d'Aisarra Nightmeadow au mont Hyjal (71, 51.2) contre des patrons de forge, cuir ou couture.",
        "Cambia 6 u 8 esencias con Aisarra Nightmeadow en Monte Hyjal (71, 51.2) por patrones de herrería, peletería o sastrería.",
        "Обменяйте 6 или 8 эссенций у Айсарры Ночной Луг на горе Хиджал (71, 51.2) на рецепты кузнечного дела, кожевничества или портняжного дела.",
        "在海加尔山（71, 51.2）找艾萨拉·夜草，用 6 或 8 个精华兑换锻造、制皮或裁缝图样。",
        "在海加爾山（71, 51.2）找艾薩拉·夜草，用 6 或 8 個精華兌換鍛造、製皮或裁縫圖樣。",
    },
    currencyHyjalVendorRowHint = {
        "T1 pattern vendor · Click to locate on the map",
        "T1 도안 교환 상인 · 클릭하면 지도에서 위치를 찾습니다",
        "T1-Musterhändlerin · Klick zeigt die Position auf der Karte",
        "Marchande des patrons T1 · Clic pour afficher sur la carte",
        "Vendedora de patrones T1 · Clic para ubicar en el mapa",
        "Торговка рецептами T1 · Клик показывает место на карте",
        "T1 图样商人 · 点击在地图上定位",
        "T1 圖樣商人 · 點擊在地圖上定位",
    },
    currencyHyjalHighlights = {
        "Key Mount Hyjal profession recipes", "하이잘 산 주요 전문기술 제조법", "Wichtige Berufsrezepte vom Hyjal", "Recettes de métiers clés du mont Hyjal",
        "Recetas clave de profesión de Hyjal", "Ключевые рецепты горы Хиджал", "海加尔山关键专业配方", "海加爾山關鍵專業配方",
    },
    currencyHyjalHighlightsNote = {
        "Click a recipe to open it in the browser. Right-click to find its source on the map.",
        "항목을 클릭하면 제조법 목록에서 바로 엽니다. 우클릭하면 지도에서 획득처를 찾습니다.",
        "Klicke ein Rezept an, um es zu öffnen. Rechtsklick sucht die Quelle auf der Karte.",
        "Cliquez sur une recette pour l'ouvrir. Clic droit pour chercher sa source sur la carte.",
        "Haz clic en una receta para abrirla. Clic derecho para buscar su origen en el mapa.",
        "Нажмите на рецепт, чтобы открыть его. ПКМ — найти источник на карте.",
        "点击配方在列表中打开；右键在地图上查找来源。",
        "點擊配方在列表中開啟；右鍵在地圖上尋找來源。",
    },
    currencyHyjalBadge = {
        "Skill / Status", "숙련도 / 상태", "Fertigkeit / Status", "Compétence / État",
        "Habilidad / Estado", "Навык / Статус", "技能 / 状态", "技能 / 狀態",
    },
    currencyHyjalRecipesHeading = {
        "Hyjal T1 armor patterns (×6 / ×8)", "하이잘 T1 방어구 도안 (정수 ×6 / ×8)", "Hyjal-T1-Rüstungsmuster (×6 / ×8)", "Patrons d'armure T1 d'Hyjal (×6 / ×8)",
        "Patrones de armadura T1 de Hyjal (×6 / ×8)", "Рецепты брони T1 Хиджала (×6 / ×8)", "海加尔 T1 护甲图样（×6 / ×8）", "海加爾 T1 護甲圖樣（×6 / ×8）",
    },
    currencyHyjalRecipesNote = {
        "Affordability uses your bag + bank Malleable Essence of Nature count. Click to open a recipe; right-click to locate the vendor.",
        "가방과 은행의 유연한 자연의 정수를 합산해 교환 가능 여부를 표시합니다. 클릭하면 제조법으로 이동하고, 우클릭하면 상인 위치를 엽니다.",
        "Berechnung nutzt Formbare Essenz der Natur aus Taschen und Bank. Klick öffnet das Rezept, Rechtsklick zeigt den Händler.",
        "Le calcul utilise vos Essences de nature malléables en sacs et banque. Clic pour ouvrir la recette ; clic droit pour le marchand.",
        "Usa tus Esencias de naturaleza maleables de bolsas y banco. Clic abre la receta; clic derecho muestra a la vendedora.",
        "Учитывает эссенции в сумках и банке. Клик открывает рецепт, ПКМ показывает торговца.",
        "按背包与银行中的可塑自然精华计算是否足够。点击打开配方，右键定位商人。",
        "依背包與銀行中的可塑自然精華計算是否足夠。點擊開啟配方，右鍵定位商人。",
    },
    currencyHyjalRecipesEmpty = {
        "No Hyjal T1 patterns found for this profession.", "이 전문기술의 하이잘 T1 도안을 찾지 못했습니다.", "Keine Hyjal-T1-Muster für diesen Beruf gefunden.", "Aucun patron T1 d'Hyjal trouvé pour ce métier.",
        "No se encontraron patrones T1 de Hyjal para esta profesión.", "Для этой профессии не найдены рецепты T1 Хиджала.", "未找到该专业的海加尔 T1 图样。", "未找到該專業的海加爾 T1 圖樣。",
    },
    currencyHyjalClickOpen = {
        "Click: Open in Recipes", "클릭: 제조법 목록에서 열기", "Klick: In Rezepten öffnen", "Clic : ouvrir dans les recettes",
        "Clic: abrir en Recetas", "Клик: открыть в рецептах", "点击：在配方列表中打开", "點擊：在配方列表中開啟",
    },
    currencyHyjalKnown = {
        "Learned", "배움", "Erlernt", "Apprise",
        "Aprendida", "Изучено", "已学会", "已學會",
    },
    currencyHyjalUnlearned = {
        "Not learned", "미습득", "Nicht erlernt", "Non apprise",
        "No aprendida", "Не изучено", "未学会", "未學會",
    },
    currencyHyjalNoteLotusClaw = {
        "Chance for Death Lotus when herbing in Hyjal", "하이잘에서 약초 채집 시 확률적으로 죽음 연꽃 획득", "Chance auf Todeslotus beim Kräutersammeln im Hyjal", "Chance d'obtenir du Lotus mortel en cueillette à Hyjal",
        "Probabilidad de Loto mortal al recoger hierbas en Hyjal", "Шанс получить Лотос смерти при сборе трав в Хиджале", "在海加尔采集草药时有几率获得死亡莲花", "在海加爾採集草藥時有機率獲得死亡蓮花",
    },
    currencyHyjalNoteFlaskAccuracy = {
        "Hyjal flask · +30 Stamina, +2% Hit", "하이잘 영약 · 체력 +30, 적중률 +2%", "Hyjal-Fläschchen · +30 Ausdauer, +2 % Trefferwertung", "Flacon d'Hyjal · +30 Endurance, +2 % toucher",
        "Frasco de Hyjal · +30 aguante, +2 % golpe", "Настой Хиджала · +30 выносл., +2% меткость", "海加尔合剂 · +30 耐力，+2% 命中", "海加爾精煉藥劑 · +30 耐力，+2% 命中",
    },
    currencyHyjalNoteFlaskAggression = {
        "Hyjal flask · +30 Stamina, +2% Crit", "하이잘 영약 · 체력 +30, 치명타 +2%", "Hyjal-Fläschchen · +30 Ausdauer, +2 % krit. Treffer", "Flacon d'Hyjal · +30 Endurance, +2 % critique",
        "Frasco de Hyjal · +30 aguante, +2 % crítico", "Настой Хиджала · +30 выносл., +2% крит", "海加尔合剂 · +30 耐力，+2% 暴击", "海加爾精煉藥劑 · +30 耐力，+2% 致命",
    },
    currencyHyjalNoteFlaskPrecision = {
        "Hyjal flask · +30 Stamina, -2% Dodge/Parry", "하이잘 영약 · 체력 +30, 회피·무기 막기 -2%", "Hyjal-Fläschchen · +30 Ausdauer, -2 % Ausweichen/Parieren", "Flacon d'Hyjal · +30 Endurance, -2 % esquive/parade",
        "Frasco de Hyjal · +30 aguante, -2 % esquiva/parada", "Настой Хиджала · +30 выносл., -2% уклонение/парирование", "海加尔合剂 · +30 耐力，-2% 躲闪/招架", "海加爾精煉藥劑 · +30 耐力，-2% 閃躲/招架",
    },
    currencyHyjalNoteFlaskSwiftness = {
        "Hyjal flask · +30 Stamina, +2% Haste", "하이잘 영약 · 체력 +30, 가속 +2%", "Hyjal-Fläschchen · +30 Ausdauer, +2 % Tempo", "Flacon d'Hyjal · +30 Endurance, +2 % hâte",
        "Frasco de Hyjal · +30 aguante, +2 % celeridad", "Настой Хиджала · +30 выносл., +2% скорость", "海加尔合剂 · +30 耐力，+2% 急速", "海加爾精煉藥劑 · +30 耐力，+2% 加速",
    },
    currencyHyjalNoteTransporter = {
        "Mount Hyjal teleport · Pexmit (59.2, 45.5) / Quest reward", "하이잘 산 이동기 · 펙스미트 (59.2, 45.5) 판매 / 퀘스트 보상", "Hyjal-Teleporter · Pexmit (59.2, 45.5) / Questbelohnung", "Téléportation mont Hyjal · Pexmit (59.2, 45.5) / Quête",
        "Teletransporte Monte Hyjal · Pexmit (59.2, 45.5) / Misión", "Телепорт в Хиджал · Пексмит (59.2, 45.5) / Задание", "海加尔山传送 · 佩克斯米特 (59.2, 45.5) / 任务奖励", "海加爾山傳送 · 佩克斯米特 (59.2, 45.5) / 任務獎勵",
    },
}
for key, translations in pairs(hyjalCurrencyText) do
    for idx, code in ipairs(queueLangOrder) do
        if translations[idx] then LOCALE_TABLES[code][key] = translations[idx] end
    end
end

local cockpitAndActionText = {
    kpiCraftable = {
        "Craftable", "제작 가능", "Herstellbar", "Réalisable",
        "Fabricable", "Можно создать", "可制作", "可製作",
    },
    kpiProfitable = {
        "Profitable", "흑자", "Gewinn", "Rentable",
        "Rentable", "Выгодно", "盈利", "獲利",
    },
    kpiMissing = {
        "Short mats", "재료 부족", "Fehl. Mat.", "Manque",
        "Faltan mat.", "Не хватает", "缺材料", "缺材料",
    },
    kpiHyjal = {
        "Hyjal Ess.", "하이잘 정수", "Hyjal-Ess.", "Ess. Hyjal",
        "Es. Hyjal", "Эсс. Хидж.", "海加尔精华", "海加爾精華",
    },
    kpiFavor = {
        "Favor", "상인의 호의", "Gunst", "Faveur",
        "Favor", "Распол.", "青睐", "青睞",
    },
    kpiCraftableTip = {
        "Recipes you can craft right now with bag reagents (bank+ counted in parentheses).",
        "현재 가방 재료로 즉시 제작 가능한 제조법 수입니다 (괄호 안은 은행 포함).",
        "Rezepte, die du sofort aus Taschen-Materialien herstellen kannst (Bank+ in Klammern).",
        "Recettes réalisables immédiatement avec vos sacs (banque+ entre parenthèses).",
        "Recetas que puedes crear ahora con tus bolsas (banco+ entre paréntesis).",
        "Рецепты, доступные для создания из сумок (в скобках с банком).",
        "当前背包材料即可制作的配方数（括号内含银行）。",
        "目前背包材料即可製作的配方數（括號內含銀行）。",
    },
    kpiProfitableTip = {
        "Profitable recipes at current AH prices. Click to toggle the Profitable filter.",
        "현재 경매장 시세 기준 흑자 제조법 수입니다. 클릭하면 흑자 필터를 켜거나 끕니다.",
        "Gewinnbringende Rezepte zu aktuellen Auktionspreisen. Klick schaltet den Gewinn-Filter um.",
        "Recettes rentables aux prix HV actuels. Cliquez pour activer/désactiver le filtre.",
        "Recetas rentables al precio actual de subasta. Clic para alternar el filtro.",
        "Прибыльные рецепты по ценам аукциона. Клик переключает фильтр прибыли.",
        "按当前拍卖行价格盈利的配方数。点击切换盈利筛选。",
        "依目前拍賣場價格獲利的配方數。點擊切換獲利篩選。",
    },
    kpiMissingTip = {
        "Recipes currently missing one or more reagents.",
        "재료가 1개 이상 부족한 제조법 수입니다.",
        "Rezepte, für die mindestens ein Material fehlt.",
        "Recettes auxquelles il manque au moins un composant.",
        "Recetas a las que les falta algún material.",
        "Рецепты, для которых не хватает материалов.",
        "缺少至少一种材料的配方数。",
        "缺少至少一種材料的配方數。",
    },
    levelingBtn = {
        "Leveling Panel", "올리기 패널", "Hochleveln", "Monter",
        "Subir", "Прокачка", "冲技能面板", "衝技能面板",
    },
    craftMake = {
        "Craft",
        "제작",
        "Herstellen",
        "Fabriquer",
        "Fabricar",
        "Создать",
        "制作",
        "製作",
    },
    craftMakeTip = {
        "Makes the number set on the left. Hold Shift on - and + to change it by 5.",
        "왼쪽에 정한 수량만큼 만듭니다. - 와 + 를 Shift와 함께 누르면 5씩 바뀝니다.",
        "Stellt die links eingestellte Anzahl her. Mit Umschalt ändern - und + die Anzahl um 5.",
        "Fabrique la quantité indiquée à gauche. Avec Maj, - et + changent la quantité de 5.",
        "Fabrica la cantidad indicada a la izquierda. Con Mayús, - y + cambian de 5 en 5.",
        "Создаёт указанное слева количество. С Shift кнопки - и + меняют его на 5.",
        "制作左侧设定的数量。按住 Shift 点击 - 和 + 每次增减 5。",
        "製作左側設定的數量。按住 Shift 點擊 - 和 + 每次增減 5。",
    },
    craftAll = {
        "Craft all",
        "모두 제작",
        "Alle herstellen",
        "Tout fabriquer",
        "Fabricar todo",
        "Создать все",
        "全部制作",
        "全部製作",
    },
    craftAllTip = {
        "Makes as many as the reagents allow.",
        "가진 재료로 만들 수 있는 만큼 모두 만듭니다.",
        "Stellt so viele her, wie die Reagenzien erlauben.",
        "Fabrique autant d'objets que les composants le permettent.",
        "Fabrica tantos como permitan los componentes.",
        "Создаёт столько, на сколько хватит реагентов.",
        "按现有材料制作最大数量。",
        "依現有材料製作最大數量。",
    },
    craftEnchant = {
        "Choose item",
        "대상 아이템 선택",
        "Ziel wählen",
        "Choisir l'objet",
        "Elegir objeto",
        "Выбрать предмет",
        "选择物品",
        "選擇物品",
    },
    craftPick = {
        "Click the item to enchant",
        "마법을 부여할 아이템을 누르세요",
        "Klicke den zu verzaubernden Gegenstand an",
        "Cliquez sur l'objet à enchanter",
        "Haz clic en el objeto que quieres encantar",
        "Щёлкните предмет для наложения чар",
        "点击要附魔的物品",
        "點擊要附魔的物品",
    },
    craftWorn = {
        "(equipped)",
        "(착용 중)",
        "(angelegt)",
        "(équipé)",
        "(equipado)",
        "(надето)",
        "（已装备）",
        "（已裝備）",
    },
    craftOpened = {
        "Profession opened. Press the button once more to craft.",
        "전문 기술을 열었습니다. 버튼을 한 번 더 누르면 제작합니다.",
        "Beruf geöffnet. Drücke die Schaltfläche noch einmal zum Herstellen.",
        "Métier ouvert. Appuyez encore une fois sur le bouton pour fabriquer.",
        "Profesión abierta. Pulsa el botón otra vez para fabricar.",
        "Профессия открыта. Нажмите кнопку ещё раз, чтобы создать.",
        "已打开专业技能。再按一次按钮即可制作。",
        "已開啟專業技能。再按一次按鈕即可製作。",
    },
    craftCombat = {
        "The profession cannot be opened in combat.",
        "전투 중에는 전문 기술을 열 수 없습니다.",
        "Der Beruf kann im Kampf nicht geöffnet werden.",
        "Impossible d'ouvrir le métier en combat.",
        "No se puede abrir la profesión en combate.",
        "Профессию нельзя открыть в бою.",
        "战斗中无法打开专业技能。",
        "戰鬥中無法開啟專業技能。",
    },
    craftNoMats = {
        "Not enough reagents.",
        "재료가 모자랍니다.",
        "Nicht genug Reagenzien.",
        "Pas assez de composants.",
        "No hay suficientes componentes.",
        "Не хватает реагентов.",
        "材料不足。",
        "材料不足。",
    },
    craftNoTarget = {
        "No item in your bags or equipment fits this enchant.",
        "이 마법부여를 할 수 있는 아이템이 가방과 착용 장비에 없습니다.",
        "Kein passender Gegenstand in Taschen oder Ausrüstung.",
        "Aucun objet compatible dans vos sacs ou votre équipement.",
        "Ningún objeto compatible en tus bolsas o equipo.",
        "В сумках и среди надетых вещей нет подходящего предмета.",
        "背包和已装备物品中没有适用的物品。",
        "背包和已裝備物品中沒有適用的物品。",
    },
    cartMissingBtn = {
        "Add Missing", "장바구니 담기", "Fehlende +", "Manquants +",
        "Añadir falt.", "В корзину", "加入缺料", "加入缺料",
    },
    cartMissingTip = {
        "Add all missing reagents for this recipe to BayzUI - Bags Auction Cart.",
        "이 제조법의 부족한 재료를 BayzUI - Bags 경매장 장바구니에 바로 담습니다.",
        "Legt fehlende Materialien dieses Rezepts in den Auktions-Warenkorb von BayzUI - Bags.",
        "Ajoute tous les composants manquants au panier HV de BayzUI - Bags.",
        "Añade los materiales faltantes al carrito de subasta de BayzUI - Bags.",
        "Добавляет недостающие материалы в корзину аукциона BayzUI - Bags.",
        "将此配方缺少的材料加入 BayzUI - Bags 拍卖购物车。",
        "將此配方缺少的材料加入 BayzUI - Bags 拍賣購物車。",
    },
    ahSearchBtn = {
        "AH Search", "경매장 검색", "AH-Suche", "Chercher HV",
        "Buscar sub.", "Поиск аук.", "搜拍卖行", "搜拍賣場",
    },
    ahSearchTip = {
        "Search the first missing reagent (or the crafted item) in the open Auction House.",
        "열려 있는 경매장에서 첫 번째 부족한 재료(또는 완성품)를 바로 검색합니다.",
        "Sucht das erste fehlende Material (oder den hergestellten Gegenstand) im offenen Auktionshaus.",
        "Recherche le premier composant manquant (ou l'objet créé) à l'hôtel des ventes ouvert.",
        "Busca el primer material faltante (o el objeto creado) en la subasta abierta.",
        "Ищет первый недостающий материал (или предмет) на открытом аукционе.",
        "在已打开的拍卖行搜索首个缺少的材料（或成品）。",
        "在已開啟的拍賣場搜尋首個缺少的材料（或成品）。",
    },
    ahSearchClosed = {
        "Open the Auction House first to search.",
        "검색하려면 먼저 경매장을 여세요.",
        "Öffne zuerst das Auktionshaus für die Suche.",
        "Ouvrez d'abord l'hôtel des ventes pour rechercher.",
        "Abre primero la casa de subastas para buscar.",
        "Сначала откройте аукцион для поиска.",
        "请先打开拍卖行后再搜索。",
        "請先開啟拍賣場後再搜尋。",
    },
    groupFinderBtn = {
        "Find Party", "파티 찾기", "Gruppe", "Groupe",
        "Buscar grupo", "Поиск гр.", "找队伍", "找隊伍",
    },
    groupFinderTip = {
        "Open BayzUI - Group Finder filtered to this dungeon/raid.",
        "해당 던전·공격대로 BayzUI - Group Finder 파티 찾기를 엽니다.",
        "Öffnet BayzUI - Group Finder für diesen Dungeon/Schlachtzug.",
        "Ouvre BayzUI - Group Finder filtré sur ce donjon/raid.",
        "Abre BayzUI - Group Finder filtrado para esta mazmorra/banda.",
        "Открывает BayzUI - Group Finder для этого подземелья/рейда.",
        "打开 BayzUI - Group Finder 并筛选此地下城/团队。",
        "開啟 BayzUI - Group Finder 並篩選此地城/團隊。",
    },
    groupFinderMissing = {
        "BayzUI - Group Finder is not loaded.",
        "BayzUI - Group Finder 애드온이 필요합니다.",
        "BayzUI - Group Finder ist nicht geladen.",
        "BayzUI - Group Finder n'est pas chargé.",
        "BayzUI - Group Finder no está cargado.",
        "BayzUI - Group Finder не загружен.",
        "未加载 BayzUI - Group Finder。",
        "未載入 BayzUI - Group Finder。",
    },
    reagentCartTip = {
        "Click + to add missing (%d) to Auction Cart",
        "+ 클릭: 부족한 %d개 경매장 장바구니 담기",
        "Klick +: Fehlende (%d) in den Warenkorb",
        "Clic + : ajouter manquants (%d) au panier",
        "Clic +: añadir faltantes (%d) al carrito",
        "Клик +: добавить нехватку (%d) в корзину",
        "点击 +：将缺少的 %d 个加入购物车",
        "點擊 +：將缺少的 %d 個加入購物車",
    },
    optLiveStatus = {
        "Live status", "실시간 상태", "Live-Status", "État en direct",
        "Estado actual", "Текущий статус", "实时状态", "即時狀態",
    },
    optOpenCurrency = {
        "Open Currency Rewards", "화폐 보상창 열기", "Währungsbelohnungen öffnen", "Ouvrir récompenses monnaies",
        "Abrir recompensas de moneda", "Открыть награды за валюту", "打开货币奖励窗", "開啟貨幣獎勵窗",
    },
    optPricesSummary = {
        "AH cache: %d items · %s", "경매장 시세: %d건 · %s", "AH-Cache: %d Einträge · %s", "Cache HV : %d objets · %s",
        "Caché sub.: %d obj. · %s", "Кэш аук.: %d предм. · %s", "拍卖缓存：%d 项 · %s", "拍賣快取：%d 項 · %s",
    },
    optNoPrices = {
        "AH cache: empty", "경매장 시세: 없음", "AH-Cache: leer", "Cache HV : vide",
        "Caché sub.: vacía", "Кэш аук.: пусто", "拍卖缓存：空", "拍賣快取：空",
    },
    optBalances = {
        "Hyjal Ess.: %d  ·  Favor: %s", "하이잘 정수: %d  ·  호의: %s", "Hyjal-Ess.: %d  ·  Gunst: %s", "Ess. Hyjal : %d  ·  Faveur : %s",
        "Es. Hyjal: %d  ·  Favor: %s", "Эсс. Хидж.: %d  ·  Распол.: %s", "海加尔精华：%d  ·  青睐：%s", "海加爾精華：%d  ·  青睞：%s",
    },
    detailSourceLabel = {
        "Source", "획득", "Quelle", "Source",
        "Fuente", "Источник", "来源", "來源",
    },
    detailProfitLabel = {
        "Economy", "손익", "Bilanz", "Bilan",
        "Balance", "Выгода", "收益", "收益",
    },
    detailFavorLabel = {
        "Favor", "호의", "Gunst", "Faveur",
        "Favor", "Распол.", "青睐", "青睞",
    },
    detailRepLabel = {
        "Rep", "평판", "Ruf", "Rép.",
        "Rep.", "Реп.", "声望", "聲望",
    },
    vendorAhBadges = {
        "Vendor & AH known/learnable badges",
        "상인·경매장 이미 배움/습득 가능 배지",
        "Händler- & AH-Abzeichen (bekannt/erlernbar)",
        "Badges marchand & HV (connu/apprenable)",
        "Insignias de vendedor y subasta (conocido/aprendible)",
        "Значки у торговцев и на аукционе (изучено/доступно)",
        "商人/拍卖行已学与可学角标",
        "商人/拍賣場已學與可學角標",
    },
    vendorAhBadgesTip = {
        "Shows a green check (already known) or gold star (learnable now) badge directly on vendor and auction house icons.",
        "상인과 경매장 아이템 아이콘에 초록 체크(이미 배움) 또는 금색 별(지금 습득 가능) 배지를 바로 표시합니다.",
        "Zeigt direkt auf Händler- und Auktionssymbolen ein grünes Häkchen (bekannt) oder einen goldenen Stern (jetzt erlernbar).",
        "Affiche une coche verte (déjà connu) ou une étoile dorée (apprenable maintenant) directement sur les icônes de marchand et de l'HV.",
        "Muestra una marca verde (ya conocido) o una estrella dorada (aprendible ahora) directamente en los iconos de vendedor y subasta.",
        "Показывает зелёную галочку (уже изучено) или золотую звезду (можно изучить сейчас) прямо на значках у торговцев и на аукционе.",
        "直接在商人与拍卖行物品图标上显示绿色勾选（已学会）或金色星标（当前可学）。",
        "直接在商人與拍賣場物品圖示上顯示綠色勾選（已學會）或金色星標（目前可學）。",
    },
    favorNoPriceSF = {
        "no price (Self-Found cannot use the auction house)",
        "시세 없음 (셀프파운드는 경매장 이용 불가)",
        "kein Preis (Self-Found ohne Auktionshaus)",
        "pas de prix (hôtel des ventes interdit en Self-Found)",
        "sin precio (Self-Found no puede usar la subasta)",
        "нет цены (Self-Found: аукцион недоступен)",
        "无价格（Self-Found 无法使用拍卖行）",
        "無價格（Self-Found 無法使用拍賣場）",
    },
    favorTipHowSF = {
        "Find a waylaid crate and fill it with one bundle you gathered or made: it becomes a sealed crate. Hand it to %s for Merchant's Favor.",
        "잘못 놓인 보급품을 찾아 직접 모은 재료 묶음 하나로 채우면 봉인된 상자가 됩니다. %s에게 반납하면 상인의 호의를 받습니다.",
        "Finde eine verlegte Kiste und fülle sie mit einem selbst besorgten Bündel: sie wird versiegelt. Gib sie %s für Gunst der Händler.",
        "Trouvez une caisse égarée et remplissez-la d'un lot récolté ou fabriqué : elle devient scellée. Remettez-la à %s contre de la Faveur marchande.",
        "Encuentra una caja extraviada y llénala con un lote propio: queda sellada. Entrégala a %s por Favor mercantil.",
        "Найдите потерянный ящик и заполните его одним набором, добытым самостоятельно: он станет запечатанным. Сдайте его %s за расположение торговцев.",
        "找到一个遗失的补给箱，用自己收集的一组材料装满后变成密封的箱子。交给%s换取商人的青睐。",
        "找到一個遺失的補給箱，用自己收集的一組材料裝滿後變成密封的箱子。交給%s換取商人的青睞。",
    },
    currencyFavor1SF = {
        "Loot crates from mobs or chests while exploring, including dungeons.",
        "필드·던전 몬스터와 보물 상자에서 얻으세요.",
        "Erbeute Kisten von Gegnern oder aus Truhen, auch in Dungeons.",
        "Obtenez des caisses sur les monstres ou dans les coffres, donjons compris.",
        "Consigue cajas de enemigos o cofres, también en mazmorras.",
        "Добывайте ящики с монстров и из сундуков, в том числе в подземельях.",
        "从野外和地下城的怪物或宝箱中获取箱子。",
        "從野外和地城的怪物或寶箱中取得箱子。",
    },
    currencyFavorRoutesSF = {
        "Crates and Favor",
        "상자별 호의",
        "Kisten und Gunst",
        "Caisses et Faveur",
        "Cajas y Favor",
        "Ящики и расположение",
        "箱子与青睐",
        "箱子與青睞",
    },
    currencyFavorGoalRoutesSF = {
        "Crates and Favor · %d more needed",
        "상자별 호의 · 부족한 호의 %d",
        "Kisten und Gunst · noch %d nötig",
        "Caisses et Faveur · encore %d",
        "Cajas y Favor · faltan %d",
        "Ящики и расположение · нужно ещё %d",
        "箱子与青睐 · 还需 %d",
        "箱子與青睞 · 還需 %d",
    },
    currencyFavorPriceNoteSF = {
        "Self-Found cannot use the auction house, so no prices are shown. Hover the icon for all bundles.\nBase Favor (white/green) · Apprentice 5/10 · Journeyman 10/20 · Expert 15/30 · Artisan 20/40",
        "셀프파운드는 경매장을 이용할 수 없어 시세를 표시하지 않습니다. 상자 아이콘에 마우스를 올리면 묶음별 재료를 볼 수 있어요.\n기본 호의 (흰색/녹색) · 초급 5/10 · 수습 10/20 · 숙련 15/30 · 전문 20/40",
        "Ohne Auktionshaus werden keine Preise gezeigt. Zeige auf das Symbol für alle Bündel.\nGrundgunst (weiß/grün) · 5/10 · 10/20 · 15/30 · 20/40",
        "Sans hôtel des ventes, aucun prix n'est affiché. Survolez l'icône pour voir les lots.\nFaveur de base (blanc/vert) · 5/10 · 10/20 · 15/30 · 20/40",
        "Sin subasta no se muestran precios. Pasa el cursor por el icono para ver los lotes.\nFavor base (blanco/verde) · 5/10 · 10/20 · 15/30 · 20/40",
        "Аукцион недоступен, поэтому цены не показаны. Наведите на значок, чтобы увидеть наборы.\nБазовое расположение (белый/зелёный) · 5/10 · 10/20 · 15/30 · 20/40",
        "无法使用拍卖行，因此不显示价格。鼠标指向图标可查看所有材料组合。\n基础青睐（白/绿）· 5/10 · 10/20 · 15/30 · 20/40",
        "無法使用拍賣場，因此不顯示價格。滑鼠指向圖示可查看所有材料組合。\n基礎青睞（白/綠）· 5/10 · 10/20 · 15/30 · 20/40",
    },
    currencyFaire2SF = {
        "Loot or craft the materials below and bring full bundles to the listed NPC during the Faire. Higher tiers give more tickets.",
        "아래 재료를 사냥·제작으로 모아 축제 기간에 해당 NPC에게 반납하세요. 단계별로 1·4·8·12·20장을 받습니다.",
        "Erbeute oder stelle die Materialien her und bringe volle Bündel während des Jahrmarkts zum genannten NPC.",
        "Récoltez ou fabriquez les composants et apportez des lots complets au PNJ indiqué pendant la foire.",
        "Consigue o fabrica los materiales y lleva lotes completos al PNJ indicado durante la feria.",
        "Добудьте или изготовьте материалы и сдайте полные наборы указанному NPC во время ярмарки.",
        "通过拾取或制作收集以下材料，在马戏团期间将整组交给对应NPC。",
        "透過拾取或製作收集以下材料，在馬戲團期間將整組交給對應NPC。",
    },
    currencyFairePlanUnpricedSF = {
        "%d items have no price. Self-Found cannot buy them at the auction house, so gather or craft them.",
        "시세 없는 품목 %d종 · 셀프파운드는 경매장에서 살 수 없으니 직접 모으거나 제작하세요.",
        "%d Gegenstände ohne Preis: ohne Auktionshaus selbst sammeln oder herstellen.",
        "%d objets sans prix : à récolter ou fabriquer, faute d'hôtel des ventes.",
        "%d objetos sin precio: consíguelos o fabrícalos, sin subasta.",
        "Без цены: %d. Аукцион недоступен, добудьте или изготовьте сами.",
        "%d 种物品无价格：无法使用拍卖行，请自行收集或制作。",
        "%d 種物品無價格：無法使用拍賣場，請自行收集或製作。",
    },
    profitNoPricesSF = {
        "Self-Found cannot use the auction house, so there is no profit to compare.",
        "셀프파운드는 경매장을 이용할 수 없어 비교할 수익이 없습니다.",
        "Ohne Auktionshaus gibt es keinen Gewinn zu vergleichen.",
        "Sans hôtel des ventes, aucun profit à comparer.",
        "Sin subasta no hay beneficio que comparar.",
        "Аукцион недоступен, сравнивать прибыль не с чем.",
        "无法使用拍卖行，因此没有可比较的利润。",
        "無法使用拍賣場，因此沒有可比較的利潤。",
    },
    ahSearchClosedSF = {
        "Self-Found characters cannot use the auction house.",
        "셀프파운드 캐릭터는 경매장을 이용할 수 없습니다.",
        "Self-Found-Charaktere können das Auktionshaus nicht nutzen.",
        "Les personnages Self-Found n'ont pas accès à l'hôtel des ventes.",
        "Los personajes Self-Found no pueden usar la casa de subastas.",
        "Персонажи Self-Found не могут пользоваться аукционом.",
        "Self-Found 角色无法使用拍卖行。",
        "Self-Found 角色無法使用拍賣場。",
    },
    optAltCooldowns = {
        "Notify on login when alt profession cooldowns are ready",
        "접속 시 부캐 전문기술 쿨타임 완료 알림",
        "Beim Einloggen über bereite Twink-Berufs-Abklingzeiten informieren",
        "Notifier à la connexion quand un temps de recharge de reroll est prêt",
        "Avisar al conectar cuando haya tiempos de reutilización de alts listos",
        "Уведомлять при входе о готовых кд профессий у альтов",
        "登录时提醒小号专业冷却就绪",
        "登入時提醒分身專業冷卻就緒",
    },
    optOpenAltBoard = {
        "Alt Cooldowns & Rested XP Board",
        "전 캐릭터 쿨타임 · 휴식 경험치 보드 열기",
        "Twink-Abklingzeiten & Erholungs-EP öffnen",
        "Ouvrir le suivi des temps de recharge & repos",
        "Abrir panel de reutilización y XP descansada",
        "Открыть сводку кд и бодрости альтов",
        "打开全角色冷却与双倍经验面板",
        "開啟全角色冷卻與雙倍經驗面板",
    },
    altBoardTitle = {
        "Alt Profession Cooldowns & Rested XP",
        "전 캐릭터 전문기술 쿨타임 · 휴식 경험치",
        "Twink-Abklingzeiten & Erholungs-EP",
        "Temps de recharge & XP de repos (Rerolls)",
        "Reutilización de profesiones y XP descansada",
        "Кд профессий и бодрость персонажей",
        "全角色专业冷却与双倍经验",
        "全角色專業冷卻與雙倍經驗",
    },
    altTabTip = {
        "Alt Cooldowns & Rested XP\nShows profession cooldowns and rested XP of all your characters.",
        "부캐 쿨타임 · 휴식 경험치\n모든 캐릭터의 전문기술 쿨타임과 휴식 경험치를 봅니다.",
        "Twink-Abklingzeiten & Erholungs-EP\nZeigt Berufs-Abklingzeiten und Erholungs-EP aller deiner Charaktere.",
        "Temps de recharge & XP de repos\nAffiche les temps de recharge de métier et l'XP de repos de tous vos personnages.",
        "Reutilización y XP descansada\nMuestra las reutilizaciones de profesión y la XP descansada de todos tus personajes.",
        "Кд профессий и бодрость\nПоказывает кд профессий и бодрость всех ваших персонажей.",
        "小号冷却与双倍经验\n查看所有角色的专业冷却和双倍经验。",
        "分身冷卻與雙倍經驗\n檢視所有角色的專業冷卻與雙倍經驗。",
    },
    altReady = {
        "Ready!", "준비 완료!", "Bereit!", "Prêt !", "¡Listo!", "Готово!", "已就绪!", "已就緒!",
    },
    altRestedFmt = {
        "Rested %d%%", "휴식 %d%%", "Erholt %d%%", "Repos %d%%", "Desc. %d%%", "Бодрость %d%%", "双倍 %d%%", "雙倍 %d%%",
    },
    altMaxLevel = {
        "MAX", "만렙", "MAX", "MAX", "MÁX", "МАКС", "满级", "滿級",
    },
    altNoData = {
        "No recorded characters yet.", "기록된 캐릭터가 없습니다.", "Noch keine Charaktere erfasst.",
        "Aucun personnage enregistré.", "Aún no hay personajes registrados.", "Нет записанных персонажей.",
        "尚无已记录角色。", "尚無已記錄角色。",
    },
    altLoginReadyFmt = {
        "Alt profession cooldowns ready: %s", "부캐 전문기술 쿨타임 완료: %s", "Bereite Twink-Abklingzeiten: %s",
        "Temps de recharge prêts : %s", "Reutilización lista en alts: %s", "Готовые кд профессий у альтов: %s",
        "小号专业冷却已就绪：%s", "分身專業冷卻已就緒：%s",
    },
}
for key, translations in pairs(cockpitAndActionText) do
    for idx, code in ipairs(queueLangOrder) do
        if translations[idx] then LOCALE_TABLES[code][key] = translations[idx] end
    end
end

local writText = {
    optOpenWrits = {
        "Open Craftsman's Writs (/bzpr writ)",
        "장인의 계약서 창 열기 (/bzpr 계약서)",
        "Handwerkeraufträge öffnen (/bzpr writ)",
        "Ouvrir les commandes d'artisan (/bzpr writ)",
        "Abrir encargos de artesano (/bzpr writ)",
        "Открыть заказы ремесленника (/bzpr writ)",
        "打开工匠文书 (/bzpr writ)",
        "開啟工匠文書 (/bzpr writ)",
    },
    writTabTip = {
        "Craftsman's Writs\nShows who takes each writ you hold and guides you in order.",
        "장인의 계약서\n가진 계약서를 받는 곳별로 묶고 도는 순서를 안내합니다.",
        "Handwerkeraufträge\nZeigt, wer deine Aufträge annimmt, und führt dich der Reihe nach hin.",
        "Commandes d'artisan\nIndique qui prend chaque commande et vous guide dans l'ordre.",
        "Encargos de artesano\nMuestra quién acepta cada encargo y te guía en orden.",
        "Заказы ремесленника\nПоказывает, кто принимает заказы, и ведёт по порядку.",
        "工匠文书\n按交付地点整理持有的文书，并按顺序引导。",
        "工匠文書\n依交付地點整理持有的文書，並按順序引導。",
    },
    writTitle = {
        "Craftsman's Writs",
        "장인의 계약서",
        "Handwerkeraufträge",
        "Commandes d'artisan",
        "Encargos de artesano",
        "Заказы ремесленника",
        "工匠文书",
        "工匠文書",
    },
    writSummary = {
        "Writs: %d  ·  Ready: %d  ·  Stops: %d",
        "계약서 %d장  ·  지금 낼 수 있음 %d장  ·  갈 곳 %d곳",
        "Aufträge: %d  ·  Bereit: %d  ·  Ziele: %d",
        "Commandes : %d  ·  Prêtes : %d  ·  Étapes : %d",
        "Encargos: %d  ·  Listos: %d  ·  Paradas: %d",
        "Заказов: %d  ·  Готово: %d  ·  Остановок: %d",
        "文书 %d  ·  可交付 %d  ·  地点 %d",
        "文書 %d  ·  可交付 %d  ·  地點 %d",
    },
    writGo = {
        "Hand in now, in this order",
        "지금 낼 수 있는 곳 (도는 순서)",
        "Jetzt abgeben, in dieser Reihenfolge",
        "À rendre maintenant, dans cet ordre",
        "Entregar ahora, en este orden",
        "Можно сдать, по порядку",
        "现在可交付（按顺序）",
        "現在可交付（依順序）",
    },
    writShort = {
        "Goods still missing",
        "물건이 모자란 곳",
        "Es fehlen noch Waren",
        "Objets manquants",
        "Faltan objetos",
        "Не хватает предметов",
        "物品不足",
        "物品不足",
    },
    writUnknown = {
        "Turn-in place not known yet",
        "받는 곳이 아직 확인되지 않음",
        "Abgabeort noch unbekannt",
        "Lieu de remise encore inconnu",
        "Lugar de entrega aún desconocido",
        "Место сдачи пока неизвестно",
        "交付地点尚未确认",
        "交付地點尚未確認",
    },
    writUnknownTip = {
        "Accept the writ's quest and check the quest log for the place.",
        "계약서 퀘스트를 받은 뒤 퀘스트 목록에서 받는 곳을 확인하세요.",
        "Nimm die Quest des Auftrags an und sieh im Questlog nach.",
        "Acceptez la quête de la commande et consultez le journal.",
        "Acepta la misión del encargo y mira el registro.",
        "Примите задание заказа и посмотрите место в журнале.",
        "接受文书任务后，请在任务日志中查看地点。",
        "接受文書任務後，請在任務日誌中查看地點。",
    },
    writGoods = {
        "Goods: %s %d/%d",
        "필요한 물건: %s %d/%d",
        "Waren: %s %d/%d",
        "Objets : %s %d/%d",
        "Objetos: %s %d/%d",
        "Предметы: %s %d/%d",
        "所需物品：%s %d/%d",
        "所需物品：%s %d/%d",
    },
    writBank = {
        "(%d in bank)",
        "(은행에 %d개)",
        "(%d auf der Bank)",
        "(%d en banque)",
        "(%d en el banco)",
        "(в банке: %d)",
        "（银行 %d）",
        "（銀行 %d）",
    },
    writLevel = {
        "From level %d",
        "레벨 %d부터",
        "Ab Stufe %d",
        "Dès le niveau %d",
        "Desde nivel %d",
        "С %d уровня",
        "需要等级 %d",
        "需要等級 %d",
    },
    writClick = {
        "Click: point the arrow here",
        "클릭: 이곳으로 화살표 안내",
        "Klick: Pfeil hierher",
        "Clic : flèche vers ce lieu",
        "Clic: flecha hasta aquí",
        "Щелчок: стрелка сюда",
        "点击：箭头指向此处",
        "點擊：箭頭指向此處",
    },
    writStart = {
        "Start Route Guide",
        "순서 안내 시작",
        "Route starten",
        "Démarrer le guidage",
        "Iniciar la guía",
        "Начать маршрут",
        "开始路线引导",
        "開始路線引導",
    },
    writStop = {
        "Stop Route Guide",
        "순서 안내 중지",
        "Route beenden",
        "Arrêter le guidage",
        "Detener la guía",
        "Остановить маршрут",
        "停止路线引导",
        "停止路線引導",
    },
    writStartTip = {
        "Points the arrow at the nearest stop and moves on after you hand in.",
        "가까운 곳부터 화살표로 안내하고, 내고 나면 다음 곳으로 넘어갑니다.",
        "Zeigt zum nächsten Ziel und nach der Abgabe weiter zum folgenden.",
        "La flèche vise l'étape la plus proche, puis passe à la suivante après la remise.",
        "La flecha apunta a la parada más cercana y sigue tras cada entrega.",
        "Стрелка ведёт к ближайшей точке, а после сдачи к следующей.",
        "箭头先指向最近的地点，交付后自动前往下一处。",
        "箭頭先指向最近的地點，交付後自動前往下一處。",
    },
    writNext = {
        "Next: %s (%s), writs to hand in: %d",
        "다음: %s (%s), 낼 계약서 %d장",
        "Weiter: %s (%s), Aufträge: %d",
        "Suivant : %s (%s), commandes : %d",
        "Siguiente: %s (%s), encargos: %d",
        "Далее: %s (%s), заказов: %d",
        "下一处：%s（%s），可交付文书 %d",
        "下一處：%s（%s），可交付文書 %d",
    },
    writStopped = {
        "Writ route guide stopped.",
        "계약서 순서 안내를 멈췄습니다.",
        "Auftragsroute beendet.",
        "Guidage des commandes arrêté.",
        "Guía de encargos detenida.",
        "Маршрут заказов остановлен.",
        "已停止文书路线引导。",
        "已停止文書路線引導。",
    },
    writAllDone = {
        "No more writs to hand in right now.",
        "지금 낼 수 있는 계약서를 모두 냈습니다.",
        "Derzeit keine weiteren Aufträge abzugeben.",
        "Plus aucune commande à rendre pour le moment.",
        "No quedan encargos por entregar ahora.",
        "Сейчас больше нечего сдавать.",
        "目前没有可交付的文书了。",
        "目前沒有可交付的文書了。",
    },
    writNoneReady = {
        "No writ can be handed in yet.",
        "아직 낼 수 있는 계약서가 없습니다.",
        "Noch kein Auftrag abgabebereit.",
        "Aucune commande n'est prête.",
        "Aún no hay encargos listos.",
        "Пока нет готовых заказов.",
        "还没有可交付的文书。",
        "還沒有可交付的文書。",
    },
    writEmpty = {
        "You hold no craftsman's writs.",
        "가진 장인의 계약서가 없습니다.",
        "Du hast keine Handwerkeraufträge.",
        "Vous n'avez aucune commande d'artisan.",
        "No tienes encargos de artesano.",
        "У вас нет заказов ремесленника.",
        "你没有工匠文书。",
        "你沒有工匠文書。",
    },
    writPerson = {
        "Turn-in NPC",
        "계약서 받는 사람",
        "Abgabe-NPC",
        "PNJ de remise",
        "PNJ de entrega",
        "Приёмщик заказа",
        "交付 NPC",
        "交付 NPC",
    },
    writObject = {
        "Turn-in object",
        "계약서 내는 물체",
        "Abgabeobjekt",
        "Objet de remise",
        "Objeto de entrega",
        "Объект для сдачи",
        "交付物件",
        "交付物件",
    },
}
local recipeVendorText = {
    optRecipeVendors = {
        "Tell me about sellers with recipes I can learn",
        "배울 수 있는 조리법을 파는 상인 알림",
        "Auf Händler mit erlernbaren Rezepten hinweisen",
        "Signaler les marchands de recettes à apprendre",
        "Avisar de vendedores con recetas que puedo aprender",
        "Сообщать о торговцах с доступными рецептами",
        "提醒出售可学配方的商人",
        "提醒出售可學配方的商人",
    },
    optRecipeVendorsTip = {
        "Writes one chat line when you enter a zone where someone sells a recipe you can learn now, and marks the seller on the map. Your profession window must have been opened once so your known recipes are saved.",
        "지금 배울 수 있는 도안이나 조리법을 파는 상인이 있는 지역에 들어가면 채팅에 한 줄로 알리고 지도에 표시합니다. 배운 목록을 알 수 있도록 전문기술 창을 한 번은 열어야 합니다.",
        "Meldet im Chat, wenn im betretenen Gebiet jemand ein jetzt erlernbares Rezept verkauft, und markiert den Händler auf der Karte. Das Berufsfenster muss einmal geöffnet worden sein.",
        "Écrit une ligne quand un marchand de la zone vend une recette que vous pouvez apprendre, et le marque sur la carte. La fenêtre du métier doit avoir été ouverte une fois.",
        "Escribe una línea cuando alguien de la zona vende una receta que ya puedes aprender y lo marca en el mapa. Debes haber abierto una vez la ventana de la profesión.",
        "Пишет в чат, если в зоне продают рецепт, который вы уже можете изучить, и отмечает торговца на карте. Окно профессии нужно открыть хотя бы раз.",
        "进入有商人出售你现在可学配方的区域时，在聊天中提示一行并在地图上标记。需要先打开过一次专业窗口。",
        "進入有商人出售你現在可學配方的區域時，在聊天中提示一行並在地圖上標記。需要先開啟過一次專業視窗。",
    },
    recipeVendorNear = {
        "Recipes you can learn are sold here: %s",
        "배울 수 있는 도안을 파는 상인이 이 지역에 있습니다: %s",
        "Hier gibt es erlernbare Rezepte: %s",
        "Recettes à apprendre en vente ici : %s",
        "Aquí venden recetas que puedes aprender: %s",
        "Здесь продают доступные вам рецепты: %s",
        "本区域有商人出售你可学的配方：%s",
        "本區域有商人出售你可學的配方：%s",
    },
    recipeVendorEntry = {
        "%s (%.1f, %.1f) %d",
        "%s (%.1f, %.1f) %d개",
        "%s (%.1f, %.1f) %d",
        "%s (%.1f, %.1f) %d",
        "%s (%.1f, %.1f) %d",
        "%s (%.1f, %.1f) %d",
        "%s (%.1f, %.1f) %d个",
        "%s (%.1f, %.1f) %d個",
    },
    recipeVendorMore = {
        "and %d more",
        "외 %d곳",
        "und %d weitere",
        "et %d de plus",
        "y %d más",
        "и ещё %d",
        "另有 %d 个",
        "另有 %d 個",
    },
    recipeVendorTip = {
        "Recipes you can learn now: %d",
        "지금 배울 수 있는 도안: %d개",
        "Jetzt erlernbare Rezepte: %d",
        "Recettes à apprendre maintenant : %d",
        "Recetas que puedes aprender ahora: %d",
        "Можно изучить сейчас: %d",
        "现在可学的配方：%d",
        "現在可學的配方：%d",
    },
    recipeVendorClick = {
        "Click: set waypoint",
        "클릭: 웨이포인트 설정",
        "Klick: Wegpunkt setzen",
        "Clic : placer un repère",
        "Clic: fijar punto de ruta",
        "Щелчок: поставить метку",
        "点击：设置路径点",
        "點擊：設定路徑點",
    },
    recipeVendorMoreRecipes = {
        "and %d more",
        "외 %d개",
        "und %d weitere",
        "et %d de plus",
        "y %d más",
        "и ещё %d",
        "另有 %d 个",
        "另有 %d 個",
    },
}
for key, translations in pairs(recipeVendorText) do
    for idx, code in ipairs(queueLangOrder) do LOCALE_TABLES[code][key] = translations[idx] end
end
for key, translations in pairs(writText) do
    for idx, code in ipairs(queueLangOrder) do LOCALE_TABLES[code][key] = translations[idx] end
end
