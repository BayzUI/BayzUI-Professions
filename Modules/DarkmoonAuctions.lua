local _, ns = ...
local Prices = ns.Leveling.Prices
local Auctions = {}
ns.DarkmoonAuctions = Auctions

local query
local frame = CreateFrame("Frame")
local events = {
    "AUCTION_HOUSE_CLOSED",
    "COMMODITY_SEARCH_RESULTS_UPDATED", "COMMODITY_SEARCH_RESULTS_ADDED",
    "ITEM_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_ADDED",
}
for _, event in ipairs(events) do pcall(frame.RegisterEvent, frame, event) end

local function call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, result = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(result)) then return result end
end

local function number(value)
    if not (issecretvalue and issecretvalue(value)) then return tonumber(value) end
end

function Auctions.GetSnapshot()
    if ns.NoAuctions and ns.NoAuctions() then return nil end
    return ns.DB and ns.DB.darkmoonMarket and ns.DB.darkmoonMarket[Prices.MarketKey()]
end

function Auctions.GetProgress()
    if query then return query.index - 1, #query.ids end
end

local function complete(job, closed)
    query = nil
    local matches = job.neutral
        and (Prices.NeutralMarketKey and Prices.NeutralMarketKey() == job.market)
        or (not job.neutral and Prices.MarketKey() == job.market)
    if job.completed > 0 and matches then
        ns.DB.darkmoonMarket = ns.DB.darkmoonMarket or {}
        ns.DB.darkmoonMarket[job.market] = { items = job.items, time = job.started }
    end
    job.changed(closed and "closed" or (job.completed < #job.ids and "partial" or nil))
end

local function sameKey(a, b)
    return type(a) == "table" and a.itemID == b.itemID
        and (a.itemLevel or 0) == (b.itemLevel or 0) and (a.itemSuffix or 0) == (b.itemSuffix or 0)
        and (a.battlePetSpeciesID or 0) == (b.battlePetSpeciesID or 0)
end

local advance
local function readResults(job)
    local api, key = C_AuctionHouse, job.key
    local commodity = job.commodity
    local arg = commodity and key.itemID or key
    local getCount = commodity and api.GetNumCommoditySearchResults or api.GetNumItemSearchResults
    local getRow = commodity and api.GetCommoditySearchResultInfo or api.GetItemSearchResultInfo
    local count = number(call(getCount, arg))
    if not count or not job.received then return end
    local full = commodity and api.HasFullCommoditySearchResults or api.HasFullItemSearchResults
    if full and not call(full, arg) then return end

    local quantities, seen = {}, {}
    for index = 1, count do
        local row = call(getRow, arg, index)
        if type(row) ~= "table" then return end
        local price, quantity
        if commodity then
            price = number(row.unitPrice)
            quantity = (number(row.quantity) or 0) - (number(row.numOwnerItems) or 0)
        else
            local auction = number(row.auctionID)
            if not row.containsOwnerItem and not row.containsAccountItem and auction and not seen[auction] then
                price, quantity = number(row.buyoutAmount), number(row.quantity) or 1
                seen[auction] = true
            end
        end
        if price and price > 0 and quantity and quantity > 0 then
            quantities[price] = (quantities[price] or 0) + quantity
        end
    end
    local rows = {}
    for price, quantity in pairs(quantities) do rows[#rows + 1] = { price, quantity } end
    table.sort(rows, function(a, b) return a[1] < b[1] end)
    job.items[key.itemID] = rows
    job.completed = job.completed + 1
    job.key = nil
    job.index = job.index + 1
    C_Timer.After(.65, function() advance(job) end)
    return true
end

local function ready(api)
    return not api.IsThrottledMessageSystemReady or call(api.IsThrottledMessageSystemReady) == true
end

local function poll(job, key)
    if query ~= job or job.key ~= key then return end
    if readResults(job) then return end
    if GetTime() >= job.deadline then
        job.key = nil
        job.index = job.index + 1
        advance(job)
        return
    end
    local api = C_AuctionHouse
    if job.received and ready(api) and GetTime() >= job.nextPage then
        local request = job.commodity and api.RequestMoreCommoditySearchResults or api.RequestMoreItemSearchResults
        if request then
            job.nextPage = GetTime() + .8
            call(request, job.commodity and key.itemID or key)
        end
    end
    C_Timer.After(.2, function() poll(job, key) end)
end

advance = function(job)
    if query ~= job then return end
    if not Prices.AuctionOpen() then complete(job, true); return end
    local item = job.ids[job.index]
    if not item then complete(job); return end
    local api = C_AuctionHouse
    if not ready(api) then
        job.readyUntil = job.readyUntil or GetTime() + 18
        if GetTime() >= job.readyUntil then complete(job); return end
        C_Timer.After(.4, function() advance(job) end)
        return
    end
    job.readyUntil = nil
    local itemLevel = 0
    if C_Item and call(C_Item.IsEquippableItem, item) then
        itemLevel = number(call(C_Item.GetDetailedItemLevelInfo, "item:" .. item)) or 0
    end
    local key = call(api.MakeItemKey, item, itemLevel)
        or { itemID = item, itemLevel = itemLevel, itemSuffix = 0, battlePetSpeciesID = 0 }
    job.key, job.received, job.deadline, job.nextPage = key, false, GetTime() + 12, 0
    local ok = pcall(api.SendSearchQuery, key, job.sorts, true)
    if not ok then complete(job); return end
    C_Timer.After(.2, function() poll(job, key) end)
end

frame:SetScript("OnEvent", function(_, event, arg)
    local job = query
    if not job then return end
    if event == "AUCTION_HOUSE_CLOSED" then complete(job, true); return end
    if not job.key then return end
    local commodity = event:find("^COMMODITY") ~= nil
    if (commodity and arg == job.key.itemID) or (not commodity and sameKey(arg, job.key)) then
        job.commodity, job.received = commodity, true
    end
end)

function Auctions.Scan(ids, changed)
    if query then return "busy" end
    if not Prices.AuctionOpen() then return "closed" end
    local api = C_AuctionHouse
    if not (api and api.SendSearchQuery and api.GetNumCommoditySearchResults and api.GetCommoditySearchResultInfo
        and api.GetNumItemSearchResults and api.GetItemSearchResultInfo
        and api.HasFullCommoditySearchResults and api.HasFullItemSearchResults) then return "unsupported" end
    if #ids == 0 then return "empty" end
    if C_Item and C_Item.RequestLoadItemDataByID then
        for _, id in ipairs(ids) do call(C_Item.RequestLoadItemDataByID, id) end
    end
    local order = Enum and Enum.AuctionHouseSortOrder
    local isNeutral = Prices.IsNeutralAuction and Prices.IsNeutralAuction() or false
    local market = isNeutral and (Prices.NeutralMarketKey and Prices.NeutralMarketKey()) or Prices.MarketKey()
    query = {
        ids = ids, index = 1, items = {}, completed = 0, changed = changed,
        market = market, neutral = isNeutral, started = (GetServerTime and GetServerTime()) or time(),
        sorts = { { sortOrder = order and order.Price or 0, reverseSort = false } },
    }
    advance(query)
end
