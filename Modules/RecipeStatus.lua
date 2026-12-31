local ADDON, ns = ...

local function bzTipsOn()
    local share = _G.BayzUI_Share
    if type(share) ~= "table" or type(share.TooltipLinesOn) ~= "function" then return true end
    local ok, on = pcall(share.TooltipLinesOn)
    return not ok or on ~= false
end
local type, pairs, ipairs, tonumber, tostring, pcall = type, pairs, ipairs, tonumber, tostring, pcall

local RecipeStatus = ns.RecipeStatus or {}
ns.RecipeStatus = RecipeStatus
local L = ns.L
local R_SPELL, R_ORANGE, R_NAME_KO, R_NAME_EN = ns.R_SPELL, ns.R_ORANGE, ns.R_NAME_KO, ns.R_NAME_EN

local RECIPE_CLASS = (Enum and Enum.ItemClass and Enum.ItemClass.Recipe) or 9

local SUBCLASS_SKILL = { [1] = 165, [2] = 197, [3] = 202, [4] = 164, [5] = 185, [6] = 171, [7] = 129, [8] = 333, [9] = 356 }

local function isSecret(v) return issecretvalue and issecretvalue(v) or false end

local function plainText(value)
    if type(value) ~= "string" or isSecret(value) or value == "" then return nil end
    return value
end
local function serverOf(guid)
    if type(guid) ~= "string" or isSecret(guid) then return nil end
    return guid:match("^Player%-(%d+)%-")
end
local realmName
function RecipeStatus.realmName()
    local live = plainText(GetRealmName and GetRealmName())
    local guid = UnitGUID and UnitGUID("player")
    local id = serverOf(guid)
    if live then
        if id and ns.DB then
            ns.DB.realmNames = type(ns.DB.realmNames) == "table" and ns.DB.realmNames or {}
            ns.DB.realmNames[id] = live
        end
        return live
    end
    if realmName then return realmName end
    local found
    if id and ns.DB and type(ns.DB.realmNames) == "table" then found = plainText(ns.DB.realmNames[id]) end
    local bags = type(BayzUI_BagsDB) == "table" and BayzUI_BagsDB or nil
    if not found and id and bags and type(bags.realmNames) == "table" then found = plainText(bags.realmNames[id]) end
    if not found and bags and type(bags.characters) == "table" and guid then
        for _, char in pairs(bags.characters) do
            if type(char) == "table" and char.guid == guid and plainText(char.realm) then found = char.realm; break end
        end
    end
    if not found and ns.DB and type(ns.DB.known) == "table" then
        local name = UnitName and UnitName("player")
        for _, rec in pairs(ns.DB.known) do
            if type(rec) == "table" and plainText(rec.realm) and ((guid and rec.guid == guid) or (not rec.guid and rec.name == name)) then
                found = rec.realm; break
            end
        end
    end
    found = found or plainText(GetNormalizedRealmName and GetNormalizedRealmName())
    if found then realmName = found end
    return found or ""
end

function RecipeStatus.surname()
    if not UnitName then return nil end
    local _, surname = UnitName("player")
    surname = plainText(surname)
    return surname ~= plainText(GetRealmName and GetRealmName()) and surname or nil
end

local function moveKey(fromKey, toKey)
    if fromKey == toKey then return end
    local db = RecipeStatus.knownDB()
    if db and type(db[fromKey]) == "table" then RecipeStatus.mergeRecord(db, fromKey, toKey) end
    local timers = ns.DB and ns.DB.altTimers
    if type(timers) == "table" and type(timers[fromKey]) == "table" then
        if type(timers[toKey]) ~= "table" then timers[toKey] = timers[fromKey] end
        timers[fromKey] = nil
    end
end

-- Characters are told apart by first name and surname. Records of older versions knew the first name only, so two
-- characters shared one: it goes to the character that was seen last with it, the other one starts a new record.
local playerKey, playerKeyFor
function RecipeStatus.playerKey()
    local name = plainText(UnitName and UnitName("player"))
    if not name then return playerKey end
    local surname, realm = RecipeStatus.surname(), RecipeStatus.realmName()
    local full = surname and (name .. " " .. surname) or name
    local key = full .. "-" .. realm
    if playerKeyFor == key then return playerKey end
    playerKey, playerKeyFor = key, key

    local db = RecipeStatus.knownDB()
    if not db then return key end
    local guid = plainText(UnitGUID and UnitGUID("player"))
    for _, old in ipairs({ name .. "-" .. realm, name .. "-", full .. "-" }) do
        local rec = db[old]
        if type(rec) == "table" then
            local theirs = plainText(rec.surname)
            if rec.guid ~= nil and guid and rec.guid ~= guid then
                if theirs then moveKey(old, name .. " " .. theirs .. old:sub(#name + 1)) end
            elseif rec.guid ~= nil or theirs == nil or theirs == surname then
                moveKey(old, key)
            end
        elseif old ~= key and ns.DB and type(ns.DB.altTimers) == "table" and ns.DB.altTimers[old] then
            moveKey(old, key)
        end
    end
    return key
end

function RecipeStatus.mergeRecord(db, fromKey, toKey)
    local from = db[fromKey]
    if type(from) ~= "table" or fromKey == toKey then return end
    local to = db[toKey]
    if type(to) ~= "table" then
        db[toKey], db[fromKey] = from, nil
        from.realm = nil
        return
    end
    for field, value in pairs(from) do
        if field ~= "profs" and field ~= "realm" and to[field] == nil then to[field] = value end
    end
    to.profs = type(to.profs) == "table" and to.profs or {}
    for skillLine, prof in pairs(type(from.profs) == "table" and from.profs or {}) do
        local mine = to.profs[skillLine]
        if type(mine) ~= "table" then
            to.profs[skillLine] = prof
        elseif type(prof) == "table" then
            mine.spells = type(mine.spells) == "table" and mine.spells or {}
            for spellID, known in pairs(type(prof.spells) == "table" and prof.spells or {}) do
                if known then mine.spells[spellID] = known end
            end
            if (tonumber(prof.rank) or 0) > (tonumber(mine.rank) or 0) then mine.rank = prof.rank end
            if (tonumber(prof.time) or 0) > (tonumber(mine.time) or 0) then mine.time = prof.time end
        end
    end
    db[fromKey] = nil
end

function RecipeStatus.knownDB()
    if not ns.DB then return nil end
    if type(ns.DB.known) ~= "table" then ns.DB.known = {} end
    return ns.DB.known
end

function RecipeStatus.myRecord()
    local db, key = RecipeStatus.knownDB(), RecipeStatus.playerKey()
    if not db or not key then return nil end
    local rec = db[key]
    if type(rec) ~= "table" then rec = {}; db[key] = rec end
    rec.name = UnitName and UnitName("player") or rec.name
    rec.realm = plainText(RecipeStatus.realmName()) or rec.realm
    local guid = UnitGUID and UnitGUID("player")
    if type(guid) == "string" and not isSecret(guid) then rec.guid = guid end

    rec.surname = RecipeStatus.surname() or rec.surname
    if UnitClass then local _, class = UnitClass("player"); rec.class = class or rec.class end
    if type(rec.profs) ~= "table" then rec.profs = {} end
    return rec
end

function RecipeStatus.currentRanks()
    local ranks = {}
    if GetProfessions and GetProfessionInfo then
        local okList, p1, p2, arch, fish, cook, aid = pcall(GetProfessions)
        if okList then
            for _, index in pairs({ p1, p2, arch, fish, cook, aid }) do
                local ok, _, _, rank, _, _, _, skillLine = pcall(GetProfessionInfo, index)
                if ok and type(skillLine) == "number" and type(rank) == "number" then ranks[skillLine] = rank end
            end
        end
    end
    if C_SkillInfo and C_SkillInfo.GetNumSkillLines and C_SkillInfo.GetSkillLineInfo then
        local okCount, count = pcall(C_SkillInfo.GetNumSkillLines)
        if okCount and type(count) == "number" then
            for i = 1, count do
                local ok, info = pcall(C_SkillInfo.GetSkillLineInfo, i)
                if ok and type(info) == "table" and info.skillID and info.rank and ((ns.PROF_BY_ID and ns.PROF_BY_ID[info.skillID]) or ns.Data[info.skillID]) then
                    ranks[info.skillID] = ranks[info.skillID] or info.rank
                end
            end
        end
    end
    return ranks
end

function RecipeStatus.saveRanks()
    local rec = RecipeStatus.myRecord()
    if not rec then return end
    local ranks = RecipeStatus.currentRanks()
    for skillLine, rank in pairs(ranks) do
        local prof = rec.profs[skillLine]
        if type(prof) ~= "table" then prof = { spells = {} }; rec.profs[skillLine] = prof end
        prof.rank = rank
    end

    if next(ranks) ~= nil then
        for skillLine in pairs(rec.profs) do
            if ranks[skillLine] == nil then rec.profs[skillLine] = nil end
        end
    end
end

function RecipeStatus.saveLearned(skillLine, learned, rank)
    if type(skillLine) ~= "number" or type(learned) ~= "table" then return end
    local rec = RecipeStatus.myRecord()
    if not rec then return end
    local spells = {}
    for spellID, isKnown in pairs(learned) do
        if isKnown and type(spellID) == "number" then spells[spellID] = true end
    end
    if next(spells) == nil then return end
    local prof = rec.profs[skillLine]
    if type(prof) ~= "table" then prof = {}; rec.profs[skillLine] = prof end
    prof.spells = spells
    if type(rank) == "number" then prof.rank = rank end
    prof.time = time and time() or nil
end

function RecipeStatus.readOpenProfession()
    if not (C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetRecipeInfo) then return end
    for _, check in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsNPCCrafting", "IsRuneforging" }) do
        local fn = C_TradeSkillUI[check]
        if type(fn) == "function" then
            local ok, result = pcall(fn)
            if ok and result then return end
        end
    end
    local browser = ns.RecipeBrowserWindow
    if not (browser and browser.resolveCurrentTradeSkillLine) then return end
    local skillLine, rank = browser.resolveCurrentTradeSkillLine()
    if not skillLine then return end
    local okIDs, ids = pcall(C_TradeSkillUI.GetAllRecipeIDs)
    if not okIDs or type(ids) ~= "table" then return end
    local learned = {}
    for _, recipeID in ipairs(ids) do
        local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
        if ok and type(info) == "table" and info.learned then learned[recipeID] = true end
    end
    RecipeStatus.saveLearned(skillLine, learned, rank)
end

local nameMaps = {}
local itemCache = {}

if ns.RecipeCatalogIndex and ns.RecipeCatalogIndex.onDataChanged then
    ns.RecipeCatalogIndex.onDataChanged(function() wipe(nameMaps); wipe(itemCache) end)
end

local function normalize(text)
    if type(text) ~= "string" or text == "" then return nil end
    return (text:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

function RecipeStatus.nameMap(skillLine)
    if ns.EnsureRecipeData then ns.EnsureRecipeData() end
    local map = nameMaps[skillLine]
    if map then return map end
    map = {}
    local data = ns.Data[skillLine]
    for _, r in ipairs(data and data.recipes or {}) do
        local spellName = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(r[R_SPELL])
        for _, text in ipairs({ spellName, r[R_NAME_KO], r[R_NAME_EN] }) do
            local key = normalize(text)
            if key and map[key] == nil then map[key] = r end
        end
    end
    nameMaps[skillLine] = map
    return map
end

function RecipeStatus.findRecipe(itemID, itemName)
    local cached = itemCache[itemID]
    if cached then return cached end
    if type(itemName) ~= "string" or itemName == "" then return nil end
    local okInfo, _, _, _, _, _, classID, subClassID = pcall(C_Item.GetItemInfoInstant, itemID)
    if not okInfo or classID ~= RECIPE_CLASS then return nil end
    if ns.EnsureRecipeData then ns.EnsureRecipeData() end

    local bare = itemName:match("^[^:]+:%s*(.+)$") or itemName:match("：%s*(.+)$") or itemName
    local candidates = {}
    local skillLine = SUBCLASS_SKILL[subClassID]
    if skillLine and ns.Data[skillLine] then candidates[1] = skillLine
    else for line in pairs(ns.Data) do candidates[#candidates + 1] = line end end
    for _, line in ipairs(candidates) do
        local map = RecipeStatus.nameMap(line)
        local r = map[normalize(bare)] or map[normalize(itemName)]
        if r then
            local found = { row = r, skillLine = line }
            itemCache[itemID] = found
            return found
        end
    end
    return nil
end

local CLASS_COLORS = _G.RAID_CLASS_COLORS

function RecipeStatus.fullName(rec)
    if not (rec.name and type(rec.surname) == "string" and rec.surname ~= "") then return rec.name end
    local consts = Constants and Constants.CharacterNameSeparatorConsts
    local sep = consts and consts.CHARACTERNAME_SURNAME_SEPARATOR
    return rec.name .. ((type(sep) == "string" and not isSecret(sep) and sep ~= "") and sep or " ") .. rec.surname
end

local function charLabel(rec, key)
    local label = RecipeStatus.fullName(rec) or key
    if plainText(rec.realm) and rec.realm ~= RecipeStatus.realmName() then label = label .. "-" .. rec.realm end
    local color = CLASS_COLORS and rec.class and CLASS_COLORS[rec.class]
    if color and color.colorStr then return "|c" .. color.colorStr .. label .. "|r" end
    return label
end

function RecipeStatus.addLines(tooltip, itemID, itemName)
    local found = RecipeStatus.findRecipe(itemID, itemName)
    if not found then return end
    local r, skillLine = found.row, found.skillLine
    local spellID, need = r[R_SPELL], r[R_ORANGE] or 0
    local mine = RecipeStatus.myRecord()
    local myProf = mine and mine.profs[skillLine]
    local known = myProf and type(myProf.spells) == "table" and myProf.spells[spellID]
    if not known and IsPlayerSpell then
        local ok, result = pcall(IsPlayerSpell, spellID)
        known = ok and result and true or false
    end
    if known then
        tooltip:AddLine(L.recipeLearned, 0.25, 0.85, 0.35)
    else
        local rank = RecipeStatus.currentRanks()[skillLine]
        if rank == nil then
            local prof = ns.PROF_BY_ID and ns.PROF_BY_ID[skillLine]
            local profName = prof and ns.GetLocalizedProfessionName(prof) or "?"
            tooltip:AddLine(L.recipeNoProf:format(profName, need), 0.65, 0.65, 0.65)
        elseif rank >= need then
            tooltip:AddLine(L.recipeCanLearn:format(need), 1, 0.82, 0)
        else
            tooltip:AddLine(L.recipeLowSkill:format(need, rank), 1, 0.3, 0.3)
        end
    end
    local db, me = RecipeStatus.knownDB(), RecipeStatus.playerKey()
    local names = {}
    for key, rec in pairs(db or {}) do
        if key ~= me and type(rec) == "table" and type(rec.profs) == "table" then
            local prof = rec.profs[skillLine]
            if type(prof) == "table" and type(prof.spells) == "table" and prof.spells[spellID] then
                names[#names + 1] = charLabel(rec, key)
            end
        end
    end
    if #names > 0 then
        table.sort(names)
        tooltip:AddLine(L.recipeKnownBy:format(table.concat(names, ", ")), 0.65, 0.73, 0.78, true)
    end
    if ns.NoteTooltipLines then ns.NoteTooltipLines(tooltip) end
end

local function tooltipItem(tooltip, data)
    local itemID = data and data.id
    local link = data and data.hyperlink
    if type(itemID) ~= "number" or isSecret(itemID) then
        itemID = nil
        if TooltipUtil and TooltipUtil.GetDisplayedItem then
            local ok, _, shownLink, shownID = pcall(TooltipUtil.GetDisplayedItem, tooltip)
            if ok then itemID, link = shownID, shownLink end
        end
        if type(itemID) ~= "number" and type(link) == "string" and not isSecret(link) then
            itemID = tonumber(link:match("item:(%d+)"))
        end
    end
    if type(itemID) ~= "number" then return nil end
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    if (type(name) ~= "string" or isSecret(name)) and type(link) == "string" and not isSecret(link) then
        name = link:match("|h%[(.-)%]|h")
    end
    if type(name) ~= "string" or isSecret(name) then return nil end
    return itemID, name
end

function ns.CoversRecipeStatus(tooltip, itemID)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return false end
    if type(itemID) ~= "number" or isSecret(itemID) then return false end
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    if type(name) ~= "string" or isSecret(name) then return false end
    local ok, found = pcall(RecipeStatus.findRecipe, itemID, name)
    return ok and found ~= nil
end

local shownItem = setmetatable({}, { __mode = "k" })

function RecipeStatus.onItemTooltip(tooltip, data)
    if not bzTipsOn() then

        if tooltip == GameTooltip and ns.AddQuickButtonHint then
            local ok, added = pcall(ns.AddQuickButtonHint, tooltip)
            if ok and added and ns.FlushTooltipTag then pcall(ns.FlushTooltipTag, tooltip) end
        end
        return
    end
    pcall(function()
        if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
        if tooltip.IsForbidden and tooltip:IsForbidden() then return end
        local itemID, name = tooltipItem(tooltip, data)
        if not itemID or shownItem[tooltip] == itemID then return end
        shownItem[tooltip] = itemID
        RecipeStatus.addLines(tooltip, itemID, name)

        local craft = ns.Leveling and ns.Leveling.CraftCost
        if craft and craft.AddLine then craft.AddLine(tooltip, itemID) end
    end)

    if tooltip == GameTooltip and ns.AddQuickButtonHint then pcall(ns.AddQuickButtonHint, tooltip) end

    if (tooltip == GameTooltip or tooltip == ItemRefTooltip) and ns.FlushTooltipTag then
        pcall(ns.FlushTooltipTag, tooltip)
    end
end

local function clearMark(tooltip) shownItem[tooltip] = nil end
for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
    if tooltip and tooltip.HookScript then pcall(tooltip.HookScript, tooltip, "OnTooltipCleared", clearMark) end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, RecipeStatus.onItemTooltip)
elseif GameTooltip and GameTooltip.HookScript then
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", function(tt) RecipeStatus.onItemTooltip(tt, nil) end)
    if ItemRefTooltip and ItemRefTooltip.HookScript then
        pcall(ItemRefTooltip.HookScript, ItemRefTooltip, "OnTooltipSetItem", function(tt) RecipeStatus.onItemTooltip(tt, nil) end)
    end
end

local readPending = false
local function scheduleRead()
    if readPending or not (C_Timer and C_Timer.After) then return end
    readPending = true
    C_Timer.After(1, function()
        readPending = false
        pcall(RecipeStatus.readOpenProfession)
    end)
end

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "NEW_RECIPE_LEARNED" }) do
    pcall(eventFrame.RegisterEvent, eventFrame, event)
end
eventFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" or event == "SKILL_LINES_CHANGED" then
        pcall(RecipeStatus.saveRanks)
    else
        scheduleRead()
    end
end)

ns.SaveLearnedRecipes = RecipeStatus.saveLearned
