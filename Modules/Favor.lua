local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, pcall, select = type, pairs, ipairs, tonumber, tostring, pcall, select
local floor, ceil, max = math.floor, math.ceil, math.max

local Favor = ns.Favor or {}
ns.Favor = Favor
Favor.listeners = Favor.listeners or {}
Favor.TURN_IN_WINDOW = 3

local function data()
    local d = ns.FavorCrates
    return (type(d) == "table" and type(d.crates) == "table") and d or nil
end

local function prices()
    return ns.Leveling and ns.Leveling.Prices
end

local function plainNumber(v)
    if type(v) ~= "number" then v = tonumber(v) end
    if v == nil then return nil end
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

function Favor.Currency()
    local d = data()
    return d and tonumber(d.currency) or 3402
end

function Favor.OnChanged(fn) Favor.listeners[#Favor.listeners + 1] = fn end
local function changed()
    for _, fn in ipairs(Favor.listeners) do pcall(fn) end
end

function Favor.Have()
    local api = C_CurrencyInfo
    if not (api and api.GetCurrencyInfo) then return nil end
    local ok, info = pcall(api.GetCurrencyInfo, Favor.Currency())
    if not ok or type(info) ~= "table" then return nil end
    return plainNumber(info.quantity)
end

function Favor.Learned(sealed)
    local db = ns.DB and ns.DB.favorRewards
    local v = type(db) == "table" and tonumber(db[sealed]) or nil
    return (v and v > 0) and v or nil
end

local dataFavor
function Favor.Reward(sealed)
    local v = Favor.Learned(sealed)
    if v then return v end
    if not dataFavor then
        dataFavor = {}
        local d = data()
        for _, c in ipairs(d and d.crates or {}) do
            local f = tonumber(c[8])
            if f and f > 0 then dataFavor[c[3]] = f end
        end
    end
    return dataFavor[sealed]
end

function Favor.Learn(sealed, amount)
    amount = plainNumber(amount)
    if not (type(sealed) == "number" and amount and amount > 0 and amount < 100000) or not ns.DB then return false end
    ns.DB.favorRewards = type(ns.DB.favorRewards) == "table" and ns.DB.favorRewards or {}
    if ns.DB.favorRewards[sealed] == amount then return false end
    ns.DB.favorRewards[sealed] = amount
    changed()
    return true
end

function Favor.Fill(crate)
    local P = prices()
    if not (P and P.Auction) then return nil end
    local best, item, count
    for _, b in ipairs(type(crate[7]) == "table" and crate[7] or {}) do
        local unit = tonumber((P.Auction(b[1])))
        if unit and unit > 0 then
            local cost = unit * b[2]
            if not best or cost < best then best, item, count = cost, b[1], b[2] end
        end
    end
    return best, item, count
end

function Favor.Routes(left)
    left = tonumber(left)
    local d, P = data(), prices()
    local out = {}
    if not d then return out end
    local mine = UnitLevel and plainNumber((select(2, pcall(UnitLevel, "player")))) or nil
    for _, c in ipairs(d.crates) do
        local ah = (P and P.Auction) and tonumber((P.Auction(c[1]))) or nil
        if ah and ah <= 0 then ah = nil end
        local fill, item, count = Favor.Fill(c)
        local back = tonumber(c[9]) or 0
        local total = (ah and fill) and max(0, ah + fill - back) or nil
        local favor = Favor.Reward(c[3])
        local level = tonumber(c[10]) or 0
        local crates, needCost
        if total and favor and left and left > 0 then
            crates = ceil(left / favor)
            needCost = crates * total
        end
        out[#out + 1] = { crate = c[1], tier = c[2], sealed = c[3], quest = c[4], ah = ah, fill = fill, item = item,
                          count = count, total = total, favor = favor,
                          per = (total and favor) and (total / favor) or nil, crates = crates, needCost = needCost,
                          level = level, low = (mine and mine > 0 and level > mine) and true or false, row = c }
    end
    table.sort(out, function(a, b)
        if a.low ~= b.low then return not a.low end
        if (a.per ~= nil) ~= (b.per ~= nil) then return a.per ~= nil end
        if a.needCost and b.needCost and a.needCost ~= b.needCost then return a.needCost < b.needCost end
        if a.per and b.per and a.per ~= b.per then return a.per < b.per end
        if (a.total ~= nil) ~= (b.total ~= nil) then return a.total ~= nil end
        if a.total and b.total and a.total ~= b.total then return a.total < b.total end
        if a.tier ~= b.tier then return a.tier < b.tier end
        return a.crate < b.crate
    end)
    return out
end

function Favor.CostOf(text)
    if type(text) ~= "string" then return nil end
    local n = text:match("상인의 호의%s*(%d+)") or text:match("Merchant's Favor%s*(%d+)")
    return tonumber(n)
end

function Favor.RecipeCost(recipe, source)
    local catalog = ns.CurrencyRewards
    local data = catalog and catalog.favor.recipeItems[recipe[ns.R_SPELL]]
    return Favor.CostOf(source) or (data and data[3])
end

function Favor.Plan(need)
    local have = Favor.Have()
    local left = need and max(0, need - (have or 0)) or nil
    local routes = Favor.Routes(left)
    local best = routes[1]
    if not best then return nil end
    local plan = { route = best, routes = routes, need = need, have = have, left = left }
    if best.per and plan.left then
        plan.crates = ceil(plan.left / best.favor)
        plan.cost = plan.crates * best.total
    end
    return plan
end

function Favor.Intake()
    local d = data()
    local side = UnitFactionGroup and UnitFactionGroup("player")
    local row = d and type(d.intake) == "table" and d.intake[side]
    if type(row) ~= "table" then return nil end
    return row[1], row[2], row[3]
end

function Favor.CrateName(row)
    local en = ns.ACTIVE_LANG == "en" or (ns.ACTIVE_LANG ~= "ko" and not ns.IS_KO)
    return (en and row[6] ~= "" and row[6]) or row[5]
end

function Favor.GoodsName(row, item)
    for _, b in ipairs(type(row[7]) == "table" and row[7] or {}) do
        if b[1] == item then
            local en = ns.ACTIVE_LANG == "en" or (ns.ACTIVE_LANG ~= "ko" and not ns.IS_KO)
            return (en and b[4] ~= "" and b[4]) or b[3]
        end
    end
    return ns.ItemName and ns.ItemName(item) or ("#" .. tostring(item))
end

local questSealed, sealedSet
local function indexes()
    if questSealed then return questSealed, sealedSet end
    questSealed, sealedSet = {}, {}
    local d = data()
    for _, c in ipairs(d and d.crates or {}) do
        sealedSet[c[3]] = true
        if tonumber(c[4]) and c[4] > 0 then questSealed[c[4]] = c[3] end
    end
    return questSealed, sealedSet
end
Favor.ResetIndexes = function() questSealed, sealedSet, dataFavor = nil, nil, nil end

local function itemOfLink(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("item:(%d+)"))
end

local function requiredSealed()
    local _, set = indexes()
    local n = GetNumQuestItems and select(2, pcall(GetNumQuestItems)) or 0
    for i = 1, tonumber(n) or 0 do
        local ok, link = pcall(GetQuestItemLink, "required", i)
        local id = ok and itemOfLink(link)
        if id and set[id] then return id end
    end
    return nil
end

local function rewardCurrency(i)
    if C_QuestOffer and C_QuestOffer.GetQuestRewardCurrencyInfo then
        local ok, info = pcall(C_QuestOffer.GetQuestRewardCurrencyInfo, "reward", i)
        if ok and type(info) == "table" then
            return plainNumber(info.currencyID), plainNumber(info.totalRewardAmount or info.baseRewardAmount)
        end
    end
    local id, amount
    if GetQuestCurrencyID then
        local ok, v = pcall(GetQuestCurrencyID, "reward", i)
        id = ok and plainNumber(v) or nil
    end
    if GetQuestCurrencyInfo then
        local ok, _, _, v = pcall(GetQuestCurrencyInfo, "reward", i)
        amount = ok and plainNumber(v) or nil
    end
    return id, amount
end

function Favor.ReadQuestWindow()
    local quest = GetQuestID and plainNumber((select(2, pcall(GetQuestID))))
    if not quest or quest <= 0 then return nil end
    local bySealed = indexes()
    local sealed = bySealed[quest] or requiredSealed()
    if not sealed then return nil end
    questSealed[quest] = sealed
    local n = GetNumRewardCurrencies and plainNumber((select(2, pcall(GetNumRewardCurrencies)))) or 0
    for i = 1, n or 0 do
        local id, amount = rewardCurrency(i)
        if id == Favor.Currency() and amount and amount > 0 then
            Favor.Learn(sealed, amount)
            return sealed, amount
        end
    end
    return nil
end

local turnIn, gain = nil, nil
local function now() return GetTime and GetTime() or 0 end
local function match()
    if not (turnIn and gain) or math.abs(turnIn.at - gain.at) > Favor.TURN_IN_WINDOW then return end
    if not Favor.Learned(turnIn.sealed) then Favor.Learn(turnIn.sealed, gain.amount) end
    turnIn, gain = nil, nil
end

function Favor.OnQuestTurnedIn(quest)
    quest = plainNumber(quest)
    local sealed = quest and indexes()[quest]
    if not sealed then return end
    turnIn = { sealed = sealed, at = now() }
    match()
end

function Favor.OnCurrency(currency, quantity, change)
    if plainNumber(currency) ~= Favor.Currency() then return end
    change = plainNumber(change)
    if change and change > 0 then
        gain = { amount = change, at = now() }
        match()
    end
    changed()
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_TURNED_IN", "CURRENCY_DISPLAY_UPDATE" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, a, b, c)
    if event == "QUEST_TURNED_IN" then
        pcall(Favor.OnQuestTurnedIn, a)
    elseif event == "CURRENCY_DISPLAY_UPDATE" then
        pcall(Favor.OnCurrency, a, b, c)
    else
        pcall(Favor.ReadQuestWindow)
    end
end)

if ns.Leveling and ns.Leveling.Prices and ns.Leveling.Prices.OnChanged then
    ns.Leveling.Prices.OnChanged(changed)
end
