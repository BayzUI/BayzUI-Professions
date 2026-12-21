local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, pcall, rawget, setmetatable =
    type, pairs, ipairs, tonumber, tostring, pcall, rawget, setmetatable
local floor = math.floor

local Badges = {}
ns.VendorAHBadges = Badges

local function isSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function plainStr(v)
    if type(v) ~= "string" or v == "" or isSecret(v) then return nil end
    return v
end

local function plainNum(v)
    if type(v) ~= "number" or isSecret(v) or v ~= v then return nil end
    return v
end

local function isEnabled()
    return not ns.DB or ns.DB.vendorAhBadges ~= false
end

local function knownPattern()
    local pat = plainStr(rawget(_G, "ITEM_SPELL_KNOWN"))
    if pat then return pat end
    return "Already known"
end

local function hasKnownLine(lines)
    if type(lines) ~= "table" then return false end
    local pat = knownPattern()
    for i = 1, #lines do
        local row = lines[i]
        local txt = type(row) == "table" and plainStr(row.leftText) or plainStr(row)
        if txt and (txt == pat or txt:find(pat, 1, true) ~= nil) then
            return true
        end
    end
    return false
end

local function readTooltipLines(kind, index)
    local tipInfo = rawget(_G, "C_TooltipInfo")
    if type(tipInfo) ~= "table" then return nil end
    local ok, data
    if kind == "merchant" and type(tipInfo.GetMerchantItem) == "function" then
        ok, data = pcall(tipInfo.GetMerchantItem, index)
    elseif kind == "auction" and type(tipInfo.GetAuctionItem) == "function" then
        ok, data = pcall(tipInfo.GetAuctionItem, "list", index)
    elseif kind == "itemID" and type(tipInfo.GetItemByID) == "function" then
        ok, data = pcall(tipInfo.GetItemByID, index)
    end
    if ok and type(data) == "table" and type(data.lines) == "table" then
        return data.lines
    end
    return nil
end

function Badges.Classify(itemID, itemName, tooltipLines)
    if not isEnabled() then return nil end
    if hasKnownLine(tooltipLines) then
        return "known"
    end
    local id = plainNum(itemID)
    local name = plainStr(itemName)
    if not id or not name then return nil end

    local RS = ns.RecipeStatus
    if type(RS) ~= "table" or type(RS.findRecipe) ~= "function" then return nil end
    local ok, found = pcall(RS.findRecipe, id, name)
    if not ok or type(found) ~= "table" or type(found.row) ~= "table" then return nil end

    local r, skillLine = found.row, found.skillLine
    local spellID = r[ns.R_SPELL]
    local need = r[ns.R_ORANGE] or 0

    local mine = type(RS.myRecord) == "function" and RS.myRecord() or nil
    local myProf = mine and type(mine.profs) == "table" and mine.profs[skillLine] or nil
    local known = myProf and type(myProf.spells) == "table" and spellID and myProf.spells[spellID] and true or false
    if not known and spellID and type(IsPlayerSpell) == "function" then
        local okSp, res = pcall(IsPlayerSpell, spellID)
        if okSp and res and not isSecret(res) then known = true end
    end
    if known then return "known" end

    local ranks = type(RS.currentRanks) == "function" and RS.currentRanks() or nil
    local rank = ranks and plainNum(ranks[skillLine]) or nil
    if rank ~= nil and rank >= need then
        return "learnable"
    end

    local db = type(RS.knownDB) == "function" and RS.knownDB() or nil
    local me = type(RS.playerKey) == "function" and RS.playerKey() or nil
    if type(db) == "table" and spellID then
        for key, rec in pairs(db) do
            if key ~= me and type(rec) == "table" and type(rec.profs) == "table" then
                local prof = rec.profs[skillLine]
                if type(prof) == "table" and type(prof.spells) == "table" and prof.spells[spellID] then
                    return "altKnown"
                end
            end
        end
    end
    return nil
end

local BADGE_STYLE = {
    known     = { glyph = "✓", r = 0.28, g = 0.90, b = 0.42, bgR = 0.05, bgG = 0.22, bgB = 0.10, dim = 0.52 },
    learnable = { glyph = "★", r = 1.00, g = 0.84, b = 0.18, bgR = 0.24, bgG = 0.18, bgB = 0.04, dim = 1.00 },
    altKnown  = { glyph = "◆", r = 0.48, g = 0.82, b = 0.98, bgR = 0.06, bgG = 0.16, bgB = 0.24, dim = 0.85 },
}

local overlays = setmetatable({}, { __mode = "k" })

local modernRows = setmetatable({}, { __mode = "k" })

local function modernCellIcon(button)
    if type(button) ~= "table" then return nil end
    local cells = rawget(button, "cells")
    if type(cells) == "table" then
        for i = 1, #cells do
            local cell = cells[i]
            if type(cell) == "table" then
                if cell.Icon then return cell.Icon end
                if cell.icon then return cell.icon end
            end
        end
    end
    return nil
end

local function iconOf(button)
    if type(button) ~= "table" then return nil end
    if button.icon then return button.icon end
    if button.Icon then return button.Icon end
    local cellIcon = modernCellIcon(button)
    if cellIcon then return cellIcon end
    local name = type(button.GetName) == "function" and button:GetName() or nil
    if type(name) == "string" then
        return rawget(_G, name .. "IconTexture") or rawget(_G, name .. "Icon")
    end
    return nil
end

local function ensureOverlay(button, anchor)
    local ov = overlays[button]
    local target = (type(anchor) == "table" and anchor) or button
    if ov then
        if target and ov._bzAnchor ~= target and type(ov.ClearAllPoints) == "function" then
            ov:ClearAllPoints()
            ov:SetPoint("TOPRIGHT", target, "TOPRIGHT", 1, 1)
            ov._bzAnchor = target
        end
        return ov
    end
    if type(CreateFrame) ~= "function" then return nil end
    local ok, f = pcall(CreateFrame, "Frame", nil, button)
    if not ok or not f then return nil end
    f:SetSize(16, 16)
    f:SetPoint("TOPRIGHT", target, "TOPRIGHT", 1, 1)
    f._bzAnchor = target
    if f.SetFrameLevel and type(button.GetFrameLevel) == "function" then
        pcall(f.SetFrameLevel, f, (button:GetFrameLevel() or 1) + 5)
    end
    if f.EnableMouse then f:EnableMouse(false) end
    local bg = f:CreateTexture(nil, "ARTWORK")
    bg:SetAllPoints()
    bg:SetColorTexture(0.06, 0.10, 0.14, 0.90)
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", 0, 0)
    if fs.SetJustifyH then fs:SetJustifyH("CENTER") end
    f.bg = bg
    f.text = fs
    f:Hide()
    overlays[button] = f
    return f
end

local function applyOverlay(button, state, anchor)
    if type(button) ~= "table" then return end
    local ov = overlays[button]
    local icon = iconOf(button)
    local style = state and BADGE_STYLE[state] or nil
    if not style then
        if ov then ov:Hide() end
        if icon and type(icon.SetAlpha) == "function" and button._bzBadgeDimmed then
            pcall(icon.SetAlpha, icon, 1)
            button._bzBadgeDimmed = nil
        end
        return
    end
    ov = ensureOverlay(button, anchor)
    if not ov then return end
    ov.bg:SetColorTexture(style.bgR, style.bgG, style.bgB, 0.92)
    ov.text:SetText(style.glyph)
    ov.text:SetTextColor(style.r, style.g, style.b)
    ov:Show()
    if icon and type(icon.SetAlpha) == "function" then
        if style.dim < 1 then
            pcall(icon.SetAlpha, icon, style.dim)
            button._bzBadgeDimmed = true
        elseif button._bzBadgeDimmed then
            pcall(icon.SetAlpha, icon, 1)
            button._bzBadgeDimmed = nil
        end
    end
end

local function mayBeLearnableItem(id)
    if not id then return true end
    local cItem = rawget(_G, "C_Item")
    local fn = (type(cItem) == "table" and cItem.GetItemInfoInstant) or rawget(_G, "GetItemInfoInstant")
    if type(fn) ~= "function" then return true end
    local ok, _, _, _, _, _, classID = pcall(fn, id)
    if not ok or type(classID) ~= "number" or isSecret(classID) then return true end
    local recipeCls = (Enum and Enum.ItemClass and Enum.ItemClass.Recipe) or 9
    local miscCls = (Enum and Enum.ItemClass and Enum.ItemClass.Miscellaneous) or 15
    return classID == recipeCls or classID == miscCls
end

local function merchantItemName(idx, id, lines)
    local cmf = rawget(_G, "C_MerchantFrame")
    if type(cmf) == "table" and type(cmf.GetItemInfo) == "function" then
        local ok, info = pcall(cmf.GetItemInfo, idx)
        if ok and type(info) == "table" and plainStr(info.name) then
            return info.name
        end
    end
    if type(GetMerchantItemInfo) == "function" then
        local ok, n = pcall(GetMerchantItemInfo, idx)
        if ok and plainStr(n) then return n end
    end
    if id and C_Item and type(C_Item.GetItemNameByID) == "function" then
        local ok, n = pcall(C_Item.GetItemNameByID, id)
        if ok and plainStr(n) then return n end
    end
    if type(lines) == "table" and type(lines[1]) == "table" and plainStr(lines[1].leftText) then
        return lines[1].leftText
    end
    return nil
end

function Badges.UpdateMerchant()
    local frame = rawget(_G, "MerchantFrame")
    local perPage = plainNum(rawget(_G, "MERCHANT_ITEMS_PER_PAGE")) or 10
    if not isEnabled() or not (frame and type(frame.IsShown) == "function" and frame:IsShown()) then
        for i = 1, perPage do
            applyOverlay(rawget(_G, "MerchantItem" .. i .. "ItemButton"), nil)
        end
        return
    end
    if frame.selectedTab and frame.selectedTab ~= 1 then
        for i = 1, perPage do
            applyOverlay(rawget(_G, "MerchantItem" .. i .. "ItemButton"), nil)
        end
        return
    end
    local page = plainNum(frame.page) or 1
    local numItems = (type(GetMerchantNumItems) == "function" and plainNum(GetMerchantNumItems())) or 0
    for i = 1, perPage do
        local btn = rawget(_G, "MerchantItem" .. i .. "ItemButton")
        if btn then
            local idx = (page - 1) * perPage + i
            if idx <= numItems then
                local link = type(GetMerchantItemLink) == "function" and plainStr(GetMerchantItemLink(idx)) or nil
                local id = link and tonumber(link:match("item:(%d+)")) or nil
                if mayBeLearnableItem(id) then
                    local lines = readTooltipLines("merchant", idx)
                    local name = merchantItemName(idx, id, lines)
                    applyOverlay(btn, Badges.Classify(id, name, lines))
                else
                    applyOverlay(btn, nil)
                end
            else
                applyOverlay(btn, nil)
            end
        end
    end
end

local function itemNameByID(id)
    if not id then return nil end
    local cItem = rawget(_G, "C_Item")
    if type(cItem) == "table" and type(cItem.GetItemNameByID) == "function" then
        local ok, n = pcall(cItem.GetItemNameByID, id)
        if ok and plainStr(n) then return n end
    end
    if type(GetItemInfo) == "function" then
        local ok, n = pcall(GetItemInfo, id)
        if ok and plainStr(n) then return n end
    end
    return nil
end

local function updateClassicAuction()
    local frame = rawget(_G, "AuctionFrame")
    local browse = rawget(_G, "AuctionFrameBrowse")
    local perPage = plainNum(rawget(_G, "NUM_BROWSE_TO_DISPLAY")) or 8
    if not isEnabled() or not (frame and type(frame.IsShown) == "function" and frame:IsShown())
        or (browse and type(browse.IsShown) == "function" and not browse:IsShown()) then
        for i = 1, perPage do
            applyOverlay(rawget(_G, "BrowseButton" .. i .. "Item"), nil)
        end
        return
    end
    local scroll = rawget(_G, "BrowseScrollFrame")
    local offset = (scroll and type(FauxScrollFrame_GetOffset) == "function" and plainNum(FauxScrollFrame_GetOffset(scroll))) or 0
    local batchCount = (type(GetNumAuctionItems) == "function" and plainNum((GetNumAuctionItems("list")))) or 0
    for i = 1, perPage do
        local btn = rawget(_G, "BrowseButton" .. i .. "Item")
        if btn then
            local idx = offset + i
            if idx <= batchCount then
                local link = type(GetAuctionItemLink) == "function" and plainStr(GetAuctionItemLink("list", idx)) or nil
                local id = link and tonumber(link:match("item:(%d+)")) or nil
                if mayBeLearnableItem(id) then
                    local name = type(GetAuctionItemInfo) == "function" and plainStr((GetAuctionItemInfo("list", idx))) or nil
                    local lines = readTooltipLines("auction", idx)
                    if not name then name = itemNameByID(id) end
                    applyOverlay(btn, Badges.Classify(id, name, lines))
                else
                    applyOverlay(btn, nil)
                end
            else
                applyOverlay(btn, nil)
            end
        end
    end
end

local function modernAuctionItemName(itemKey, id)
    local cah = rawget(_G, "C_AuctionHouse")
    if type(cah) == "table" and type(cah.GetItemKeyInfo) == "function" and type(itemKey) == "table" then
        local ok, info = pcall(cah.GetItemKeyInfo, itemKey)
        if ok and type(info) == "table" and plainStr(info.itemName) then
            return info.itemName
        end
    end
    return itemNameByID(id)
end

local function clearModernRows()
    for row in pairs(modernRows) do
        applyOverlay(row, nil)
    end
end

local function updateModernAuction()
    local ah = rawget(_G, "AuctionHouseFrame")
    local browse = ah and ah.BrowseResultsFrame or nil
    local list = browse and browse.ItemList or nil
    local scrollBox = list and list.ScrollBox or nil
    if not isEnabled() or not (ah and type(ah.IsShown) == "function" and ah:IsShown())
        or (browse and type(browse.IsShown) == "function" and not browse:IsShown())
        or not (scrollBox and type(scrollBox.ForEachFrame) == "function") then
        clearModernRows()
        return
    end
    pcall(scrollBox.ForEachFrame, scrollBox, function(row)
        if type(row) ~= "table" then return end
        modernRows[row] = true
        local rowData = (type(row.GetRowData) == "function" and row:GetRowData())
            or row.rowData
            or (type(row.GetElementData) == "function" and row:GetElementData())
        local itemKey = type(rowData) == "table" and rowData.itemKey or nil
        local id = type(itemKey) == "table" and plainNum(itemKey.itemID) or nil
        if id and mayBeLearnableItem(id) then
            local name = modernAuctionItemName(itemKey, id)
            local lines = readTooltipLines("itemID", id)
            local anchor = iconOf(row)
            applyOverlay(row, Badges.Classify(id, name, lines), anchor)
        else
            applyOverlay(row, nil)
        end
    end)
end

function Badges.UpdateAuction()
    updateClassicAuction()
    updateModernAuction()
end

function Badges.RefreshAll()
    pcall(Badges.UpdateMerchant)
    pcall(Badges.UpdateAuction)
end

local classicAuctionHooked = false
local modernAuctionHooked = false
local function tryHookAuction()
    if not classicAuctionHooked and type(hooksecurefunc) == "function" and type(rawget(_G, "AuctionFrameBrowse_Update")) == "function" then
        classicAuctionHooked = true
        pcall(hooksecurefunc, "AuctionFrameBrowse_Update", Badges.UpdateAuction)
    end
    if not modernAuctionHooked then
        local ah = rawget(_G, "AuctionHouseFrame")
        local scrollBox = ah and ah.BrowseResultsFrame and ah.BrowseResultsFrame.ItemList and ah.BrowseResultsFrame.ItemList.ScrollBox or nil
        if scrollBox then
            modernAuctionHooked = true
            if type(scrollBox.RegisterCallback) == "function" then
                pcall(scrollBox.RegisterCallback, scrollBox, "OnDataRangeChanged", Badges.UpdateAuction, Badges)
            end
            if type(hooksecurefunc) == "function" and type(scrollBox.Update) == "function" then
                pcall(hooksecurefunc, scrollBox, "Update", Badges.UpdateAuction)
            end
        end
    end
end

if type(hooksecurefunc) == "function" and type(rawget(_G, "MerchantFrame_UpdateMerchantInfo")) == "function" then
    pcall(hooksecurefunc, "MerchantFrame_UpdateMerchantInfo", Badges.UpdateMerchant)
end
tryHookAuction()

local evFrame = type(CreateFrame) == "function" and CreateFrame("Frame") or nil
if evFrame then
    for _, ev in ipairs({
        "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED",
        "AUCTION_HOUSE_SHOW", "AUCTION_ITEM_LIST_UPDATE", "AUCTION_HOUSE_CLOSED",
        "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED",
        "ITEM_KEY_ITEM_INFO_RECEIVED",
        "NEW_RECIPE_LEARNED", "SKILL_LINES_CHANGED", "ADDON_LOADED",
    }) do
        pcall(evFrame.RegisterEvent, evFrame, ev)
    end
    evFrame:SetScript("OnEvent", function(_, ev, arg1)
        if ev == "ADDON_LOADED" then
            if arg1 == "Blizzard_AuctionUI" or arg1 == "Blizzard_AuctionHouseUI" then tryHookAuction() end
            return
        end
        if ev == "AUCTION_HOUSE_SHOW" then tryHookAuction() end
        if ev == "MERCHANT_SHOW" or ev == "MERCHANT_UPDATE" or ev == "MERCHANT_CLOSED" then
            pcall(Badges.UpdateMerchant)
        elseif ev == "AUCTION_HOUSE_SHOW" or ev == "AUCTION_ITEM_LIST_UPDATE" or ev == "AUCTION_HOUSE_CLOSED"
            or ev == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or ev == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
            pcall(Badges.UpdateAuction)
        elseif ev == "ITEM_KEY_ITEM_INFO_RECEIVED" then
            local ah = rawget(_G, "AuctionHouseFrame")
            if ah and type(ah.IsShown) == "function" and ah:IsShown() then
                pcall(Badges.UpdateAuction)
            end
        else
            local mf = rawget(_G, "MerchantFrame")
            if mf and type(mf.IsShown) == "function" and mf:IsShown() then pcall(Badges.UpdateMerchant) end
            local af = rawget(_G, "AuctionFrame")
            local ah = rawget(_G, "AuctionHouseFrame")
            if (af and type(af.IsShown) == "function" and af:IsShown())
                or (ah and type(ah.IsShown) == "function" and ah:IsShown()) then
                pcall(Badges.UpdateAuction)
            end
        end
    end)
end
