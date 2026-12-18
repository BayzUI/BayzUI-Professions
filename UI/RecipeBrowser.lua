local ADDON, ns = ...

local function bzTipsOn()
    local share = _G.BayzUI_Share
    if type(share) ~= "table" or type(share.TooltipLinesOn) ~= "function" then return true end
    local ok, on = pcall(share.TooltipLinesOn)
    return not ok or on ~= false
end

local RecipeBrowserWindow = ns.RecipeBrowserWindow or {}
ns.RecipeBrowserWindow = RecipeBrowserWindow
local Theme = ns.Style
local L = ns.L
local DONATE_URL = ns.DONATE_URL
local PROFESSIONS = ns.PROFESSIONS
local PROF_BY_ID = ns.PROF_BY_ID
local resolveProfName = ns.GetLocalizedProfessionName
local resolveCatName = ns.GetLocalizedCategoryName
local containsFlag = ns.HasBitwiseRecipeFlag
local constructRecipeLookupIndex = ns.RebuildRecipeAndReagentIndexes
local resolveRecipeName = ns.GetLocalizedRecipeName
local resolveRecipeDesc = ns.GetLocalizedRecipeDescription
local resolvePlayerFaction = ns.PlayerFaction
local hasOtherFaction = ns.IsOtherFaction
local resolveRecipeSrc = ns.GetLocalizedRecipeSourceText
local bootstrapDB = ns.InitDB
local resolveItemName = ns.ItemName
local resolveItemIcon = ns.ItemIcon
local resolveQualityHex = ns.QualityHex
local resolveRecipeIcon = ns.ResolveRecipeDisplayIcon
local resolveSkillText = ns.FormatRecipeDifficultyThresholds
local scanLearnedProfessionIDs = ns.GetLearnedSkillLines
local queryItemCountAPI = ns.QueryItemCountSafe
local queryItemInfoAPI = ns.QueryItemInfoSafe
local R_SPELL, R_ITEM, R_CAT, R_ORANGE, R_YELLOW, R_GREEN, R_GREY = ns.R_SPELL, ns.R_ITEM, ns.R_CAT, ns.R_ORANGE, ns.R_YELLOW, ns.R_GREEN, ns.R_GREY
local R_FLAGS, R_QTY, R_ICON, R_NAME_KO, R_NAME_EN, R_REAG = ns.R_FLAGS, ns.R_QTY, ns.R_ICON, ns.R_NAME_KO, ns.R_NAME_EN, ns.R_REAG
local R_DESC_KO, R_DESC_EN, R_SRC_KO, R_SRC_EN = ns.R_DESC_KO, ns.R_DESC_EN, ns.R_SRC_KO, ns.R_SRC_EN
local F_NEW, F_TRAINER, F_ALLIANCE, F_HORDE = ns.F_NEW, ns.F_TRAINER, ns.F_ALLIANCE, ns.F_HORDE

local switcher

local panelFrameEntry
local ROW_H, NUM_ROWS = 18, 40
local currentProf
local selectedRecipe
local listEntries = {}
local scrollOffset = 0

function RecipeBrowserWindow.buildBackdropFrame(parent, name)
    local isCallOk, windowFrame = pcall(CreateFrame, "Frame", name, parent, "PortraitFrameTemplate")
    if isCallOk and windowFrame then
        if not windowFrame.CloseButton then
            local close = CreateFrame("Button", nil, windowFrame, "UIPanelCloseButton")
            close:SetPoint("TOPRIGHT", -4, -4)
            windowFrame.CloseButton = close
        end
        return windowFrame, true
    end
    windowFrame = CreateFrame("Frame", name, parent, "BackdropTemplate")
    ns.UIKit:ApplyBackdrop(windowFrame)
    windowFrame:SetBackdropColor(unpack(Theme.bg))
    windowFrame:SetBackdropBorderColor(unpack(Theme.border))
    local close = CreateFrame("Button", nil, windowFrame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    windowFrame.CloseButton = close
    return windowFrame, false
end

function RecipeBrowserWindow.assignPanelTitle(text)
    if panelFrameEntry.SetTitle then
        panelFrameEntry:SetTitle(text)
    elseif panelFrameEntry.TitleContainer and panelFrameEntry.TitleContainer.TitleText then
        panelFrameEntry.TitleContainer.TitleText:SetText(text)
    elseif panelFrameEntry.TitleText then
        panelFrameEntry.TitleText:SetText(text)
    else
        panelFrameEntry.fallbackTitle:SetText(text)
    end
end

function RecipeBrowserWindow.assignPanelPortrait(tex)
    if panelFrameEntry.SetPortraitToAsset then
        panelFrameEntry:SetPortraitToAsset(tex)
    elseif panelFrameEntry.PortraitContainer and panelFrameEntry.PortraitContainer.portrait then
        SetPortraitToTexture(panelFrameEntry.PortraitContainer.portrait, tex)
    elseif panelFrameEntry.portrait then
        SetPortraitToTexture(panelFrameEntry.portrait, tex)
    end
end

local learnedMode = false
local learnedSpells = {}
local skillEntry = 0

function RecipeBrowserWindow.matchProfName(name)
    if not name then return nil end
    for _, anchorTarget in ipairs(PROFESSIONS) do
        for _, entryKey in ipairs({ "ko", "en", "de", "fr", "es", "ru", "zhCN", "zhTW" }) do
            if name == anchorTarget[entryKey] then return anchorTarget.id end
        end
    end
end

function RecipeBrowserWindow.resolveCurrentTradeSkillLine()
    if C_TradeSkillUI then
        if C_TradeSkillUI.GetBaseProfessionInfo then
            local isCallOk, apiInfo = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
            if isCallOk and type(apiInfo) == "table" then
                local entityID = (apiInfo.professionID and ns.Data[apiInfo.professionID] and apiInfo.professionID)
                    or (apiInfo.parentProfessionID and ns.Data[apiInfo.parentProfessionID] and apiInfo.parentProfessionID)
                    or RecipeBrowserWindow.matchProfName(apiInfo.professionName) or RecipeBrowserWindow.matchProfName(apiInfo.parentProfessionName)
                if entityID then return entityID, apiInfo.skillLevel end
            end
        end
        if C_TradeSkillUI.GetTradeSkillLine then
            local isCallOk, entityID, name, rank = pcall(C_TradeSkillUI.GetTradeSkillLine)
            if isCallOk then
                entityID = (entityID and ns.Data[entityID] and entityID) or RecipeBrowserWindow.matchProfName(name)
                if entityID then return entityID, rank end
            end
        end
    end
    if GetTradeSkillLine then
        local name, rank = GetTradeSkillLine()
        local entityID = RecipeBrowserWindow.matchProfName(name)
        if entityID then return entityID, rank end
    end

    if GetCraftDisplaySkillLine and CraftFrame and CraftFrame.IsShown and CraftFrame:IsShown() then
        local isCallOk, name, rank = pcall(GetCraftDisplaySkillLine)
        local entityID = isCallOk and RecipeBrowserWindow.matchProfName(name)
        if entityID then return entityID, rank end
    end
end

function RecipeBrowserWindow.syncLearned()
    wipe(learnedSpells)
    if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs then
        local isCallOk, ids = pcall(C_TradeSkillUI.GetAllRecipeIDs)
        if isCallOk and type(ids) == "table" then
            for _, entityID in ipairs(ids) do
                local ok2, apiInfo = pcall(C_TradeSkillUI.GetRecipeInfo, entityID)
                if ok2 and apiInfo and apiInfo.learned then learnedSpells[entityID] = true end
            end
        end
    end

    if ns.RecipeStatus and ns.RecipeStatus.readOpenProfession then pcall(ns.RecipeStatus.readOpenProfession) end
end

function RecipeBrowserWindow.hasLearned(r)
    if learnedSpells[r[R_SPELL]] then return true end
    if IsPlayerSpell then
        local isCallOk, known = pcall(IsPlayerSpell, r[R_SPELL])
        if isCallOk and known then return true end
    end
    return false
end

function RecipeBrowserWindow.resolveDifficultyColor(r)
    if skillEntry < r[R_ORANGE] then return "|cffff2020" end
    if r[R_YELLOW] == 0 or skillEntry < r[R_YELLOW] then return "|cffff8040" end
    if skillEntry < r[R_GREEN] then return "|cffffff00" end
    if skillEntry < r[R_GREY] then return "|cff40bf40" end
    return "|cff808080"
end

local searchBlobs = setmetatable({}, { __mode = "k" })
local searchBlobNames = 0

function RecipeBrowserWindow.getRecipeSearchBlob(r)
    ns.RecipeCatalogIndex.syncSharedNames()

    if searchBlobNames ~= ns.RecipeCatalogIndex.namesVersion then
        searchBlobNames = ns.RecipeCatalogIndex.namesVersion
        wipe(searchBlobs)
    end
    local blob = searchBlobs[r]
    if not blob then
        local parts = {
            (r[R_NAME_KO] or ""):lower(),
            (r[R_NAME_EN] or ""):lower(),
            (r[R_SRC_KO] or ""):lower(),
            (r[R_SRC_EN] or ""):lower(),
            tostring(r[R_SPELL] or ""),
            tostring(r[R_ITEM] or ""),
            tostring(r[ns.R_BOOK or 20] or ""),
        }
        for _, rgVal in ipairs(r[R_REAG]) do
            parts[#parts + 1] = tostring(rgVal[1])
            local names = ns.GetItemNames(rgVal[1])
            if names then
                if names[1] then parts[#parts + 1] = names[1]:lower() end
                if names[2] then parts[#parts + 1] = names[2]:lower() end
            end
        end
        blob = table.concat(parts, "\n")
        searchBlobs[r] = blob
    end
    return blob
end

local FAV_ON, FAV_OFF = "auctionhouse-icon-favorite", "auctionhouse-icon-favorite-off"
local function atlasThere(name)
    if not (C_Texture and C_Texture.GetAtlasInfo) then return false end
    local ok, info = pcall(C_Texture.GetAtlasInfo, name)
    return ok and info ~= nil
end

function RecipeBrowserWindow.isFavorite(r)
    local favs = ns.DB and ns.DB.favorites
    return type(favs) == "table" and r and favs[r[R_SPELL]] == true or false
end

function RecipeBrowserWindow.toggleFavorite(r)
    if not (r and ns.DB) then return end
    ns.DB.favorites = type(ns.DB.favorites) == "table" and ns.DB.favorites or {}
    if ns.DB.favorites[r[R_SPELL]] then ns.DB.favorites[r[R_SPELL]] = nil else ns.DB.favorites[r[R_SPELL]] = true end
    RecipeBrowserWindow.refreshActiveView()
end

function RecipeBrowserWindow.paintStar(tex, on)
    local atlas = on and FAV_ON or FAV_OFF
    if not atlasThere(atlas) then atlas = FAV_ON end
    if atlasThere(atlas) then
        tex:SetAtlas(atlas)
        tex:SetDesaturated(not on and atlas == FAV_ON)
    else
        tex:SetTexture("Interface\\Common\\ReputationStar")
        tex:SetTexCoord(0, 0.5, 0, 0.5)
        tex:SetDesaturated(not on)
    end
    tex:SetAlpha(on and 1 or 0.4)
end

function RecipeBrowserWindow.starMark()
    if atlasThere(FAV_ON) then return "|A:" .. FAV_ON .. ":13:13|a" end
    return "|cffffd100*|r"
end

function RecipeBrowserWindow.profitOf(r)
    local cc = ns.Leveling and ns.Leveling.CraftCost
    if not (cc and cc.Profit) then return nil end
    local ok, profit, sale, cost = pcall(cc.Profit, r)
    if not ok or type(profit) ~= "number" then return nil end
    return profit, sale, cost
end

function RecipeBrowserWindow.isProfitable(r)
    local profit = RecipeBrowserWindow.profitOf(r)
    return profit ~= nil and profit >= 1
end

local SMALL_COINS = {
    "|TInterface\\MoneyFrame\\UI-GoldIcon:10:10:0:0|t",
    "|TInterface\\MoneyFrame\\UI-SilverIcon:10:10:0:0|t",
    "|TInterface\\MoneyFrame\\UI-CopperIcon:10:10:0:0|t",
}
function RecipeBrowserWindow.shortMoney(copper)
    copper = math.floor((tonumber(copper) or 0) + 0.5)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g >= 100 or (g > 0 and s == 0) then return g .. SMALL_COINS[1] end
    if g > 0 then return g .. SMALL_COINS[1] .. " " .. s .. SMALL_COINS[2] end
    if s > 0 then return s .. SMALL_COINS[2] end
    return c .. SMALL_COINS[3]
end

function RecipeBrowserWindow.profitText(r)
    local profit, sale, cost = RecipeBrowserWindow.profitOf(r)
    if not profit then return nil end
    local lv = ns.Leveling
    local money = (lv and lv.Money) or function(c) return RecipeBrowserWindow.shortMoney(c) end
    local head
    if profit >= 1 then
        head = "|cff7ddc8a" .. L.craftProfit .. " +" .. money(profit, true) .. "|r"
    elseif profit <= -1 then
        head = "|cffEA837E" .. L.craftLoss .. " -" .. money(-profit, true) .. "|r"
    else
        head = "|cffA7B9C5" .. L.craftProfit .. " 0|r"
    end
    return head .. " |cff8398A6" .. L.profitDetail:format(money(sale, true), money(cost, true)) .. "|r"
end

function RecipeBrowserWindow.standingName(standing)
    return L["standing" .. tostring(standing)] or tostring(standing)
end

function RecipeBrowserWindow.standingNow(faction)
    local rep = C_Reputation
    if rep and type(rep.GetFactionDataByID) == "function" then
        local ok, data = pcall(rep.GetFactionDataByID, faction)
        local reaction = ok and type(data) == "table" and tonumber(data.reaction)
        if reaction and reaction > 0 then return reaction - 1 end
    end
    if type(GetFactionInfoByID) == "function" then
        local ok, _, _, reaction = pcall(GetFactionInfoByID, faction)
        reaction = ok and tonumber(reaction)
        if reaction and reaction > 0 then return reaction - 1 end
    end
    return nil
end

function RecipeBrowserWindow.repText(r)
    local need = r[ns.R_REP or 19]
    if type(need) ~= "table" or type(need[1]) ~= "number" then return nil end
    local names = type(ns.Factions) == "table" and ns.Factions[need[1]]
    local name = type(names) == "table" and ((ns.IS_KO and names[1] or names[2]) or names[1]) or ("#" .. need[1])
    local standing = tonumber(need[2]) or 3
    local text = "|cffA7B9C5" .. L.repNeed .. ":|r " .. name .. " - " .. RecipeBrowserWindow.standingName(standing)
    local now = RecipeBrowserWindow.standingNow(need[1])
    if now then
        if now >= standing then
            text = text .. "  |cff7ddc8a(" .. L.repMet .. ")|r"
        else
            text = text .. "  |cffEA837E(" .. L.repNow:format(RecipeBrowserWindow.standingName(now)) .. ")|r"
        end
    end
    return text
end

function RecipeBrowserWindow.costText(r)
    local cc = ns.Leveling and ns.Leveling.CraftCost
    if not (cc and cc.OfRecipe) then return nil end
    local cost, missing = cc.OfRecipe(r)
    if not cost then return nil end
    local lv = ns.Leveling
    local money = (lv and lv.Money) or function(c) return RecipeBrowserWindow.shortMoney(c) end
    local quantity = math.max(1, r[R_QTY] or 1)
    local text = quantity > 1 and L.craftCostPerBatch:format(quantity, money(cost))
        or ("|cffA7B9C5" .. L.craftCost .. ":|r " .. money(cost))
    if (missing or 0) > 0 then text = text .. " |cff8398A6" .. L.craftCostMissing:format(missing) .. "|r" end
    return text
end

function RecipeBrowserWindow.doesRecipeMatchFilter(r, query)
    if RecipeBrowserWindow.isUnreleased(r) then return false end
    if ns.DB.onlyFavorites and not RecipeBrowserWindow.isFavorite(r) then return false end

    if ns.DB.hideUnknownSource and RecipeBrowserWindow.availability(r) == "unknown" then return false end
    if ns.DB.onlyNew and not containsFlag(r, F_NEW) then return false end
    if ns.DB.cap and r[R_ORANGE] > 225 then return false end
    if ns.DB.hideOtherFaction and hasOtherFaction(r) then return false end
    if learnedMode and ns.DB.hideLearned and RecipeBrowserWindow.hasLearned(r) then return false end
    if learnedMode and ns.DB.canLearnOnly and (RecipeBrowserWindow.hasLearned(r) or r[R_ORANGE] > skillEntry) then return false end
    if ns.DB.onlyProfit and not RecipeBrowserWindow.isProfitable(r) then return false end
    if ns.DB.onlyCurrency and not containsFlag(r, ns.F_COST or 32)
        and not (ns.Favor and ns.Favor.RecipeCost(r, resolveRecipeSrc(r))) then return false end
    if ns.DB.onlyRep and not containsFlag(r, ns.F_REP or 16) then return false end
    if query and query ~= "" then
        local priorityQueue = query:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if priorityQueue == "" then return true end
        if RecipeBrowserWindow.getRecipeSearchBlob(r):find(priorityQueue, 1, true) then return true end
        for _, rgVal in ipairs(r[R_REAG]) do
            if resolveItemName(rgVal[1]):lower():find(priorityQueue, 1, true) then return true end
        end
        return false
    end
    return true
end

function RecipeBrowserWindow.sortRecipeEntryList(list)
    if ns.DB.onlyProfit then

        local profits = {}
        for _, r in ipairs(list) do profits[r] = RecipeBrowserWindow.profitOf(r) or 0 end
        table.sort(list, function(a, b)
            if profits[a] ~= profits[b] then return profits[a] > profits[b] end
            if a[R_ORANGE] ~= b[R_ORANGE] then return a[R_ORANGE] > b[R_ORANGE] end
            return resolveRecipeName(a) < resolveRecipeName(b)
        end)
        return
    end
    table.sort(list, function(a, b)
        if a[R_ORANGE] ~= b[R_ORANGE] then return a[R_ORANGE] > b[R_ORANGE] end
        return resolveRecipeName(a) < resolveRecipeName(b)
    end)
end

function RecipeBrowserWindow.getCollapsedRecipeGroups()
    if panelFrameEntry.searchCollapsed then return panelFrameEntry.searchCollapsed end
    local collapsed = ns.DB.collapsed
    collapsed[currentProf] = collapsed[currentProf] or {}
    return collapsed[currentProf]
end

function RecipeBrowserWindow.appendRecipeGroup(category, name, recipes, collapsed, icon)
    listEntries[#listEntries + 1] = {
        header = true, cat = category, name = name, n = #recipes, collapsed = collapsed, icon = icon,
    }
    if collapsed then return end
    RecipeBrowserWindow.sortRecipeEntryList(recipes)
    for _, r in ipairs(recipes) do listEntries[#listEntries + 1] = { recipe = r } end
end

function RecipeBrowserWindow.rebuildFilteredRecipeEntries()
    wipe(listEntries)
    panelFrameEntry.matchCount, panelFrameEntry.totalCount = 0, 0
    local payloadData2 = currentProf and ns.Data[currentProf]
    if not payloadData2 then return end
    local query = panelFrameEntry.search:GetText():gsub("^%s+", ""):gsub("%s+$", "")
    if panelFrameEntry.groupSearchQuery ~= query then
        panelFrameEntry.groupSearchQuery = query
        panelFrameEntry.searchCollapsed = query ~= "" and {} or nil
    end
    local collapsed = RecipeBrowserWindow.getCollapsedRecipeGroups()
    local availTotal = 0
    for _, r in ipairs(payloadData2.recipes) do
        if not RecipeBrowserWindow.isUnreleased(r) then availTotal = availTotal + 1 end
    end
    panelFrameEntry.totalCount = availTotal

    if ns.DB.searchAll and query ~= "" and not learnedMode then
        local grandTotal = 0
        for _, anchorTarget in ipairs(PROFESSIONS) do
            local pdVal = ns.Data[anchorTarget.id]
            if pdVal then
                local list = {}
                for _, r in ipairs(pdVal.recipes) do
                    if not RecipeBrowserWindow.isUnreleased(r) then grandTotal = grandTotal + 1 end
                    if RecipeBrowserWindow.doesRecipeMatchFilter(r, query) then list[#list + 1] = r end
                end
                if #list > 0 then
                    local category = "p" .. anchorTarget.id
                    RecipeBrowserWindow.appendRecipeGroup(category, resolveProfName(anchorTarget), list, collapsed[category], anchorTarget.icon)
                    panelFrameEntry.matchCount = panelFrameEntry.matchCount + #list
                end
            end
        end
        panelFrameEntry.totalCount = grandTotal
        return
    end

    local byCat = {}
    for _, r in ipairs(payloadData2.recipes) do
        if RecipeBrowserWindow.doesRecipeMatchFilter(r, query) then
            local themeColor = r[R_CAT]
            byCat[themeColor] = byCat[themeColor] or {}
            table.insert(byCat[themeColor], r)
        end
    end
    local order, visitedMap = {}, {}
    for _, themeColor in ipairs(payloadData2.cats) do order[#order + 1] = { themeColor[1], resolveCatName(themeColor[2], themeColor[3]) }; visitedMap[themeColor[1]] = true end
    for themeColor in pairs(byCat) do if not visitedMap[themeColor] then order[#order + 1] = { themeColor, L.otherCat } end end
    if not ns.DB.onlyFavorites then
        local favs = {}
        for _, r in ipairs(payloadData2.recipes) do
            if RecipeBrowserWindow.isFavorite(r) and RecipeBrowserWindow.doesRecipeMatchFilter(r, query) then favs[#favs + 1] = r end
        end
        if #favs > 0 then
            RecipeBrowserWindow.appendRecipeGroup("fav", RecipeBrowserWindow.starMark() .. " " .. L.favorites, favs, collapsed.fav)
        end
    end
    for _, themeColor in ipairs(order) do
        local list = byCat[themeColor[1]]
        if list then
            panelFrameEntry.matchCount = panelFrameEntry.matchCount + #list
            RecipeBrowserWindow.appendRecipeGroup(themeColor[1], themeColor[2], list, collapsed[themeColor[1]])
        end
    end
end

local refreshDetail

function RecipeBrowserWindow.renderVisibleRecipeRows()
    local visible = panelFrameEntry.visibleRows or 26
    local maxOffset = math.max(0, #listEntries - visible)
    if scrollOffset > maxOffset then scrollOffset = maxOffset end
    if scrollOffset < 0 then scrollOffset = 0 end
    panelFrameEntry.slider:SetMinMaxValues(0, maxOffset)
    panelFrameEntry.slider:SetValue(scrollOffset)
    panelFrameEntry.slider:SetShown(maxOffset > 0)
    for index = 1, NUM_ROWS do
        local rowWidget = panelFrameEntry.rows[index]
        local recordEntry = (index <= visible) and listEntries[index + scrollOffset] or nil
        rowWidget.entry = recordEntry
        if not recordEntry then
            rowWidget:Hide()
        else
            rowWidget:Show()
            if recordEntry.header then
                rowWidget.star:Hide()
                rowWidget.profit:Hide()
                rowWidget.text:SetPoint("RIGHT", rowWidget, "RIGHT", -34, 0)
                rowWidget.text:SetPoint("LEFT", recordEntry.icon and 38 or 22, 0)
                rowWidget.text:SetText("|cffeba86a" .. recordEntry.name .. "|r")
                rowWidget.right:SetText("|cffa7b9c5" .. recordEntry.n .. "|r")
                rowWidget.hl:SetShown(false)
                rowWidget.headerBg:Show()
                rowWidget.toggle:SetTexture(recordEntry.collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
                rowWidget.toggle:Show()
                rowWidget.professionIcon:SetTexture(recordEntry.icon)
                rowWidget.professionIcon:SetShown(recordEntry.icon ~= nil)
            else
                local r = recordEntry.recipe
                rowWidget.headerBg:Hide()
                rowWidget.toggle:Hide()
                rowWidget.professionIcon:Hide()
                rowWidget.star.recipe = r
                RecipeBrowserWindow.paintStar(rowWidget.star.tex, RecipeBrowserWindow.isFavorite(r))
                rowWidget.star:Show()
                rowWidget.text:SetPoint("LEFT", 24, 0)
                local name = resolveRecipeName(r)
                if containsFlag(r, F_NEW) then name = name .. " |cff4bc8e8*|r" end
                if RecipeBrowserWindow.availability(r) == "unknown" then name = name .. " |cff7d8a93" .. L.unknownMark .. "|r" end
                if learnedMode then
                    if RecipeBrowserWindow.hasLearned(r) then name = "|cff63727b" .. name .. " " .. L.learnedMark .. "|r" end
                    rowWidget.right:SetText(RecipeBrowserWindow.resolveDifficultyColor(r) .. r[R_ORANGE] .. "|r")
                else
                    rowWidget.right:SetText("|cffff8040" .. r[R_ORANGE] .. "|r")
                end
                rowWidget.text:SetText(name)
                local profit = RecipeBrowserWindow.profitOf(r)
                if profit and profit >= 1 then
                    rowWidget.profit:SetText("|cff7ddc8a+" .. RecipeBrowserWindow.shortMoney(profit) .. "|r")
                    rowWidget.profit:Show()
                    rowWidget.text:SetPoint("RIGHT", rowWidget.profit, "LEFT", -4, 0)
                else
                    rowWidget.profit:Hide()
                    rowWidget.text:SetPoint("RIGHT", rowWidget, "RIGHT", -34, 0)
                end
                rowWidget.hl:SetShown(selectedRecipe == r)
            end
        end
    end
    if #listEntries == 0 then
        local P = ns.Leveling and ns.Leveling.Prices
        local noPrices = ns.DB.onlyProfit and P and P.Status and not P.Status()
        panelFrameEntry.empty:SetText(noPrices and L.profitNoPrices or L.noRecipes)
    end
    panelFrameEntry.empty:SetShown(#listEntries == 0)
    panelFrameEntry.info:SetText(L.results:format(panelFrameEntry.matchCount or 0, panelFrameEntry.totalCount or 0) .. "   |cffff8040■|r |cffffff00■|r |cff40bf40■|r |cff808080■|r   |cffa7b9c5" .. L.source .. "|r")
    if panelFrameEntry.UpdateFilterButton then panelFrameEntry.UpdateFilterButton() end
end

function RecipeBrowserWindow.refreshActiveView()
    RecipeBrowserWindow.rebuildFilteredRecipeEntries()
    RecipeBrowserWindow.renderVisibleRecipeRows()
    refreshDetail()
end

function RecipeBrowserWindow.setAllRecipeGroupsCollapsed(collapse)
    local profession = currentProf and ns.Data[currentProf]
    if not profession then return end

    local collapsed = RecipeBrowserWindow.getCollapsedRecipeGroups()
    if panelFrameEntry.searchCollapsed then
        for _, entry in ipairs(listEntries) do
            if entry.header then collapsed[entry.cat] = collapse or nil end
        end
    else
        wipe(collapsed)
        if collapse then
            collapsed.fav = true
            for _, r in ipairs(profession.recipes) do collapsed[r[R_CAT]] = true end
        end
    end
    scrollOffset = 0
    RecipeBrowserWindow.refreshActiveView()
end

local descCache, itemAsked = {}, {}

function RecipeBrowserWindow.itemDataAway(itemID)
    if not (itemID and itemID > 0) then return false end
    local fn = C_Item and C_Item.IsItemDataCachedByID
    if type(fn) ~= "function" then return false end
    local ok, cached = pcall(fn, itemID)
    return ok and cached == false
end

function RecipeBrowserWindow.requestItem(itemID)
    if not (itemID and itemID > 0 and C_Item and C_Item.RequestLoadItemDataByID) then return end
    local now = GetTime and GetTime() or 0
    if itemAsked[itemID] and now - itemAsked[itemID] < 2 then return end
    itemAsked[itemID] = now
    pcall(C_Item.RequestLoadItemDataByID, itemID)
end

function RecipeBrowserWindow.tooltipLines(itemID)
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return nil end
    local isCallOk, payloadData2 = pcall(C_TooltipInfo.GetItemByID, itemID)
    local lines = isCallOk and type(payloadData2) == "table" and payloadData2.lines
    local first = type(lines) == "table" and lines[1] and lines[1].leftText
    local away = type(lines) ~= "table" or RecipeBrowserWindow.itemDataAway(itemID)
        or (type(first) == "string" and RETRIEVING_ITEM_INFO and first == RETRIEVING_ITEM_INFO)
    if away then
        if descCache[itemID] ~= nil then return descCache[itemID] end
        return nil, true
    end
    local outputList = {}
    for index = 2, #payloadData2.lines do
        local line = payloadData2.lines[index]
        local resolvedValue = line.leftText
        if resolvedValue and resolvedValue ~= "" then
            local themeColor = line.leftColor
            if themeColor and themeColor.GenerateHexColor then
                resolvedValue = "|c" .. themeColor:GenerateHexColor() .. resolvedValue .. "|r"
            end
            outputList[#outputList + 1] = resolvedValue
        end
    end
    local text = table.concat(outputList, "\n")
    descCache[itemID] = text
    return text
end

local RECIPE_CLASS = (Enum and Enum.ItemClass and Enum.ItemClass.Recipe) or 9
local scrollIndex, scrollIndexAt, scrollNamesMissing = nil, 0, false

local function normName(text)
    if type(text) ~= "string" or text == "" then return nil end
    text = text:lower():gsub("^%s+", ""):gsub("%s+$", "")
    return text
end

local function buildScrollIndex()
    local share = ns.Share
    if not (share and type(share.Store) == "function" and type(share.Data) == "function") then return {} end
    local ids = {}
    local function addID(id) if type(id) == "number" and id > 0 then ids[id] = true end end
    local okShops, shops = pcall(share.Store, "M")
    for _, row in pairs(okShops and type(shops) == "table" and shops or {}) do
        if type(row) == "table" then
            for _, id in ipairs(type(row.own) == "table" and row.own or {}) do addID(id) end
            for id, ok in pairs(type(row.got) == "table" and row.got or {}) do if ok == true then addID(id) end end
        end
    end
    local seed = type(share.Seed) == "function" and share.Seed or function() return nil end
    for _, items in pairs(seed("vendors") or {}) do
        for _, id in ipairs(type(items) == "table" and items or {}) do addID(id) end
    end
    local okData, data = pcall(share.Data)
    for _, items in pairs(okData and type(data) == "table" and type(data.drops) == "table" and data.drops or {}) do
        for id in pairs(type(items) == "table" and items or {}) do addID(id) end
    end
    for _, items in pairs(seed("drops") or {}) do
        for _, id in ipairs(type(items) == "table" and items or {}) do addID(id) end
    end
    local index = {}
    scrollNamesMissing = false
    local getInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local getName = C_Item and C_Item.GetItemNameByID
    for id in pairs(ids) do
        local okInfo, _, _, _, _, _, classID = pcall(getInstant, id)
        if okInfo and classID == RECIPE_CLASS then
            local okName, name = false, nil
            if getName then okName, name = pcall(getName, id) end
            if okName and type(name) == "string" and not (issecretvalue and issecretvalue(name)) then

                local recipeName = name:match("^[^:]+:%s*(.+)$") or name:match("：%s*(.+)$")
                local key = normName(recipeName)
                if key then
                    index[key] = index[key] or {}
                    table.insert(index[key], id)
                end
            else
                scrollNamesMissing = true
                if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
            end
        end
    end
    return index
end

local trainerIndex, trainerIndexAt = nil, -1000
local TRAINER_NAMES = 4

local function buildTrainerIndex()
    local index = {}
    local share = ns.Share
    if not (share and type(share.Store) == "function") then return index end
    local okStore, store = pcall(share.Store, "U")
    if not okStore or type(store) ~= "table" then return index end
    for key, row in pairs(store) do
        local npcID = tonumber(key)
        if npcID and type(row) == "table" then
            local spells
            if type(share.GetTrainerSpells) == "function" then
                local ok, list = pcall(share.GetTrainerSpells, npcID)
                if ok and type(list) == "table" then spells = list end
            end
            if not spells then

                local set = {}
                for k, v in pairs(type(row.own) == "table" and row.own or {}) do
                    if v == true and type(k) == "number" then set[k] = true
                    elseif type(v) == "number" then set[v] = true end
                end
                for id, ok in pairs(type(row.got) == "table" and row.got or {}) do
                    if ok == true and type(id) == "number" then set[id] = true end
                end
                spells = {}
                for id in pairs(set) do spells[#spells + 1] = id end
            end
            for _, id in ipairs(spells) do
                if type(id) == "number" then
                    index[id] = index[id] or {}
                    table.insert(index[id], npcID)
                end
            end
        end
    end

    if type(share.TrainerIDs) == "function" and type(share.GetTrainerSpells) == "function" then
        local okIDs, ids = pcall(share.TrainerIDs)
        for _, npcID in ipairs(okIDs and type(ids) == "table" and ids or {}) do
            if type(npcID) == "number" and type(store[npcID]) ~= "table" then
                local ok, list = pcall(share.GetTrainerSpells, npcID)
                for _, id in ipairs(ok and type(list) == "table" and list or {}) do
                    if type(id) == "number" then
                        index[id] = index[id] or {}
                        table.insert(index[id], npcID)
                    end
                end
            end
        end
    end
    return index
end

function RecipeBrowserWindow.trainerSourceText(r, nameOf)
    local spellID = r and tonumber(r[R_SPELL])
    local share = ns.Share
    if not (spellID and share) then return nil end
    local now = GetTime and GetTime() or 0

    if not trainerIndex or now - trainerIndexAt > 60 or now < trainerIndexAt then
        local ok, index = pcall(buildTrainerIndex)
        trainerIndex = ok and index or {}
        trainerIndexAt = now
    end
    local list = trainerIndex[spellID]
    if not list then return nil end
    local names, seenName = {}, {}
    for _, npcID in ipairs(list) do
        local other = false
        if type(share.IsOtherSide) == "function" then
            local ok, res = pcall(share.IsOtherSide, npcID)
            other = ok and res == true
        end
        local n = not other and nameOf("n" .. npcID)
        if n and not seenName[n] then
            seenName[n] = true
            names[#names + 1] = n
        end
    end
    if #names == 0 then return nil end
    table.sort(names)
    local shown = {}
    for i = 1, math.min(#names, TRAINER_NAMES) do shown[i] = names[i] end
    local text = table.concat(shown, ", ")
    if #names > TRAINER_NAMES then text = text .. " +" .. (#names - TRAINER_NAMES) end
    return "|cff4bc8e8" .. L.seenTrainer .. ":|r " .. text
end

local availCache, availAt, knownAny, knownAt = {}, 0, nil, 0
local function knownByAnyCharacter(spell)
    local now = GetTime and GetTime() or 0
    if not knownAny or now - knownAt > 60 then
        knownAny, knownAt = {}, now
        local db = ns.DB and ns.DB.known
        for _, rec in pairs(type(db) == "table" and db or {}) do
            for _, prof in pairs(type(rec) == "table" and type(rec.profs) == "table" and rec.profs or {}) do
                for id, on in pairs(type(prof) == "table" and type(prof.spells) == "table" and prof.spells or {}) do
                    if on then knownAny[id] = true end
                end
            end
        end
    end
    return knownAny[spell] == true
end
function RecipeBrowserWindow.isUnreleased(r)
    local ko, en = r[R_NAME_KO], r[R_NAME_EN]
    if type(ko) == "string" and ko ~= "" and ko == en and not ko:find("[\128-\255]") then
        return true
    end
    if not RecipeBrowserWindow.hasLearned(r) and not knownByAnyCharacter(r[R_SPELL])
        and ns.IsRecipeUnavailable and ns.IsRecipeUnavailable(r) then
        return true
    end
    return false
end
function RecipeBrowserWindow.availability(r)
    if not r then return nil end
    if RecipeBrowserWindow.isUnreleased(r) then return "unreleased" end
    if containsFlag(r, F_TRAINER) then return nil end
    if (r[R_SRC_KO] or "") ~= "" or (r[R_SRC_EN] or "") ~= "" then return nil end
    local now = GetTime and GetTime() or 0
    local cached = availCache[r]
    if cached and now - cached.at < 60 then return cached.value end
    local value = "unknown"
    if knownByAnyCharacter(r[R_SPELL]) or RecipeBrowserWindow.hasLearned(r) then
        value = nil
    else
        local ok, seen = pcall(RecipeBrowserWindow.sharedSourceText, r)
        if ok and seen then value = nil end
    end
    availCache[r] = { at = now, value = value }
    return value
end
ns.RecipeAvailability = function(r) return RecipeBrowserWindow.availability(r) end

function RecipeBrowserWindow.sharedSourceText(r)
    local share = ns.Share
    if not share then return nil end
    local now = GetTime and GetTime() or 0

    if not scrollIndex or now - scrollIndexAt > (scrollNamesMissing and 3 or 60) then
        local ok, index = pcall(buildScrollIndex)
        scrollIndex = ok and index or {}
        scrollIndexAt = now
    end
    local scrolls, seenScroll = {}, {}
    for _, name in ipairs({ r[R_NAME_KO], r[R_NAME_EN], resolveRecipeName(r) }) do
        for _, id in ipairs(scrollIndex[normName(name)] or {}) do
            if not seenScroll[id] then
                seenScroll[id] = true
                scrolls[#scrolls + 1] = id
            end
        end
    end
    local function nameOf(src)
        if type(share.SourceName) ~= "function" then return nil end
        local ok, n = pcall(share.SourceName, src, ns.ACTIVE_LANG)
        return ok and type(n) == "string" and n ~= "" and n or nil
    end
    local okTaught, taught = pcall(RecipeBrowserWindow.trainerSourceText, r, nameOf)
    if not (okTaught and taught) then taught = nil end
    if #scrolls == 0 and not taught then return nil end
    local sold, dropped, seenName = {}, {}, {}
    for _, id in ipairs(scrolls) do
        local okV, vendors = pcall(share.GetVendors, id)
        for _, npcID in ipairs(okV and type(vendors) == "table" and vendors or {}) do
            local n = nameOf("n" .. npcID)
            if n and not seenName["v" .. n] and #sold < 4 then
                seenName["v" .. n] = true
                sold[#sold + 1] = n
            end
        end
        local okD, drops = pcall(share.GetDropSources, id)
        for _, row in ipairs(okD and type(drops) == "table" and drops or {}) do
            local n = type(row) == "table" and nameOf(row.src)
            if n and not seenName["d" .. n] and #dropped < 4 then
                seenName["d" .. n] = true
                dropped[#dropped + 1] = n
            end
        end
    end
    local lines = {}
    if taught then lines[#lines + 1] = taught end
    if #sold > 0 then lines[#lines + 1] = "|cffaee26a" .. L.seenSold .. ":|r " .. table.concat(sold, ", ") end
    if #dropped > 0 then lines[#lines + 1] = "|cffea837e" .. L.seenDrop .. ":|r " .. table.concat(dropped, ", ") end
    if #lines == 0 then return nil end
    return table.concat(lines, "\n")
end

local function favorMoney(copper, plain)
    local lv = ns.Leveling
    if lv and lv.Money then return lv.Money(copper, plain) end
    return tostring(math.floor((copper or 0) / 100 + 0.5) / 100) .. "g"
end

local function favorRouteText(route)
    local F = ns.Favor
    local text = F.CrateName(route.row)
    if route.item then text = text .. " + " .. F.GoodsName(route.row, route.item) .. " " .. route.count end
    return text
end

function RecipeBrowserWindow.favorLine(need)
    local F = ns.Favor
    if not (F and need) then return nil end
    local plan = F.Plan(need)
    local parts = {}
    if plan and plan.have then
        parts[#parts + 1] = L.favorHave:format(plan.have, need)
        if plan.have >= need then
            return "|cffA7B9C5" .. L.favorLabel .. ":|r " .. parts[1] .. " |cff7ddc8a(" .. L.favorEnough .. ")|r"
        end
    end
    if not plan or not plan.route.total then
        parts[#parts + 1] = "|cff8398A6" .. L.favorNoPrice .. "|r"
    elseif plan.crates then
        parts[#parts + 1] = L.favorCrate:format(favorRouteText(plan.route)) .. " ×" .. plan.crates .. " ≈ " .. favorMoney(plan.cost)
    else
        parts[#parts + 1] = L.favorCheapest:format(favorRouteText(plan.route)) .. " = " .. favorMoney(plan.route.total)
            .. " |cff8398A6(" .. L.favorUnknown .. ")|r"
    end
    return "|cffA7B9C5" .. L.favorLabel .. ":|r " .. table.concat(parts, " · ")
end

local favorIntakes = {
    [256386] = { place = "currencyFavorHorde", quest = 98248, label = 280180 },
    [256390] = { place = "currencyFavorAlliance", quest = 98247, label = 280179 },
}

local function intakeText()
    local F = ns.Favor
    local npc, mapID, name = F.Intake()
    if not npc then return nil end
    local share = ns.Share
    if share and type(share.SourceName) == "function" then
        local ok, n = pcall(share.SourceName, "n" .. npc, ns.ACTIVE_LANG)
        if ok and type(n) == "string" and n ~= "" then name = n end
    end
    local intake = favorIntakes[npc]
    if intake then return name, name .. " · " .. L[intake.place], intake end
    local zone
    if mapID and C_Map and C_Map.GetMapInfo then
        local ok, info = pcall(C_Map.GetMapInfo, mapID)
        zone = ok and type(info) == "table" and info.name or nil
    end
    return name, zone and (name .. " (" .. zone .. ")") or name
end

function RecipeBrowserWindow.showFavorTooltip(owner, need)
    local F = ns.Favor
    if not F then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.favorLabel, unpack(Theme.accent))
    local line = RecipeBrowserWindow.favorLine(need)
    if line then GameTooltip:AddLine(line, 1, 1, 1, true) end
    local _, where = intakeText()
    GameTooltip:AddLine(L.favorTipHow:format(where or "?"), 0.655, 0.725, 0.773, true)
    GameTooltip:AddLine(L.favorDeliveryQuests, 0.655, 0.725, 0.773, true)
    GameTooltip:AddLine(" ")

    local plan = F.Plan(need)
    local left = plan and plan.left
    GameTooltip:AddLine((left and left > 0) and L.favorSortNeed:format(left) or L.favorSortPer, 0.514, 0.596, 0.651)
    local shown = 0
    for _, route in ipairs(plan and plan.routes or {}) do
        if shown >= 14 then break end
        local right
        local crate = route.total and route.favor
            and (" |cff8398A6(" .. favorMoney(route.total, true) .. " · " .. L.favorAmount:format(route.favor) .. ")|r") or ""
        if route.needCost then
            right = "×" .. route.crates .. " = " .. favorMoney(route.needCost) .. crate
        elseif route.per then
            right = L.favorPerOne:format(favorMoney(route.per)) .. crate
        elseif route.total then
            right = favorMoney(route.total)
        else
            right = "|cff8398A6-|r"
        end
        if route.low then

            GameTooltip:AddDoubleLine(favorRouteText(route) .. " (" .. L.favorNeedLevel:format(route.level) .. ")",
                right, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5)
        else
            GameTooltip:AddDoubleLine(favorRouteText(route), right, 0.929, 0.957, 0.969, 1, 1, 1)
        end
        shown = shown + 1
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L.currencyOpenFavor, 0.294, 0.784, 0.910)
    GameTooltip:Show()
end

function RecipeBrowserWindow.findFavorIntake()
    local name, where = intakeText()
    if not name then return end
    if RecipeBrowserWindow.launchInMapFinder("N " .. name) then return end
    print("|cffeba86aBayzUI - Professions|r: " .. L.favorTurnIn:format(where or name))
end

do
    local Panel = {}
    ns.CurrencyPanel = Panel
    local frame, selected, target = nil, "favor", nil
    local page = { favor = "earn", darkmoon = "earn", undermine = "earn" }
    local sectionKeys = { "earn", "plan", "rewards", "recipes", "decks", "vendors" }
    local sectionLabels = {
        earn = "currencyEarnTab", rewards = "currencyRewardsTab", recipes = "currencyRecipesTab",
        decks = "currencyDecksTab", vendors = "currencyVendorsTab", plan = "currencyFairePlanTab",
    }
    local enabledSections = {
        favor = { earn = true, rewards = true, recipes = true },
        darkmoon = { earn = true, plan = true, rewards = true, decks = true, vendors = true },
        undermine = { earn = true, rewards = true },
    }
    local catalog = ns.CurrencyRewards
    local favorCatalog, faireCatalog = catalog.favor, catalog.darkmoon
    local profession = favorCatalog.professions[1]
    local WIDTH, HEIGHT, LEFT = 696, 534, 15
    local CONTENT = WIDTH - LEFT - 31
    local ticket, faireFaction = 515, 909
    local faireIntroQuests = { Alliance = 7905, Horde = 7926 }
    local darkmoonPlan = ns.DarkmoonPlan
    local faireTiers = darkmoonPlan.Tiers
    local faireVendors = {
        { "예브 네블기어", "Yebb Neblegear", {{5134,5,1}, {11407,5,2}, {4582,5,3}, {5117,5,4}, {11404,10,5}, {19933,10,5}} },
        { "케리 힉스", "Kerri Hicks", {{3240,10,1}, {3486,7,2}, {3835,3,3}, {7945,1,4}, {12644,8,5}} },
        { "린링", "Rinling", {{4363,5,1}, {4375,7,2}, {9313,36,3}, {11590,6,4}, {15994,6,5}} },
        { "크로노스", "Chronos", {{2309,3,1}, {2314,3,2}, {5739,3,3}, {8185,1,4}, {15564,8,5}} },
    }

    local function number(value)
        if issecretvalue and issecretvalue(value) then return nil end
        return type(value) == "number" and value or nil
    end

    local function read(fn, ...)
        if type(fn) ~= "function" then return nil end
        local ok, value = pcall(fn, ...)
        if ok and not (issecretvalue and issecretvalue(value)) then return value end
    end

    local function count(id)
        return number(read(C_Item and C_Item.GetItemCount, id, false)) or 0
    end

    local function itemName(id)
        return ns.ItemName and ns.ItemName(id) or ("#" .. id)
    end

    local function playerLevel()
        return number(read(UnitLevel, "player")) or 0
    end

    local function balanceText(have, cost, low)
        if have == nil then return nil end
        if have < cost then return L.currencyShort:format(cost - have) end
        if not low then return L.currencyEnough end
    end

    local function skillText(id, rank)
        return L.currencySkill:format(resolveProfName(PROF_BY_ID[id]), rank)
    end

    local function price(id)
        local prices = ns.Leveling and ns.Leveling.Prices
        if not (prices and prices.Auction) then return end
        local ok, value, stamp, _, stock = pcall(prices.Auction, id, true)
        value = ok and number(value)
        if value and value > 0 then return value, number(stamp), number(stock) end
    end

    local function faireReputation()
        local reputation = read(C_Reputation and C_Reputation.GetFactionDataByID, faireFaction)
        if type(reputation) ~= "table" then return end
        local rank = number(reputation.reaction)
        local standing = number(reputation.currentStanding)
        local baseline = number(reputation.currentReactionThreshold)
        local ceiling = number(reputation.nextReactionThreshold)
        if not (rank and rank > 0 and standing and baseline) then return end
        local progress = standing - baseline
        local relative = rank > 4 and faireTiers[4][3] or (rank == 4 and progress or standing)
        local name = RecipeBrowserWindow.standingName(rank - 1)
        if ceiling and ceiling > baseline then name = ("%s %d/%d"):format(name, progress, ceiling - baseline) end
        return relative, name
    end

    local function faireVendorName(vendor)
        return ns.IS_KO and vendor[1] or vendor[2]
    end

    local function favorGuide(need)
        local favor = ns.Favor
        local have = favor.Have()
        local left = need and have and math.max(0, need - have) or nil
        local _, location, intake = intakeText()
        local bonus
        if intake then
            local quests = C_QuestLog
            local status = L.currencyShippingStart
            if read(quests and quests.IsQuestFlaggedCompleted, intake.quest) then
                status = L.currencyShippingDone
            elseif read(quests and quests.IsOnQuest, intake.quest) then
                status = L.currencyShippingActive
            elseif count(intake.label) > 0 then
                status = L.currencyShippingHeld
            end
            bonus = L.currencyShipping:format(status)
        end
        local rows, sealedSeen, sealedTotal = {}, {}, 0
        for _, route in ipairs(favor.Routes(left)) do
            if not route.low and not sealedSeen[route.sealed] then
                sealedSeen[route.sealed] = true
                sealedTotal = sealedTotal + count(route.sealed)
            end
            local first = route.row[7] and route.row[7][1]
            local item, needed = route.item, route.count
            if not item and first then item, needed = first[1], first[2] end
            local crateCount = count(route.crate)
            local bundles, hasBundle = {}, false
            for _, option in ipairs(route.row[7] or {}) do
                local held = count(option[1])
                if held >= option[2] then hasBundle = true end
                bundles[#bundles + 1] = ("%s  %d / %d"):format(favor.GoodsName(route.row, option[1]), held, option[2])
            end
            local materials = item and ("%s %d / %d"):format(favor.GoodsName(route.row, item), count(item), needed) or L.currencyUnknown
            local description = L.currencyCrateBag:format(crateCount) .. " · " .. materials
            local ready = not route.low and crateCount > 0 and hasBundle
            if route.low then
                description = description .. " · " .. L.favorNeedLevel:format(route.level)
            elseif ready then
                description = description .. " · " .. L.currencyCanSeal
            end
            local estimate
            if route.needCost then
                estimate = ("×%d  %s"):format(route.crates, favorMoney(route.needCost))
            elseif route.per then
                estimate = L.favorPerOne:format(favorMoney(route.per))
            elseif route.total then
                estimate = favorMoney(route.total)
            end
            rows[#rows + 1] = {id = route.crate, title = favor.CrateName(route.row), detail = description,
                gain = route.favor and L.favorAmount:format(route.favor) or L.favorUnknown,
                price = estimate or L.currencyNoPrice, bundles = bundles, ready = ready, low = route.low}
        end
        return {
            have = have, need = need, place = location, rows = rows, bonus = bonus,
            guide = {
                {L.currencyFindCrate, L.currencyFavor1},
                {L.currencyFillCrate, L.currencyFavor2},
                {L.currencyTurnInCrate, L.currencyFavor3},
            },
            ready = sealedTotal > 0 and L.currencySealedReady:format(sealedTotal) or nil,
            heading = left and left > 0 and L.currencyFavorGoalRoutes:format(left) or L.currencyFavorRoutes,
            note = L.currencyFavorPriceNote,
        }
    end

    local faireMarketInputs, fairePriceComparison
    local marketPlan, scanNotice
    local function darkmoonGuide(have)
        local reputation = faireReputation()
        local characterLevel = playerLevel()
        local snapshot = ns.DarkmoonAuctions.GetSnapshot()
        local _, inputs = faireMarketInputs(-1, math.huge, snapshot)
        local rows = {}
        for _, vendor in ipairs(faireVendors) do
            for _, reward in ipairs(vendor[3]) do
                local item, needed = reward[1], reward[2]
                local tier = faireTiers[reward[3]]
                local low = characterLevel > 0 and characterLevel < tier[1]
                local locked = tier[3] and reputation and reputation >= tier[3]
                local held = inputs[item].held
                local comparison = fairePriceComparison(item, needed, tier[2], inputs, true)
                local npc = faireVendorName(vendor)
                local detail = L.currencyTurnIn:format(npc, held, needed, tier[1])
                local ready = not low and not locked and held >= needed
                if locked then detail = detail .. " · " .. L.currencyRepLimit end
                if ready then detail = detail .. " · " .. L.currencyCanTurnIn end
                if comparison.stock then
                    detail = detail .. "\n" .. L.currencyFaireScannedStock:format(comparison.stock)
                    local shortage = needed - held - comparison.stock
                    if shortage > 0 then detail = detail .. " · " .. L.currencyFaireBundleShort:format(shortage) end
                end
                if comparison.craft then
                    detail = detail .. "\n" .. L.currencyFaireCraftBundle:format(comparison.craft.yield, comparison.craft.casts)
                end
                rows[#rows + 1] = {
                    id = item, title = itemName(item), detail = detail, gain = L.currencyTickets:format(tier[2]),
                    price = comparison.text, priceWide = true, cost = comparison.cost,
                    ready = ready, low = low or locked == true, npc = npc,
                }
            end
        end
        table.sort(rows, function(a, b)
            if a.low ~= b.low then return not a.low end
            if a.ready ~= b.ready then return a.ready end
            if a.cost ~= b.cost then return a.cost < b.cost end
            return a.id < b.id
        end)
        local faction = read(UnitFactionGroup, "player")
        local quest = faireIntroQuests[faction]
        local quests = C_QuestLog
        local bonus = L.currencyFaireIntro
        if quest and read(quests and quests.IsQuestFlaggedCompleted, quest) then
            bonus = L.currencyFaireIntroDone
        elseif quest and read(quests and quests.IsOnQuest, quest) then
            bonus = L.currencyFaireIntroActive
        end
        local note = L.currencyFairePriceNote .. "\n" .. L.currencyFaireEarnCostBasis
        if snapshot and date then note = note .. "\n" .. L.currencyFairePlanAge:format(date("%m-%d %H:%M", snapshot.time)) end
        if scanNotice then note = note .. "\n" .. scanNotice end
        return {
            have = have, rows = rows, bonus = bonus,
            guide = {
                {L.currencyFaireCheck, L.currencyFaire1},
                {L.currencyFaireTickets, L.currencyFaire2},
                {L.currencyFaireRedeem, L.currencyFaire3},
            },
            place = L.currencyFaireVenue, heading = L.currencyFaireRoutes, note = note,
        }
    end

    faireMarketInputs = function(reputation, level, snapshot)
        local offers, inputs, signature = {}, {}, {}
        local leveling = ns.Leveling
        local status = ns.RecipeStatus
        local ranks = status.currentRanks()
        local record = status.myRecord()
        local saved = record and record.profs or {}
        local learned = {}
        for skillLine, skill in pairs(saved) do
            if ranks[skillLine] or not next(ranks) then
                for spell in pairs(skill.spells or {}) do learned[spell] = true end
            end
        end
        local function known(recipe)
            local spell = recipe[R_SPELL]
            if ns.IsOtherFaction and ns.IsOtherFaction(recipe) then return false end
            if learned[spell] or read(IsPlayerSpell, spell) == true then return true end
            local api = C_TradeSkillUI
            if api and (read(api.IsTradeSkillLinked) or read(api.IsTradeSkillGuild) or read(api.IsNPCCrafting)) then return false end
            local info = read(api and api.GetRecipeInfo, spell)
            local active = type(info) == "table" and info.learned
            return not (issecretvalue and issecretvalue(active)) and active == true
        end

        local function add(id, depth)
            local input = inputs[id]
            if not input then
                local vendor
                if not (ns.VendorLimited and ns.VendorLimited[id]) then vendor = leveling.Prices.Vendor(id) end
                input = { held = count(id), listings = snapshot and snapshot.items[id], vendor = vendor, depth = -1 }
                inputs[id] = input
            end
            if depth <= input.depth then return end
            input.depth = depth
            if depth == 0 then return end
            input.recipes = {}
            for _, recipe in ipairs(leveling.CraftCost.Recipes(id) or {}) do
                local required, materials = {}, {}
                for _, material in ipairs(recipe[R_REAG]) do
                    local reagent, quantity = material[1], material[2]
                    if not required[reagent] then materials[#materials + 1] = { reagent, 0 } end
                    required[reagent] = (required[reagent] or 0) + quantity
                    add(reagent, depth - 1)
                end
                for _, material in ipairs(materials) do material[2] = required[material[1]] end
                input.recipes[#input.recipes + 1] = { recipe = recipe, yield = math.max(1, recipe[R_QTY] or 1),
                    materials = materials, learned = known(recipe) }
            end
        end
        for _, vendor in ipairs(faireVendors) do
            for _, material in ipairs(vendor[3]) do
                local id, size, index = unpack(material)
                local tier = faireTiers[index]
                if level >= tier[1] and (not tier[3] or reputation < tier[3]) then
                    add(id, darkmoonPlan.CraftDepth)
                    offers[index] = offers[index] or {}
                    local list = offers[index]
                    list[#list + 1] = { id = id, size = size, npc = faireVendorName(vendor) }
                end
            end
        end
        local ids = {}
        for id in pairs(inputs) do ids[#ids + 1] = id end
        table.sort(ids)
        local unpriced = 0
        for _, id in ipairs(ids) do
            local input = inputs[id]
            signature[#signature + 1] = ("%d,%d,%s"):format(id, input.held, tostring(input.vendor))
            for _, recipe in ipairs(input.recipes or {}) do
                signature[#signature + 1] = tostring(recipe.recipe[R_SPELL]) .. (recipe.learned and "+" or "-")
            end
            if not input.listings then unpriced = unpriced + 1 end
        end
        return offers, inputs, ids, table.concat(signature, "|"), unpriced
    end

    local function marketMoney(copper)
        return ns.Leveling.Money(copper, false, true)
    end

    local function cachedMarketPrice(id)
        local unit, _, stock = price(id)
        return unit, stock
    end

    local function usesEstimatedPrices(quote)
        for _, purchase in ipairs(quote.purchases or {}) do
            if purchase.band.estimated then return true end
        end
        for _, craft in ipairs(quote.crafts or {}) do
            for _, reagent in ipairs(craft.reagents) do
                if usesEstimatedPrices(reagent) then return true end
            end
        end
        return false
    end

    fairePriceComparison = function(item, quantity, tickets, inputs, estimateBuy, checkpoint)
        local input = inputs[item]
        local bought, stock, buyText, craftText
        if input.listings then
            bought, stock = darkmoonPlan.BuyoutCost(input.listings, quantity)
            buyText = bought and marketMoney(bought / tickets) or L.currencyFaireBuyoutShort
        elseif estimateBuy then
            local unit
            unit, stock = cachedMarketPrice(item)
            if unit and (not stock or stock >= quantity) then
                bought = unit * quantity
                buyText = L.currencyFairePriceEstimate:format(marketMoney(bought / tickets))
            elseif stock and stock < quantity then
                buyText = L.currencyFaireBuyoutShort
            end
        end

        local craftCost, craft
        if input.recipes and #input.recipes > 0 then
            local quote = darkmoonPlan.CraftQuote(item, quantity, inputs, cachedMarketPrice, checkpoint)
            if quote then
                craftCost = quote.cost
                craft = #quote.crafts == 1 and quote.crafts[1] or nil
                craftText = marketMoney(craftCost / tickets)
                if usesEstimatedPrices(quote) then craftText = L.currencyFairePriceEstimate:format(craftText) end
            end
            craftText = craftText or L.currencyFaireMaterialsShort
        end
        local text = L.currencyFaireBuyPerTicket:format(buyText or L.currencyNoPrice)
        if craftText then text = L.currencyFaireCraftPerTicket:format(craftText) .. "\n" .. text end
        return { text = text,
            cost = math.min(bought or math.huge, craftCost or math.huge) / tickets, stock = stock, craft = craft }
    end

    local function startMarketPlan(reputation, level, have, offers, inputs, cache)
        local profiler = type(debugprofilestop) == "function" and debugprofilestop
        local started
        local function checkpoint()
            if profiler and profiler() - started > 3 then coroutine.yield() end
        end
        local run = coroutine.create(function()
            local plan = darkmoonPlan.SolveMarket(reputation, level, darkmoonPlan.Goal - have, offers, inputs, checkpoint)
            if plan then
                for _, step in ipairs(plan.steps) do
                    step.priceComparison = fairePriceComparison(step.offer.id, step.total, step.gain,
                        inputs, false, checkpoint).text
                end
            end
            return plan
        end)
        local function advance()
            if marketPlan ~= cache then return end
            started = profiler and profiler() or 0
            local ok, result = coroutine.resume(run)
            if not ok then
                cache.done, cache.failed = true, true
                error(result)
            elseif coroutine.status(run) == "dead" then
                cache.plan, cache.done = result, true
                if Panel.IsShown() then Panel.Refresh() end
            else
                C_Timer.After(0, advance)
            end
        end
        C_Timer.After(0, advance)
    end

    local function getPlanShopping(step)
        local shopping, crafts = {}, {}
        local function collect(quote)
            for _, purchase in ipairs(quote.purchases or {}) do
                local band = purchase.band
                local item = shopping[band.id] or { held = 0, auction = 0, vendor = 0, prices = {}, cost = 0 }
                shopping[band.id] = item
                local quantity = purchase.amount
                item[band.kind] = item[band.kind] + quantity
                item.cost = item.cost + quantity * band.price
                if band.kind == "auction" then item.prices[band.price] = (item.prices[band.price] or 0) + quantity end
            end
            for _, craft in ipairs(quote.crafts or {}) do
                for _, material in ipairs(craft.reagents) do collect(material) end
                crafts[#crafts + 1] = craft
            end
        end
        collect(step.quote)
        local detail, bundles, ids = {}, {}, {}
        for id in pairs(shopping) do ids[#ids + 1] = id end
        table.sort(ids)
        for _, id in ipairs(ids) do
            local order = shopping[id]
            local name = itemName(id)
            local actions = {}
            if order.auction > 0 then actions[#actions + 1] = L.currencyFaireAuctionBuy:format(order.auction) end
            if order.vendor > 0 then actions[#actions + 1] = L.currencyFaireVendorBuy:format(order.vendor) end
            if order.held > 0 then actions[#actions + 1] = L.currencyFaireUseHeld:format(order.held) end
            local line = name .. " · " .. table.concat(actions, " · ")
            if order.cost > 0 then line = line .. " · " .. marketMoney(order.cost) end
            detail[#detail + 1] = line
            bundles[#bundles + 1] = line
            local bands = {}
            for unit in pairs(order.prices) do bands[#bands + 1] = unit end
            table.sort(bands)
            for _, unit in ipairs(bands) do
                bundles[#bundles + 1] = L.currencyFairePriceBand:format(marketMoney(unit), order.prices[unit])
            end
        end
        for _, craft in ipairs(crafts) do
            detail[#detail + 1] = L.currencyFaireCraftAction:format(itemName(craft.recipe[R_ITEM]),
                craft.casts, craft.casts * craft.yield)
        end
        return table.concat(detail, "\n"), bundles, #crafts == 0 and step.cost == 0
    end

    local function fairePurchasePlan(have)
        local goal = darkmoonPlan.Goal
        local reputation, standing = faireReputation()
        local level = playerLevel()
        local guide = { have = have, need = goal, rows = {}, heading = L.currencyFairePlanSteps,
            columns = L.currencyFairePlanColumns, place = L.currencyFairePlanRep:format(standing or L.currencyUnknown),
            note = L.currencyFairePlanNote .. "\n" .. L.currencyFairePlanCostBasis }
        if have and have >= goal then
            guide.ready = L.currencyFaireGoalMet:format(goal)
            return guide
        end
        if have == nil or reputation == nil or level <= 0 then
            guide.bonus = L.currencyFairePlanWaiting
            return guide
        end

        local auctions = ns.DarkmoonAuctions
        local snapshot = auctions.GetSnapshot()
        local offers, inputs, _, signature, unpriced = faireMarketInputs(reputation, level, snapshot)

        local limits = {}
        for index, tier in ipairs(faireTiers) do
            if tier[3] and level >= tier[1] then
                limits[#limits + 1] = L.currencyFairePlanLimit:format(index, darkmoonPlan.TurnsLeft(reputation, tier[3]))
            end
        end
        if #limits > 0 then
            guide.place = guide.place .. "\n" .. L.currencyFairePlanLimitTitle .. " " .. table.concat(limits, " · ")
        end
        if snapshot and date then
            guide.note = guide.note .. "\n" .. L.currencyFairePlanAge:format(date("%m-%d %H:%M", snapshot.time))
        end
        if unpriced > 0 then guide.note = guide.note .. "\n" .. L.currencyFairePlanUnpriced:format(unpriced) end
        if scanNotice then guide.note = guide.note .. "\n" .. scanNotice end
        local cachedStamp = ns.Leveling.Prices.Status()
        local key = ("%d:%d:%d:%s:%s:%s"):format(reputation, level, have, tostring(L.currencyFairePlanTab),
            tostring(cachedStamp), signature)
        if not marketPlan or marketPlan.key ~= key or marketPlan.snapshot ~= snapshot then
            marketPlan = { key = key, snapshot = snapshot }
            startMarketPlan(reputation, level, have, offers, inputs, marketPlan)
        end
        if not marketPlan.done then guide.bonus = L.currencyFaireOptimizing; return guide end
        local plan = marketPlan.plan
        if not plan then
            guide.bonus = marketPlan.failed and L.currencyFairePlanFailed or L.currencyFaireStockUnavailable
            return guide
        end

        guide.ready = L.currencyFairePlanTotal:format(have + plan.gain, marketMoney(plan.cost))
        for index, step in ipairs(plan.steps) do
            local offer = step.offer
            local shopping, bands, ready = getPlanShopping(step)
            local detail = L.currencyFairePlanStep:format(step.tier, offer.npc, offer.size, step.turns, step.total)
                .. "\n" .. L.currencyFaireStepCost:format(marketMoney(step.cost)) .. "\n" .. shopping
            guide.rows[index] = { id = offer.id, title = ("%d. %s"):format(index, itemName(offer.id)),
                detail = detail, gain = L.currencyTickets:format(step.gain), price = step.priceComparison, priceWide = true,
                npc = offer.npc, bundles = bands, ready = ready }
        end
        return guide
    end

    local function faireRewards(have)
        local rows = {}
        local level = playerLevel()
        for _, reward in ipairs(faireCatalog.rewards) do
            local low = level > 0 and level < reward.level
            local detail = L.currencyTurnInLevel:format(reward.level)
            if reward.equip then detail = detail .. " · " .. L.currencyEquipLevel:format(reward.equip) end
            if reward.profession then detail = detail .. " · " .. skillText(reward.profession, reward.skill) end
            if reward.note then detail = detail .. " · " .. L[reward.note] end
            rows[#rows + 1] = { id = reward.id, title = itemName(reward.id), detail = detail,
                gain = L.currencyTickets:format(reward.cost), price = balanceText(have, reward.cost, low),
                low = low, npc = L.currencyFaireGelvas, faireGoal = reward.cost == darkmoonPlan.Goal,
                category = reward.category }
        end
        return { have = have, rows = rows, place = L.currencyFaire3, heading = L.currencyRewardsTab,
            columns = L.currencySpendColumn }
    end

    local function faireDecks(have)
        local rows = {}
        for _, deckData in ipairs(faireCatalog.decks) do
            local held, cards = 0, {}
            for index = 1, 8 do
                local item = index == 1 and deckData.ace or (deckData.two + index - 2)
                local owned = count(item) > 0
                held = held + (owned and 1 or 0)
                cards[#cards + 1] = (owned and "|cff7ddc8a✓|r " or "– ") .. itemName(item)
            end
            local assembled = count(deckData.deck) > 0 or count(deckData.alternate) > 0
            local detail = itemName(deckData.deck) .. "\n" .. L.currencyFaireAce:format(L[deckData.source])
            rows[#rows + 1] = { id = deckData.id, title = itemName(deckData.id), detail = detail,
                gain = L.currencyCardCount:format(held), ready = assembled or held == 8,
                price = assembled and L.currencyDeckHeld or (held == 8 and L.currencyDeckReady or nil),
                bundles = cards, npc = L.currencyFaireProfessor }
        end
        return { have = have, rows = rows, place = L.currencyFairePaleo, bonus = L.currencyFaireDeckSteps,
            heading = L.currencyDecksTab, note = L.currencyFaireDeckDrops, columns = L.currencyDeckProgress }
    end

    local function faireVendors(have)
        local rows = {}
        for _, vendor in ipairs(faireCatalog.vendors) do
            for _, item in ipairs(vendor.items) do
                local name = L[vendor.name]
                local detail = item[4] and (name .. " · " .. L.currencyLimitedStock) or name
                rows[#rows + 1] = { id = item[1], title = itemName(item[1]), detail = detail, npc = name,
                    gain = favorMoney(item[2]), price = L.currencyShopStack:format(item[3] or 1) }
            end
        end
        rows[#rows + 1] = { id = 19450, title = itemName(19450), detail = L.currencyFaireJubling,
            gain = L.currencyQuestReward, npc = L.currencyFaireMorja }
        return { have = have, rows = rows, place = L.currencyFaireVenue, heading = L.currencyVendorsTab,
            columns = L.currencyShopColumn }
    end

    local function favorStanding(side)
        local faction = favorCatalog.factions[side]
        local data = faction and read(C_Reputation and C_Reputation.GetFactionDataByID, faction)
        local reaction = type(data) == "table" and number(data.reaction)
        return reaction and reaction - 1 or nil
    end

    local function favorVendorName(key, side)
        return L[key .. (side or "")] or L[key] or L.favorLabel
    end

    local function professionVendor(side, skillLine)
        local vendors = ns.IS_KO and favorCatalog.koreanVendors or favorCatalog.vendors
        return vendors[side] and vendors[side][skillLine]
    end

    local function favorRewardRows(have, side)
        local rows, level, standing = {}, playerLevel(), favorStanding(side)
        for _, reward in ipairs(favorCatalog.rewards) do
            local id = type(reward.id) == "table" and reward.id[side] or reward.id
            if type(id) == "number" then
                local npc = favorVendorName(reward.vendor, side)
                local low = (standing and standing < reward.rep)
                    or (reward.level and level > 0 and level < reward.level)
                local detail = table.concat({
                    npc, L.currencyRepRequired:format(RecipeBrowserWindow.standingName(reward.rep)),
                }, " · ")
                if reward.note then detail = detail .. " · " .. L[reward.note] end
                rows[#rows + 1] = { id = id, title = itemName(id), detail = detail,
                    gain = L.favorAmount:format(reward.cost), price = balanceText(have, reward.cost, low),
                    low = low == true, favorCost = reward.cost, npc = npc, category = reward.category }
            end
        end
        for _, entry in ipairs(favorCatalog.certifications) do
            local npc = professionVendor(side, entry[1])
            local detail = skillText(entry[1], 300) .. " · " .. L.currencyAccountTitle
            if npc then detail = npc .. " · " .. detail end
            rows[#rows + 1] = { id = entry[2], title = itemName(entry[2]), detail = detail,
                gain = L.favorAmount:format(1000), price = balanceText(have, 1000),
                favorCost = 1000, npc = npc, category = "currencyFavorCertification" }
        end
        return rows
    end

    local function favorRecipeRows(have, side, skillLine)
        local rows, standing = {}, favorStanding(side)
        local professionData = ns.Data and ns.Data[skillLine]
        for _, recipe in ipairs(professionData and professionData.recipes or {}) do
            local metadata = favorCatalog.recipeItems[recipe[R_SPELL]]
            local source = resolveRecipeSrc(recipe)
            local cost = ns.Favor.RecipeCost(recipe, source)
            if cost and not hasOtherFaction(recipe) then
                local rank = metadata and metadata[2]
                local low = rank and standing and standing < rank
                local npc = professionVendor(side, skillLine)
                local detail = skillText(skillLine, recipe[R_ORANGE])
                if rank and rank > 0 then
                    detail = detail .. " · " .. L.currencyRepRequired:format(RecipeBrowserWindow.standingName(rank))
                end
                if source and source ~= "" then
                    detail = detail .. "\n" .. source:gsub(" · 상인의 호의%s*%d+", ""):gsub(" · Merchant's Favor%s*%d+", "")
                elseif npc then
                    detail = detail .. "\n" .. npc
                end
                local book = recipe[ns.R_BOOK] or (metadata and metadata[1])
                rows[#rows + 1] = { id = book and book > 0 and book or recipe[R_ITEM], spell = recipe[R_SPELL],
                    title = book and book > 0 and itemName(book) or resolveRecipeName(recipe), detail = detail,
                    gain = L.favorAmount:format(cost), price = balanceText(have, cost, low),
                    low = low == true, favorCost = cost, recipe = recipe, npc = npc, icon = resolveRecipeIcon(recipe) }
            end
        end
        return rows
    end

    local function undermineGuide(section)
        local data = catalog.undermine
        local info = read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, data.currency)
        local have = type(info) == "table" and number(info.quantity) or nil
        local cap = type(info) == "table" and number(info.maxQuantity) or nil
        local guide = { have = have, cap = cap and cap > 0 and cap or data.cap, rows = {},
            place = L.currencyUnderminePlace, heading = L.currencyRewardsTab, columns = L.currencySpendColumn }
        if section == "rewards" then
            local level = playerLevel()
            for _, group in ipairs(data.rewards) do
                local detail = group.level and L.currencyEquipLevel:format(group.level)
                    or (group.profession and skillText(group.profession, group.skill))
                if group.note then detail = detail and (detail .. " · " .. L[group.note]) or L[group.note] end
                local low = group.level and level > 0 and level < group.level
                for _, id in ipairs(group.items) do
                    guide.rows[#guide.rows + 1] = { id = id, title = itemName(id), detail = detail,
                        gain = L.currencyUndermineAmount:format(group.cost), price = balanceText(have, group.cost, low),
                        low = low == true, npc = L.currencyUndermineNPC, category = group.category }
                end
            end
            return guide
        end

        local quests = C_QuestLog
        local intro = read(quests and quests.IsQuestFlaggedCompleted, data.intro)
        guide.guide = {
            {L.currencyUndermineBosses, L.currencyUndermineBossLoot},
            {L.currencyUndermineIntro, intro and L.currencyUndermineIntroDone or L.currencyUndermineIntroText},
        }
        guide.heading = L.currencyUndermineWeekly
        guide.columns = nil
        guide.note = L.currencyUndermineWeeklyNote
        for _, quest in ipairs(data.weekly) do
            local active = read(quests and quests.IsOnQuest, quest.id)
            guide.rows[#guide.rows + 1] = { id = data.satchel, title = L[quest.label],
                detail = L[quest.bosses], gain = active and L.currencyUndermineActive or nil,
                ready = active == true, npc = L.currencyUndermineNPC }
        end
        return guide
    end

    function Panel.Data(kind, need, section, skillLine)
        if kind == "darkmoon" then
            local info = read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, ticket)
            local have = type(info) == "table" and number(info.quantity) or nil
            if section == "plan" then return fairePurchasePlan(have) end
            if section == "rewards" then return faireRewards(have) end
            if section == "decks" then return faireDecks(have) end
            if section == "vendors" then return faireVendors(have) end
            return darkmoonGuide(have)
        end
        if kind == "undermine" then return undermineGuide(section) end
        if not ns.Favor then return end
        if section == "rewards" or section == "recipes" then
            local have = ns.Favor.Have()
            local side = resolvePlayerFaction()
            local rows = section == "recipes" and favorRecipeRows(have, side, skillLine or profession)
                or favorRewardRows(have, side)
            local _, location = intakeText()
            return { have = have, rows = rows, place = location, heading = L[sectionLabels[section]],
                columns = L.currencySpendColumn, note = L.currencyFavorPlanTip }
        end
        return favorGuide(need)
    end

    local function label(parent, template, x, y, width)
        local text = parent:CreateFontString(nil, "OVERLAY", template)
        text:SetPoint("TOPLEFT", x, y)
        text:SetWidth(width)
        text:SetJustifyH("LEFT")
        text:SetJustifyV("TOP")
        text:SetWordWrap(true)
        return text
    end

    local function deck(parent, background, name)
        local card = CreateFrame("Frame", name, parent, "BackdropTemplate")
        ns.UIKit:ApplyBackdrop(card, 1, 1)
        card:SetBackdropColor(unpack(background or Theme.bgSub))
        card:SetBackdropBorderColor(unpack(Theme.border))
        if ns.Skin then if name then ns.Skin.Window(card) else ns.Skin.Card(card) end end
        return card
    end

    local function makeRoute(parent)
        local row = deck(parent, {.105, .145, .18, 1})
        row:SetWidth(CONTENT)
        row.marker = row:CreateTexture(nil, "ARTWORK")
        row.marker:SetPoint("TOPLEFT", 1, -1)
        row.marker:SetPoint("BOTTOMLEFT", 1, 1)
        row.marker:SetWidth(3)
        local icon = CreateFrame("Button", nil, row)
        icon:SetSize(31, 31)
        icon:SetPoint("TOPLEFT", 11, -9)
        icon.texture = icon:CreateTexture(nil, "ARTWORK")
        icon.texture:SetAllPoints()
        icon.texture:SetTexCoord(.08, .92, .08, .92)
        icon:SetScript("OnEnter", function(self)
            if not (row.entry and GameTooltip) then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local entry = row.entry
            if entry.id and entry.id > 0 and GameTooltip.SetItemByID then
                GameTooltip:SetItemByID(entry.id)
            elseif entry.spell and GameTooltip.SetSpellByID then
                GameTooltip:SetSpellByID(entry.spell)
            else
                GameTooltip:SetText(entry.title)
            end
            for _, bundle in ipairs(row.entry.bundles or {}) do GameTooltip:AddLine(bundle, 1, 1, 1, true) end
            if entry.favorCost then GameTooltip:AddLine(L.currencyUseFavorGoal, .46, .87, .60, true) end
            if entry.faireGoal then GameTooltip:AddLine(L.currencyFairePlanOpen, .46, .87, .60, true) end
            GameTooltip:Show()
        end)
        icon:SetScript("OnLeave", GameTooltip_Hide)
        icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        icon:SetScript("OnClick", function(_, button)
            local entry = row.entry
            if not entry then return end
            if button == "RightButton" then
                if entry.recipe and resolveRecipeSrc(entry.recipe) ~= "" then
                    RecipeBrowserWindow.findRecipeOnMap(entry.recipe)
                elseif entry.npc then
                    RecipeBrowserWindow.launchInMapFinder("N " .. entry.npc)
                end
            elseif entry.favorCost or entry.faireGoal then
                if entry.favorCost then
                    target = entry.favorCost
                    page.favor = "earn"
                else
                    page.darkmoon = "plan"
                end
                frame.scroll:SetVerticalScroll(0)
                GameTooltip_Hide()
                Panel.Refresh()
            end
        end)
        row.icon = icon
        row.title = label(row, "GameFontNormal", 52, -9, CONTENT - 224)
        row.detail = label(row, "GameFontHighlightSmall", 52, -27, CONTENT - 224)
        row.gain = label(row, "GameFontNormalSmall", CONTENT - 165, -9, 152)
        row.gain:SetJustifyH("RIGHT")
        row.price = label(row, "GameFontHighlightSmall", CONTENT - 165, -27, 152)
        row.price:SetJustifyH("RIGHT")
        return row
    end

    local function renderRoute(row, entry, offset)
        row.entry = entry
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -offset)
        local texture = entry.id and entry.id > 0 and ns.ItemIcon and ns.ItemIcon(entry.id)
        row.icon.texture:SetTexture(texture or entry.icon or 134400)
        row.marker:SetColorTexture(.36, .72, .49, 1)
        row.marker:SetShown(entry.ready == true)
        row.icon.texture:SetDesaturated(entry.low == true)
        local priceWidth = entry.priceWide and 204 or 152
        local detailWidth = CONTENT - priceWidth - 72
        row.title:SetWidth(detailWidth)
        row.detail:SetWidth(detailWidth)
        row.title:SetText(entry.title)
        row.title:SetTextColor(unpack(entry.low and Theme.muted or Theme.text))
        row.detail:ClearAllPoints()
        row.detail:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -4)
        row.detail:SetText(entry.detail)
        row.detail:SetTextColor(unpack(entry.ready and { .46, .87, .60 } or Theme.muted))
        row.gain:SetText(entry.gain)
        row.gain:SetTextColor(unpack(entry.low and Theme.muted or Theme.accent))
        row.price:ClearAllPoints()
        row.price:SetPoint("TOPRIGHT", row.gain, "BOTTOMRIGHT", 0, -4)
        row.price:SetWidth(priceWidth)
        row.price:SetText(entry.price)
        local height = math.max(49, 23 + math.max(row.title:GetStringHeight() + row.detail:GetStringHeight(),
            row.gain:GetStringHeight() + row.price:GetStringHeight()))
        row:SetHeight(height)
        row:Show()
        return height + 5
    end

    function Panel.IsShown()
        return frame and frame:IsShown() or false
    end

    local function styleButton(button, active)
        button.normalStyle()
        if ns.Skin then ns.Skin.Select(button, active) end
        if active then
            button:SetBackdropColor(.24, .18, .105, 1)
            button:SetBackdropBorderColor(.75, .51, .27, 1)
        end
    end

    function Panel.Refresh()
        if not Panel.IsShown() then return end
        local section = page[selected]
        local guide = Panel.Data(selected, section == "earn" and target or nil, section, profession)
        if not guide then return end
        frame.header:SetText(L.currencyTab)
        frame.buttons.favor:SetText(L.favorLabel)
        frame.buttons.darkmoon:SetText(L.currencyDarkmoon)
        frame.buttons.undermine:SetText(L.currencyUndermine)
        for key, button in pairs(frame.buttons) do
            styleButton(button, key == selected)
        end
        local visibleIndex = 0
        for _, key in ipairs(sectionKeys) do
            local button = frame.sections[key]
            local visible = enabledSections[selected][key] == true
            button:SetShown(visible)
            if visible then
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", LEFT + visibleIndex * 130, -122)
                button:SetText(L[sectionLabels[key]])
                styleButton(button, key == section)
                visibleIndex = visibleIndex + 1
            end
        end
        local showProfessions = section == "recipes"
        frame.professions:SetShown(showProfessions)
        if showProfessions then
            for skillLine, button in pairs(frame.professions.buttons) do
                button:SetText(resolveProfName(PROF_BY_ID[skillLine]))
                styleButton(button, skillLine == profession)
            end
        end
        frame.scroll:SetPoint("TOPLEFT", LEFT, showProfessions and -185 or -153)
        local have = guide.have == nil and L.currencyUnknown or tostring(guide.have)
        local wallet = L.currencyWallet:format(have)
        if guide.cap then wallet = wallet .. " / " .. guide.cap end
        if guide.need then wallet = wallet .. "   ·   " .. L.currencyTarget:format(guide.need) end
        if guide.need and guide.have then
            wallet = wallet .. "   ·   " .. (guide.have >= guide.need and L.favorEnough
                or L.currencyShort:format(guide.need - guide.have))
        end
        frame.wallet:SetText(wallet)
        frame.map:SetText(selected == "undermine" and L.currencyUndermineMap or L.currencyTurnInMap)
        frame.map:SetShown(selected ~= "darkmoon" and guide.place ~= nil)
        local scanDone, scanTotal = ns.DarkmoonAuctions.GetProgress()
        frame.scan:SetText(scanDone and L.currencyFaireScanProgress:format(scanDone, scanTotal) or L.currencyFaireScan)
        frame.scan:SetEnabled(not scanDone)
        frame.scan:SetShown(selected == "darkmoon" and (section == "earn"
            or (section == "plan" and guide.have ~= nil and guide.have < darkmoonPlan.Goal)))
        local steps = {}
        if guide.place then steps[#steps + 1] = "|cffffcc80" .. guide.place .. "|r" end
        for index, step in ipairs(guide.guide or {}) do
            steps[#steps + 1] = ("|cfff5dbad%d. %s|r  %s"):format(index, step[1], step[2])
        end
        if guide.bonus then steps[#steps + 1] = "|cffb0cfe3" .. guide.bonus .. "|r" end
        if guide.ready then steps[#steps + 1] = "|cff7ddc8a" .. guide.ready .. "|r" end
        frame.steps:SetText(table.concat(steps, "\n"))
        local summaryHeight = frame.steps:GetStringHeight() + 22
        frame.summary:SetHeight(summaryHeight)
        local y = summaryHeight + 15
        frame.heading:ClearAllPoints()
        frame.heading:SetPoint("TOPLEFT", 1, -y)
        frame.heading:SetText(guide.heading)
        frame.columns:SetText(guide.columns or (selected ~= "undermine" and L.currencyGainCost or nil))
        frame.note:SetText(guide.note)
        y = y + frame.heading:GetStringHeight() + 4 + frame.note:GetStringHeight() + 11
        local currentCategory, categoryCount = nil, 0
        for index, entry in ipairs(guide.rows) do
            if entry.category and entry.category ~= currentCategory then
                currentCategory = entry.category
                categoryCount = categoryCount + 1
                local heading = frame.categoryHeadings[categoryCount]
                if not heading then
                    heading = label(frame.child, "GameFontNormal", 8, 0, CONTENT - 16)
                    heading:SetTextColor(unpack(Theme.accent))
                    frame.categoryHeadings[categoryCount] = heading
                end
                heading:ClearAllPoints()
                heading:SetPoint("TOPLEFT", 8, -(y + 4))
                heading:SetText(L[currentCategory])
                heading:Show()
                y = y + heading:GetStringHeight() + 11
            end
            local row = frame.rows[index]
            if not row then row = makeRoute(frame.child); frame.rows[index] = row end
            y = y + renderRoute(row, entry, y)
        end
        for index = #guide.rows + 1, #frame.rows do frame.rows[index]:Hide() end
        for index = categoryCount + 1, #frame.categoryHeadings do frame.categoryHeadings[index]:Hide() end
        frame.child:SetHeight(math.max(1, y))
    end

    local pending
    local function refreshSoon()
        if pending or not Panel.IsShown() then return end
        if not (C_Timer and C_Timer.After) then Panel.Refresh(); return end
        pending = true
        C_Timer.After(.15, function() pending = nil; Panel.Refresh() end)
    end

    local function build()
        local f = deck(UIParent, { .064, .086, .11, 1 }, "BayzUIProfessionCurrency")
        if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = f:GetName() end
        frame = f
        f:SetSize(WIDTH, HEIGHT)
        f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:Hide()
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() Panel.Hide() end)
        f.header = label(f, "GameFontNormalLarge", LEFT, -13, WIDTH - 62)
        local balance = deck(f, {.10, .14, .17, 1})
        balance:SetPoint("TOPLEFT", LEFT, -75)
        balance:SetSize(CONTENT, 39)
        f.wallet = label(balance, "GameFontNormalLarge", 12, -10, CONTENT - 138)
        f.wallet:SetTextColor(.97, .90, .76)
        f.map = RecipeBrowserWindow.createRecipeFlatButton(balance, 108, 25, false, function()
            if selected == "undermine" then
                if not RecipeBrowserWindow.launchInMapFinder("N " .. L.currencyUndermineNPC) then
                    print(L.currencyUnderminePlace)
                end
            else
                RecipeBrowserWindow.findFavorIntake()
            end
        end)
        f.map:SetPoint("RIGHT", -8, 0)
        f.scan = RecipeBrowserWindow.createRecipeFlatButton(balance, 116, 25, false, function()
            local reputation, level
            if page.darkmoon == "earn" then
                reputation, level = -1, math.huge
            else
                reputation, level = faireReputation(), playerLevel()
            end
            if reputation == nil then return end
            local _, _, ids = faireMarketInputs(reputation, level)
            scanNotice = nil
            local result = ns.DarkmoonAuctions.Scan(ids, function(status)
                scanNotice = status and L["currencyFaireScan_" .. status] or nil
                Panel.Refresh()
            end)
            if result then scanNotice = L["currencyFaireScan_" .. result] end
            Panel.Refresh()
        end)
        f.scan:SetPoint("RIGHT", -8, 0)
        f.buttons = {}
        for index, key in ipairs({"favor", "darkmoon", "undermine"}) do
            local button = RecipeBrowserWindow.createRecipeFlatButton(f, 151, 29, false, function()
                selected = key
                f.scroll:SetVerticalScroll(0)
                Panel.Refresh()
            end)
            button:SetPoint("TOPLEFT", LEFT + (index - 1) * 159, -39)
            f.buttons[key] = button
        end

        f.sections = {}
        for _, key in ipairs(sectionKeys) do
            f.sections[key] = RecipeBrowserWindow.createRecipeFlatButton(f, 125, 24, false, function()
                page[selected] = key
                f.scroll:SetVerticalScroll(0)
                Panel.Refresh()
            end)
        end
        f.professions = CreateFrame("Frame", nil, f)
        f.professions:SetPoint("TOPLEFT", LEFT, -153)
        f.professions:SetSize(CONTENT, 25)
        f.professions.buttons = {}
        local buttonWidth = math.floor((CONTENT - 6 * 4) / #favorCatalog.professions)
        for index, skillLine in ipairs(favorCatalog.professions) do
            local button = RecipeBrowserWindow.createRecipeFlatButton(f.professions, buttonWidth, 23, false, function()
                profession = skillLine
                f.scroll:SetVerticalScroll(0)
                Panel.Refresh()
            end)
            button:SetPoint("TOPLEFT", (index - 1) * (buttonWidth + 4), 0)
            f.professions.buttons[skillLine] = button
        end

        local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", LEFT, -153)
        scroll:SetPoint("BOTTOMRIGHT", -30, 14)
        local child = CreateFrame("Frame", nil, scroll)
        child:SetSize(CONTENT, 1)
        scroll:SetScrollChild(child)
        f.scroll, f.child, f.rows = scroll, child, {}
        f.categoryHeadings = {}
        f.summary = deck(child, {.09, .115, .145, 1})
        f.summary:SetPoint("TOPLEFT", 0, 0)
        f.summary:SetSize(CONTENT, 1)
        f.steps = label(f.summary, "GameFontHighlight", 11, -11, CONTENT - 22)
        f.steps:SetSpacing(5)
        f.heading = label(child, "GameFontNormal", 1, -60, CONTENT - 172)
        f.columns = label(child, "GameFontHighlightSmall", CONTENT - 165, -60, 152)
        f.columns:ClearAllPoints()
        f.columns:SetPoint("TOPRIGHT", f.heading, "TOPLEFT", CONTENT - 14, -1)
        f.columns:SetJustifyH("RIGHT")
        f.columns:SetTextColor(unpack(Theme.muted))
        f.note = label(child, "GameFontHighlightSmall", 1, -84, CONTENT - 4)
        f.note:ClearAllPoints()
        f.note:SetPoint("TOPLEFT", f.heading, "BOTTOMLEFT", 0, -4)
        f.note:SetTextColor(unpack(Theme.muted))

        if ns.Favor and ns.Favor.OnChanged then ns.Favor.OnChanged(refreshSoon) end
        local prices = ns.Leveling and ns.Leveling.Prices
        if prices and prices.OnChanged then prices.OnChanged(refreshSoon) end
        for _, event in ipairs({"BAG_UPDATE_DELAYED", "CURRENCY_DISPLAY_UPDATE", "UPDATE_FACTION", "PLAYER_LEVEL_UP",
            "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "ITEM_DATA_LOAD_RESULT", "TRADE_SKILL_LIST_UPDATE"}) do
            pcall(f.RegisterEvent, f, event)
        end
        f:SetScript("OnEvent", refreshSoon)
        local elapsed = 0
        f:SetScript("OnUpdate", function(_, seconds)
            if selected ~= "darkmoon" or not f.scan:IsShown() then return end
            elapsed = elapsed + seconds
            if elapsed < .2 then return end
            elapsed = 0
            local done, total = ns.DarkmoonAuctions.GetProgress()
            if done then f.scan:SetText(L.currencyFaireScanProgress:format(done, total)) end
        end)
        f:SetScript("OnHide", function() if ns.UpdateTabChecks then ns.UpdateTabChecks() end end)
    end

    function Panel.Show(kind, need)
        if not frame then build() end
        selected = enabledSections[kind] and kind or "favor"
        target = selected == "favor" and number(need) or nil
        if target then page.favor = "earn" end
        local host = RecipeBrowserWindow.resolveHostFrame and RecipeBrowserWindow.resolveHostFrame()
        local browser = ns.GetBrowserMainFrame and ns.GetBrowserMainFrame()
        local anchor = browser and browser:IsShown() and browser or (host and host:IsShown() and host) or UIParent
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", anchor, "CENTER")
        local width, height = anchor:GetSize()
        frame:SetScale(width > 16 and height > 16 and math.min(1, (width - 16) / WIDTH, (height - 16) / HEIGHT) or 1)
        frame.scroll:SetVerticalScroll(0)
        frame:Show()
        if frame.Raise then frame:Raise() end
        Panel.Refresh()
        if ns.UpdateTabChecks then ns.UpdateTabChecks() end
    end

    function Panel.Hide()
        if frame then frame:Hide() end
    end

    function Panel.Toggle()
        if Panel.IsShown() then Panel.Hide() else Panel.Show(selected, nil) end
    end
end

function refreshDetail()
    local dataEntry = panelFrameEntry.detail
    local r = selectedRecipe
    if not r then dataEntry:Hide() return end
    dataEntry:Show()
    dataEntry.icon.tex:SetTexture(resolveRecipeIcon(r))
    dataEntry.name:SetText(resolveQualityHex(r[R_ITEM]) .. resolveRecipeName(r) .. "|r")
    local sourceData = containsFlag(r, F_TRAINER) and L.trainer or L.book
    if learnedMode then
        if RecipeBrowserWindow.hasLearned(r) then
            sourceData = "|cff40bf40" .. L.alreadyLearned .. "|r"
        elseif skillEntry < r[R_ORANGE] then
            sourceData = sourceData .. "  |cffff2020(" .. L.needSkill:format(r[R_ORANGE]) .. ")|r"
        end
    end
    if containsFlag(r, F_NEW) then sourceData = sourceData .. "   |cff4bc8e8" .. L.newTag .. "|r" end
    if RecipeBrowserWindow.availability(r) == "unknown" then sourceData = sourceData .. "   |cff9aa7b0" .. L.unknownSource .. "|r" end
    if containsFlag(r, F_ALLIANCE) then sourceData = sourceData .. "   |cff4a8cff" .. L.allianceOnly .. "|r"
    elseif containsFlag(r, F_HORDE) then sourceData = sourceData .. "   |cffe04040" .. L.hordeOnly .. "|r" end
    constructRecipeLookupIndex()
    local relativePoint = PROF_BY_ID[ns.ResolveRecipeProfessionKey()[r]]
    if relativePoint and ns.ResolveRecipeProfessionKey()[r] ~= currentProf then sourceData = "|cffeba86a" .. resolveProfName(relativePoint) .. "|r · " .. sourceData end
    dataEntry.source:SetText(sourceData)

    local desc = resolveRecipeDesc(r)
    if (not desc or desc == "") and r[R_ITEM] > 0 then
        local loading
        desc, loading = RecipeBrowserWindow.tooltipLines(r[R_ITEM])
        if loading or RecipeBrowserWindow.itemDataAway(r[R_ITEM]) then RecipeBrowserWindow.requestItem(r[R_ITEM]) end
        if loading then desc = "|cff8398A6" .. L.loadingInfo .. "|r" end
    end
    if not desc or desc == "" then desc = "|cffa7b9c5" .. L.hoverHint .. "|r" end
    dataEntry.desc:SetText(desc)
    RecipeBrowserWindow.paintStar(dataEntry.star.tex, RecipeBrowserWindow.isFavorite(r))

    dataEntry.skill:SetText(L.skill .. "  " .. resolveSkillText(r))

    local where = resolveRecipeSrc(r)
    local recipeItem = r[ns.R_BOOK or 20]
    if recipeItem then
        local book = resolveItemName(recipeItem) or ("#" .. recipeItem)
        local text = (where == "" and L.recipeBookUnknown or L.recipeBook):format(book)
        where = (where ~= "" and (where .. "\n") or "") .. text
    end

    local okRep, repLine = pcall(RecipeBrowserWindow.repText, r)
    if okRep and repLine then where = (where ~= "" and (where .. "\n") or "") .. repLine end

    local okSeen, seen = pcall(RecipeBrowserWindow.sharedSourceText, r)
    if okSeen and seen then where = (where ~= "" and (where .. "\n") or "") .. seen end

    local favorNeed = ns.Favor and ns.Favor.RecipeCost(r, resolveRecipeSrc(r))
    local okFavor, favorLine = false, nil
    if favorNeed then okFavor, favorLine = pcall(RecipeBrowserWindow.favorLine, favorNeed) end
    if okFavor and favorLine then where = (where ~= "" and (where .. "\n") or "") .. favorLine end

    local okProfit, profitLine = pcall(RecipeBrowserWindow.profitText, r)

    if not (okProfit and profitLine) then
        okProfit, profitLine = pcall(RecipeBrowserWindow.costText, r)
    end
    if okProfit and profitLine then where = (where ~= "" and (where .. "\n") or "") .. profitLine end
    dataEntry.favorBtn.need = favorNeed
    dataEntry.favorBtn:SetShown(favorNeed ~= nil)
    dataEntry.where:SetText(where)
    local whVal = (where ~= "") and (dataEntry.where:GetStringHeight() or 0) or 0
    dataEntry.desc:SetHeight(math.max(50, (dataEntry.descBase or 170) - whVal))
    if r[R_QTY] and r[R_QTY] > 1 then
        dataEntry.qty:SetText(L.makes:format(r[R_QTY]))
    else
        dataEntry.qty:SetText("")
    end

    for index, actionBtn in ipairs(dataEntry.reagents) do
        local rgVal = r[R_REAG][index]
        if rgVal then
            local entityID, need = rgVal[1], rgVal[2]
            actionBtn.itemID = entityID
            actionBtn.tex:SetTexture(resolveItemIcon(entityID, nil))
            local have = queryItemCountAPI(entityID, true) or 0
            local columnIndex = (have >= need) and "|cffedf4f7" or "|cff63727b"
            actionBtn.text:SetText(columnIndex .. have .. "/" .. need .. "|r  " .. resolveQualityHex(entityID) .. resolveItemName(entityID) .. "|r")
            actionBtn:Show()
        else
            actionBtn:Hide()
        end
    end
end

function RecipeBrowserWindow.presentItemTooltip(owner, itemID, spellID)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if itemID and itemID > 0 then
        GameTooltip:SetItemByID(itemID)
    elseif spellID then
        GameTooltip:SetSpellByID(spellID)
    end
    GameTooltip:Show()
end

function RecipeBrowserWindow.linkRecipe(r, itemID)
    local link
    if itemID and itemID > 0 then
        local liveFn = (C_Item and C_Item.GetItemInfo) or (type(GetItemInfo) == "function" and GetItemInfo)
        if liveFn then
            local ok, _, liveLink = pcall(liveFn, itemID)
            if ok and type(liveLink) == "string" and liveLink:find("|Hitem:", 1, true) then link = liveLink end
        end
        if not link then
            link = select(2, queryItemInfoAPI(itemID))
        end
        if type(link) == "string" and not (
            (link:find("^|c%x%x%x%x%x%x%x%x|Hitem:%d+:") or link:find("^|cn[^:|]+:|Hitem:%d+:"))
            and link:find("|h%[.-%]|h|r", 1)
        ) then
            link = nil
        end
    elseif r then
        link = (C_Spell and C_Spell.GetSpellLink and C_Spell.GetSpellLink(r[R_SPELL])) or (GetSpellLink and GetSpellLink(r[R_SPELL]))
    end
    if link then
        if ChatFrameUtil and ChatFrameUtil.InsertLink then
            ChatFrameUtil.InsertLink(link)
        elseif ChatEdit_InsertLink then
            ChatEdit_InsertLink(link)
        end
    end
end

function RecipeBrowserWindow.buildCheck(parent, label, key)
    local checkWidget = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    if ns.Skin then ns.Skin.Check(checkWidget) end
    checkWidget:SetSize(22, 22)
    local labelRegion = checkWidget.Text or checkWidget.text
    if not labelRegion then
        labelRegion = checkWidget:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        labelRegion:SetPoint("LEFT", checkWidget, "RIGHT", 0, 1)
    end
    labelRegion:SetFontObject("GameFontHighlightSmall")
    labelRegion:SetTextColor(unpack(Theme.text))
    labelRegion:SetText(L[label])
    checkWidget.label, checkWidget.labelKey, checkWidget.key = labelRegion, label, key
    checkWidget:SetScript("OnShow", function(self) self:SetChecked(ns.DB[key]) end)
    checkWidget:SetScript("OnClick", function(self)
        ns.DB[key] = self:GetChecked() and true or false
        scrollOffset = 0
        RecipeBrowserWindow.refreshActiveView()
    end)
    return checkWidget
end

function RecipeBrowserWindow.createRecipeFlatButton(parent, w, h, isAccent, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    ns.UIKit:ApplyBackdrop(b, 1, 1)
    if ns.Skin then ns.Skin.Button(b, isAccent and "gold") end
    local function applyNormalButtonLook()
        if isAccent then
            b:SetBackdropColor(0.24, 0.18, 0.12, 0.96)
            b:SetBackdropBorderColor(unpack(Theme.accent))
        else
            b:SetBackdropColor(unpack(Theme.bgSub))
            b:SetBackdropBorderColor(unpack(Theme.border))
        end
    end
    applyNormalButtonLook()
    b.normalStyle = applyNormalButtonLook
    local label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("CENTER")
    label:SetTextColor(unpack(isAccent and Theme.accent or Theme.text))
    b.label = label
    function b:SetText(txt)
        label:SetText(txt or "")
        ns.UIKit:FitFontString(label, (b:GetWidth() or w) - 8, 1)
    end
    function b:GetText() return label:GetText() end
    b:SetScript("OnEnter", function()
        b:SetBackdropColor(0.20, 0.24, 0.29, 1)
        b:SetBackdropBorderColor(unpack(Theme.accent))
    end)
    b:SetScript("OnLeave", applyNormalButtonLook)
    b:SetScript("OnMouseDown", function() label:SetPoint("CENTER", 1, -1) end)
    b:SetScript("OnMouseUp", function() label:SetPoint("CENTER", 0, 0) end)
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

function RecipeBrowserWindow.launchInMapFinder(query)
    if not query or query == "" then return false end
    if not (SlashCmdList and type(SlashCmdList.BAYZUIMAPFINDER) == "function") then return false end

    local padOn = ns.GamePad and ns.GamePad.IsActive()

    if WorldMapFrame and not WorldMapFrame:IsShown() and not padOn and C_Map and C_Map.OpenWorldMap
        and not (InCombatLockdown and InCombatLockdown()) then
        pcall(C_Map.OpenWorldMap)
    end
    SlashCmdList.BAYZUIMAPFINDER(query)
    return true
end

function RecipeBrowserWindow.extractRecipeMapQuery(r)
    if not r then return nil end
    local sourceData = resolveRecipeSrc(r) or ""

    local qName = sourceData:match("퀘스트%s*「(.-)」") or sourceData:match("quest%s*“(.-)”") or sourceData:match('quest%s*"([^"]+)"')
    if qName and qName ~= "" then
        return "Q " .. qName
    end

    local npcEn = sourceData:match("sold by%s+([^/\n%(]+)%s*%(")
    if npcEn then
        npcEn = npcEn:gsub("^%s+", ""):gsub("%s+$", "")
        if npcEn ~= "" then return "N " .. npcEn end
    end

    local npcKo = sourceData:match("·%s*([^/\n%(]+)%s*%(")
    if npcKo then
        npcKo = npcKo:match(".*·%s*(.*)$") or npcKo
        npcKo = npcKo:gsub("^%s+", ""):gsub("%s+$", "")
        if npcKo ~= "" then return "N " .. npcKo end
    end

    if containsFlag(r, F_TRAINER) then
        constructRecipeLookupIndex()
        local anchorTarget = PROF_BY_ID[(ns.ResolveRecipeProfessionKey() and ns.ResolveRecipeProfessionKey()[r]) or currentProf]
        if anchorTarget then
            if ns.IS_KO and anchorTarget.ko then
                return "N " .. anchorTarget.ko:gsub("%s+", "") .. " 전문가"
            elseif anchorTarget.en then
                return "N " .. anchorTarget.en .. " Trainer"
            end
        end
    end

    if RecipeBrowserWindow.mapHasItem(r[R_ITEM]) then return resolveRecipeName(r) end
    return nil
end

local mapItemSet
function RecipeBrowserWindow.mapHasItem(itemID)
    if not itemID or itemID <= 0 then return false end
    if not mapItemSet then
        local data = _G.BayzUIMapFinderData
        if type(data) ~= "table" then return false end
        mapItemSet = {}
        for _, e in ipairs(data) do
            if e.kind == "item" and type(e.spawns) == "table" and #e.spawns > 0 then mapItemSet[e.id] = true end
        end
    end
    return mapItemSet[itemID] == true
end

local zoneMapByName
function RecipeBrowserWindow.zoneMapID(name)
    if not (name and C_Map and C_Map.GetMapChildrenInfo and C_Map.GetMapInfo) then return nil end
    if not zoneMapByName then
        zoneMapByName = {}
        local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        for _, root in ipairs({ 946, 947, 1414, 1415 }) do
            local ok, list = pcall(C_Map.GetMapChildrenInfo, root, zoneType, true)
            if ok and type(list) == "table" then
                for _, info in ipairs(list) do
                    if info.name and info.mapID and not zoneMapByName[info.name] then zoneMapByName[info.name] = info.mapID end
                end
            end
        end
    end
    return zoneMapByName[name]
end

function RecipeBrowserWindow.waypointFromSource(src)
    if not (src and C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates) then return false end

    local s, _, zone, x, y = src:find("%(([^%(%)]-)%s+(%d+%.?%d*),%s*(%d+%.?%d*)%)")
    if not s then return false end
    local who = src:sub(1, s - 1):match(".*·%s*(.-)%s*$")
    x, y = tonumber(x), tonumber(y)
    who = who and who:gsub("^sold by%s+", "")
    local mapID = RecipeBrowserWindow.zoneMapID(zone)
    if not (mapID and x and y) then return false end
    local ok, point = pcall(UiMapPoint.CreateFromCoordinates, mapID, x / 100, y / 100)
    if not ok or not point then return false end
    pcall(C_Map.SetUserWaypoint, point)
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end

    local arrow = _G.BayzUI_WaypointArrow
    if type(arrow) == "table" and type(arrow.SetLabel) == "function" then
        pcall(arrow.SetLabel, ((who or "") ~= "" and who) or zone, "BayzUI - Professions")
    end

    local padOn = ns.GamePad and ns.GamePad.IsActive()

    if WorldMapFrame and not padOn and not (InCombatLockdown and InCombatLockdown()) and C_Map and C_Map.OpenWorldMap then
        pcall(C_Map.OpenWorldMap, mapID)
    end
    print("|cffeba86aBayzUI - Professions|r: " .. L.waypointSet:format(((who or "") ~= "" and who .. " " or "") .. "(" .. zone .. " " .. x .. ", " .. y .. ")"))
    return true
end

function RecipeBrowserWindow.findRecipeOnMap(r)
    if not r then return end
    local query = RecipeBrowserWindow.extractRecipeMapQuery(r)
    if query and query ~= "" and RecipeBrowserWindow.launchInMapFinder(query) then return end

    if RecipeBrowserWindow.waypointFromSource(resolveRecipeSrc(r)) then return end
    local src = (resolveRecipeSrc(r) or ""):gsub("\n", " / ")
    if src == "" then src = "?" end
    print("|cffeba86aBayzUI - Professions|r: " .. L.noMapSource:format(resolveRecipeName(r) or "?", src))
end

function RecipeBrowserWindow.buildProfessionBrowserWindow()
    local windowFrame, templated = RecipeBrowserWindow.buildBackdropFrame(UIParent, "BayzUIProfessionsFrame")
    panelFrameEntry = windowFrame
    windowFrame:SetSize(860, 600)
    if ns.Skin then ns.Skin.PortraitWindow(windowFrame) end
    local currencyTab = RecipeBrowserWindow.createRecipeFlatButton(windowFrame, 86, 24, false, ns.CurrencyPanel.Toggle)
    currencyTab:SetPoint("TOPRIGHT", -17, -34)
    currencyTab:SetText(L.currencyTab)
    windowFrame.currencyTab = currencyTab
    windowFrame:HookScript("OnHide", ns.CurrencyPanel.Hide)
    windowFrame:SetFrameStrata("HIGH")
    windowFrame:SetToplevel(true)
    windowFrame:EnableMouse(true)
    windowFrame:Hide()
    if not templated then
        windowFrame.fallbackTitle = windowFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        windowFrame.fallbackTitle:SetPoint("TOP", 0, -14)
    end
    windowFrame.CloseButton:SetScript("OnClick", function()
        windowFrame:Hide()

        if windowFrame.attached and ProfessionsFrame and ProfessionsFrame:IsShown()
            and not (ns.GamePad and ns.GamePad.IsActive()) then
            HideUIPanel(ProfessionsFrame)
        end
    end)
    windowFrame:SetScript("OnHide", function()
        ns.UpdateTabChecks()
    end)

    windowFrame:SetMovable(true)
    windowFrame:RegisterForDrag("LeftButton")
    windowFrame:SetScript("OnDragStart", function(self)
        if self.attached and ProfessionsFrame then

            if not ProfessionsFrame:IsMovable() then ProfessionsFrame:SetMovable(true) end
            ProfessionsFrame:StartMoving()
            self.movingParent = true
        else
            self:StartMoving()
        end
    end)
    windowFrame:SetScript("OnDragStop", function(self)
        if self.movingParent then
            self.movingParent = nil
            if ProfessionsFrame then ProfessionsFrame:StopMovingOrSizing() end
            return
        end
        self:StopMovingOrSizing()
        if not self.attached then
            local anchorTarget, _, relativePoint, coordX, coordY = self:GetPoint()
            ns.DB.standalonePos = { anchorTarget, relativePoint, coordX, coordY }
        end
    end)

    local apiInfo = windowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    apiInfo:SetPoint("BOTTOMLEFT", windowFrame, "BOTTOMLEFT", 22, 9)
    apiInfo:SetTextColor(unpack(Theme.text))
    windowFrame.info = apiInfo

    local left = CreateFrame("Frame", nil, windowFrame, "BackdropTemplate")
    left:SetPoint("TOPLEFT", 12, -62)
    left:SetPoint("BOTTOMLEFT", 12, 28)
    left:SetWidth(300)
    windowFrame.left = left
    ns.UIKit:ApplyBackdrop(left)
    left:SetBackdropColor(unpack(Theme.bgSub))
    left:SetBackdropBorderColor(unpack(Theme.border))
    if ns.Skin then ns.Skin.Card(left) end

    local search = CreateFrame("EditBox", nil, windowFrame, "BackdropTemplate")
    search:SetPoint("BOTTOMLEFT", left, "TOPLEFT", 60, 4)
    search:SetPoint("RIGHT", left, "RIGHT", -90, 0)
    search:SetHeight(22)
    search:SetFontObject(ChatFontNormal)
    search:SetTextInsets(6, 6, 0, 0)
    search:SetAutoFocus(false)
    ns.UIKit:ApplyBackdrop(search, 1, 1)
    search:SetBackdropColor(0.047, 0.067, 0.086, 0.96)
    search:SetBackdropBorderColor(unpack(Theme.border))
    if ns.Skin then ns.Skin.Input(search) end
    local hint = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", search, "LEFT", 6, 0)
    hint:SetText(L.search)
    search.Instructions = hint
    search:SetScript("OnEditFocusGained", function(self)
        self.Instructions:Hide()
        self:SetBackdropBorderColor(unpack(Theme.accent))
    end)
    search:SetScript("OnEditFocusLost", function(self)
        self.Instructions:SetShown((self:GetText() or "") == "")
        self:SetBackdropBorderColor(unpack(Theme.border))
    end)
    search:SetScript("OnEscapePressed", function(self)
        if (self:GetText() or "") ~= "" then self:SetText("") else self:ClearFocus() end
    end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged", function(self)
        self.Instructions:SetShown((self:GetText() or "") == "" and not self:HasFocus())
        scrollOffset = 0
        RecipeBrowserWindow.refreshActiveView()
    end)
    windowFrame.search = search

    local fbtn = RecipeBrowserWindow.createRecipeFlatButton(windowFrame, 84, 22, false)
    fbtn:SetPoint("LEFT", search, "RIGHT", 6, 0)
    windowFrame.filterButton = fbtn

    local expandAll = RecipeBrowserWindow.createRecipeFlatButton(windowFrame, 104, 22, false, function()
        RecipeBrowserWindow.setAllRecipeGroupsCollapsed(false)
    end)
    expandAll:SetPoint("LEFT", fbtn, "RIGHT", 6, 0)
    expandAll:SetText(L.expandAll)
    windowFrame.expandAll = expandAll

    local collapseAll = RecipeBrowserWindow.createRecipeFlatButton(windowFrame, 108, 22, false, function()
        RecipeBrowserWindow.setAllRecipeGroupsCollapsed(true)
    end)
    collapseAll:SetPoint("LEFT", expandAll, "RIGHT", 6, 0)
    collapseAll:SetText(L.collapseAll)
    windowFrame.collapseAll = collapseAll

    local menu = CreateFrame("Frame", nil, windowFrame, "BackdropTemplate")
    ns.UIKit:ApplyBackdrop(menu)
    menu:SetBackdropColor(0.071, 0.094, 0.122, 0.96)
    menu:SetBackdropBorderColor(unpack(Theme.border))
    if ns.Skin then ns.Skin.Card(menu) end
    menu:SetPoint("TOPLEFT", fbtn, "BOTTOMLEFT", 0, -2)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(windowFrame:GetFrameLevel() + 30)
    menu:EnableMouse(true)
    menu:Hide()
    windowFrame.filterMenu = menu

    local cbNew = RecipeBrowserWindow.buildCheck(menu, "onlyNew", "onlyNew")
    local cbCap = RecipeBrowserWindow.buildCheck(menu, "cap", "cap")
    local cbAll = RecipeBrowserWindow.buildCheck(menu, "searchAll", "searchAll")
    local cbHide = RecipeBrowserWindow.buildCheck(menu, "hideLearned", "hideLearned")
    local cbCan = RecipeBrowserWindow.buildCheck(menu, "canLearnOnly", "canLearnOnly")
    local cbFaction = RecipeBrowserWindow.buildCheck(menu, "hideOtherFaction", "hideOtherFaction")
    local cbUnknown = RecipeBrowserWindow.buildCheck(menu, "hideUnknownSource", "hideUnknownSource")
    local cbFav = RecipeBrowserWindow.buildCheck(menu, "onlyFavorites", "onlyFavorites")
    local cbProfit = RecipeBrowserWindow.buildCheck(menu, "onlyProfit", "onlyProfit")

    local cbCurrency = RecipeBrowserWindow.buildCheck(menu, "onlyCurrency", "onlyCurrency")
    local cbRep = RecipeBrowserWindow.buildCheck(menu, "onlyRep", "onlyRep")
    windowFrame.cbHide, windowFrame.cbCan, windowFrame.cbAll, windowFrame.cbFaction = cbHide, cbCan, cbAll, cbFaction
    windowFrame.cbCurrency, windowFrame.cbRep = cbCurrency, cbRep
    windowFrame.checks = { cbNew, cbCap, cbHide, cbCan, cbAll, cbFaction, cbUnknown, cbFav, cbProfit, cbCurrency, cbRep }

    function windowFrame.LayoutFilterMenu()
        local itemEntries = { cbFav, cbProfit, cbNew, cbCurrency, cbRep, cbCap, cbFaction, cbUnknown }
        if learnedMode then
            itemEntries[#itemEntries + 1] = cbHide
            itemEntries[#itemEntries + 1] = cbCan
            cbAll:Hide()
        else
            itemEntries[#itemEntries + 1] = cbAll
            cbHide:Hide(); cbCan:Hide()
        end
        local w = 120
        for index, checkWidget in ipairs(itemEntries) do
            checkWidget:ClearAllPoints()
            checkWidget:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -8 - (index - 1) * 24)
            checkWidget:Show()
            checkWidget:SetChecked(ns.DB[checkWidget.key])
            local twVal = checkWidget.label:GetStringWidth() or 100
            if twVal + 40 > w then w = twVal + 40 end
        end
        menu:SetSize(w, 16 + #itemEntries * 24)
    end

    function windowFrame.UpdateFilterButton()
        local nodeEntry = 0
        if ns.DB.onlyNew then nodeEntry = nodeEntry + 1 end
        if ns.DB.cap then nodeEntry = nodeEntry + 1 end
        if ns.DB.hideOtherFaction then nodeEntry = nodeEntry + 1 end
        if ns.DB.hideUnknownSource then nodeEntry = nodeEntry + 1 end
        if ns.DB.onlyFavorites then nodeEntry = nodeEntry + 1 end
        if ns.DB.onlyProfit then nodeEntry = nodeEntry + 1 end
        if ns.DB.onlyCurrency then nodeEntry = nodeEntry + 1 end
        if ns.DB.onlyRep then nodeEntry = nodeEntry + 1 end
        if learnedMode then
            if ns.DB.hideLearned then nodeEntry = nodeEntry + 1 end
            if ns.DB.canLearnOnly then nodeEntry = nodeEntry + 1 end
        elseif ns.DB.searchAll then
            nodeEntry = nodeEntry + 1
        end
        fbtn:SetText(nodeEntry > 0 and (L.filter .. " (" .. nodeEntry .. ")") or L.filter)
    end

    fbtn:SetScript("OnClick", function()
        if menu:IsShown() then menu:Hide() else windowFrame.LayoutFilterMenu(); menu:Show() end
    end)
    windowFrame:HookScript("OnHide", function() menu:Hide() end)

    windowFrame.rows = {}
    for index = 1, NUM_ROWS do
        local rowWidget = CreateFrame("Button", nil, left)
        rowWidget:SetHeight(ROW_H)
        rowWidget:SetPoint("TOPLEFT", 6, -6 - (index - 1) * ROW_H)
        rowWidget:SetPoint("RIGHT", left, "RIGHT", -22, 0)
        rowWidget.headerBg = rowWidget:CreateTexture(nil, "BACKGROUND")
        rowWidget.headerBg:SetAllPoints()
        rowWidget.headerBg:SetColorTexture(0.922, 0.659, 0.416, 0.16)
        rowWidget.toggle = rowWidget:CreateTexture(nil, "ARTWORK")
        rowWidget.toggle:SetSize(14, 14)
        rowWidget.toggle:SetPoint("LEFT", 4, 0)
        rowWidget.toggle:Hide()
        rowWidget.professionIcon = rowWidget:CreateTexture(nil, "ARTWORK")
        rowWidget.professionIcon:SetSize(14, 14)
        rowWidget.professionIcon:SetPoint("LEFT", 21, 0)
        rowWidget.professionIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        rowWidget.professionIcon:Hide()
        rowWidget.hl = rowWidget:CreateTexture(nil, "BACKGROUND")
        rowWidget.hl:SetAllPoints()
        rowWidget.hl:SetColorTexture(0.922, 0.659, 0.416, 0.24)
        rowWidget:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        rowWidget.text = rowWidget:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rowWidget.text:SetPoint("LEFT", 18, 0)
        rowWidget.text:SetPoint("RIGHT", rowWidget, "RIGHT", -34, 0)
        rowWidget.text:SetJustifyH("LEFT")
        rowWidget.text:SetWordWrap(false)
        rowWidget.right = rowWidget:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rowWidget.right:SetPoint("RIGHT", -4, 0)

        rowWidget.profit = rowWidget:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rowWidget.profit:SetPoint("RIGHT", rowWidget.right, "LEFT", -6, 0)
        rowWidget.profit:SetJustifyH("RIGHT")
        rowWidget.profit:SetWordWrap(false)
        rowWidget.profit:Hide()

        local star = CreateFrame("Button", nil, rowWidget)
        star:SetSize(16, 16)
        star:SetPoint("LEFT", 3, 0)
        star.tex = star:CreateTexture(nil, "ARTWORK")
        star.tex:SetAllPoints()
        star:SetScript("OnClick", function(self) RecipeBrowserWindow.toggleFavorite(self.recipe) end)
        star:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(RecipeBrowserWindow.isFavorite(self.recipe) and L.favRemove or L.favAdd, 1, 0.82, 0)
            GameTooltip:Show()
        end)
        star:SetScript("OnLeave", GameTooltip_Hide)
        star:Hide()
        rowWidget.star = star
        rowWidget:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        rowWidget:SetScript("OnClick", function(self, button)
            local recordEntry = self.entry
            if not recordEntry then return end
            if recordEntry.header then
                local collapsed = RecipeBrowserWindow.getCollapsedRecipeGroups()
                collapsed[recordEntry.cat] = not collapsed[recordEntry.cat] or nil
                RecipeBrowserWindow.refreshActiveView()
            else
                if button == "RightButton" then
                    RecipeBrowserWindow.findRecipeOnMap(recordEntry.recipe)
                    return
                end
                if IsModifiedClick("CHATLINK") then RecipeBrowserWindow.linkRecipe(recordEntry.recipe, recordEntry.recipe[R_ITEM]) return end
                selectedRecipe = recordEntry.recipe
                RecipeBrowserWindow.renderVisibleRecipeRows()
                refreshDetail()
            end
        end)
        rowWidget:SetScript("OnEnter", function(self)
            local recordEntry = self.entry
            if recordEntry and recordEntry.recipe then
                RecipeBrowserWindow.presentItemTooltip(self, recordEntry.recipe[R_ITEM], recordEntry.recipe[R_SPELL])
                local okProfit, profitLine = pcall(RecipeBrowserWindow.profitText, recordEntry.recipe)
                if okProfit and profitLine then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine(L.profitTip, 0.655, 0.725, 0.773)
                    GameTooltip:AddLine(profitLine, 1, 1, 1)
                    GameTooltip:Show()
                end
                if SlashCmdList and SlashCmdList.BAYZUIMAPFINDER and L.rightClickFindMap then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine(L.rightClickFindMap, 0.294, 0.784, 0.910)
                    GameTooltip:Show()
                end
            end
        end)
        rowWidget:SetScript("OnLeave", GameTooltip_Hide)
        windowFrame.rows[index] = rowWidget
    end

    local sliderWidget = CreateFrame("Slider", nil, left, "BackdropTemplate")
    sliderWidget:SetPoint("TOPRIGHT", -5, -8)
    sliderWidget:SetPoint("BOTTOMRIGHT", -5, 8)
    sliderWidget:SetWidth(12)
    sliderWidget:SetOrientation("VERTICAL")
    sliderWidget:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    sliderWidget:SetBackdropColor(0.071, 0.094, 0.122, 0.7)
    sliderWidget:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
    sliderWidget:SetValueStep(1)
    sliderWidget:SetObeyStepOnDrag(true)
    sliderWidget:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v + 0.5)
        if v ~= scrollOffset then scrollOffset = v; RecipeBrowserWindow.renderVisibleRecipeRows() end
    end)
    windowFrame.slider = sliderWidget
    left:EnableMouseWheel(true)
    left:SetScript("OnMouseWheel", function(_, delta)
        scrollOffset = scrollOffset - delta * 3
        RecipeBrowserWindow.renderVisibleRecipeRows()
    end)

    windowFrame.empty = left:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    windowFrame.empty:SetPoint("LEFT", 14, 0)
    windowFrame.empty:SetPoint("RIGHT", -26, 0)
    windowFrame.empty:SetJustifyH("CENTER")
    windowFrame.empty:SetText(L.noRecipes)

    local dataEntry = CreateFrame("Frame", nil, windowFrame, "BackdropTemplate")
    dataEntry:SetPoint("TOPLEFT", left, "TOPRIGHT", 8, 0)
    dataEntry:SetPoint("BOTTOMRIGHT", -12, 28)
    ns.UIKit:ApplyBackdrop(dataEntry)
    dataEntry:SetBackdropColor(unpack(Theme.bgSub))
    dataEntry:SetBackdropBorderColor(unpack(Theme.border))
    if ns.Skin then ns.Skin.Card(dataEntry) end
    windowFrame.detail = dataEntry

    local iconTex = CreateFrame("Button", nil, dataEntry)
    iconTex:SetSize(48, 48)
    iconTex:SetPoint("TOPLEFT", 16, -16)
    iconTex.tex = iconTex:CreateTexture(nil, "ARTWORK")
    iconTex.tex:SetAllPoints()
    iconTex:SetScript("OnEnter", function(self)
        local r = selectedRecipe
        if r then RecipeBrowserWindow.presentItemTooltip(self, r[R_ITEM], r[R_SPELL]) end
    end)
    iconTex:SetScript("OnLeave", GameTooltip_Hide)
    iconTex:SetScript("OnClick", function()
        local r = selectedRecipe
        if r and IsModifiedClick("CHATLINK") then RecipeBrowserWindow.linkRecipe(r, r[R_ITEM]) end
    end)
    dataEntry.icon = iconTex

    local mapBtn = RecipeBrowserWindow.createRecipeFlatButton(dataEntry, 102, 22, false, function()
        if selectedRecipe then
            RecipeBrowserWindow.findRecipeOnMap(selectedRecipe)
        end
    end)
    mapBtn:SetPoint("TOPRIGHT", dataEntry, "TOPRIGHT", -14, -14)
    mapBtn:SetText(L.findOnMap)
    mapBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.findOnMap, unpack(Theme.accent))
        if L.findOnMapTip then
            GameTooltip:AddLine(L.findOnMapTip, 0.929, 0.957, 0.969, true)
        end
        if not (SlashCmdList and type(SlashCmdList.BAYZUIMAPFINDER) == "function") and L.findOnMapNoMF then
            GameTooltip:AddLine(L.findOnMapNoMF, 1, 0.82, 0, true)
        end
        GameTooltip:Show()
    end)
    mapBtn:HookScript("OnLeave", GameTooltip_Hide)
    dataEntry.mapBtn = mapBtn

    local starBtn = CreateFrame("Button", nil, dataEntry)
    starBtn:SetSize(22, 22)
    starBtn:SetPoint("RIGHT", mapBtn, "LEFT", -6, 0)
    starBtn.tex = starBtn:CreateTexture(nil, "ARTWORK")
    starBtn.tex:SetAllPoints()
    starBtn:SetScript("OnClick", function() if selectedRecipe then RecipeBrowserWindow.toggleFavorite(selectedRecipe) end end)
    starBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(RecipeBrowserWindow.isFavorite(selectedRecipe) and L.favRemove or L.favAdd, unpack(Theme.accent))
        GameTooltip:AddLine(L.favTip, 0.929, 0.957, 0.969, true)
        GameTooltip:Show()
    end)
    starBtn:SetScript("OnLeave", GameTooltip_Hide)
    dataEntry.star = starBtn

    local favorBtn = RecipeBrowserWindow.createRecipeFlatButton(dataEntry, 102, 22, false, function(self)
        if GameTooltip_Hide then GameTooltip_Hide() end
        ns.CurrencyPanel.Show("favor", self.need)
    end)
    favorBtn:SetPoint("TOPRIGHT", dataEntry, "TOPRIGHT", -14, -71)
    favorBtn:SetText(L.favorRoute)
    favorBtn:HookScript("OnEnter", function(self) RecipeBrowserWindow.showFavorTooltip(self, self.need) end)
    favorBtn:HookScript("OnLeave", GameTooltip_Hide)
    favorBtn:Hide()
    dataEntry.favorBtn = favorBtn

    dataEntry.name = dataEntry:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    dataEntry.name:SetPoint("TOPLEFT", iconTex, "TOPRIGHT", 12, -4)
    dataEntry.name:SetPoint("RIGHT", starBtn, "LEFT", -8, 0)
    dataEntry.name:SetJustifyH("LEFT")

    dataEntry.source = dataEntry:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dataEntry.source:SetPoint("TOPLEFT", dataEntry.name, "BOTTOMLEFT", 0, -6)
    dataEntry.source:SetPoint("RIGHT", dataEntry, "RIGHT", -16, 0)
    dataEntry.source:SetJustifyH("LEFT")

    dataEntry.skill = dataEntry:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    dataEntry.skill:SetPoint("TOPLEFT", iconTex, "BOTTOMLEFT", 0, -12)

    dataEntry.qty = dataEntry:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    dataEntry.qty:SetPoint("LEFT", dataEntry.skill, "RIGHT", 24, 0)

    dataEntry.desc = dataEntry:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    dataEntry.where = dataEntry:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    dataEntry.where:SetPoint("TOPLEFT", dataEntry.skill, "BOTTOMLEFT", 0, -8)
    dataEntry.where:SetPoint("RIGHT", dataEntry, "RIGHT", -16, 0)
    dataEntry.where:SetJustifyH("LEFT")
    dataEntry.where:SetSpacing(2)

    dataEntry.desc:SetPoint("TOPLEFT", dataEntry.where, "BOTTOMLEFT", 0, -10)
    dataEntry.desc:SetPoint("RIGHT", dataEntry, "RIGHT", -16, 0)
    dataEntry.desc:SetJustifyH("LEFT")
    dataEntry.desc:SetJustifyV("TOP")
    dataEntry.desc:SetHeight(170)
    dataEntry.desc:SetSpacing(2)

    local rlVal = dataEntry:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    rlVal:SetPoint("TOPLEFT", dataEntry.desc, "BOTTOMLEFT", 0, -10)
    rlVal:SetText(L.reagents)
    windowFrame.reagentLabel = rlVal

    dataEntry.reagents = {}
    for index = 1, 8 do
        local b = CreateFrame("Button", nil, dataEntry)
        b:SetSize(230, 36)
        local columnIndex, rowi = (index - 1) % 2, math.floor((index - 1) / 2)
        b:SetPoint("TOPLEFT", rlVal, "BOTTOMLEFT", columnIndex * 245, -6 - rowi * 40)
        b.tex = b:CreateTexture(nil, "ARTWORK")
        b.tex:SetSize(34, 34)
        b.tex:SetPoint("LEFT")
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("LEFT", b.tex, "RIGHT", 6, 0)
        b.text:SetPoint("RIGHT", b, "RIGHT", 0, 0)
        b.text:SetJustifyH("LEFT")
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetScript("OnEnter", function(self)
            RecipeBrowserWindow.presentItemTooltip(self, self.itemID)
            if SlashCmdList and SlashCmdList.BAYZUIMAPFINDER and L.rightClickFindReagent then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(L.rightClickFindReagent, 0.294, 0.784, 0.910)
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        b:SetScript("OnClick", function(self, button)
            if button == "RightButton" and self.itemID then
                RecipeBrowserWindow.launchInMapFinder(resolveItemName(self.itemID))
                return
            end
            if IsModifiedClick("CHATLINK") then RecipeBrowserWindow.linkRecipe(nil, self.itemID) end
        end)
        dataEntry.reagents[index] = b
    end

    local function relayoutBrowserPanels()
        local w = windowFrame:GetWidth() or 860
        if w <= 0 then return end
        local leftW = math.max(220, math.floor(w * 0.36))
        left:SetWidth(leftW)
        local dwVal = (dataEntry:GetWidth() or (w - leftW - 32)) - 32
        if dwVal <= 0 then dwVal = w - leftW - 64 end
        local twoCols = dwVal >= 380
        local bwVal = twoCols and math.floor((dwVal - 10) / 2) or dwVal
        for index, b in ipairs(dataEntry.reagents) do
            local columnIndex, rowi
            if twoCols then columnIndex, rowi = (index - 1) % 2, math.floor((index - 1) / 2) else columnIndex, rowi = 0, index - 1 end
            b:ClearAllPoints()
            b:SetSize(bwVal, twoCols and 36 or 30)
            b:SetPoint("TOPLEFT", rlVal, "BOTTOMLEFT", columnIndex * (bwVal + 10), -6 - rowi * (twoCols and 40 or 32))
        end
        dataEntry.descBase = twoCols and 170 or 120
        local lhVal = left:GetHeight() or 0
        if lhVal > ROW_H * 6 then
            panelFrameEntry.visibleRows = math.max(5, math.min(NUM_ROWS, math.floor((lhVal - 12) / ROW_H)))
            if windowFrame:IsShown() then RecipeBrowserWindow.renderVisibleRecipeRows() end
        end
        if windowFrame:IsShown() and selectedRecipe then refreshDetail() end
    end
    windowFrame:HookScript("OnSizeChanged", relayoutBrowserPanels)
    dataEntry:HookScript("OnSizeChanged", relayoutBrowserPanels)
    left:HookScript("OnSizeChanged", relayoutBrowserPanels)
    windowFrame.Relayout = relayoutBrowserPanels
    if dataEntry.SetClipsChildren then dataEntry:SetClipsChildren(true) end
    if left.SetClipsChildren then left:SetClipsChildren(true) end

    windowFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")

    pcall(windowFrame.RegisterEvent, windowFrame, "ITEM_DATA_LOAD_RESULT")
    windowFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    windowFrame:SetScript("OnEvent", function(self, event, itemID, success)
        if (event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT") and not success then return end
        if not self:IsShown() then return end
        if self.pendingRefresh then return end
        self.pendingRefresh = true
        C_Timer.After(0.2, function()
            self.pendingRefresh = nil
            if self:IsShown() then RecipeBrowserWindow.refreshActiveView() end
        end)
    end)

    if ns.Favor and ns.Favor.OnChanged then
        ns.Favor.OnChanged(function()
            if windowFrame:IsShown() and selectedRecipe and not windowFrame.pendingFavor then
                windowFrame.pendingFavor = true
                C_Timer.After(0.3, function()
                    windowFrame.pendingFavor = nil
                    if windowFrame:IsShown() and selectedRecipe then refreshDetail() end
                end)
            end
        end)
    end
    local prices = ns.Leveling and ns.Leveling.Prices
    if prices and prices.OnChanged then
        prices.OnChanged(function()
            if windowFrame:IsShown() and not windowFrame.pendingProfit then
                windowFrame.pendingProfit = true
                C_Timer.After(0.3, function()
                    windowFrame.pendingProfit = nil
                    if windowFrame:IsShown() then RecipeBrowserWindow.refreshActiveView() end
                end)
            end
        end)
    end

    windowFrame.__bzHasResizeGrip = true
    if ns.GamePad and ns.GamePad.AttachResize then
        windowFrame.resizeGrip = ns.GamePad.AttachResize(windowFrame, windowFrame, {
            min = 0.65, max = 1.45, step = 0.01, default = 1,
            canResize = function() return not windowFrame.attached end,
            get = function() return tonumber(ns.DB and ns.DB.standaloneScale) or windowFrame:GetScale() or 1 end,
            set = function(s)
                if ns.DB then ns.DB.standaloneScale = math.abs(s - 1) < 0.005 and nil or s end
                windowFrame.__bzUserScale = math.abs(s - 1) < 0.005 and nil or s
                windowFrame:SetScale(s)
            end,
            onSave = function(self)
                if not self.attached and ns.DB then
                    local anchorTarget, _, relativePoint, coordX, coordY = self:GetPoint()
                    if anchorTarget then ns.DB.standalonePos = { anchorTarget, relativePoint, coordX, coordY } end
                end
            end,
        })
    end
    table.insert(UISpecialFrames, "BayzUIProfessionsFrame")
end

function RecipeBrowserWindow.dockBrowserToTradeSkillFrame()
    panelFrameEntry:ClearAllPoints()
    if ProfessionsFrame and ProfessionsFrame:IsShown() then
        panelFrameEntry.attached = true
        panelFrameEntry.__bzUserScale = nil
        panelFrameEntry:SetParent(ProfessionsFrame)
        panelFrameEntry:SetScale(1)
        panelFrameEntry:SetAllPoints(ProfessionsFrame)
        panelFrameEntry:SetFrameStrata("HIGH")
        panelFrameEntry:SetFrameLevel(ProfessionsFrame:GetFrameLevel() + 40)
        if panelFrameEntry.resizeGrip then panelFrameEntry.resizeGrip:Hide() end
    else
        panelFrameEntry.attached = false
        panelFrameEntry:SetParent(UIParent)
        panelFrameEntry:SetFrameStrata("HIGH")
        panelFrameEntry:SetSize(860, 600)
        local s = tonumber(ns.DB and ns.DB.standaloneScale) or 1
        panelFrameEntry.__bzUserScale = math.abs(s - 1) < 0.005 and nil or s
        panelFrameEntry:SetScale(s)
        local coordPos = ns.DB.standalonePos
        if coordPos then
            panelFrameEntry:SetPoint(coordPos[1], UIParent, coordPos[2], coordPos[3], coordPos[4])
        else
            panelFrameEntry:SetPoint("CENTER")
        end
        if panelFrameEntry.resizeGrip then panelFrameEntry.resizeGrip:Show() end
    end
end

function ns.OpenProfession(skillLine, isLearned, skill)
    if not panelFrameEntry then RecipeBrowserWindow.buildProfessionBrowserWindow() end
    if not ns.Data[skillLine] then return end
    ns.CurrencyPanel.Hide()
    isLearned = isLearned and true or false
    if isLearned then RecipeBrowserWindow.syncLearned(); skillEntry = skill or 0 end
    if currentProf ~= skillLine or learnedMode ~= isLearned then
        learnedMode = isLearned
        currentProf = skillLine
        selectedRecipe = nil
        scrollOffset = 0
        panelFrameEntry.search:SetText("")
    end
    local anchorTarget = PROF_BY_ID[skillLine]
    RecipeBrowserWindow.dockBrowserToTradeSkillFrame()
    RecipeBrowserWindow.assignPanelTitle(resolveProfName(anchorTarget) .. " |cff808080(" .. (learnedMode and L.missingTitle or L.notLearned) .. ")|r")
    panelFrameEntry.filterMenu:Hide()
    RecipeBrowserWindow.assignPanelPortrait(anchorTarget.icon)
    RecipeBrowserWindow.rebuildFilteredRecipeEntries()
    if not selectedRecipe then
        for _, recordEntry in ipairs(listEntries) do
            if recordEntry.recipe then selectedRecipe = recordEntry.recipe break end
        end
    end
    panelFrameEntry:Show()
    if panelFrameEntry.Relayout then panelFrameEntry.Relayout() end
    if ns.switcher then ns.switcher:SetShown(not panelFrameEntry.attached) end
    RecipeBrowserWindow.renderVisibleRecipeRows()
    refreshDetail()
    ns.UpdateTabChecks()
end

function ns.OpenCurrent()
    local entityID, skill = RecipeBrowserWindow.resolveCurrentTradeSkillLine()
    if not entityID then
        print("|cffeba86aBayzUI - Professions|r: " .. L.openProfFirst)
        return
    end
    ns.OpenProfession(entityID, true, skill)
end

local buildJournalTabButtons = {}
local nativeHooked = {}

function RecipeBrowserWindow.resolveNativeTabs()
    local outputList = {}
    if not ProfessionsFrame then return outputList end
    for _, key in ipairs({ "Overview", 1, 2, 3, 4, 5, 6, 7, 8, 9 }) do
        local resolvedValue = ProfessionsFrame["Professions" .. key .. "Tab"]
        if type(resolvedValue) == "table" and resolvedValue.GetObjectType then outputList[#outputList + 1] = resolvedValue end
    end
    return outputList
end

local HOST_FRAME_NAMES = { "ProfessionsFrame", "TradeSkillFrame", "CraftFrame" }

function RecipeBrowserWindow.resolveHostFrame()
    local fallback
    for _, frameName in ipairs(HOST_FRAME_NAMES) do
        local frame = _G[frameName]
        if type(frame) == "table" and frame.IsShown then
            if frame:IsShown() then return frame end
            fallback = fallback or frame
        end
    end
    return fallback
end

function RecipeBrowserWindow.buildTab(findSequenceMatchIndex, hostFrame)

    local pad = ns.GamePad
    local make = (pad and pad.MakeFrame and pad.IsActive and pad.IsActive() and pad.MakeFrame) or CreateFrame
    local isCallOk, tabWidget = pcall(make, "Frame", nil, hostFrame, "QuestLogTabButtonTemplate")
    if not isCallOk or not tabWidget then
        tabWidget = make("Button", nil, hostFrame)
        tabWidget:SetSize(36, 36)
        local backdropTex = tabWidget:CreateTexture(nil, "BACKGROUND")
        backdropTex:SetPoint("TOPLEFT", -4, 4)
        backdropTex:SetPoint("BOTTOMRIGHT", 4, -4)
        backdropTex:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
        backdropTex:SetTexCoord(0, 0.6, 0, 0.6)
        tabWidget.Icon = tabWidget:CreateTexture(nil, "ARTWORK")
        tabWidget.Icon:SetAllPoints()
        tabWidget.Selected = tabWidget:CreateTexture(nil, "OVERLAY")
        tabWidget.Selected:SetAllPoints()
        tabWidget.Selected:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        tabWidget.Selected:SetBlendMode("ADD")
        tabWidget:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        tabWidget.SetChecked = function(self, v) self.Selected:SetShown(v) end
    end
    tabWidget:EnableMouse(true)
    tabWidget.displayMode = nil
    local function onClick(self)
        if self.skillLine == -3 then ns.CurrencyPanel.Toggle(); return end
        ns.CurrencyPanel.Hide()
        if self.skillLine == -1 then
            ns.ToggleSettings()
        elseif self.skillLine == -2 then
            if ns.ToggleLeveling then ns.ToggleLeveling() end
        elseif self.skillLine == 0 then
            if panelFrameEntry and panelFrameEntry:IsShown() and learnedMode then panelFrameEntry:Hide() else ns.OpenCurrent() end
        elseif panelFrameEntry and panelFrameEntry:IsShown() and currentProf == self.skillLine and not learnedMode then
            panelFrameEntry:Hide()
        else
            ns.OpenProfession(self.skillLine)
        end
    end
    if tabWidget.SetCustomOnMouseUpHandler then
        tabWidget:SetCustomOnMouseUpHandler(function(self, button, upInside)
            if upInside == false then return end
            onClick(self)
        end)
    else
        tabWidget:SetScript("OnMouseUp", function(self, button)
            if self:IsMouseOver() then onClick(self) end
        end)
    end
    tabWidget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("BayzUI - Professions", unpack(Theme.accent))
        local tipText
        if self.skillLine == -1 then
            tipText = L.settingsTip
        elseif self.skillLine == -2 then
            tipText = ns.LevelingText and ns.LevelingText("tabTip")
        elseif self.skillLine == -3 then
            tipText = L.currencyTabTip
        elseif self.skillLine == 0 then
            tipText = L.currentTip
        else
            tipText = L.tabTip:format(resolveProfName(PROF_BY_ID[self.skillLine]))
        end
        local first, rest = (tipText or ""):match("^([^\n]+)\n?(.*)$")
        if first and first ~= "" then
            GameTooltip:AddLine(first, 0.929, 0.957, 0.969, true)
        end
        if rest and rest ~= "" then
            GameTooltip:AddLine(rest, 0.655, 0.725, 0.773, true)
        end
        GameTooltip:Show()
    end)
    tabWidget:SetScript("OnLeave", GameTooltip_Hide)
    buildJournalTabButtons[findSequenceMatchIndex] = tabWidget
    return tabWidget
end

function RecipeBrowserWindow.mirrorPoint(pt)
    if not pt then return pt end
    return (pt:gsub("LEFT", "\001"):gsub("RIGHT", "LEFT"):gsub("\001", "RIGHT"))
end

function RecipeBrowserWindow.anchorTabIcon(tabWidget, want)
    local iconTex = tabWidget.Icon
    if not iconTex or not iconTex.GetNumPoints then return end
    if not iconTex.__bzprPts then
        iconTex.__bzprPts = {}
        for index = 1, (iconTex:GetNumPoints() or 0) do iconTex.__bzprPts[index] = { iconTex:GetPoint(index) } end
        if #iconTex.__bzprPts == 0 then iconTex.__bzprPts[1] = { "CENTER", tabWidget, "CENTER", 0, 0 } end
    end
    iconTex:ClearAllPoints()
    for _, pt in ipairs(iconTex.__bzprPts) do
        local anchorTarget, rel, relativePoint, coordX, coordY = pt[1], pt[2], pt[3], pt[4] or 0, pt[5] or 0
        if want then
            iconTex:SetPoint(RecipeBrowserWindow.mirrorPoint(anchorTarget), rel, RecipeBrowserWindow.mirrorPoint(relativePoint), -coordX, coordY)
        else
            iconTex:SetPoint(anchorTarget, rel, relativePoint, coordX, coordY)
        end
    end
end

function RecipeBrowserWindow.mirrorTabAnchors(tabWidget, want)
    RecipeBrowserWindow.anchorTabIcon(tabWidget, want)
    if tabWidget.__bzprMirrored == want then return end
    local regions = { tabWidget:GetRegions() }
    if tabWidget.GetHighlightTexture then regions[#regions + 1] = tabWidget:GetHighlightTexture() end
    for _, r in ipairs(regions) do
        if r and r ~= tabWidget.Icon and r.GetNumPoints then
            if not r.__bzprPts then
                r.__bzprPts = {}
                for index = 1, (r:GetNumPoints() or 0) do r.__bzprPts[index] = { r:GetPoint(index) } end
            end
            if #r.__bzprPts > 0 then
                r:ClearAllPoints()
                for _, pt in ipairs(r.__bzprPts) do
                    local anchorTarget, rel, relativePoint, coordX, coordY = pt[1], pt[2], pt[3], pt[4] or 0, pt[5] or 0
                    if want then
                        r:SetPoint(RecipeBrowserWindow.mirrorPoint(anchorTarget), rel, RecipeBrowserWindow.mirrorPoint(relativePoint), -coordX, coordY)
                    else
                        r:SetPoint(anchorTarget, rel, relativePoint, coordX, coordY)
                    end
                end
            end
        end
    end
    tabWidget.__bzprMirrored = want
end

function RecipeBrowserWindow.commitTabFlip(tabWidget)
    local want = (ns.DB and ns.DB.tabPos == "left") and true or false
    RecipeBrowserWindow.mirrorTabAnchors(tabWidget, want)
    local regions = { tabWidget:GetRegions() }
    if tabWidget.GetHighlightTexture then regions[#regions + 1] = tabWidget:GetHighlightTexture() end
    for _, r in ipairs(regions) do
        if r and r ~= tabWidget.Icon and r.GetObjectType and r:GetObjectType() == "Texture" and r.GetTexCoord then
            local ulx, uly, llx, lly, urx, ury, lrx, lry = r:GetTexCoord()
            if ulx and urx then
                local flipped = ulx > urx
                if want ~= flipped then
                    r:SetTexCoord(urx, ury, lrx, lry, ulx, uly, llx, lly)
                end
            end
        end
    end
end

function RecipeBrowserWindow.bindTabFlip(tabWidget)
    if tabWidget.__bzprFlipHooked then return end
    tabWidget.__bzprFlipHooked = true
    local function again() RecipeBrowserWindow.commitTabFlip(tabWidget) end

    if tabWidget.SetChecked then hooksecurefunc(tabWidget, "SetChecked", again) end
    for _, eventFrame in ipairs({ "OnShow", "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp" }) do
        pcall(tabWidget.HookScript, tabWidget, eventFrame, again)
    end
end

function ns.UpdateTabChecks()
    local currencyShown = ns.CurrencyPanel.IsShown()
    local shown = not currencyShown and panelFrameEntry and panelFrameEntry:IsShown() and panelFrameEntry.attached
    for _, tabWidget in ipairs(buildJournalTabButtons) do
        local onVal
        if tabWidget.skillLine == -1 then onVal = ns.settingsFrame and ns.settingsFrame:IsShown()
        elseif tabWidget.skillLine == -3 then onVal = currencyShown
        elseif tabWidget.skillLine == -2 then onVal = ns.LevelingPanel and ns.LevelingPanel.IsShown()
        elseif tabWidget.skillLine == 0 then onVal = shown and learnedMode else onVal = shown and not learnedMode and currentProf == tabWidget.skillLine end
        if tabWidget.SetChecked then tabWidget:SetChecked(onVal and true or false) end
    end
end

function RecipeBrowserWindow.bindNativeTab(resolvedValue)
    if nativeHooked[resolvedValue] then return end
    nativeHooked[resolvedValue] = true
    local function hide()
        ns.CurrencyPanel.Hide()
        if panelFrameEntry and panelFrameEntry.attached then panelFrameEntry:Hide() end
    end
    pcall(resolvedValue.HookScript, resolvedValue, "OnMouseDown", hide)
    pcall(resolvedValue.HookScript, resolvedValue, "OnMouseUp", hide)
    pcall(resolvedValue.HookScript, resolvedValue, "OnClick", hide)
end

function RecipeBrowserWindow.sideTabs()
    local list = {}
    for _, tabWidget in ipairs(buildJournalTabButtons) do list[#list + 1] = tabWidget end
    for _, tabWidget in ipairs(RecipeBrowserWindow.resolveNativeTabs()) do list[#list + 1] = tabWidget end
    if ProfessionsFrameTabSideBar and ProfessionsFrameTabSideBar.Tabs then
        for _, tabWidget in pairs(ProfessionsFrameTabSideBar.Tabs) do list[#list + 1] = tabWidget end
    end
    return list
end

function RecipeBrowserWindow.resolveLowestExistingTab()
    local lowest, lowestBottom
    local function consider(resolvedValue)
        if resolvedValue and resolvedValue:IsShown() and resolvedValue.GetBottom then
            local b = resolvedValue:GetBottom()
            if b and (not lowestBottom or b < lowestBottom) then lowest, lowestBottom = resolvedValue, b end
        end
    end
    for _, resolvedValue in ipairs(RecipeBrowserWindow.resolveNativeTabs()) do consider(resolvedValue) end
    if ProfessionsFrameTabSideBar and ProfessionsFrameTabSideBar.Tabs then
        for _, resolvedValue in pairs(ProfessionsFrameTabSideBar.Tabs) do consider(resolvedValue) end
    end
    return lowest
end

function RecipeBrowserWindow.resolveTabStep()
    if not ProfessionsFrame then return 50 end
    local a, b = ProfessionsFrame.ProfessionsOverviewTab, ProfessionsFrame.Professions1Tab
    if a and b and a:GetTop() and b:GetTop() then
        local stateFlag = a:GetTop() - b:GetTop()
        if stateFlag > 20 and stateFlag < 120 then return stateFlag end
    end
    return 50
end

function RecipeBrowserWindow.isLinkedTradeSkill()
    if C_TradeSkillUI then
        if type(C_TradeSkillUI.IsTradeSkillLinked) == "function" then
            local ok, linked = pcall(C_TradeSkillUI.IsTradeSkillLinked)
            if ok and linked then return true end
        end
        if type(C_TradeSkillUI.IsTradeSkillGuild) == "function" then
            local ok, guild = pcall(C_TradeSkillUI.IsTradeSkillGuild)
            if ok and guild then return true end
        end
    elseif type(IsTradeSkillLinked) == "function" then
        local ok, linked = pcall(IsTradeSkillLinked)
        if ok and linked then return true end
    end
    return false
end

function RecipeBrowserWindow.hideProfessionSideTabs()
    for index = 1, #buildJournalTabButtons do
        buildJournalTabButtons[index]:Hide()
    end
end

function RecipeBrowserWindow.positionProfessionSideTabs()
    if RecipeBrowserWindow.isLinkedTradeSkill() then
        RecipeBrowserWindow.hideProfessionSideTabs()
        return
    end
    local hostFrame = RecipeBrowserWindow.resolveHostFrame()
    if not hostFrame then return end
    for _, resolvedValue in ipairs(RecipeBrowserWindow.resolveNativeTabs()) do RecipeBrowserWindow.bindNativeTab(resolvedValue) end

    local learned = scanLearnedProfessionIDs()

    local wanted = {
        { id = 0, icon = "Interface\\Icons\\INV_Scroll_03" },
        { id = -2, icon = "Interface\\Icons\\Spell_ChargePositive" },
        { id = -3, icon = "Interface\\Icons\\INV_Misc_Coin_01" },
    }
    for _, anchorTarget in ipairs(PROFESSIONS) do
        if not learned[anchorTarget.id] and ns.Data[anchorTarget.id] then wanted[#wanted + 1] = anchorTarget end
    end

    wanted[#wanted + 1] = { id = -1, icon = "Interface\\Icons\\INV_Misc_Gear_01" }

    local anchor = RecipeBrowserWindow.resolveLowestExistingTab()
    local step = RecipeBrowserWindow.resolveTabStep()
    local frameBottom = hostFrame:GetBottom() or 0
    local topTab = hostFrame.ProfessionsOverviewTab
    if type(topTab) ~= "table" or not topTab.GetTop or not topTab:IsShown() then topTab = nil end

    local below = 0
    if anchor and anchor:GetBottom() then
        below = math.floor((anchor:GetTop() - frameBottom) / step) - 1
    end
    local perCol = 99
    if topTab and topTab:GetTop() then
        perCol = math.max(1, math.floor((topTab:GetTop() - frameBottom) / step))
    end
    local useSideColumn = anchor and topTab and #wanted > below

    local leftScale = 1
    if ns.DB.tabPos == "left" then
        local room = math.max(1, (hostFrame:GetHeight() or 600) - 80)
        leftScale = math.min(1, room / (#wanted * step))
    end

    for index, anchorTarget in ipairs(wanted) do
        local tabWidget = buildJournalTabButtons[index] or RecipeBrowserWindow.buildTab(index, hostFrame)
        if tabWidget:GetParent() ~= hostFrame then tabWidget:SetParent(hostFrame) end
        tabWidget.skillLine = anchorTarget.id
        if tabWidget.Icon then
            tabWidget.Icon:SetTexture(anchorTarget.icon)

            local size = ns.DB.iconSize or 30
            tabWidget.Icon:SetSize(size, size)
            tabWidget.Icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        end
        tabWidget:ClearAllPoints()
        tabWidget:SetScale(ns.DB.tabPos == "left" and leftScale or 1)
        local w = (anchor and anchor:GetWidth()) or tabWidget:GetWidth() or 40
        if ns.DB.tabPos == "left" then
            local s = leftScale

            tabWidget:SetPoint("TOPRIGHT", hostFrame, "TOPLEFT", 2 / s, -70 / s - (index - 1) * step)
        elseif ns.DB.tabPos == "bottom" then

            tabWidget:SetPoint("TOPLEFT", hostFrame, "BOTTOMLEFT", 70 + (index - 1) * (w + 4), 2)
        elseif useSideColumn then

            local columnIndex = 1 + math.floor((index - 1) / perCol)
            local rowWidget = (index - 1) % perCol
            tabWidget:SetPoint("TOPLEFT", topTab, "TOPLEFT", columnIndex * (w + 2), -rowWidget * step)
        elseif anchor then
            tabWidget:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -index * step)
        else
            tabWidget:SetPoint("TOPLEFT", hostFrame, "TOPRIGHT", 0, -60 - (index - 1) * step)
        end
        tabWidget:Show()
        RecipeBrowserWindow.bindTabFlip(tabWidget)
        RecipeBrowserWindow.commitTabFlip(tabWidget)
    end
    for index = #wanted + 1, #buildJournalTabButtons do buildJournalTabButtons[index]:Hide() end
    ns.UpdateTabChecks()
end

do
    local hookedBase

    local function read(fn, ...)
        if type(fn) ~= "function" then return nil end
        local ok, value = pcall(fn, ...)
        if ok and not (issecretvalue and issecretvalue(value)) then return value end
    end

    local function usableName(name)
        if type(name) == "string" and name ~= "" and name ~= RETRIEVING_ITEM_INFO then return name end
    end

    local function guardEnchantSlot(slot)
        local mixin = ProfessionsEnchantSlotMixin
        if not slot or not mixin or type(mixin.UpdateAllocationText) ~= "function"
            or slot.UpdateAllocationText ~= mixin.UpdateAllocationText then return end

        local original = slot.UpdateAllocationText
        local pending

        local function stopWaiting()
            local request = pending
            pending = nil
            if not request then return end
            if request.timer then request.timer:Cancel() end
            if request.cancel then request.cancel() end
        end

        local function draw(id, placeholder)
            local name = usableName(read(C_Item and C_Item.GetItemNameByID, id))
                or usableName(read(queryItemInfoAPI, id))
            local count = read(ItemUtil and ItemUtil.GetCraftingReagentCount, id) or read(queryItemCountAPI, id)
            local text = name or placeholder
            if type(count) == "number" and TRADESKILL_REAGENT_COUNT then
                text = TRADESKILL_REAGENT_COUNT:format(count, 1) .. " " .. text
            end
            slot:SetNameText(text)
            return name
        end

        function slot:UpdateAllocationText(...)
            if RecipeBrowserWindow.isLinkedTradeSkill() then
                stopWaiting()
                return original(self, ...)
            end
            local item = self.allocationItem
            if not item or usableName(read(item.GetItemName, item)) then
                stopWaiting()
                return original(self, ...)
            end

            local id = read(item.GetItemID, item)
            if type(id) ~= "number" or id <= 0 then
                stopWaiting()
                self:SetNameText(UNKNOWN or L.loadingInfo)
                return
            end
            if draw(id, L.loadingInfo) then
                stopWaiting()
                return
            end
            if pending and pending.item == item and pending.id == id then return end
            stopWaiting()

            local request = { item = item, id = id }
            pending = request
            local function finish(loaded)
                if pending ~= request then return end
                if loaded then request.cancel = nil end
                stopWaiting()
                if slot.allocationItem == item and read(item.GetItemID, item) == id then
                    if usableName(read(item.GetItemName, item)) then
                        original(slot)
                    else
                        draw(id, "#" .. id)
                    end
                end
            end
            local target = read(Item and Item.CreateFromItemID, Item, id)
            if target then
                request.cancel = read(target.ContinueWithCancelOnItemLoad, target, function() finish(true) end)
            end
            if pending == request then
                if not request.cancel then RecipeBrowserWindow.requestItem(id) end
                request.timer = C_Timer.NewTimer(5, function() finish(false) end)
            end
        end
    end

    function RecipeBrowserWindow.watchEnchantSlot()
        local base = ProfessionsRecipeSlotBaseMixin
        if base and type(base.Init) == "function" and base ~= hookedBase then
            hooksecurefunc(base, "Init", guardEnchantSlot)
            hookedBase = base
        end
        local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
        guardEnchantSlot(page and page.SchematicForm and page.SchematicForm.enchantSlot)
    end
end

local hookedHosts = setmetatable({}, { __mode = "k" })

function RecipeBrowserWindow.onProfessionsFrameReady()
    RecipeBrowserWindow.watchEnchantSlot()

    for _, frameName in ipairs(HOST_FRAME_NAMES) do
        local hostFrame = _G[frameName]
        if type(hostFrame) == "table" and hostFrame.HookScript and not hookedHosts[hostFrame] then
            hookedHosts[hostFrame] = true
            hostFrame:HookScript("OnShow", function()
                C_Timer.After(0, RecipeBrowserWindow.positionProfessionSideTabs)
                C_Timer.After(0.3, RecipeBrowserWindow.positionProfessionSideTabs)
            end)
            hostFrame:HookScript("OnHide", function()
                ns.CurrencyPanel.Hide()
                if panelFrameEntry and panelFrameEntry.attached then panelFrameEntry:Hide() end
                if ns.LevelingPanel and ns.LevelingPanel.OnHostHidden then ns.LevelingPanel.OnHostHidden() end

                C_Timer.After(0, RecipeBrowserWindow.positionProfessionSideTabs)
            end)
            if hostFrame:IsShown() then C_Timer.After(0, RecipeBrowserWindow.positionProfessionSideTabs) end
        end
    end
end

ns.RecipeCatalogIndex.onDataChanged(function()
    wipe(searchBlobs)
    if not panelFrameEntry then return end
    if selectedRecipe then

        local spellID, found = selectedRecipe[R_SPELL], nil
        for _, p in pairs(ns.Data) do
            for _, r in ipairs(p.recipes) do
                if r[R_SPELL] == spellID then found = r break end
            end
            if found then break end
        end
        selectedRecipe = found
    end
    if panelFrameEntry:IsShown() and currentProf and ns.Data[currentProf] then RecipeBrowserWindow.refreshActiveView() end
end)

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("TRADE_SKILL_SHOW")
eventFrame:RegisterEvent("SKILL_LINES_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame, "TRADE_SKILL_DATA_SOURCE_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame, "TRADE_SKILL_LIST_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame, "GLOBAL_MOUSE_DOWN")
pcall(eventFrame.RegisterEvent, eventFrame, "CRAFT_SHOW")
eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            RecipeBrowserWindow.watchEnchantSlot()
            bootstrapDB()
            if ns.RegisterBlizzardSettings then ns.RegisterBlizzardSettings() end
            if ns.RecipeCatalogIndex.loadSharedData then ns.RecipeCatalogIndex.loadSharedData() end
        elseif arg1 == "Blizzard_ProfessionsTemplates" then
            RecipeBrowserWindow.watchEnchantSlot()
        elseif arg1 == "Blizzard_Professions" or arg1 == "Blizzard_TradeSkillUI" or arg1 == "Blizzard_CraftUI" then
            RecipeBrowserWindow.onProfessionsFrameReady()
        end
    elseif event == "PLAYER_LOGIN" then
        RecipeBrowserWindow.onProfessionsFrameReady()
    elseif event == "TRADE_SKILL_SHOW" or event == "CRAFT_SHOW" then
        RecipeBrowserWindow.onProfessionsFrameReady()
        if panelFrameEntry and panelFrameEntry.attached then panelFrameEntry:Hide() end
        if RecipeBrowserWindow.isLinkedTradeSkill() then
            ns.CurrencyPanel.Hide()
            RecipeBrowserWindow.hideProfessionSideTabs()
            if ns.LevelingPanel and ns.LevelingPanel.OnHostHidden then ns.LevelingPanel.OnHostHidden() end
        else
            C_Timer.After(0.1, RecipeBrowserWindow.positionProfessionSideTabs)
            if ns.LevelingPanel and ns.LevelingPanel.OnHostShown then ns.LevelingPanel.OnHostShown() end
        end
    elseif event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
        ns.CurrencyPanel.Hide()
        if panelFrameEntry and panelFrameEntry.attached then panelFrameEntry:Hide() end
        if RecipeBrowserWindow.isLinkedTradeSkill() then
            RecipeBrowserWindow.hideProfessionSideTabs()
            if ns.LevelingPanel and ns.LevelingPanel.OnHostHidden then ns.LevelingPanel.OnHostHidden() end
        else
            C_Timer.After(0.1, RecipeBrowserWindow.positionProfessionSideTabs)

            if ns.LevelingPanel and ns.LevelingPanel.OnHostShown then ns.LevelingPanel.OnHostShown() end
        end
    elseif event == "GLOBAL_MOUSE_DOWN" then

        if panelFrameEntry and panelFrameEntry:IsShown() and panelFrameEntry.attached then
            local others = RecipeBrowserWindow.resolveNativeTabs()
            if ProfessionsFrameTabSideBar and ProfessionsFrameTabSideBar.Tabs then
                for _, resolvedValue in pairs(ProfessionsFrameTabSideBar.Tabs) do others[#others + 1] = resolvedValue end
            end
            for _, resolvedValue in ipairs(others) do
                if resolvedValue:IsShown() and resolvedValue:IsMouseOver() then panelFrameEntry:Hide() break end
            end
        end
    elseif event == "TRADE_SKILL_LIST_UPDATE" then
        if panelFrameEntry and panelFrameEntry:IsShown() and learnedMode and not ns.listUpdatePending then
            ns.listUpdatePending = true
            C_Timer.After(0.5, function()
                ns.listUpdatePending = nil
                if not (panelFrameEntry:IsShown() and learnedMode) then return end
                local entityID, rank = RecipeBrowserWindow.resolveCurrentTradeSkillLine()
                if entityID == currentProf then
                    RecipeBrowserWindow.syncLearned()
                    skillEntry = rank or skillEntry
                    RecipeBrowserWindow.refreshActiveView()
                end
            end)
        end
    elseif event == "SKILL_LINES_CHANGED" then
        local hostFrame = RecipeBrowserWindow.resolveHostFrame()
        if hostFrame and hostFrame:IsShown() then C_Timer.After(0.1, RecipeBrowserWindow.positionProfessionSideTabs) end
    end
end)

function RecipeBrowserWindow.collectReagentUsage(itemID)
    if not (ns.DB and ns.DB.reagentTooltip) or not itemID then return nil end
    constructRecipeLookupIndex()
    local list = ns.GetReagentIndex()[itemID]
    if not list or #list == 0 then return nil end
    local byProf, order = {}, {}
    for _, r in ipairs(list) do
        local profIDVal = ns.ResolveRecipeProfessionKey()[r]
        if RecipeBrowserWindow.isUnreleased(r) then profIDVal = nil end
        if ns.DB.hideOtherFaction and hasOtherFaction(r) then profIDVal = nil end
        if profIDVal then
            if not byProf[profIDVal] then byProf[profIDVal] = {}; order[#order + 1] = profIDVal end
            table.insert(byProf[profIDVal], r)
        end
    end
    if #order == 0 then return nil end
    return byProf, order
end

function ns.CoversReagentUsage(tooltip, itemID)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return false end
    return RecipeBrowserWindow.collectReagentUsage(tonumber(itemID)) ~= nil
end

function RecipeBrowserWindow.appendReagentUsageLines(tooltip, itemID)
    local byProf, order = RecipeBrowserWindow.collectReagentUsage(itemID)
    if not byProf then return end
    table.sort(order, function(a, b) return #byProf[a] > #byProf[b] end)
    tooltip:AddLine(" ")
    tooltip:AddLine("|cff66ccff" .. L.usedIn .. "|r")
    local shift = IsShiftKeyDown and IsShiftKeyDown()
    for _, profIDVal in ipairs(order) do
        local anchorTarget = PROF_BY_ID[profIDVal]
        local recipes = byProf[profIDVal]
        tooltip:AddLine(L.usedInLine:format(anchorTarget and resolveProfName(anchorTarget) or "?", #recipes), 1, 0.82, 0)
        if shift then
            RecipeBrowserWindow.sortRecipeEntryList(recipes)
            for index = 1, math.min(8, #recipes) do
                local r = recipes[index]
                tooltip:AddDoubleLine("  " .. resolveRecipeName(r), r[R_ORANGE], 1, 1, 1, 1, 0.5, 0.25)
            end
            if #recipes > 8 then tooltip:AddLine(L.andMore:format(#recipes - 8), 0.6, 0.6, 0.6) end
        end
    end
    if not shift then tooltip:AddLine(L.shiftForList, 0.5, 0.5, 0.5) end

    if ns.NoteTooltipLines then ns.NoteTooltipLines(tooltip) end
end

function RecipeBrowserWindow.onItemTooltip(tooltip, payloadData2)
    if not bzTipsOn() then return end

    pcall(function()
        if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
        local entityID = payloadData2 and payloadData2.id
        if not entityID and type(tooltip.GetItem) == "function" then
            local _, link = tooltip:GetItem()
            if type(link) == "string" and not (issecretvalue and issecretvalue(link)) then
                entityID = tonumber(link:match("item:(%d+)"))
            end
        end
        RecipeBrowserWindow.appendReagentUsageLines(tooltip, tonumber(entityID))
    end)
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, RecipeBrowserWindow.onItemTooltip)
elseif GameTooltip and GameTooltip.HookScript then
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", function(tt) RecipeBrowserWindow.onItemTooltip(tt, nil) end)
end

function ns.RefreshTexts()
    if panelFrameEntry then
        if panelFrameEntry.search.Instructions then panelFrameEntry.search.Instructions:SetText(L.search) end
        for _, checkWidget in ipairs(panelFrameEntry.checks or {}) do checkWidget.label:SetText(L[checkWidget.labelKey]) end
        if panelFrameEntry.currencyTab then panelFrameEntry.currencyTab:SetText(L.currencyTab) end
        panelFrameEntry.expandAll:SetText(L.expandAll)
        panelFrameEntry.collapseAll:SetText(L.collapseAll)
        if panelFrameEntry.reagentLabel then panelFrameEntry.reagentLabel:SetText(L.reagents) end
        if panelFrameEntry.detail and panelFrameEntry.detail.mapBtn then panelFrameEntry.detail.mapBtn:SetText(L.findOnMap) end
        panelFrameEntry.empty:SetText(L.noRecipes)
        if panelFrameEntry:IsShown() and currentProf then ns.OpenProfession(currentProf, learnedMode, skillEntry) end
    end
    if ns.settingsFrame then ns.settingsFrame:UpdateTexts() end
end

function ns.ShowStandaloneSwitcher()
    if not panelFrameEntry then return end
    if not switcher then
        switcher = CreateFrame("Frame", nil, panelFrameEntry)
        switcher:SetSize(1, 1)
        switcher:SetPoint("TOPLEFT", panelFrameEntry, "TOPRIGHT", 2, -60)
        switcher.buttons = {}
        for index, anchorTarget in ipairs(PROFESSIONS) do
            local b = CreateFrame("Button", nil, switcher, "BackdropTemplate")
            b:SetSize(32, 32)
            b:SetPoint("TOPLEFT", 0, -(index - 1) * 36)
            ns.UIKit:ApplyBackdrop(b, 1, 1)
            b:SetBackdropColor(unpack(Theme.bg))
            b:SetBackdropBorderColor(unpack(Theme.border))
            local icVal = b:CreateTexture(nil, "ARTWORK")
            icVal:SetPoint("TOPLEFT", 3, -3)
            icVal:SetPoint("BOTTOMRIGHT", -3, 3)
            icVal:SetTexture(anchorTarget.icon)
            icVal:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b:SetScript("OnClick", function() ns.OpenProfession(anchorTarget.id) end)
            b:SetScript("OnEnter", function(self)
                self:SetBackdropBorderColor(unpack(Theme.accent))
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(resolveProfName(anchorTarget), unpack(Theme.accent))
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function(self)
                self:SetBackdropBorderColor(unpack(Theme.border))
                GameTooltip_Hide()
            end)
            switcher.buttons[index] = b
        end
        local cfgBtn = CreateFrame("Button", nil, switcher, "BackdropTemplate")
        cfgBtn:SetSize(32, 32)
        cfgBtn:SetPoint("TOPLEFT", 0, -(#PROFESSIONS * 36 + 6))
        ns.UIKit:ApplyBackdrop(cfgBtn, 1, 1)
        cfgBtn:SetBackdropColor(unpack(Theme.bg))
        cfgBtn:SetBackdropBorderColor(unpack(Theme.border))
        local cfgIc = cfgBtn:CreateTexture(nil, "ARTWORK")
        cfgIc:SetPoint("TOPLEFT", 3, -3)
        cfgIc:SetPoint("BOTTOMRIGHT", -3, 3)
        cfgIc:SetTexture("Interface\\Icons\\INV_Gizmo_02")
        cfgIc:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        cfgBtn:SetScript("OnClick", function()
            if ns.ToggleSettings then ns.ToggleSettings() end
        end)
        cfgBtn:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(unpack(Theme.accent))
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("BayzUI - Professions", 0.922, 0.659, 0.416)
            GameTooltip:AddLine((SETTINGS or "설정") .. " (/bzpr config)", 0.929, 0.957, 0.969)
            GameTooltip:Show()
        end)
        cfgBtn:SetScript("OnLeave", function(self)
            self:SetBackdropBorderColor(unpack(Theme.border))
            GameTooltip_Hide()
        end)
        switcher.cfgBtn = cfgBtn
        ns.switcher = switcher
    end
    switcher:SetShown(not panelFrameEntry.attached)
end

ns.CreateStyledButton = RecipeBrowserWindow.createRecipeFlatButton
ns.Refresh = RecipeBrowserWindow.refreshActiveView
ns.ResetBrowserScroll = function() scrollOffset = 0 end
ns.LayoutTabs = RecipeBrowserWindow.positionProfessionSideTabs
ns.GetBrowserMainFrame = function() return panelFrameEntry end
ns.GetSelectedProfessionKey = function() return currentProf end
ns.GetProfessionSideTabButtons = function() return buildJournalTabButtons end

RecipeBrowserWindow.GetSelectedProfessionKey = ns.GetSelectedProfessionKey
RecipeBrowserWindow.GetBrowserMainFrame = ns.GetBrowserMainFrame
RecipeBrowserWindow.GetProfessionSideTabButtons = ns.GetProfessionSideTabButtons
RecipeBrowserWindow.CreateStyledButton = ns.CreateStyledButton
