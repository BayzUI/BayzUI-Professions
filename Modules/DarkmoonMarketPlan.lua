local _, ns = ...
local Plan = ns.DarkmoonPlan
local huge, min, max, ceil = math.huge, math.min, math.max, math.ceil

function Plan.BuyoutCost(listings, quantity)
    local cost, stock = 0, 0
    for _, band in ipairs(listings) do
        local amount = min(max(0, quantity - stock), band[2])
        cost = cost + amount * band[1]
        stock = stock + band[2]
    end
    return stock >= quantity and cost or nil, stock
end

local function communityFallbackPrice(id)
    if ns.NoAuctions and ns.NoAuctions() then return nil end
    local share = _G.BayzUI_Share
    if type(share) ~= "table" or type(share.GetCommunityPrice) ~= "function" then return nil end
    local ok, a, b = pcall(share.GetCommunityPrice, id)
    if not ok or a == nil then return nil end
    local price, reporters
    if type(a) == "table" then
        price = tonumber(a.price or a.unit or a.median or a.p or a[1])
        reporters = tonumber(a.reporters or a.count or a.n or a.voters or a[2]) or 1
    else
        price = tonumber(a)
        reporters = tonumber(b) or 1
    end
    if not price or price <= 0 then return nil end
    return math.floor(price + 0.5), math.max(1, math.floor(reporters))
end

local function solveMarket(offers, inputs, solve, valuation, checkpoint)
    local bands, nodes, roots = {}, {}, {}
    local function supply(id)
        if bands[id] then return bands[id] end
        local item, list = inputs[id], {}
        if not valuation and item.held > 0 then
            list[#list + 1] = { id = id, kind = "held", price = 0, quantity = item.held }
        end
        for _, listing in ipairs(item.listings or {}) do
            list[#list + 1] = { id = id, kind = "auction", price = listing[1], quantity = listing[2] }
        end
        if not item.listings or #item.listings == 0 then
            local estUnit, estStock, estSrc, estReporters
            if valuation and valuation.estimate then
                estUnit, estStock, estSrc, estReporters = valuation.estimate(id)
            end
            if estUnit and (not estStock or estStock > 0) then
                list[#list + 1] = {
                    id = id, kind = "auction", price = estUnit, quantity = estStock or huge,
                    estimated = true, community = (estSrc == "community") or nil, reporters = estReporters,
                }
            else
                local cUnit, cReporters = communityFallbackPrice(id)
                if cUnit then
                    list[#list + 1] = {
                        id = id, kind = "auction", price = cUnit, quantity = huge,
                        estimated = true, community = true, reporters = cReporters,
                    }
                end
            end
        end
        if item.vendor then
            list[#list + 1] = { id = id, kind = "vendor", price = item.vendor, quantity = huge }
        end
        table.sort(list, function(a, b) return a.price < b.price end)
        bands[id] = list
        return list
    end

    local function build(id, ancestors, depth)
        local node = { id = id, index = #nodes + 1, supply = supply(id), recipes = {}, caps = {} }
        nodes[#nodes + 1] = node
        if depth == 0 then return node end
        ancestors[id] = true
        for _, craft in ipairs(inputs[id].recipes or {}) do
            local valid = valuation ~= nil or craft.learned ~= false
            for _, material in ipairs(craft.materials) do
                if ancestors[material[1]] then valid = false; break end
            end
            if valid then
                local reagents = {}
                for _, material in ipairs(craft.materials) do
                    reagents[#reagents + 1] = { build(material[1], ancestors, depth - 1), material[2] }
                end
                node.recipes[#node.recipes + 1] = { recipe = craft.recipe, yield = craft.yield, reagents = reagents }
            end
        end
        ancestors[id] = nil
        return node
    end

    local empty = { cost = 0 }
    local function buy(node, missing)
        if missing <= 0 then return empty end
        if node.craftOnly then return nil end
        if node.buys[missing] ~= nil then return node.buys[missing] or nil end
        local total, need, purchases = 0, missing, {}
        for _, band in ipairs(node.supply) do
            local cap = node.caps[band] or band.quantity
            local amount = min(need, cap)
            if amount > 0 then
                purchases[#purchases + 1] = { band = band, amount = amount }
                total, need = total + amount * band.price, need - amount
                if need == 0 then break end
            end
        end
        local quote = need == 0 and { cost = total, purchases = purchases, node = node } or false
        node.buys[missing] = quote
        return quote or nil
    end

    local quote

    quote = function(node, missing)
        if missing <= 0 then return empty end
        if node.quotes[missing] ~= nil then return node.quotes[missing] or nil end
        local best = buy(node, missing)
        local function withRecipes(index, remaining, cost, crafts)
            for k = index, #node.recipes do
                local craft = node.recipes[k]
                for casts = 1, ceil(remaining / craft.yield) do
                    if checkpoint then checkpoint() end
                    local reagents, materialCost = {}, 0
                    for _, material in ipairs(craft.reagents) do
                        local child = quote(material[1], material[2] * casts)
                        if not child then materialCost = nil; break end
                        reagents[#reagents + 1] = child
                        materialCost = materialCost + child.cost
                    end
                    if not materialCost then break end
                    local subtotal = cost + materialCost
                    if best and subtotal >= best.cost then break end
                    local left = max(0, remaining - casts * craft.yield)
                    local purchase = buy(node, left)
                    crafts[#crafts + 1] = { recipe = craft.recipe, yield = craft.yield, casts = casts, reagents = reagents }
                    if purchase and (not best or subtotal + purchase.cost < best.cost) then
                        local selected = {}
                        for i, row in ipairs(crafts) do selected[i] = row end
                        best = { cost = subtotal + purchase.cost, node = node, purchases = purchase.purchases, crafts = selected }
                    end
                    if left > 0 then withRecipes(k + 1, left, subtotal, crafts) end
                    crafts[#crafts] = nil
                end
            end
        end
        if not best or best.cost > 0 then withRecipes(1, missing, 0, {}) end
        node.quotes[missing] = best or false
        return best
    end

    for tier, list in pairs(offers) do
        roots[tier] = {}
        for _, offer in ipairs(list) do
            local node = build(offer.id, {}, Plan.CraftDepth)
            node.craftOnly = offer.craftOnly
            local entry = { id = offer.id, size = offer.size, npc = offer.npc }
            entry.quote = function(quantity) return quote(node, quantity) end
            roots[tier][#roots[tier] + 1] = entry
        end
    end

    local function collect(row, used)
        for _, purchase in ipairs(row.purchases or {}) do
            local band = purchase.band
            if band.quantity < huge then
                local bucket = used[band]
                if not bucket then bucket = { total = 0, consumers = {} }; used[band] = bucket end
                bucket.total = bucket.total + purchase.amount
                local consumers = bucket.consumers
                consumers[row.node] = (consumers[row.node] or 0) + purchase.amount
            end
        end
        for _, craft in ipairs(row.crafts or {}) do
            for _, reagent in ipairs(craft.reagents) do collect(reagent, used) end
        end
    end

    local best
    local visited, constraints, bandCount = {}, {}, 0
    local bandIDs = {}
    local function search()
        local keys = {}
        for tag, quantity in pairs(constraints) do keys[#keys + 1] = tag .. "=" .. quantity end
        table.sort(keys)
        local state = table.concat(keys, ";")
        if visited[state] then return end
        visited[state] = true
        for _, node in ipairs(nodes) do node.buys, node.quotes = {}, {} end
        local result = solve(roots)
        if not result then
            return
        end
        if best and (result.cost > best.cost or (result.cost == best.cost and result.gain >= best.gain)) then return end
        local used = {}
        for _, step in ipairs(result.steps) do collect(step.quote, used) end
        local conflict, consumers, excess
        for band, usage in pairs(used) do
            local over = usage.total - band.quantity
            if over > 0 and (not excess or over > excess) then
                conflict, consumers, excess = band, usage.consumers, over
            end
        end
        if not conflict then best = result; return end
        local count = 0
        for _ in pairs(consumers) do count = count + 1 end

        local reduction = ceil(excess / count)
        if not bandIDs[conflict] then bandCount = bandCount + 1; bandIDs[conflict] = bandCount end
        for node, amount in pairs(consumers) do
            local previous = node.caps[conflict]
            if amount >= reduction then
                local tag = node.index .. "/" .. bandIDs[conflict]
                constraints[tag], node.caps[conflict] = amount - reduction, amount - reduction
                search()
                constraints[tag], node.caps[conflict] = previous, previous
            end
        end
    end
    search()
    return best
end

function Plan.SolveMarket(reputation, level, missing, offers, inputs, checkpoint)
    return solveMarket(offers, inputs, function(roots)
        return Plan.Solve(reputation, level, missing, roots, checkpoint)
    end, nil, checkpoint)
end

function Plan.CraftQuote(item, quantity, inputs, estimate, checkpoint)
    if not (inputs[item].recipes and #inputs[item].recipes > 0) then return end
    local result = solveMarket({ { { id = item, craftOnly = true } } }, inputs, function(roots)
        local quote = roots[1][1].quote(quantity)
        if quote then return { cost = quote.cost, gain = 0, steps = { { quote = quote } } } end
    end, { estimate = estimate }, checkpoint)
    return result and result.steps[1].quote
end
