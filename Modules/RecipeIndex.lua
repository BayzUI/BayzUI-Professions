local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall

local RecipeCatalogIndex = ns.RecipeCatalogIndex or {}
ns.RecipeCatalogIndex = RecipeCatalogIndex
local CLIENT_LANG = ns.CLIENT_LANG
local PROFESSIONS = ns.PROFESSIONS
local R_SPELL, R_ITEM, R_CAT, R_ORANGE, R_YELLOW, R_GREEN, R_GREY = ns.R_SPELL, ns.R_ITEM, ns.R_CAT, ns.R_ORANGE, ns.R_YELLOW, ns.R_GREEN, ns.R_GREY
local R_FLAGS, R_QTY, R_ICON, R_NAME_KO, R_NAME_EN, R_REAG = ns.R_FLAGS, ns.R_QTY, ns.R_ICON, ns.R_NAME_KO, ns.R_NAME_EN, ns.R_REAG
local R_DESC_KO, R_DESC_EN, R_SRC_KO, R_SRC_EN = ns.R_DESC_KO, ns.R_DESC_EN, ns.R_SRC_KO, ns.R_SRC_EN
local F_NEW, F_TRAINER, F_ALLIANCE, F_HORDE = ns.F_NEW, ns.F_TRAINER, ns.F_ALLIANCE, ns.F_HORDE

local recipeProfessionMap, reagentLookupIndex, indexedData, bySpell

local function applyBundledCorrections()
    local corr = ns.ReagentCorrections
    if type(corr) ~= "table" or type(ns.Data) ~= "table" then return end
    for _, prof in pairs(ns.Data) do
        local list = type(prof) == "table" and prof.recipes
        if type(list) == "table" then
            for i = 1, #list do
                local row = list[i]
                local fixed = type(row) == "table" and corr[row[R_SPELL]]
                if fixed and row[R_REAG] ~= fixed then
                    local copy = {}
                    for k, v in pairs(row) do copy[k] = v end
                    copy[R_REAG] = fixed
                    list[i] = copy
                end
            end
        end
    end
end
applyBundledCorrections()

local SHARED_FORMAT = 2
local itemNames = ns.ItemNames or {}
local dataChangedHandlers = {}
RecipeCatalogIndex.namesVersion = 0

local function sharedAPI()
    local D = _G.BayzUI_Data
    if type(D) == "table" and D.formatVersion == SHARED_FORMAT and type(D.Load) == "function"
        and type(D.Peek) == "function" then
        return D
    end
    return nil
end

function RecipeCatalogIndex.onDataChanged(fn)
    dataChangedHandlers[#dataChangedHandlers + 1] = fn
end

local function notifyDataChanged()
    for _, fn in ipairs(dataChangedHandlers) do pcall(fn) end
end

local function useSharedRecipes(D)
    local m = D.Peek("Recipes")
    if type(m) ~= "table" or m.formatVersion ~= SHARED_FORMAT then return end
    local profs, names = m.professions, m.reagentNames
    if type(profs) ~= "table" or type(names) ~= "table" then return end
    for _, p in pairs(profs) do
        if type(p) ~= "table" or type(p.recipes) ~= "table" or type(p.cats) ~= "table" then return end
    end
    if next(profs) == nil or ns.Data == profs then return end

    if type(ns.Data) == "table" and next(ns.Data) ~= nil then return end
    ns.Data = profs
    itemNames = names
    ns.ItemNames = names
    if type(m.tools) == "table" then ns.Tools = m.tools end
    if type(m.factions) == "table" then ns.Factions = m.factions end
    recipeProfessionMap, reagentLookupIndex = nil, nil
    RecipeCatalogIndex.namesVersion = RecipeCatalogIndex.namesVersion + 1
    notifyDataChanged()
end

function RecipeCatalogIndex.loadSharedData()

    if type(ns.Data) == "table" and next(ns.Data) ~= nil then return end
    local D = sharedAPI()
    if not D then return end
    pcall(D.Load, "Recipes", function(_, ok) if ok then useSharedRecipes(D) end end)
end

function RecipeCatalogIndex.syncSharedNames() end

function RecipeCatalogIndex.getItemNames(id)
    return itemNames[id]
end
ns.GetItemNames = RecipeCatalogIndex.getItemNames

function RecipeCatalogIndex.constructRecipeLookupIndex()
    local data = ns.Data
    if recipeProfessionMap and indexedData == data then return end
    local skills, owners, reagents, spells = {}, {}, {}, {}
    for skill in pairs(data or {}) do skills[#skills + 1] = skill end
    table.sort(skills)
    for _, skill in ipairs(skills) do
        for _, row in ipairs(data[skill].recipes or {}) do
            owners[row] = skill
            local spell = row[R_SPELL]
            if spell and not spells[spell] then spells[spell] = row end
            local rgList = (ns.ReagentCorrections and spell and ns.ReagentCorrections[spell]) or row[R_REAG] or {}
            for _, rgVal in ipairs(rgList) do
                local id = rgVal[1]
                if id and id > 0 then
                    local resolvedValue = reagents[id]
                    if not resolvedValue then resolvedValue = {}; reagents[id] = resolvedValue end
                    if resolvedValue[#resolvedValue] ~= row then resolvedValue[#resolvedValue + 1] = row end
                end
            end
        end
    end
    indexedData, recipeProfessionMap, reagentLookupIndex, bySpell = data, owners, reagents, spells
end

function RecipeCatalogIndex.findSpell(spellID)
    RecipeCatalogIndex.constructRecipeLookupIndex()
    return bySpell and bySpell[spellID]
end
function RecipeCatalogIndex.resolveRecipeName(rowEntry)
    local nodeEntry = ns.IS_KO and rowEntry[R_NAME_KO] or rowEntry[R_NAME_EN]
    if not nodeEntry or nodeEntry == "" then nodeEntry = rowEntry[R_NAME_EN] or rowEntry[R_NAME_KO] or ("#" .. tostring(rowEntry[R_SPELL])) end
    return nodeEntry
end
function RecipeCatalogIndex.resolveRecipeDesc(rowEntry)
    local dataEntry = ns.IS_KO and rowEntry[R_DESC_KO] or rowEntry[R_DESC_EN]
    if not dataEntry or dataEntry == "" then dataEntry = rowEntry[R_DESC_EN] or rowEntry[R_DESC_KO] or "" end
    return dataEntry
end

local playerFaction
function RecipeCatalogIndex.resolvePlayerFaction()
    if playerFaction then return playerFaction end
    local isCallOk, windowFrame = pcall(UnitFactionGroup, "player")
    if isCallOk and (windowFrame == "Alliance" or windowFrame == "Horde") then playerFaction = windowFrame end
    return playerFaction
end

function RecipeCatalogIndex.hasOtherFaction(rowEntry)
    local windowFrame = RecipeCatalogIndex.resolvePlayerFaction()
    if not windowFrame then return false end
    if windowFrame == "Alliance" then return bit.band(rowEntry[R_FLAGS], F_HORDE) ~= 0 end
    return bit.band(rowEntry[R_FLAGS], F_ALLIANCE) ~= 0
end

function RecipeCatalogIndex.resolveRecipeSrc(rowEntry)
    local raw = (ns.IS_KO and rowEntry[R_SRC_KO] or rowEntry[R_SRC_EN])
    if not raw or raw == "" then raw = rowEntry[R_SRC_EN] or rowEntry[R_SRC_KO] or "" end
    if raw == "" or not raw:find("@", 1, true) then return raw end
    local mine = RecipeCatalogIndex.resolvePlayerFaction()
    local outputList = {}
    for line in (raw .. "\n"):gmatch("(.-)\n") do
        local tag, rest = line:match("^@([AH]) (.*)$")
        if not tag then
            outputList[#outputList + 1] = line
        elseif not mine or (tag == "A" and mine == "Alliance") or (tag == "H" and mine == "Horde") then
            outputList[#outputList + 1] = rest
        end
    end
    if #outputList == 0 then
        for line in (raw .. "\n"):gmatch("(.-)\n") do outputList[#outputList + 1] = (line:gsub("^@[AH] ", "")) end
    end
    return table.concat(outputList, "\n")
end

local queryItemCountAPI = (C_Item and C_Item.GetItemCount) or GetItemCount or function() return 0 end
local rawQueryItemInfoAPI = (C_Item and C_Item.GetItemInfo) or GetItemInfo or function() return nil end
local function queryItemInfoAPI(ref)
    local cat = _G.BayzUICatalogV1
    if cat and cat.isSameBuild then
        local name, link, q, lvl, req, it, st, stk, loc, ico, vnd, cid, sid, bnd = cat.info(ref)
        if name then return name, link, q, lvl, req, it, st, stk, loc, ico, vnd, cid, sid, bnd end
    end
    local name, link, q, lvl, req, it, st, stk, loc, ico, vnd, cid, sid, bnd = rawQueryItemInfoAPI(ref)
    if name and cat and cat.learn then
        cat.learn(ref, name, q, lvl, req, it, st, stk, loc, ico, vnd, cid, sid, bnd)
    end
    if name then return name, link, q, lvl, req, it, st, stk, loc, ico, vnd, cid, sid, bnd end
    if cat then return cat.info(ref) end
end
local resolveItemNameByID = (C_Item and C_Item.GetItemNameByID) or function(id) return (queryItemInfoAPI(id)) end
local resolveItemIconByID = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
local resolveItemQualityByID = (C_Item and C_Item.GetItemQualityByID) or function(id) return (select(3, queryItemInfoAPI(id))) end

function RecipeCatalogIndex.resolveItemName(id)
    local names = RecipeCatalogIndex.getItemNames(id)
    if ns.ACTIVE_LANG ~= CLIENT_LANG and (ns.ACTIVE_LANG == "ko" or ns.ACTIVE_LANG == "en") and names then
        return names[ns.LI] or names[2] or ("#" .. id)
    end
    local cat = _G.BayzUICatalogV1
    if cat then
        local cName = cat.name(id)
        if cName and cName ~= "" then return cName end
    end
    local nodeEntry = resolveItemNameByID(id)
    if nodeEntry and nodeEntry ~= "" then
        if cat and cat.learnFromClient then cat.learnFromClient(id) end
        return nodeEntry
    end
    if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    local windowFrame = names
    return (windowFrame and (windowFrame[ns.LI] or windowFrame[2])) or ("#" .. id)
end
ns.ItemName = RecipeCatalogIndex.resolveItemName

function RecipeCatalogIndex.resolveItemIcon(id, fallback)
    local cat = _G.BayzUICatalogV1
    if cat then
        local cIcon = cat.icon(id)
        if cIcon then return cIcon end
    end
    local resolvedValue = resolveItemIconByID and resolveItemIconByID(id)
    if resolvedValue then return resolvedValue end
    if fallback and fallback ~= "" then return "Interface\\Icons\\" .. fallback end
    return 134400
end

local qualityCache = {}
function RecipeCatalogIndex.resolveQualityHex(id)
    local cat = _G.BayzUICatalogV1
    local priorityQueue = id and id > 0 and ((cat and cat.quality(id)) or resolveItemQualityByID(id))
    if type(priorityQueue) == "number" then
        qualityCache[id] = priorityQueue
    elseif id then
        priorityQueue = qualityCache[id]
    end
    if priorityQueue and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[priorityQueue] then
        return ITEM_QUALITY_COLORS[priorityQueue].hex
    end
    return "|cffffd100"
end

function RecipeCatalogIndex.resolveRecipeIcon(rowEntry)
    if rowEntry[R_ICON] ~= "" then return "Interface\\Icons\\" .. rowEntry[R_ICON] end
    if rowEntry[R_ITEM] > 0 then return RecipeCatalogIndex.resolveItemIcon(rowEntry[R_ITEM]) end
    local textureRegion = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(rowEntry[R_SPELL])
    return textureRegion or 134400
end

function RecipeCatalogIndex.resolveSkillText(rowEntry)
    local parts = { "|cffff8040" .. rowEntry[R_ORANGE] .. "|r" }
    if rowEntry[R_YELLOW] > 0 then
        parts[#parts + 1] = "|cffffff00" .. rowEntry[R_YELLOW] .. "|r"
        parts[#parts + 1] = "|cff40bf40" .. rowEntry[R_GREEN] .. "|r"
        parts[#parts + 1] = "|cff808080" .. rowEntry[R_GREY] .. "|r"
    end
    return table.concat(parts, "  ")
end

local doesItemExist = C_Item and type(C_Item.DoesItemExistByID) == "function" and C_Item.DoesItemExistByID or nil
local doesSpellExist = C_Spell and type(C_Spell.DoesSpellExist) == "function" and C_Spell.DoesSpellExist or nil

function RecipeCatalogIndex.isRecipeUnavailable(rowEntry)
    if type(rowEntry) ~= "table" then return true end
    local spellID = tonumber(rowEntry[R_SPELL]) or 0
    if spellID > 0 and ns.ClosedRaidRecipes and ns.ClosedRaidRecipes[spellID] then
        return true
    end
    if spellID > 0 and doesSpellExist then
        local ok, ex = pcall(doesSpellExist, spellID)
        if ok and ex == false then return true end
    end
    local itemID = tonumber(rowEntry[R_ITEM]) or 0
    local bookID = tonumber(rowEntry[ns.R_BOOK or 20]) or 0
    local isTrainer = bit and bit.band(tonumber(rowEntry[R_FLAGS]) or 0, F_TRAINER or 2) ~= 0
    if doesItemExist then
        if itemID > 0 then
            local ok, ex = pcall(doesItemExist, itemID)
            if ok and ex == false then return true end
        end
        if bookID > 0 and not isTrainer then
            local ok, ex = pcall(doesItemExist, bookID)
            if ok and ex == false then return true end
        end
    end
    local D = _G.BayzUI_Data
    if type(D) == "table" and type(D.Verdict) == "function" then
        if itemID > 0 and (D.Verdict("item", itemID)) == "excluded" then return true end
        if bookID > 0 and not isTrainer and (D.Verdict("item", bookID)) == "excluded" then return true end
    end
    return false
end
ns.IsRecipeUnavailable = RecipeCatalogIndex.isRecipeUnavailable

function RecipeCatalogIndex.scanLearnedProfessionIDs()
    local learned = {}
    if GetProfessions and GetProfessionInfo then
        local itemList = { GetProfessions() }
        for index = 1, 6 do
            local entryIndex = itemList[index]
            if entryIndex then
                local skillLine = select(7, GetProfessionInfo(entryIndex))
                if skillLine then learned[skillLine] = true end
            end
        end
    end

    local RANK_SPELLS = {
        [171] = { 2259, 3101, 3464, 11611 }, [164] = { 2018, 3100, 3538, 9785 },
        [333] = { 7411, 7412, 7413, 13920 }, [202] = { 4036, 4037, 4038, 12656 },
        [165] = { 2108, 3104, 3811, 10662 }, [197] = { 3908, 3909, 3910, 12180 },
        [186] = { 2575, 2576, 3564, 10248, 2656 }, [185] = { 2550, 3102, 3413, 18260 },
        [129] = { 3273, 3274, 7924, 10846 },
        [182] = { 2366, 2368, 3570, 11993 }, [393] = { 8613, 8617, 8618, 10768 },
        [356] = { 7620, 7731, 7732, 18248 },
    }
    local hasKnown = IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellKnown)
    if hasKnown then
        for skill, spells in pairs(RANK_SPELLS) do
            for _, id in ipairs(spells) do
                local isCallOk, known = pcall(hasKnown, id)
                if isCallOk and known then learned[skill] = true break end
            end
        end
    end

    if GetNumSkillLines and GetSkillLineInfo then
        local names = {}
        for _, anchorTarget in ipairs(PROFESSIONS) do
            for _, entryKey in ipairs({ "ko", "en", "de", "fr", "es", "ru", "zhCN", "zhTW" }) do
                if anchorTarget[entryKey] then names[anchorTarget[entryKey]] = anchorTarget.id end
            end
        end
        for index = 1, GetNumSkillLines() do
            local displayName, hasHeader = GetSkillLineInfo(index)
            if displayName and not hasHeader and names[displayName] then learned[names[displayName]] = true end
        end
    end
    return learned
end

ns.RebuildRecipeAndReagentIndexes = RecipeCatalogIndex.constructRecipeLookupIndex
ns.ResolveRecipeProfessionKey = function() RecipeCatalogIndex.constructRecipeLookupIndex(); return recipeProfessionMap end
ns.GetReagentIndex = function() RecipeCatalogIndex.constructRecipeLookupIndex(); return reagentLookupIndex end
ns.GetLocalizedRecipeName = RecipeCatalogIndex.resolveRecipeName
ns.GetLocalizedRecipeDescription = RecipeCatalogIndex.resolveRecipeDesc
ns.PlayerFaction = RecipeCatalogIndex.resolvePlayerFaction
ns.IsOtherFaction = RecipeCatalogIndex.hasOtherFaction
ns.GetLocalizedRecipeSourceText = RecipeCatalogIndex.resolveRecipeSrc
ns.ItemName = RecipeCatalogIndex.resolveItemName
ns.ItemIcon = RecipeCatalogIndex.resolveItemIcon
ns.QualityHex = RecipeCatalogIndex.resolveQualityHex
ns.ResolveRecipeDisplayIcon = RecipeCatalogIndex.resolveRecipeIcon
ns.FormatRecipeDifficultyThresholds = RecipeCatalogIndex.resolveSkillText
ns.GetLearnedSkillLines = RecipeCatalogIndex.scanLearnedProfessionIDs
ns.QueryItemCountSafe = queryItemCountAPI
ns.QueryItemInfoSafe = queryItemInfoAPI

RecipeCatalogIndex.RebuildRecipeAndReagentIndexes = ns.RebuildRecipeAndReagentIndexes
RecipeCatalogIndex.QueryItemCountSafe = ns.QueryItemCountSafe
RecipeCatalogIndex.QueryItemInfoSafe = ns.QueryItemInfoSafe
RecipeCatalogIndex.ResolveRecipeProfessionKey = ns.ResolveRecipeProfessionKey
RecipeCatalogIndex.GetLocalizedRecipeDescription = ns.GetLocalizedRecipeDescription
RecipeCatalogIndex.ResolveRecipeDisplayIcon = ns.ResolveRecipeDisplayIcon
RecipeCatalogIndex.GetLocalizedRecipeName = ns.GetLocalizedRecipeName
RecipeCatalogIndex.GetLocalizedRecipeSourceText = ns.GetLocalizedRecipeSourceText
RecipeCatalogIndex.FormatRecipeDifficultyThresholds = ns.FormatRecipeDifficultyThresholds
