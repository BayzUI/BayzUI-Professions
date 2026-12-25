local ADDON, ns = ...
local type, pairs, ipairs, tonumber, tostring, pcall = type, pairs, ipairs, tonumber, tostring, pcall
local floor, ceil, max, min, abs, huge = math.floor, math.ceil, math.max, math.min, math.abs, math.huge

local Leveling = ns.Leveling or {}
ns.Leveling = Leveling
local Prices = Leveling.Prices or {}
Leveling.Prices = Prices

local R_SPELL, R_ITEM = ns.R_SPELL or 1, ns.R_ITEM or 2
local R_ORANGE, R_YELLOW, R_GREEN, R_GREY = ns.R_ORANGE or 4, ns.R_YELLOW or 5, ns.R_GREEN or 6, ns.R_GREY or 7
local R_FLAGS, R_QTY, R_REAG = ns.R_FLAGS or 8, ns.R_QTY or 9, ns.R_REAG or 13
local R_TOOLS = ns.R_TOOLS or 18
local F_TRAINER = ns.F_TRAINER or 2

Leveling.MAX_SKILL = 300
Leveling.TIERS = { 75, 150, 225 }

Leveling.GATHERING = { [182] = true, [393] = true, [356] = true }
Leveling.MINING = 186

local UNKNOWN_UNIT = 100000

local KEEP_MARGIN = 1.05

local function hasFlag(value, flag)
    value = tonumber(value) or 0
    return value % (flag + flag) >= flag
end

function Leveling.Thresholds(r)
    local o = tonumber(r[R_ORANGE]) or 0
    local y = tonumber(r[R_YELLOW]) or 0
    if y < o then y = o end
    local g = tonumber(r[R_GREEN]) or 0
    if g < y then g = y end
    local gr = tonumber(r[R_GREY]) or 0
    if gr < g then gr = g end
    return o, y, g, gr
end

function Leveling.Chance(r, s)
    local o, y, _, gr = Leveling.Thresholds(r)
    if s < o or s >= gr then return 0 end
    if s < y then return 1 end
    return (gr - s) / (gr - y)
end

function Leveling.Color(r, s)
    local o, y, g, gr = Leveling.Thresholds(r)
    if s < o then return "red" end
    if s < y then return "orange" end
    if s < g then return "yellow" end
    if s < gr then return "green" end
    return "grey"
end

function Leveling.BuildPlan(recipes, opts)
    local from = floor(tonumber(opts.from) or 1)
    local to = floor(tonumber(opts.to) or 0)
    local usableKind = opts.usable or function() return nil end
    local priceOf = opts.price or function() return nil end
    local ownedOf = opts.owned or function() return 0 end
    local plan = { from = from, to = to, steps = {}, make = {}, buy = {}, total = 0, unknown = {},
                   byAuction = 0, byVendor = 0, saved = 0, totalCrafts = 0 }
    if to <= from then return plan end

    local candidates, producers = {}, {}
    for _, r in ipairs(recipes or {}) do
        if ns.SyncLiveRecipeReagents then ns.SyncLiveRecipeReagents(r) end
        local kind = usableKind(r)
        if kind and (kind == "learned" or not (ns.IsRecipeUnavailable and ns.IsRecipeUnavailable(r))) then
            candidates[#candidates + 1] = { r = r, kind = kind }
            local item = tonumber(r[R_ITEM]) or 0

            if item > 0 and kind ~= "other" then
                local old = producers[item]
                if not old or (tonumber(r[R_ORANGE]) or 0) < (tonumber(old.r[R_ORANGE]) or 0) then
                    producers[item] = { r = r, kind = kind }
                end
            end
        end
    end

    local buyMemo = {}
    local function buyUnit(item)
        local m = buyMemo[item]
        if m == nil then
            local u, src = priceOf(item)
            u = tonumber(u)
            m = { u = (u and u > 0) and u or nil, src = src }
            buyMemo[item] = m
        end
        return m.u, m.src
    end

    local makeMemo = {}
    local function makeUnit(item)
        local m = makeMemo[item]
        if m == nil then
            m = false
            local p = producers[item]
            if p then
                local sum = 0
                for _, re in ipairs(p.r[R_REAG] or {}) do
                    local u = buyUnit(re[1])
                    if not u then sum = nil break end
                    sum = sum + u * re[2]
                end
                if sum then m = { u = sum / max(1, tonumber(p.r[R_QTY]) or 1), p = p } end
            end
            makeMemo[item] = m
        end
        return m or nil
    end

    local function unitCost(item, s)
        local u, src = buyUnit(item)
        local mk = makeUnit(item)
        if mk and s >= (tonumber(mk.p.r[R_ORANGE]) or 0) and (not u or mk.u < u) then return mk.u, "make", mk end
        return u, src
    end
    local function recipeCost(r, s)
        local sum, unknown = 0, false
        for _, re in ipairs(r[R_REAG] or {}) do
            local u = unitCost(re[1], s)
            if not u then u, unknown = UNKNOWN_UNIT, true end
            sum = sum + u * re[2]
        end
        return sum, unknown
    end

    local trainAt = {}
    for _, t in ipairs(Leveling.TIERS) do
        if t >= from and t < to and (not opts.maxRank or t >= opts.maxRank) then trainAt[t] = true end
    end

    local steps, cur = plan.steps, nil
    for s = from, to - 1 do
        if trainAt[s] then
            steps[#steps + 1] = { train = true, at = s }
            cur = nil
        end
        local best, bestPer, bestP, bestUnknown, bestKind
        local keep

        local pass = 1
        while pass <= 2 do
        for _, c in ipairs(candidates) do
            local p = (c.kind == "other") == (pass == 2) and Leveling.Chance(c.r, s) or 0
            if p > 0 then
                local cost, unknown = recipeCost(c.r, s)
                local per = cost / p
                if cur and cur.recipe == c.r then keep = { per = per, p = p, unknown = unknown, kind = c.kind } end
                local better = not best or per < bestPer - 0.001
                if not better and abs(per - bestPer) <= 0.001 then

                    if c.kind == "learned" and bestKind ~= "learned" then
                        better = true
                    elseif c.kind == bestKind and p > bestP then
                        better = true
                    end
                end
                if better then best, bestPer, bestP, bestUnknown, bestKind = c.r, per, p, unknown, c.kind end
            end
        end
        if best then break end
        pass = pass + 1
        end
        if keep and best ~= cur.recipe and keep.per <= bestPer * KEEP_MARGIN then
            best, bestPer, bestP, bestUnknown, bestKind = cur.recipe, keep.per, keep.p, keep.unknown, keep.kind
        end
        if not best then
            if cur and cur.gap then
                cur.to = s + 1
            else
                cur = { gap = true, from = s, to = s + 1 }
                steps[#steps + 1] = cur
            end
        elseif cur and cur.recipe == best then
            cur.to = s + 1
            cur.expected = cur.expected + 1 / bestP
            cur.cost = cur.cost + bestPer
            cur.unknown = cur.unknown or bestUnknown
            cur.lastChance = bestP
            local color = Leveling.Color(best, s)
            local seg = cur.segments[#cur.segments]
            if seg.color ~= color then cur.segments[#cur.segments + 1] = { color = color, from = s } end
        else
            local color = Leveling.Color(best, s)
            cur = { recipe = best, kind = bestKind, from = s, to = s + 1, expected = 1 / bestP, chance = bestP,
                    lastChance = bestP, cost = bestPer, unknown = bestUnknown, color = color,
                    segments = { { color = color, from = s } } }
            steps[#steps + 1] = cur
        end
    end
    for _, st in ipairs(steps) do
        for i, seg in ipairs(st.segments or {}) do
            local nextSeg = st.segments[i + 1]
            seg.to = nextSeg and nextSeg.from or st.to
        end
    end

    local toolsOf = opts.tools or function(r) return r[R_TOOLS] end
    local toolItemsOf = opts.toolItems or Leveling.ToolItems
    local held = {}
    local function holds(item)
        if held[item] == nil then held[item] = (tonumber(ownedOf(item)) or 0) > 0 end
        return held[item]
    end
    local function served(items)
        for _, it in ipairs(items) do
            if holds(it) then return true end
        end
        return false
    end
    local function addTools(r, s, made, bought, depth)
        local keys = toolsOf(r)
        for _, key in ipairs(type(keys) == "table" and keys or {}) do
            local items = toolItemsOf(key)
            items = type(items) == "table" and items or {}
            if #items > 0 and not served(items) then
                local mk, buy, buyU
                for _, it in ipairs(items) do
                    local p = producers[it]
                    local o = p and (tonumber(p.r[R_ORANGE]) or 0)
                    if p and s >= o and (not mk or o < (tonumber(mk.p.r[R_ORANGE]) or 0)) then mk = { item = it, p = p } end
                    local u = buyUnit(it)
                    if u and (not buyU or u < buyU) then buy, buyU = it, u end
                end
                if mk and depth < 3 then
                    local own = {}
                    addTools(mk.p.r, s, made, own, depth + 1)
                    local chance = Leveling.Chance(mk.p.r, s)
                    local cost, unknown = recipeCost(mk.p.r, s)
                    local color = Leveling.Color(mk.p.r, s)
                    made[#made + 1] = { recipe = mk.p.r, kind = mk.p.kind, tool = key, toolItem = mk.item, from = s, to = s,
                                        expected = 1, chance = chance, lastChance = chance, cost = cost, unknown = unknown,
                                        color = color, segments = { { color = color, from = s, to = s } },
                                        buyTools = #own > 0 and own or nil }
                    held[mk.item] = true
                else
                    buy = buy or items[1]
                    bought[#bought + 1] = buy
                    held[buy] = true
                end
            end
        end
    end
    local withTools = {}
    for _, st in ipairs(steps) do
        if st.recipe then
            local made, bought = {}, {}
            addTools(st.recipe, st.from, made, bought, 0)
            for _, t in ipairs(made) do
                t.forStep = st
                withTools[#withTools + 1] = t
            end
            if #made > 0 then st.toolStep = made[1] end
            if #bought > 0 then st.buyTools = bought end
            withTools[#withTools + 1] = st
            local product = tonumber(st.recipe[R_ITEM]) or 0
            if product > 0 then held[product] = true end
        else
            withTools[#withTools + 1] = st
        end
    end
    plan.steps, steps = withTools, withTools

    local need, makeNeed, makeBy = {}, {}, {}
    local needOrder, makeOrder = {}, {}
    local produced, usedBy = {}, {}
    local function add(map, order, item, qty)
        if not map[item] then order[#order + 1] = item end
        map[item] = (map[item] or 0) + qty
    end
    local function use(item, st)
        local list = usedBy[item]
        if not list then list = {} usedBy[item] = list end
        if list[#list] ~= st then list[#list + 1] = st end
    end
    for _, st in ipairs(steps) do
        if st.recipe then
            st.crafts = max(1, ceil(st.expected - 1e-6))
            plan.totalCrafts = plan.totalCrafts + st.crafts
            for _, re in ipairs(st.recipe[R_REAG] or {}) do
                local item, qty = re[1], re[2] * st.crafts
                use(item, st)
                local reuse = min(produced[item] or 0, qty)
                if reuse > 0 then
                    produced[item] = produced[item] - reuse
                    qty = qty - reuse
                    st.reuse = st.reuse or {}
                    st.reuse[item] = (st.reuse[item] or 0) + reuse
                end
                if qty > 0 then
                    local _, how, mk = unitCost(item, st.from)
                    if how == "make" then
                        add(makeNeed, makeOrder, item, qty)
                        makeBy[item] = mk.p
                    else
                        add(need, needOrder, item, qty)
                    end
                end
            end
            for _, item in ipairs(st.buyTools or {}) do
                use(item, st)
                add(need, needOrder, item, 1)
            end
            local product = tonumber(st.recipe[R_ITEM]) or 0
            if product > 0 then
                produced[product] = (produced[product] or 0) + st.crafts * max(1, tonumber(st.recipe[R_QTY]) or 1)
            end
        end
    end

    local ownedLeft = {}
    local function takeOwned(item, qty)
        if ownedLeft[item] == nil then ownedLeft[item] = max(0, floor(tonumber(ownedOf(item)) or 0)) end
        local used = min(ownedLeft[item], qty)
        ownedLeft[item] = ownedLeft[item] - used
        return used
    end
    for _, item in ipairs(makeOrder) do
        local qty, p = makeNeed[item], makeBy[item]
        local have = takeOwned(item, qty)
        local crafts = ceil((qty - have) / max(1, tonumber(p.r[R_QTY]) or 1))
        local row = { item = item, need = qty, have = have, crafts = crafts, recipe = p.r, kind = p.kind, steps = usedBy[item] }
        plan.make[#plan.make + 1] = row
        plan.totalCrafts = plan.totalCrafts + crafts
        for _, re in ipairs(p.r[R_REAG] or {}) do
            if crafts > 0 then
                add(need, needOrder, re[1], re[2] * crafts)
                usedBy[re[1]] = usedBy[re[1]] or {}
                usedBy[re[1]].made = usedBy[re[1]].made or {}
                usedBy[re[1]].made[#usedBy[re[1]].made + 1] = row
            end
        end
    end
    for _, item in ipairs(needOrder) do
        local qty = need[item]
        local have = takeOwned(item, qty)
        local buy = qty - have
        local u, src = buyUnit(item)
        local row = { item = item, need = qty, have = have, buy = buy, unit = u, source = src, steps = usedBy[item] }
        if u then
            row.cost = buy * u
            plan.total = plan.total + row.cost
            plan.saved = plan.saved + have * u
            if src == "vendor" then plan.byVendor = plan.byVendor + row.cost else plan.byAuction = plan.byAuction + row.cost end
        elseif buy > 0 then
            plan.unknown[#plan.unknown + 1] = item
        end
        plan.buy[#plan.buy + 1] = row
    end

    table.sort(plan.buy, function(a, b)
        if (a.buy > 0) ~= (b.buy > 0) then return a.buy > 0 end
        local ac, bc = a.cost or huge, b.cost or huge
        if ac ~= bc then return ac > bc end
        return a.item < b.item
    end)
    return plan
end

function Leveling.ToolItems(key)
    local t = type(ns.Tools) == "table" and ns.Tools[key]
    return type(t) == "table" and type(t[3]) == "table" and t[3] or {}
end

function Leveling.ToolName(key)
    local t = type(ns.Tools) == "table" and ns.Tools[key]
    if type(t) ~= "table" then return nil end
    return (ns.IS_KO and t[1] or t[2]) or t[1]
end

function Leveling.SkillOf(skillLine)
    if GetProfessions and GetProfessionInfo then
        local okList, p1, p2, arch, fish, cook, aid = pcall(GetProfessions)
        if okList then
            for _, index in pairs({ p1, p2, arch, fish, cook, aid }) do
                local ok, _, _, rank, maxRank, _, _, line = pcall(GetProfessionInfo, index)
                if ok and line == skillLine and type(rank) == "number" then
                    return rank, type(maxRank) == "number" and maxRank or nil
                end
            end
        end
    end
    local ranks = ns.RecipeStatus and ns.RecipeStatus.currentRanks and ns.RecipeStatus.currentRanks()
    if ranks and type(ranks[skillLine]) == "number" then return ranks[skillLine], nil end
    return nil
end

function Leveling.LearnedSet(skillLine)
    local set = {}
    local rec = ns.RecipeStatus and ns.RecipeStatus.myRecord and ns.RecipeStatus.myRecord()
    local prof = rec and type(rec.profs) == "table" and rec.profs[skillLine]
    if type(prof) == "table" and type(prof.spells) == "table" then
        for id in pairs(prof.spells) do set[id] = true end
    end
    local browser = ns.RecipeBrowserWindow
    if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and browser and browser.resolveCurrentTradeSkillLine then
        local openLine = browser.resolveCurrentTradeSkillLine()
        if openLine == skillLine then
            local ok, ids = pcall(C_TradeSkillUI.GetAllRecipeIDs)
            if ok and type(ids) == "table" then
                for _, id in ipairs(ids) do
                    local ok2, info = pcall(C_TradeSkillUI.GetRecipeInfo, id)
                    if ok2 and type(info) == "table" and info.learned then set[id] = true end
                end
            end
        end
    end
    return set
end

function Leveling.UsableFn(learned, includeTrainer, includeOther)
    return function(r)
        if ns.IsOtherFaction and ns.IsOtherFaction(r) then return nil end
        local id = r[R_SPELL]
        if learned[id] then return "learned" end
        if IsPlayerSpell then
            local ok, known = pcall(IsPlayerSpell, id)
            if ok and known then return "learned" end
        end
        local taught = hasFlag(r[R_FLAGS], F_TRAINER)
        if includeTrainer and taught then return "trainer" end

        local avail = ns.RecipeAvailability and ns.RecipeAvailability(r)
        if avail then return nil end
        if includeOther and not taught then return "other" end
        return nil
    end
end

local function safeCount(v)
    if issecretvalue and issecretvalue(v) then return nil end
    local n = tonumber(v)
    if not n or n ~= n then return nil end
    return max(0, floor(n))
end

function Leveling.OwnedLocal(item)
    local fn = ns.QueryItemCountSafe or (C_Item and C_Item.GetItemCount) or GetItemCount
    if not fn or not item then return 0 end
    local ok, n = pcall(fn, item, true)
    return (ok and safeCount(n)) or 0
end

function Leveling.OwnedStock(item)
    local own = Leveling.OwnedLocal(item)
    local bagsAPI = _G.BayzUI_BagsAPI
    if type(bagsAPI) == "table" and type(bagsAPI.GetTotalItemCount) == "function" then
        local ok, r1, r2, r3 = pcall(bagsAPI.GetTotalItemCount, item)
        if ok and r1 ~= nil then
            if type(r1) == "number" then
                local total = safeCount(r1) or own
                if total < own then total = own end
                local alt = max(0, total - own)
                if type(r3) == "number" then
                    local explicitAlt = safeCount(r3)
                    if explicitAlt then alt = explicitAlt end
                end
                return total, own, alt, true
            elseif type(r1) == "table" then
                local total = safeCount(r1.total or r1.count) or own
                local ownVal = safeCount(r1.own or r1.self or r1.player) or own
                if total < ownVal then total = ownVal end
                local alt = safeCount(r1.alts or r1.alt) or max(0, total - ownVal)
                return total, ownVal, alt, true
            end
        end
    end
    return own, own, 0, false
end

function Leveling.Owned(item)
    return Leveling.OwnedLocal(item)
end

local reagentSet
function Leveling.ReagentSet()
    if reagentSet then return reagentSet end
    if ns.EnsureRecipeData then ns.EnsureRecipeData() end
    if type(ns.Data) ~= "table" or next(ns.Data) == nil then return {} end
    reagentSet = {}
    for _, prof in pairs(ns.Data or {}) do
        for _, r in ipairs(prof.recipes or {}) do
            for _, re in ipairs(r[R_REAG] or {}) do reagentSet[re[1]] = true end
            local item = tonumber(r[R_ITEM]) or 0
            if item > 0 then reagentSet[item] = true end
        end
    end

    local favor = ns.FavorCrates
    for _, c in ipairs(type(favor) == "table" and type(favor.crates) == "table" and favor.crates or {}) do
        reagentSet[c[1]] = true
        for _, b in ipairs(type(c[7]) == "table" and c[7] or {}) do reagentSet[b[1]] = true end
    end
    return reagentSet
end
if ns.RecipeCatalogIndex and ns.RecipeCatalogIndex.onDataChanged then
    ns.RecipeCatalogIndex.onDataChanged(function() reagentSet = nil end)
end

local NEUTRAL_AH_NPCS = {
    [8661] = true,
    [9857] = true,
    [9858] = true,
    [15677] = true,
    [15681] = true,
}
local NEUTRAL_AH_MAPS = {
    [1434] = true,
    [1446] = true,
    [1452] = true,
}
local function detectNeutralAuction()
    if type(UnitGUID) == "function" then
        local ok, guid = pcall(UnitGUID, "npc")
        if ok and type(guid) == "string" and not (type(issecretvalue) == "function" and issecretvalue(guid)) then
            local id = guid:match("^Creature%-[^%-]+%-[^%-]+%-[^%-]+%-[^%-]+%-(%d+)%-")
            if id and NEUTRAL_AH_NPCS[tonumber(id)] then return true end
        end
    end
    if C_Map and type(C_Map.GetBestMapForUnit) == "function" then
        local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
        if ok and type(mapID) == "number" and not (type(issecretvalue) == "function" and issecretvalue(mapID))
            and NEUTRAL_AH_MAPS[mapID] then
            return true
        end
    end
    return false
end

local function marketKey()
    local realm = ns.RecipeStatus and ns.RecipeStatus.realmName and ns.RecipeStatus.realmName()
    if type(realm) ~= "string" then realm = GetRealmName and GetRealmName() or "?" end
    local faction = UnitFactionGroup and UnitFactionGroup("player") or "Unknown"
    local key = tostring(realm) .. ":" .. tostring(faction or "Unknown")

    local own = ns.DB and type(ns.DB.ahPrices) == "table" and ns.DB.ahPrices
    local emptyKey = ":" .. tostring(faction or "Unknown")
    if own and realm ~= "" and type(own[emptyKey]) == "table" then
        local old, new = own[key], own[emptyKey]
        if type(old) ~= "table" or (tonumber(new.t) or 0) >= (tonumber(old.t) or 0) then own[key] = new end
        own[emptyKey] = nil
    end
    return key
end
local function neutralMarketKey()
    local realm = ns.RecipeStatus and ns.RecipeStatus.realmName and ns.RecipeStatus.realmName()
    if type(realm) ~= "string" then realm = GetRealmName and GetRealmName() or "?" end
    return tostring(realm) .. ":Neutral"
end
Prices.MarketKey = marketKey
Prices.NeutralMarketKey = neutralMarketKey

local function addonLoaded(name)
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if not loaded then return false end
    local ok, on = pcall(loaded, name)
    return ok and on and true or false
end
function Prices.TooltipScans()
    return addonLoaded("BayzUI-Tooltip") and type(_G.BayzUI_Tooltip) == "table"
        and type(_G.BayzUI_Tooltip.BeginAuctionHousePriceScan) == "function"
end

local STALE_LOCAL_AUCTION = 48 * 3600

local function readCommunityPrice(item)
    item = tonumber(item)
    if not item or item <= 0 then return nil end
    local share = _G.BayzUI_Share
    if type(share) ~= "table" or type(share.GetCommunityPrice) ~= "function" then return nil end
    local ok, a, b, c = pcall(share.GetCommunityPrice, item)
    if not ok or a == nil then return nil end
    local price, reporters, updatedAt
    if type(a) == "table" then
        price = tonumber(a.price or a.unit or a.median or a.p or a[1])
        reporters = tonumber(a.reporters or a.count or a.n or a.voters or a[2]) or 1
        updatedAt = tonumber(a.time or a.t or a.updatedAt or a.at or a[3])
        if not updatedAt and tonumber(a.age) then
            updatedAt = ((GetServerTime and GetServerTime()) or time()) - tonumber(a.age)
        end
    else
        price = tonumber(a)
        reporters = tonumber(b) or 1
        updatedAt = tonumber(c)
    end
    if not price or price <= 0 then return nil end
    return floor(price + 0.5), max(1, floor(reporters)), updatedAt
end
Prices.Community = readCommunityPrice

function Prices.Auction(item, currentMarketOnly, market)
    if ns.NoAuctions and ns.NoAuctions() then return nil end
    local best, at, from, stock
    local marketID = market or marketKey()
    local function offer(u, t, src, quantity)
        u, t = tonumber(u), tonumber(t) or 0
        if u and u > 0 and (not best or t > at) then best, at, from, stock = u, t, src, quantity end
    end
    local tdb = _G.BayzUI_TooltipDB
    if type(tdb) == "table" and type(tdb.auctionPrices) == "table" then
        local times = type(tdb.auctionTimes) == "table" and tdb.auctionTimes or {}
        local unit = tdb.auctionPrices[item] or tdb.auctionPrices[tostring(item)]
        local stamp = tonumber(times[item] or times[tostring(item)])
        local scopes = tdb.BayzUIBagsPriceScopes
        local scope = type(scopes) == "table" and scopes[item]
        local fromOtherMarket = type(scope) == "table" and scope.market ~= marketID
            and scope.unit == unit and scope.time == stamp
        if not currentMarketOnly or not fromOtherMarket then
            local snapshot = tonumber(tdb.auctionQuantityTime)
            local quantities = tdb.auctionQuantities

            local quantity = stamp and snapshot and math.abs(stamp - snapshot) <= 120 and type(quantities) == "table"
                and tonumber(quantities[item] or quantities[tostring(item)]) or nil
            offer(unit, stamp, "tooltip", quantity)
        end
    end
    local bdb = _G.BayzUI_BagsDB
    local market = type(bdb) == "table" and type(bdb.markets) == "table" and bdb.markets[marketID]
    local entry = type(market) == "table" and type(market.items) == "table" and market.items[item]
    if type(entry) == "table" then offer(entry.unit, entry.time, "bags") end
    local own = ns.DB and type(ns.DB.ahPrices) == "table" and ns.DB.ahPrices[marketID]
    if type(own) == "table" and type(own.items) == "table" then offer(own.items[item], own.t, "own") end
    local nowTs = (GetServerTime and GetServerTime()) or (time and time()) or 0
    local localStale = best ~= nil and at and at > 0 and nowTs > 0 and (nowTs - at) > STALE_LOCAL_AUCTION
    if not best or localStale then
        local cPrice, cReporters, cAt = readCommunityPrice(item)
        if cPrice and cPrice > 0 then
            return cPrice, cAt or nowTs, "community", nil, cReporters
        end
    end
    return best, at, from, stock
end

function Prices.Vendor(item)
    local v = ns.VendorPrices and ns.VendorPrices[item]
    if v == nil then
        local tip = _G.BayzUI_Tooltip
        v = type(tip) == "table" and type(tip.BuyPriceDB) == "table" and tip.BuyPriceDB[item] or nil
    end
    if type(v) == "table" then return (tonumber(v[1]) or 0) / max(1, tonumber(v[2]) or 1) end
    v = tonumber(v)
    return (v and v > 0) and v or nil
end

function Prices.Unit(item, currentMarketOnly, market)
    local ah, _, ahFrom, _, ahReporters = Prices.Auction(item, currentMarketOnly, market)
    local vendor = Prices.Vendor(item)
    local ahSrc = (ahFrom == "community") and "community" or "ah"
    if vendor and ah and ns.VendorLimited and ns.VendorLimited[item] then return ah, ahSrc, ahReporters end
    if vendor and (not ah or vendor <= ah) then return vendor, "vendor" end
    if ah then return ah, ahSrc, ahReporters end
    return nil
end

function Prices.Status()
    if ns.NoAuctions and ns.NoAuctions() then return nil end
    local at, src = 0, nil
    local tdb = _G.BayzUI_TooltipDB
    if type(tdb) == "table" and tonumber(tdb.auctionLastScan) and tonumber(tdb.auctionLastScan) > at then
        at, src = tonumber(tdb.auctionLastScan), "tooltip"
    end
    local bdb = _G.BayzUI_BagsDB
    local market = type(bdb) == "table" and type(bdb.markets) == "table" and bdb.markets[marketKey()]
    if type(market) == "table" and tonumber(market.updatedTime) and tonumber(market.updatedTime) > at then
        at, src = tonumber(market.updatedTime), "bags"
    end
    local own = ns.DB and type(ns.DB.ahPrices) == "table" and ns.DB.ahPrices[marketKey()]
    if type(own) == "table" and tonumber(own.t) and tonumber(own.t) > at then at, src = tonumber(own.t), "own" end
    if at <= 0 then return nil end
    return at, src
end

local scan = { busy = false, open = false, neutral = false, listeners = {} }
Prices.scan = scan

function Prices.IsNeutralAuction()
    if not Prices.AuctionOpen() then return false end
    if scan.neutral then return true end
    if detectNeutralAuction() then scan.neutral = true; return true end
    return false
end
local function activeMarketKey()
    if Prices.IsNeutralAuction() then return neutralMarketKey() end
    return marketKey()
end
Prices.ActiveMarketKey = activeMarketKey

function Prices.OnChanged(fn) scan.listeners[#scan.listeners + 1] = fn end
local function changed()
    for _, fn in ipairs(scan.listeners) do pcall(fn) end
end
Prices.NotifyChanged = changed

function Prices.AuctionOpen()
    if scan.open then return true end
    return (_G.AuctionHouseFrame and _G.AuctionHouseFrame:IsShown()) and true or false
end

local reader = CreateFrame("Frame")
reader:Hide()
local profileTime = type(debugprofilestop) == "function" and debugprofilestop or nil
local AUCTION_READ_MS = 8
local AUCTION_BATCH = profileTime and 2400 or 400
local function finish(found)
    reader:Hide()
    local targetMarket = scan.market or activeMarketKey()
    scan.busy, scan.waiting, scan.pending, scan.requested, scan.retryPass, scan.waitTicks, scan.market = false, nil, nil, nil, nil, nil, nil
    if found and next(found) and ns.DB then
        ns.DB.ahPrices = type(ns.DB.ahPrices) == "table" and ns.DB.ahPrices or {}
        local count = 0
        for _ in pairs(found) do count = count + 1 end
        ns.DB.ahPrices[targetMarket] = { t = (GetServerTime and GetServerTime()) or time(), items = found }
        scan.lastCount = count
    end
    changed()
end

local function scanRow(api, wanted, found, index)
    local ok, _, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, itemID, hasAllInfo = pcall(api.GetReplicateItemInfo, index)
    if not ok then return false end
    itemID, count, buyout = tonumber(itemID), tonumber(count) or 0, tonumber(buyout) or 0
    if itemID and buyout > 0 and count > 0 then
        if wanted[itemID] then
            local unit = max(1, floor(buyout / max(1, count)))
            if not found[itemID] or unit < found[itemID] then found[itemID] = unit end
        end
        return true
    end
    if not itemID or hasAllInfo == false then
        if itemID and wanted[itemID] and C_Item and C_Item.RequestLoadItemDataByID then
            scan.requested = scan.requested or {}
            if not scan.requested[itemID] then
                scan.requested[itemID] = true
                pcall(C_Item.RequestLoadItemDataByID, itemID)
            end
        end
        return (itemID ~= nil and not wanted[itemID])
    end
    return true
end

reader:SetScript("OnUpdate", function()
    local api = C_AuctionHouse
    if not (api and api.GetReplicateItemInfo) then finish(scan.found) return end
    local wanted, found = Leveling.ReagentSet(), scan.found
    local started = profileTime and profileTime()
    if scan.retryAt then
        if (GetTime and GetTime() or 0) < scan.retryAt then return end
        scan.retryAt = nil
    end
    if scan.retryList then
        local list = scan.retryList
        local pos = scan.retryPos or 1
        local total = #list
        local steps = 0
        while pos <= total do
            scanRow(api, wanted, found, list[pos])
            pos = pos + 1
            steps = steps + 1
            if started and steps % 16 == 0 and profileTime() - started >= AUCTION_READ_MS then break end
            if not started and steps >= AUCTION_BATCH then break end
        end
        scan.retryPos = pos
        if pos > total then
            scan.retryList = nil
            finish(found)
        end
        return
    end
    local first = scan.index
    local last = min(first + AUCTION_BATCH, scan.total) - 1
    for index = first, last do
        if not scanRow(api, wanted, found, index) then
            scan.pending = scan.pending or {}
            scan.pending[#scan.pending + 1] = index
        end
        scan.index = index + 1
        if started and (scan.index - first) % 16 == 0 and profileTime() - started >= AUCTION_READ_MS then break end
    end
    if scan.index >= scan.total then
        if scan.pending and #scan.pending > 0 and not scan.retryPass then
            scan.retryPass = 1
            scan.retryList, scan.retryPos = scan.pending, 1
            scan.pending = nil
            scan.retryAt = (GetTime and GetTime() or 0) + 0.35
            return
        end
        finish(found)
    end
end)

local function readList()
    scan.waiting = nil
    scan.market = scan.market or activeMarketKey()
    local api = C_AuctionHouse
    local ok, total = pcall(api.GetNumReplicateItems)
    total = ok and tonumber(total) or 0
    if total <= 0 then finish(nil) return end
    scan.index, scan.total, scan.found = 0, total, {}
    scan.pending, scan.requested, scan.retryPass, scan.retryList, scan.retryPos, scan.retryAt = nil, nil, nil, nil, nil, nil
    reader:Show()
end

function Prices.Scan()
    if not Prices.AuctionOpen() then return nil, "closed" end
    if Prices.TooltipScans() then
        pcall(_G.BayzUI_Tooltip.BeginAuctionHousePriceScan, _G.BayzUI_Tooltip, false)
        return "tooltip"
    end
    local api = C_AuctionHouse
    if not (api and api.ReplicateItems and api.GetNumReplicateItems and api.GetReplicateItemInfo) then return nil, "noapi" end
    if scan.busy then return "own" end
    scan.busy = true
    scan.market = activeMarketKey()
    local now = (GetServerTime and GetServerTime()) or time()
    local okCount, cached = pcall(api.GetNumReplicateItems)

    if okCount and (tonumber(cached) or 0) > 0 and now - (scan.requestedAt or 0) < 900 then
        readList()
        return "own"
    end
    local tries = 0
    local function request()
        if not Prices.AuctionOpen() then scan.busy = false return end
        local ready = true
        if api.IsThrottledMessageSystemReady then
            local ok, r = pcall(api.IsThrottledMessageSystemReady)
            ready = not ok or r ~= false
        end
        if not ready and tries < 20 then
            tries = tries + 1
            C_Timer.After(0.5, request)
            return
        end
        scan.requestedAt, scan.waiting, scan.waitTicks = now, true, 0
        pcall(api.ReplicateItems)

        local function pollWait()
            if not scan.waiting then return end
            local okN, n = pcall(api.GetNumReplicateItems)
            if okN and (tonumber(n) or 0) > 0 then
                readList()
                return
            end
            scan.waitTicks = (scan.waitTicks or 0) + 1
            if scan.waitTicks < 6 and Prices.AuctionOpen() then
                C_Timer.After(2.5, pollWait)
            else
                finish(nil)
            end
        end
        C_Timer.After(2.5, pollWait)
    end
    request()
    return "own"
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "REPLICATE_ITEM_LIST_UPDATE" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_SHOW" then
        scan.open = true
        scan.neutral = detectNeutralAuction()

        if not scan.neutral and not Prices.TooltipScans() and ns.DB and (ns.DB.levelUsed or ns.DB.onlyProfit) then
            local now = (GetServerTime and GetServerTime()) or time()
            local own = type(ns.DB.ahPrices) == "table" and ns.DB.ahPrices[marketKey()]
            if not (type(own) == "table" and now - (tonumber(own.t) or 0) < 900) then
                C_Timer.After(1, function() Prices.Scan() end)
            end
        end

        for _, delay in ipairs({ 6, 15, 30 }) do C_Timer.After(delay, changed) end
    elseif event == "AUCTION_HOUSE_CLOSED" then
        scan.open = false
        scan.neutral = false
        if scan.busy and not reader:IsShown() then scan.busy, scan.waiting, scan.market = false, nil, nil end
        changed()
    elseif event == "REPLICATE_ITEM_LIST_UPDATE" then
        if scan.waiting then readList() end
    end
end)

local CraftCost = Leveling.CraftCost or {}
Leveling.CraftCost = CraftCost
local productIndex
local spellIndex

function CraftCost.BuildIndex()
    if ns.EnsureRecipeData then ns.EnsureRecipeData() end
    local index, spells = {}, {}
    for _, prof in pairs(type(ns.Data) == "table" and ns.Data or {}) do
        for _, r in ipairs(type(prof) == "table" and type(prof.recipes) == "table" and prof.recipes or {}) do
            local item = tonumber(r[R_ITEM])
            local hasReagents = type(r[R_REAG]) == "table" and #r[R_REAG] > 0
            if item and item > 0 and hasReagents then
                local list = index[item]
                if not list then
                    list = {}
                    index[item] = list
                end
                list[#list + 1] = r
            end
            local spell = tonumber(r[R_SPELL])
            if spell and hasReagents and not spells[spell] then spells[spell] = r end
        end
    end
    productIndex, spellIndex = index, spells
    return index
end
local function ensureCostIndex()
    if productIndex and spellIndex then return end
    if ns.EnsureRecipeData then ns.EnsureRecipeData() end
    if type(ns.Data) == "table" and next(ns.Data) ~= nil then
        pcall(CraftCost.BuildIndex)
    end
end
if ns.RecipeCatalogIndex and ns.RecipeCatalogIndex.onDataChanged then
    ns.RecipeCatalogIndex.onDataChanged(function() productIndex, spellIndex = nil, nil end)
end

local function recipeCost(r, depth, seen)
    if ns.SyncLiveRecipeReagents then ns.SyncLiveRecipeReagents(r) end
    local total, missing = 0, 0
    if not seen.market then seen.market = Prices.MarketKey and Prices.MarketKey() end
    for _, rg in ipairs(r[R_REAG]) do
        local id, n = tonumber(rg[1]), tonumber(rg[2]) or 1
        local unit = id and Prices.Unit(id, true, seen.market)
        if not unit and id and depth > 0 and not seen[id] then
            seen[id] = true
            local made, lacking = CraftCost.Unit(id, depth - 1, seen)
            seen[id] = nil
            if made and lacking == 0 then unit = made end
        end
        if unit then total = total + unit * n else missing = missing + 1 end
    end
    return total / max(1, tonumber(r[R_QTY]) or 1), missing
end

function CraftCost.Recipes(item)
    ensureCostIndex()
    return productIndex and productIndex[item]
end

function CraftCost.Unit(item, depth, seen)
    local list = CraftCost.Recipes(item)
    if not list then return nil end
    seen = seen or { [item] = true }
    local best, bestMissing, bestRecipe
    for _, r in ipairs(list) do
        local cost, missing = recipeCost(r, depth or 1, seen)
        if bestMissing == nil or missing < bestMissing or (missing == bestMissing and cost < best) then
            best, bestMissing, bestRecipe = cost, missing, r
        end
    end
    return best, bestMissing, bestRecipe
end

CraftCost.AUCTION_CUT = 0.05

function CraftCost.ROI(profit, cost)
    profit, cost = tonumber(profit), tonumber(cost)
    if not profit or not cost or cost <= 0 then return nil end
    local raw = (profit / cost) * 100
    local rounded = raw >= 0 and floor(raw + 0.5) or -floor(-raw + 0.5)
    if rounded == 0 then rounded = 0 end
    if rounded > 9999 then rounded = 9999
    elseif rounded < -9999 then rounded = -9999 end
    return rounded
end

local profitCache, profitAt = {}, {}
local NO_PROFIT = {}
function ns.InvalidateCraftCostCache()
    wipe(profitCache)
    wipe(profitAt)
end
function CraftCost.Profit(r)
    if type(r) ~= "table" then return nil end
    if ns.SyncLiveRecipeReagents then ns.SyncLiveRecipeReagents(r) end
    local now = GetTime and GetTime() or 0
    local hit = profitCache[r]
    if hit and now - (profitAt[r] or 0) < 60 then
        if hit == NO_PROFIT then return nil end
        return hit[1], hit[2], hit[3], hit[4]
    end
    local profit, sale, cost, roi
    local item = tonumber(r[R_ITEM])
    if item and item > 0 and type(r[R_REAG]) == "table" and #r[R_REAG] > 0 then
        local ah = Prices.Auction(item)
        if ah and ah > 0 then
            local unit, missing = recipeCost(r, 1, { [item] = true })
            if missing == 0 and unit > 0 then
                local qty = max(1, tonumber(r[R_QTY]) or 1)
                sale = floor(ah * qty * (1 - CraftCost.AUCTION_CUT) + 0.5)
                cost = floor(unit * qty + 0.5)
                profit = sale - cost
                roi = CraftCost.ROI(profit, cost)
            end
        end
    end
    profitCache[r] = profit and { profit, sale, cost, roi } or NO_PROFIT
    profitAt[r] = now
    return profit, sale, cost, roi
end

function CraftCost.ForgetProfits() profitCache, profitAt = {}, {} end
if Prices.OnChanged then Prices.OnChanged(CraftCost.ForgetProfits) end
if ns.RecipeCatalogIndex and ns.RecipeCatalogIndex.onDataChanged then
    ns.RecipeCatalogIndex.onDataChanged(CraftCost.ForgetProfits)
end

local COIN_ICONS = {
    "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:0:0|t",
    "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:0:0|t",
    "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:0:0|t",
}
local COIN_COLORS = { "|cffFFD100", "|cffE6E6E6", "|cffEDA55F" }
local function money(copper, plain, exact)
    copper = floor((tonumber(copper) or 0) + 0.5)
    if not exact and copper >= 10000 then copper = floor(copper / 100 + 0.5) * 100 end
    local parts = {}
    local function add(n, k)
        local num = tostring(n)
        if k == 1 and BreakUpLargeNumbers then
            local ok, text = pcall(BreakUpLargeNumbers, n)
            if ok and type(text) == "string" then num = text end
        end
        parts[#parts + 1] = (plain and num or (COIN_COLORS[k] .. num .. "|r")) .. " " .. COIN_ICONS[k]
    end
    local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
    if g > 0 then add(g, 1) end
    if s > 0 then add(s, 2) end
    if c > 0 or #parts == 0 then add(c, 3) end
    return table.concat(parts, " ")
end
Leveling.Money = money

local function costLine(label, cost, missing)
    if not label or not cost or cost <= 0 then return nil end
    local text = "|cffA7B9C5" .. label .. "|r " .. money(cost)
    if missing and missing > 0 then
        text = text .. " |cff8398A6" .. ns.L.craftCostMissing:format(missing) .. "|r"
    end
    return text
end

local function profitSuffix(item, unitCost, missing)
    if not item or item <= 0 or not unitCost or unitCost <= 0 or (missing and missing > 0) then return nil end
    local ah = Prices.Auction(item)
    if not ah or ah <= 0 then return nil end
    local sale = floor(ah * (1 - CraftCost.AUCTION_CUT) + 0.5)
    local cost = floor(unitCost + 0.5)
    if cost <= 0 then return nil end
    local profit = sale - cost
    local roi = CraftCost.ROI(profit, cost)
    local label = (ns.L and (ns.L.craftNetProfit or ns.L.craftProfit)) or (ns.IS_KO and "제작 순익" or "Net profit")
    local color, sign, absVal
    if profit > 0 then
        color, sign, absVal = "|cff7ddc8a", "+", profit
    elseif profit < 0 then
        color, sign, absVal = "|cffEA837E", "-", -profit
    else
        color, sign, absVal = "|cffA7B9C5", "", 0
    end
    local pctText = ""
    if roi ~= nil then
        pctText = " (" .. (roi > 0 and ("+" .. roi .. "%") or (roi .. "%")) .. ")"
    end
    return "  ·  |cffA7B9C5" .. label .. "|r " .. color .. sign .. money(absVal, true) .. pctText .. "|r"
end
CraftCost.ProfitSuffix = profitSuffix

function CraftCost.Line(item)
    local cost, missing = CraftCost.Unit(item, 1)
    local line = costLine(ns.L and ns.L.craftCostPerItem, cost, missing)
    if not line then return nil end
    local suffix = profitSuffix(item, cost, missing)
    return suffix and (line .. suffix) or line
end

function CraftCost.OfRecipe(r)
    if type(r) ~= "table" or type(r[R_REAG]) ~= "table" or #r[R_REAG] == 0 then return nil end
    local item = tonumber(r[R_ITEM])
    local unit, missing = recipeCost(r, 1, item and item > 0 and { [item] = true } or {})
    local cost = unit * max(1, tonumber(r[R_QTY]) or 1)
    if cost <= 0 then return nil end
    return cost, missing
end

function CraftCost.SpellLine(spell)
    ensureCostIndex()
    local L = ns.L
    local r = L and spellIndex and spellIndex[spell]
    if not r then return nil end
    local item = tonumber(r[R_ITEM])
    if item and item > 0 then
        local unit, missing = recipeCost(r, 1, { [item] = true })
        local line = costLine(L.craftCostPerItem, unit, missing)
        if not line then return nil end
        local suffix = profitSuffix(item, unit, missing)
        return suffix and (line .. suffix) or line
    end
    return costLine(L.craftCost, CraftCost.OfRecipe(r))
end

local function drawnElsewhere(key)
    local by = ns[key or "craftLinesBy"]
    if type(by) ~= "string" then return false end
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, loaded = pcall(fn, by)
    return ok and loaded and true or false
end

function ns.HasCraftCost(kind, id)
    if not ns.DB or ns.DB.craftCostTooltip == false then return false end
    ensureCostIndex()
    if kind == "spell" then return spellIndex and spellIndex[id] ~= nil end
    return productIndex and productIndex[id] ~= nil
end

function ns.CraftCostTooltipLine(tooltip, item)
    if not (ns.DB and ns.DB.craftCostTooltip ~= false) then return nil end
    if type(item) ~= "number" then return nil end
    return CraftCost.Line(item)
end

function CraftCost.AddLine(tooltip, item)
    if not (ns.DB and ns.DB.craftCostTooltip ~= false) then return end
    if drawnElsewhere() then return end
    local line = CraftCost.Line(item)
    if not line then return end
    tooltip:AddLine(line, 1, 1, 1, true)
    if ns.NoteTooltipLines then ns.NoteTooltipLines(tooltip) end
end

function ns.CraftCostSpellTooltipLine(tooltip, spell)
    if not (ns.DB and ns.DB.craftCostTooltip ~= false) then return nil end
    if type(spell) ~= "number" then return nil end
    return CraftCost.SpellLine(spell)
end

function CraftCost.OnSpellTooltip(tooltip, data)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    if not (ns.DB and ns.DB.craftCostTooltip ~= false) or drawnElsewhere("craftSpellLinesBy") then return end
    local share = _G.BayzUI_Share
    if type(share) == "table" and type(share.TooltipLinesOn) == "function" then
        local ok, on = pcall(share.TooltipLinesOn)
        if ok and on == false then return end
    end
    local id = type(data) == "table" and data.id or nil
    if id == nil or (issecretvalue and issecretvalue(id)) then return end
    local ok, line = pcall(CraftCost.SpellLine, tonumber(id))
    if not ok or not line then return end
    tooltip:AddLine(line, 1, 1, 1, true)
    if ns.NoteTooltipLines then ns.NoteTooltipLines(tooltip) end
    if ns.FlushTooltipTag then pcall(ns.FlushTooltipTag, tooltip) end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
    and Enum.TooltipDataType.Spell then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, function(tooltip, data)
        pcall(CraftCost.OnSpellTooltip, tooltip, data)
    end)
end

-- Cross-addon shopping cart & reagent source bridge
local FISH_ITEMS = {
    [4603] = true, [6289] = true, [6291] = true, [6303] = true, [6308] = true,
    [6317] = true, [6358] = true, [6359] = true, [6361] = true, [6362] = true,
    [6522] = true, [8365] = true, [12238] = true, [13422] = true, [13754] = true,
    [13755] = true, [13756] = true, [13757] = true, [13758] = true, [13759] = true,
    [13760] = true, [13888] = true, [13889] = true, [13890] = true, [13893] = true,
    [19807] = true, [21071] = true, [21153] = true,
}

local CHAT_PREFIX = "|cffeba86aBayzUI - Professions|r: "

function ns.IsFishReagent(itemID)
    if issecretvalue and issecretvalue(itemID) then return false end
    local id = tonumber(itemID)
    if not id or id <= 0 then return false end
    local fishAPI = _G.BayzUI_FishingAPI
    if type(fishAPI) == "table" then
        local checkFn = type(fishAPI.IsFish) == "function" and fishAPI.IsFish
            or (type(fishAPI.HasFish) == "function" and fishAPI.HasFish)
        if checkFn then
            local ok, res = pcall(checkFn, id)
            if ok and type(res) == "boolean" then return res end
        end
    end
    return FISH_ITEMS[id] == true
end

function ns.IsAuctionReagent(itemID, source)
    if source == "vendor" and not (ns.VendorLimited and ns.VendorLimited[itemID]) then
        return false
    end
    return true
end

function ns.SendMissingToAuctionCart(missingItems)
    local L = ns.L or {}
    if ns.NoAuctions and ns.NoAuctions() then
        if print then print(CHAT_PREFIX .. tostring(L.ahSearchClosed)) end
        return false, "self_found"
    end
    local bagsAPI = _G.BayzUI_BagsAPI
    if type(bagsAPI) ~= "table" or type(bagsAPI.AddToAuctionCart) ~= "function" then
        local msg = L.auctionCartNoBags or "BayzUI - Bags is not loaded; cannot add items to the auction cart."
        if print then print(CHAT_PREFIX .. msg) end
        return false, "no_bags"
    end
    local payload = {}
    for _, entry in ipairs(type(missingItems) == "table" and missingItems or {}) do
        local id = type(entry) == "table" and tonumber(entry.itemID)
        local cnt = type(entry) == "table" and floor(tonumber(entry.count) or 0)
        if id and id > 0 and cnt and cnt > 0 then
            local itemName = entry.name
            if type(itemName) ~= "string" or itemName == "" then
                itemName = (ns.ItemName and ns.ItemName(id)) or ("#" .. tostring(id))
            end
            payload[#payload + 1] = {
                itemID = id,
                name = itemName,
                count = cnt,
                source = "BayzUI-Professions",
            }
        end
    end
    if #payload == 0 then
        local msg = L.auctionCartEmpty or "No missing auction house reagents to add."
        if print then print(CHAT_PREFIX .. msg) end
        return false, "empty"
    end
    local ok, added = pcall(bagsAPI.AddToAuctionCart, payload)
    if not ok then return false, "error" end
    local count = added == nil and #payload or (tonumber(added) or 0)
    if count <= 0 then
        local msg = L.auctionCartEmpty or "No missing auction house reagents to add."
        if print then print(CHAT_PREFIX .. msg) end
        return false, 0
    end
    if added == nil and print then
        local fmt = L.auctionCartAdded or "Added %d missing reagents to the auction cart."
        print(CHAT_PREFIX .. fmt:format(count))
    end
    return true, count
end

function ns.ShowReagentSource(itemID, itemName)
    if issecretvalue and (issecretvalue(itemID) or issecretvalue(itemName)) then return false, "secret" end
    local id = tonumber(itemID)
    local name = (type(itemName) == "string" and itemName ~= "") and itemName
        or (id and ns.ItemName and ns.ItemName(id)) or nil

    if id and id > 0 and ns.IsFishReagent(id) then
        local fishAPI = _G.BayzUI_FishingAPI
        if type(fishAPI) == "table" and type(fishAPI.ShowFish) == "function" then
            local ok, res = pcall(fishAPI.ShowFish, id)
            if ok and res ~= false then return true, "fishing" end
        end
    end

    local mapAPI = _G.BayzUIMapFinderAPI
    if type(mapAPI) == "table" and type(mapAPI.ShowItemSource) == "function" and id and id > 0 then
        local ok, res = pcall(mapAPI.ShowItemSource, id, name)
        if ok and res ~= false then return true, "mapfinder" end
    end

    if name and name ~= "" then
        local browser = ns.RecipeBrowserWindow
        if browser and type(browser.launchInMapFinder) == "function" then
            if browser.launchInMapFinder(name) then return true, "mapfinder_slash" end
        elseif SlashCmdList and type(SlashCmdList.BAYZUIMAPFINDER) == "function" then
            if WorldMapFrame and not WorldMapFrame:IsShown() and C_Map and C_Map.OpenWorldMap
                and not (InCombatLockdown and InCombatLockdown()) then
                pcall(C_Map.OpenWorldMap)
            end
            SlashCmdList.BAYZUIMAPFINDER(name)
            return true, "mapfinder_slash"
        end
    end

    local L = ns.L or {}
    local fmt = L.reagentSourceNone or "%s: No Fishing or MapFinder addon is loaded to show this reagent's source."
    if print then print(CHAT_PREFIX .. fmt:format(name or ("#" .. tostring(id or "?")))) end
    return false, "unavailable"
end

-- Multi-recipe Craft Queue (persisted in SavedVariables ns.DB.craftQueue)
local CraftQueue = ns.CraftQueue or {}
ns.CraftQueue = CraftQueue
CraftQueue.listeners = CraftQueue.listeners or {}

local MAX_QUEUE_COUNT = 9999

function CraftQueue.OnChanged(fn)
    if type(fn) == "function" then CraftQueue.listeners[#CraftQueue.listeners + 1] = fn end
end

local function notifyQueueChanged()
    for _, fn in ipairs(CraftQueue.listeners) do pcall(fn) end
end

local function ensureQueueTable()
    if not ns.DB and ns.InitDB then ns.InitDB() end
    if type(ns.DB) ~= "table" then ns.DB = {} end
    if type(ns.DB.craftQueue) ~= "table" then ns.DB.craftQueue = {} end
    return ns.DB.craftQueue
end

function CraftQueue.List()
    return ensureQueueTable()
end

function CraftQueue.Find(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end
    local list = ensureQueueTable()
    for index, entry in ipairs(list) do
        if type(entry) == "table" and tonumber(entry.spellID) == spellID then
            return index, entry
        end
    end
    return nil
end

function CraftQueue.CountOf(spellID)
    local _, entry = CraftQueue.Find(spellID)
    return entry and (tonumber(entry.count) or 0) or 0
end

function CraftQueue.TotalRecipes()
    local list = ensureQueueTable()
    local n = 0
    for _, entry in ipairs(list) do
        if type(entry) == "table" and (tonumber(entry.count) or 0) > 0 then n = n + 1 end
    end
    return n
end

function CraftQueue.TotalCrafts()
    local list = ensureQueueTable()
    local total = 0
    for _, entry in ipairs(list) do
        if type(entry) == "table" then
            local c = floor(tonumber(entry.count) or 0)
            if c > 0 then total = total + c end
        end
    end
    return total
end

function CraftQueue.ResolveRecipe(spellID, profID)
    spellID = tonumber(spellID)
    if not spellID or spellID <= 0 then return nil, nil end
    if ns.EnsureRecipeData then ns.EnsureRecipeData() end
    local idx = ns.RecipeCatalogIndex
    local r = idx and type(idx.findSpell) == "function" and idx.findSpell(spellID) or nil
    if not r and type(ns.Data) == "table" then
        for skill, prof in pairs(ns.Data) do
            for _, row in ipairs(type(prof) == "table" and prof.recipes or {}) do
                if row[R_SPELL] == spellID then return row, skill end
            end
        end
        return nil, nil
    end
    local owner = profID
    if r and ns.ResolveRecipeProfessionKey then
        local map = ns.ResolveRecipeProfessionKey()
        if type(map) == "table" and map[r] then owner = map[r] end
    end
    return r, owner
end

function CraftQueue.Add(spellID, delta, profID)
    spellID = tonumber(spellID)
    delta = floor(tonumber(delta) or 1)
    if not spellID or spellID <= 0 or delta == 0 then return 0 end
    local list = ensureQueueTable()
    local index, entry = CraftQueue.Find(spellID)
    if entry then
        local nextCount = min(MAX_QUEUE_COUNT, floor((tonumber(entry.count) or 0) + delta))
        if nextCount <= 0 then
            table.remove(list, index)
            notifyQueueChanged()
            return 0
        end
        entry.count = nextCount
        if profID and not entry.profID then entry.profID = profID end
        notifyQueueChanged()
        return nextCount
    elseif delta > 0 then
        local resolvedCount = min(MAX_QUEUE_COUNT, delta)
        if not profID then
            local _, owner = CraftQueue.ResolveRecipe(spellID)
            profID = owner
        end
        list[#list + 1] = { spellID = spellID, profID = profID, count = resolvedCount }
        notifyQueueChanged()
        return resolvedCount
    end
    return 0
end

function CraftQueue.SetCount(spellID, count, profID)
    spellID = tonumber(spellID)
    count = floor(tonumber(count) or 0)
    if not spellID or spellID <= 0 then return 0 end
    local list = ensureQueueTable()
    local index, entry = CraftQueue.Find(spellID)
    if count <= 0 then
        if index then
            table.remove(list, index)
            notifyQueueChanged()
        end
        return 0
    end
    count = min(MAX_QUEUE_COUNT, count)
    if entry then
        entry.count = count
        if profID then entry.profID = profID end
    else
        if not profID then
            local _, owner = CraftQueue.ResolveRecipe(spellID)
            profID = owner
        end
        list[#list + 1] = { spellID = spellID, profID = profID, count = count }
    end
    notifyQueueChanged()
    return count
end

function CraftQueue.Remove(spellID)
    local index = CraftQueue.Find(spellID)
    if not index then return false end
    table.remove(ensureQueueTable(), index)
    notifyQueueChanged()
    return true
end

function CraftQueue.Clear()
    local list = ensureQueueTable()
    if #list == 0 then return false end
    for i = #list, 1, -1 do list[i] = nil end
    notifyQueueChanged()
    return true
end

function CraftQueue.Aggregate()
    if ns.EnsureRecipeData then ns.EnsureRecipeData() end
    local list = ensureQueueTable()
    local needMap, order, usedBy = {}, {}, {}
    local entries = {}
    local totalCrafts, totalCost, totalMissingCost, totalSale, totalProfit = 0, 0, 0, 0, 0
    local missingPriceCount, pricedProfits = 0, 0

    for _, entry in ipairs(list) do
        local spellID = type(entry) == "table" and tonumber(entry.spellID)
        local qty = type(entry) == "table" and floor(tonumber(entry.count) or 0) or 0
        if spellID and qty > 0 then
            local r, profID = CraftQueue.ResolveRecipe(spellID, entry.profID)
            if r then
                entry.profID = profID or entry.profID
                totalCrafts = totalCrafts + qty
                local rProfit, rSale, rCost, rRoi = CraftCost.Profit(r)
                if rProfit ~= nil then
                    totalProfit = totalProfit + rProfit * qty
                    totalSale = totalSale + (rSale or 0) * qty
                    pricedProfits = pricedProfits + 1
                end
                entries[#entries + 1] = {
                    entry = entry,
                    spellID = spellID,
                    profID = profID,
                    recipe = r,
                    count = qty,
                    profit = rProfit and (rProfit * qty) or nil,
                    sale = rSale and (rSale * qty) or nil,
                    cost = rCost and (rCost * qty) or nil,
                    roi = rRoi,
                }
                if ns.SyncLiveRecipeReagents then ns.SyncLiveRecipeReagents(r) end
                local rgList = (ns.ReagentCorrections and ns.ReagentCorrections[spellID]) or r[R_REAG] or {}
                for _, rg in ipairs(rgList) do
                    local id, per = tonumber(rg[1]), tonumber(rg[2]) or 1
                    if id and id > 0 and per > 0 then
                        if not needMap[id] then
                            order[#order + 1] = id
                            needMap[id] = 0
                            usedBy[id] = {}
                        end
                        needMap[id] = needMap[id] + per * qty
                        usedBy[id][#usedBy[id] + 1] = { recipe = r, count = qty, per = per }
                    end
                end
            end
        end
    end

    local reagents, missingAH = {}, {}
    local hasAltAPI = type(_G.BayzUI_BagsAPI) == "table" and type(_G.BayzUI_BagsAPI.GetTotalItemCount) == "function"
    for _, id in ipairs(order) do
        local need = needMap[id]
        local totalHave, ownHave, altHave, usedAltAPI = Leveling.OwnedStock(id)
        local missing = max(0, need - totalHave)
        local unit, src = Prices.Unit(id)
        local cost = unit and (need * unit) or nil
        local missCost = unit and (missing * unit) or nil
        if cost then totalCost = totalCost + cost end
        if missCost then totalMissingCost = totalMissingCost + missCost end
        if missing > 0 and not unit then missingPriceCount = missingPriceCount + 1 end
        local itemName = (ns.ItemName and ns.ItemName(id)) or ("#" .. tostring(id))
        local row = {
            itemID = id,
            name = itemName,
            need = need,
            have = totalHave,
            own = ownHave,
            alt = altHave,
            hasAltSource = usedAltAPI,
            missing = missing,
            unit = unit,
            source = src,
            cost = cost,
            missingCost = missCost,
            usedBy = usedBy[id],
            isFish = ns.IsFishReagent(id),
        }
        reagents[#reagents + 1] = row
        if missing > 0 and ns.IsAuctionReagent(id, src) then
            missingAH[#missingAH + 1] = {
                itemID = id,
                name = itemName,
                count = missing,
                source = "BayzUI-Professions",
            }
        end
    end

    table.sort(reagents, function(a, b)
        if (a.missing > 0) ~= (b.missing > 0) then return a.missing > 0 end
        local ac, bc = a.missingCost or 0, b.missingCost or 0
        if ac ~= bc then return ac > bc end
        return a.itemID < b.itemID
    end)

    return {
        entries = entries,
        reagents = reagents,
        missingAH = missingAH,
        totalCrafts = totalCrafts,
        totalCost = totalCost,
        totalMissingCost = totalMissingCost,
        totalSale = totalSale,
        totalProfit = pricedProfits > 0 and totalProfit or nil,
        missingPriceCount = missingPriceCount,
        hasAltAPI = hasAltAPI,
    }
end

function CraftQueue.SendMissingToCart()
    local agg = CraftQueue.Aggregate()
    return ns.SendMissingToAuctionCart(agg.missingAH)
end
