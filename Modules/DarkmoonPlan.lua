local _, ns = ...

local Plan = {
    Tiers = { {1, 1, 500}, {10, 4, 1100}, {20, 8, 1700}, {30, 12, 2500}, {40, 20} },
    Goal = 1200,
    CraftDepth = 3,
    ReputationPerTurn = 100,
}
ns.DarkmoonPlan = Plan

function Plan.TurnsLeft(reputation, cutoff)
    return math.max(0, math.ceil((cutoff - reputation) / Plan.ReputationPerTurn))
end

local function costForTurns(offer, turns)
    if offer.quote then
        local quote = offer.quote(turns * offer.size)
        if quote then return { total = turns * offer.size, offer = offer, turns = turns, cost = quote.cost, quote = quote } end
        return
    end
    local total = turns * offer.size
    local own = math.min(total, offer.held)
    local missing = total - own
    local stock = offer.unit and (offer.stock or missing) or 0
    local buy, crafts, recipe, cost
    if missing <= stock then
        buy, crafts, cost = missing, 0, missing * (offer.unit or 0)
    end
    for _, craft in ipairs(offer.crafts or {}) do
        local first = math.max(1, math.ceil((missing - stock) / craft.yield))
        local last = math.ceil(missing / craft.yield)

        if first <= last then
            for _, count in ipairs({first, math.max(first, last - 1), last}) do
                local bought = math.max(0, missing - count * craft.yield)
                local price = count * craft.cost + bought * (offer.unit or 0)
                if not cost or price < cost then
                    buy, crafts, recipe, cost = bought, count, craft, price
                end
            end
        end
    end
    if cost then
        return { total = total, own = own, buy = buy, crafts = crafts, craft = recipe, cost = cost,
            offer = offer, turns = turns }
    end
end

local function cheapestBundles(offers, limit, checkpoint)
    local paths = {[0] = { cost = 0 }}
    for _, offer in ipairs(offers) do
        local options = {}
        for turns = 1, limit do
            local choice = costForTurns(offer, turns)
            if not choice then break end
            options[turns] = choice
            if checkpoint then checkpoint() end
        end
        local nextPaths = {}
        for completed = 0, #paths do
            local path = paths[completed]
            local previous = nextPaths[completed]
            if not previous or path.cost <= previous.cost then nextPaths[completed] = path end
            for turns = 1, math.min(#options, limit - completed) do
                local total = completed + turns
                local choice = options[turns]
                local cost = path.cost + choice.cost
                local prior = nextPaths[total]
                if not prior or cost < prior.cost then
                    nextPaths[total] = { cost = cost, choice = choice, previous = path }
                end
            end
        end
        paths = nextPaths
    end
    return paths
end

local function stepsFor(tiers, selected)
    local steps = {}
    for tier, paths in ipairs(tiers) do
        local path = paths[selected[tier] or 0]
        local first = #steps + 1
        while path.choice do
            local step = path.choice
            step.tier = tier
            step.gain = step.turns * Plan.Tiers[tier][2]
            table.insert(steps, first, step)
            path = path.previous
        end
    end
    return steps
end

function Plan.Solve(reputation, level, missing, offers, checkpoint)
    if missing <= 0 then return { cost = 0, gain = 0, steps = {} } end

    local tiers, unlimited = {}, #Plan.Tiers
    for index, tier in ipairs(Plan.Tiers) do
        local limit = level >= tier[1] and math.ceil(missing / tier[2]) or 0
        if tier[3] then limit = math.min(limit, Plan.TurnsLeft(reputation, tier[3])) end
        tiers[index] = cheapestBundles(offers[index] or {}, limit, checkpoint)
    end

    local states = { [0] = { turns = 0, gain = 0, cost = 0 } }

    local stride = missing + Plan.Tiers[unlimited][2]
    for index = 1, unlimited - 1 do
        local tier, candidates = Plan.Tiers[index], {}
        local bundles = tiers[index]
        for _, state in pairs(states) do
            if checkpoint then checkpoint() end
            local currentRep = reputation + state.turns * Plan.ReputationPerTurn
            local needed = math.max(0, math.ceil((missing - state.gain) / tier[2]))
            local limit = math.min(#bundles, needed, Plan.TurnsLeft(currentRep, tier[3]))
            for count = 0, limit do
                local turns = state.turns + count
                local gain = state.gain + count * tier[2]
                local cost = state.cost + bundles[count].cost
                local key = turns * stride + gain
                local prior = candidates[key]
                if not prior or cost < prior.cost then
                    candidates[key] = { turns = turns, gain = gain, cost = cost, count = count, previous = state }
                end
            end
        end
        states = candidates
    end

    local tail = tiers[unlimited]
    local best, bestTail, cost, gain, maxGain
    maxGain = 0
    for _, state in pairs(states) do
        local reward = Plan.Tiers[unlimited][2]
        maxGain = math.max(maxGain, state.gain + #tail * reward)
        local count = math.max(0, math.ceil((missing - state.gain) / reward))
        if tail[count] then
            local total, tickets = state.cost + tail[count].cost, state.gain + count * reward
            if not best or total < cost or (total == cost and (tickets < gain
                or (tickets == gain and state.turns + count < best.turns + bestTail))) then
                best, bestTail, cost, gain = state, count, total, tickets
            end
        end
    end
    if not best then return nil, maxGain end

    local selected = {[unlimited] = bestTail}
    for index = unlimited - 1, 1, -1 do
        selected[index], best = best.count, best.previous
    end
    return { gain = gain, cost = cost, steps = stepsFor(tiers, selected) }
end
