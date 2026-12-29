local _, ns = ...
local ipairs, pcall, rawget, tonumber, tostring, type =
    ipairs, pcall, rawget, tonumber, tostring, type

local PANEL_LANG_INDEX = { deDE = 1, frFR = 2, esES = 3, esMX = 3, ruRU = 4, zhCN = 5, zhTW = 6, de = 1, fr = 2, es = 3, ru = 4 }
local function panelText(code, ko, en, others)
    if code == "koKR" or code == "ko" then return ko end
    local index = PANEL_LANG_INDEX[code or ""]
    return (index and others and others[index]) or en
end

local SettingsDialog = ns.SettingsDialog or {}
ns.SettingsDialog = SettingsDialog
local Theme = ns.Style
local L = ns.L
local PROFESSIONS = ns.PROFESSIONS
local LANG_ALIASES = ns.LANG_ALIASES
local commitLanguage = ns.ApplyLanguage
local bootstrapDB = ns.InitDB
local scanLearnedProfessionIDs = ns.GetLearnedSkillLines
local positionProfessionSideTabs = ns.LayoutTabs
local refreshActiveView = ns.Refresh

local ICON = "Interface\\AddOns\\BayzUI-Professions\\Icon"
local settingsWin, canvasHandle

local function tr(ko, en)
    return (ns.ACTIVE_LANG == "ko" or ns.ACTIVE_LANG == "koKR") and ko or en
end

function SettingsDialog.openDonateDialog()
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.OpenDonate) == "function" then
        lib.OpenDonate({
            url = ns.DONATE_URL,
            icon = ICON,
            text = tr,
        })
    end
end
ns.ShowDonate = SettingsDialog.openDonateDialog

local settingsProxy = {
    IsShown = function() return settingsWin ~= nil and settingsWin:IsOpen() end,
    UpdateTexts = function()
        if settingsWin then settingsWin:Refresh() end
        if canvasHandle and canvasHandle.Refresh then canvasHandle.Refresh() end
    end,
    SetShown = function(_, show)
        if show then
            if settingsWin then settingsWin:Open() end
        else
            if settingsWin then settingsWin:Close() end
        end
    end,
    Hide = function() if settingsWin then settingsWin:Close() end end,
}

local function openStandaloneRecipes()
    local learned = scanLearnedProfessionIDs()
    local targetKey = ns.GetSelectedProfessionKey()
    if not targetKey then
        for _, anchorTarget in ipairs(PROFESSIONS) do
            if not learned[anchorTarget.id] then targetKey = anchorTarget.id break end
        end
    end
    targetKey = targetKey or 202
    if ns.GetBrowserMainFrame() and ns.GetBrowserMainFrame():IsShown() and not ns.GetBrowserMainFrame().attached then
        ns.GetBrowserMainFrame():Hide()
        return
    end
    ns.OpenProfession(targetKey)
    ns.ShowStandaloneSwitcher()
end

-- /bzpr 와 애드온 아이콘은 게임 단축키(K)와 같은 전문 기술 창을 연다. 게임이 막는 전투 중이나
-- 게임패드 화면에서, 또는 게임 창이 열리지 않으면 도안 창을 따로 연다. (/bzpr list 는 늘 도안 창)
local function openProfessions()
    local win = ns.GetBrowserMainFrame()
    local alone = win and win:IsShown() and not win.attached
    local pad = ns.GamePad and ns.GamePad.IsActive and ns.GamePad.IsActive()
    local toggle = rawget(_G, "ToggleProfessionsBook")
    if not alone and not pad and type(toggle) == "function" and not (InCombatLockdown and InCombatLockdown()) then
        local function shown()
            local host = rawget(_G, "ProfessionsFrame")
            return type(host) == "table" and host:IsShown() and true or false
        end
        local before = shown()
        if pcall(toggle) and shown() ~= before then return end
    end
    openStandaloneRecipes()
end

local function liveStatusText()
    local count, ageStr = 0, nil
    local tdb = rawget(_G, "BayzUI_TooltipDB")
    if type(tdb) == "table" and type(tdb.auctionPrices) == "table" then
        for _ in pairs(tdb.auctionPrices) do count = count + 1 end
    end
    local own = ns.DB and type(ns.DB.ahPrices) == "table" and ns.DB.ahPrices or nil
    if count == 0 and own then
        for _, m in pairs(own) do
            if type(m) == "table" and type(m.p) == "table" then
                for _ in pairs(m.p) do count = count + 1 end
            end
        end
    end
    local P = ns.Leveling and ns.Leveling.Prices
    local at = P and P.Status and P.Status() or nil
    if at and type(time) == "function" then
        local d = math.max(0, time() - at)
        if d < 60 then ageStr = tr("방금", "now")
        elseif d < 3600 then ageStr = math.floor(d / 60) .. tr("분 전", "m ago")
        elseif d < 86400 then ageStr = math.floor(d / 3600) .. tr("시간 전", "h ago")
        else ageStr = math.floor(d / 86400) .. tr("일 전", "d ago") end
    end
    local priceLine = (count > 0 or ageStr)
        and (L.optPricesSummary or "AH cache: %d items · %s"):format(count, ageStr or "-")
        or (L.optNoPrices or "AH cache: empty")
    local hyjal = 0
    if C_Item and C_Item.GetItemCount then
        local ok, n = pcall(C_Item.GetItemCount, 274030, true)
        if ok and type(n) == "number" and not (issecretvalue and issecretvalue(n)) then hyjal = n end
    elseif GetItemCount then
        local ok, n = pcall(GetItemCount, 274030, true)
        if ok and type(n) == "number" and not (issecretvalue and issecretvalue(n)) then hyjal = n end
    end
    local favor = ns.Favor and ns.Favor.Have and ns.Favor.Have()
    local balLine = (L.optBalances or "Hyjal Ess.: %d  ·  Favor: %s"):format(hyjal, favor ~= nil and tostring(favor) or "-")
    return { priceLine .. "\n" .. balLine, priceLine .. "\n" .. balLine }
end

local function ensureWindow()
    if settingsWin then return settingsWin end
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) ~= "table" or type(lib.New) ~= "function" then return nil end

    local LANG_TEXT_KEYS = {
        { value = "auto", textKey = "langAuto" },
        { value = "ko",   textKey = "langKo" },
        { value = "en",   textKey = "langEn" },
        { value = "de",   textKey = "langDe" },
        { value = "fr",   textKey = "langFr" },
        { value = "es",   textKey = "langEs" },
        { value = "ru",   textKey = "langRu" },
        { value = "zhCN", textKey = "langZhCN" },
        { value = "zhTW", textKey = "langZhTW" },
    }

    local langOptions = function()
        local out = {}
        for i, item in ipairs(LANG_TEXT_KEYS) do
            out[i] = { value = item.value, text = L[item.textKey] or item.textKey }
        end
        return out
    end

    settingsWin = lib.New({
        name = "BayzUIProfessionsSettings",
        title = "BayzUI - Professions",
        subtitle = function() return L.settings end,
        icon = ICON,
        accent = Theme.accent,
        text = tr,
        place = function() return ns.DB and ns.DB.settingsPoint end,
        onMove = function(p, rp, x, y)
            if ns.DB then ns.DB.settingsPoint = { p, rp, x, y } end
        end,
        onShow = function()
            ns.settingsFrame = settingsProxy
            if ns.UpdateTabChecks then ns.UpdateTabChecks() end
        end,
        onHide = function()
            if ns.UpdateTabChecks then ns.UpdateTabChecks() end
        end,
        tabs = {
            {
                key = "general",
                text = function() return L.settings end,
                sections = {
                    {
                        column = 1,
                        text = { "언어·탭·단축 조작", "Language, Tabs & Shortcuts" },
                        rows = {
                            { kind = "choice", key = "lang", list = true,
                                text = function() return L.language end,
                                tip = function() return L.langNote end,
                                options = langOptions,
                                get = function() return ns.DB.lang or "auto" end,
                                set = function(v)
                                    ns.DB.lang = v
                                    commitLanguage()
                                    ns.RefreshTexts()
                                    if canvasHandle and canvasHandle.Refresh then canvasHandle.Refresh() end
                                end },
                            { kind = "choice", key = "tabPos",
                                text = function() return L.tabPosLabel end,
                                tip = function() return L.tabPosDesc end,
                                options = function()
                                    return {
                                        { value = "left",   text = L.posLeftL },
                                        { value = "bottom", text = L.posBottomL },
                                        { value = "side",   text = L.posRightL },
                                    }
                                end,
                                get = function() return ns.DB.tabPos or "left" end,
                                set = function(v)
                                    ns.DB.tabPos = v
                                    positionProfessionSideTabs()
                                end },
                            { kind = "number", key = "iconSize",
                                text = { "전문기술 탭 아이콘 크기", "Profession tab icon size" },
                                min = 16, max = 48, step = 2, bigStep = 4,
                                get = function() return ns.DB.iconSize or 30 end,
                                format = function(v) return tostring(v) .. "px" end,
                                set = function(v)
                                    ns.DB.iconSize = v
                                    positionProfessionSideTabs()
                                end },
                            { kind = "choice", key = "quickModifier",
                                text = function() return L.quickActionLabel end,
                                tip = function() return L.quickActionDesc end,
                                options = function()
                                    return {
                                        { value = "ALT",   text = L.quickAlt },
                                        { value = "CTRL",  text = L.quickCtrl },
                                        { value = "SHIFT", text = L.quickShift },
                                        { value = "OFF",   text = L.quickOff },
                                    }
                                end,
                                get = function() return ns.DB.quickModifier or "ALT" end,
                                set = function(v)
                                    ns.DB.quickModifier = v
                                    if ns.UpdateQuickModifier then ns.UpdateQuickModifier() end
                                end },
                        },
                    },
                    {
                        column = 2,
                        text = { "툴팁·도구·지원", "Tooltips, Tools & Support" },
                        rows = {
                            { kind = "note", key = "liveStatus", lines = 2,
                                text = liveStatusText },
                            { kind = "toggle", key = "reagentTooltip",
                                text = function() return L.reagentTooltip end,
                                tip = function() return L.reagentTooltipDesc end,
                                get = function() return ns.DB.reagentTooltip and true or false end,
                                set = function(v) ns.DB.reagentTooltip = v and true or false end },
                            { kind = "toggle", key = "craftCostTooltip",
                                text = function() return L.craftCostTooltip end,
                                tip = function() return L.craftCostTooltipDesc end,
                                get = function() return ns.DB.craftCostTooltip ~= false end,
                                set = function(v) ns.DB.craftCostTooltip = v and true or false end },
                            { kind = "toggle", key = "vendorAhBadges",
                                text = function() return L.vendorAhBadges end,
                                tip = function() return L.vendorAhBadgesTip end,
                                get = function() return ns.DB.vendorAhBadges ~= false end,
                                set = function(v)
                                    ns.DB.vendorAhBadges = v and true or false
                                    if ns.VendorAHBadges and ns.VendorAHBadges.RefreshAll then ns.VendorAHBadges.RefreshAll() end
                                end },
                            { kind = "toggle", key = "altCooldownAlert",
                                text = function() return L.optAltCooldowns end,
                                get = function() return ns.DB.altCooldownAlert ~= false end,
                                set = function(v) ns.DB.altCooldownAlert = v and true or false end },
                            { kind = "toggle", key = "recipeVendors",
                                text = function() return L.optRecipeVendors end,
                                tip = function() return L.optRecipeVendorsTip end,
                                get = function() return ns.DB.recipeVendors ~= false end,
                                set = function(v)
                                    ns.DB.recipeVendors = v and true or false
                                    if ns.RecipeVendorGuide then ns.RecipeVendorGuide.Refresh() end
                                end },
                            { kind = "action", key = "openAltBoard", tone = "steel",
                                text = function() return L.optOpenAltBoard or "Alt Cooldowns & Rested XP" end,
                                run = function() if ns.ToggleAltCooldowns then ns.ToggleAltCooldowns() end end },
                            { kind = "action", key = "openBrowser",
                                text = { "전문기술 도안 창 열기 (/bzpr list)", "Open Recipe Browser (/bzpr list)" },
                                run = function() openStandaloneRecipes() end },
                            { kind = "action", key = "openLeveling",
                                text = { "숙련도 올리기 안내 (/bzpr 올리기)", "Open Leveling Guide (/bzpr level)" },
                                run = function() if ns.ToggleLeveling then ns.ToggleLeveling() end end },
                            { kind = "action", key = "openCurrency", tone = "steel",
                                text = function() return L.optOpenCurrency or "Open Currency Rewards" end,
                                run = function()
                                    if ns.CurrencyPanel and ns.CurrencyPanel.Show then
                                        ns.CurrencyPanel.Show("favor")
                                    end
                                end },
                            { kind = "action", key = "openWrits", tone = "steel",
                                text = function() return L.optOpenWrits end,
                                run = function() ns.ToggleWrits() end },
                            { kind = "action", key = "resetPos", tone = "steel",
                                text = function() return L.resetSettings or RESET or "Reset" end,
                                run = function(w)
                                    ns.DB.tabPos = "left"
                                    ns.DB.standalonePos = nil
                                    ns.DB.settingsPoint = nil
                                    if ns.WritWindow then ns.WritWindow.ResetPlace() end
                                    ns.DB.iconSize = ns.DB.firstLayout and 32 or 30
                                    ns.DB.reagentTooltip = true
                                    ns.DB.craftCostTooltip = true
                                    ns.DB.vendorAhBadges = true
                                    ns.DB.altCooldownAlert = true
                                    ns.DB.recipeVendors = true
                                    ns.DB.quickModifier = "ALT"
                                    if ns.UpdateQuickModifier then ns.UpdateQuickModifier() end
                                    if ns.GetBrowserMainFrame() and not ns.GetBrowserMainFrame().attached then
                                        ns.GetBrowserMainFrame():ClearAllPoints()
                                        ns.GetBrowserMainFrame():SetPoint("CENTER")
                                    end
                                    positionProfessionSideTabs()
                                    if w then w:ResetPlace() end
                                end },
                            { kind = "donate", key = "donate", run = function() SettingsDialog.openDonateDialog() end },
                        },
                    },
                },
            },
        },
    })
    ns.settingsFrame = settingsProxy
    return settingsWin
end

function SettingsDialog.buildSettings()
    ensureWindow()
    return settingsProxy
end

function ns.ToggleSettings()
    local w = ensureWindow()
    if w then w:Toggle() end
end

function SettingsDialog.registerBlizzardSettings()
    if canvasHandle then return end
    local lib = rawget(_G, "BayzUISettings")
    if type(lib) == "table" and type(lib.RegisterCanvas) == "function" then
        canvasHandle = lib.RegisterCanvas({
            name = "BayzUI - Professions",
            frameName = "BayzUIProfessionsOptionsPanel",
            icon = ICON,
            accent = Theme.accent,
            command = "/bzpr config",
            text = tr,
            desc = function()
                return panelText(ns.ACTIVE_LANG,
                    "모든 전문기술의 제조법, 숙련도 구간, 필요 재료 및 도안 획득처를 한눈에 확인합니다.",
                    "Browse recipes, skill ranges, reagents, and recipe sources for all professions.",
                    {
                        "Zeigt Rezepte, Fertigkeitsbereiche, Reagenzien und Rezeptquellen aller Berufe.",
                        "Parcourez les recettes, paliers de compétence, composants et sources de recettes de tous les métiers.",
                        "Consulta recetas, rangos de habilidad, componentes y origen de las recetas de todas las profesiones.",
                        "Рецепты, диапазоны навыка, реагенты и источники рецептов всех профессий.",
                        "查看所有专业的配方、技能区间、所需材料和配方来源。",
                        "查看所有專業的配方、技能區間、所需材料和配方來源。",
                    })
            end,
            openText = function() return (L.settings or "설정") .. " (/bzpr config)" end,
            mainText = { "전문기술 창 열기 (/bzpr)", "Open Professions (/bzpr)" },
            onOpen = function() ns.ToggleSettings() end,
            onMain = function() openProfessions() end,
            hint = function()
                return panelText(ns.ACTIVE_LANG,
                    "채팅창에 /bzpr (전문기술 창) 또는 /bzpr config (설정)를 입력해도 열립니다.",
                    "Type /bzpr (professions) or /bzpr config (settings) in chat.",
                    {
                        "Gib /bzpr (Berufe) oder /bzpr config (Einstellungen) im Chat ein.",
                        "Tapez /bzpr (métiers) ou /bzpr config (options) dans le chat.",
                        "Escribe /bzpr (profesiones) o /bzpr config (opciones) en el chat.",
                        "Введите в чате /bzpr (профессии) или /bzpr config (настройки).",
                        "也可以在聊天框输入 /bzpr（专业窗口）或 /bzpr config（设置）打开。",
                        "也可以在聊天框輸入 /bzpr（專業視窗）或 /bzpr config（設定）開啟。",
                    })
            end,
        })
    end
end
ns.RegisterBlizzardSettings = SettingsDialog.registerBlizzardSettings

SLASH_BAYZUIPROFESSIONS1 = "/bzpr"
SLASH_BAYZUIPROFESSIONS2 = "/apr"
SLASH_BAYZUIPROFESSIONS3 = "/제조법"
SLASH_BAYZUIPROFESSIONS4 = "/전문기술"
function _G.BayzUI_Professions_OnAddonCompartmentClick(_, button)
    if button == "RightButton" then ns.ToggleSettings() else openProfessions() end
end

SlashCmdList.BAYZUIPROFESSIONS = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "reset" then
        local keepKnown = ns.DB and ns.DB.known
        local first = ns.DB and ns.DB.firstLayout
        BayzUI_ProfessionsDB = nil
        bootstrapDB()
        if not first then ns.DB.firstLayout, ns.DB.iconSize = nil, nil end
        if keepKnown then ns.DB.known = keepKnown end
        positionProfessionSideTabs()
        ns.RefreshTexts()
        if ns.settingsFrame then ns.settingsFrame:UpdateTexts() end
        if ns.GetBrowserMainFrame() then
            for _, checkWidget in ipairs(ns.GetBrowserMainFrame().checks) do checkWidget:SetChecked(ns.DB[checkWidget.key]) end
            ns.GetBrowserMainFrame().filterMenu:Hide()
            if ns.ResetBrowserScroll then ns.ResetBrowserScroll() end
            refreshActiveView()
        end
        print("|cffeba86aBayzUI - Professions|r: " .. L.resetDone)
        return
    elseif msg == "donate" or msg == "후원" then
        SettingsDialog.openDonateDialog()
        return
    elseif msg:match("^lang%s+") then
        local arg = msg:match("^lang%s+(%S+)")
        local mapped = arg and LANG_ALIASES[arg]
        if mapped then
            ns.DB.lang = mapped
            commitLanguage()
            ns.RefreshTexts()
            if ns.settingsFrame then ns.settingsFrame:UpdateTexts() end
            print("|cffeba86aBayzUI - Professions|r: " .. L.language .. " = " .. mapped)
        end
        return
    elseif msg:match("^quick%s+") then
        local arg = msg:match("^quick%s+(%S+)")
        local map = { alt = "ALT", ctrl = "CTRL", shift = "SHIFT", off = "OFF" }
        local mapped = arg and map[arg]
        if mapped then
            ns.DB.quickModifier = mapped
            if ns.UpdateQuickModifier then ns.UpdateQuickModifier() end
            if ns.settingsFrame then ns.settingsFrame:UpdateTexts() end
            print("|cffeba86aBayzUI - Professions|r: " .. L.quickActionLabel .. " = " .. mapped)
        end
        return
    elseif msg == "side" or msg == "bottom" or msg == "left" then
        ns.DB.tabPos = msg
        positionProfessionSideTabs()
        local matchRef = (msg == "side" and L.posSide) or (msg == "left" and L.posLeft) or L.posBottom
        print("|cffeba86aBayzUI - Professions|r: " .. matchRef)
        return
    elseif msg == "level" or msg == "lvl" or msg == "올리기" then
        if ns.ToggleLeveling then ns.ToggleLeveling() end
        return
    elseif msg == "writ" or msg == "writs" or msg == "계약서" then
        ns.ToggleWrits()
        return
    elseif msg == "config" or msg == "settings" or msg == "설정" then
        ns.ToggleSettings()
        return
    elseif msg == "list" or msg == "recipes" or msg == "목록" then
        openStandaloneRecipes()
        return
    elseif msg:match("^icon%s+%d+$") then
        local nodeEntry = tonumber(msg:match("%d+"))
        if nodeEntry >= 16 and nodeEntry <= 48 then
            ns.DB.iconSize = nodeEntry
            positionProfessionSideTabs()
            print("|cffeba86aBayzUI - Professions|r: icon " .. nodeEntry)
        else
            print("|cffeba86aBayzUI - Professions|r: " .. L.iconSizeRange:format(16, 48))
        end
        return
    elseif msg == "help" or msg == "?" then
        print("|cffeba86aBayzUI - Professions|r: " .. L.help)
        return
    end

    openProfessions()
end
