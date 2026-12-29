local _, ns = ...

-- Craftsman's writs: what this character holds, grouped by who takes them, in walking order, with the arrow on the next one.
local Writs = {}
ns.WritGuide = Writs

local PREFIX = "|cffeba86aBayzUI - Professions|r: "
local FAR = 1000000        -- another continent
local UNKNOWN_LEG = 50000  -- a spot the game cannot place in the world
local QUEST, GOODS, NEED, LEVEL, STOP = 1, 2, 3, 4, 5
local guide                -- { key = stop index, map, x, y }
local worlds, names = {}, {}

local function read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    if issecretvalue and (issecretvalue(a) or issecretvalue(b)) then return nil end
    return a, b
end

local function count(item, bank)
    return tonumber((read(C_Item and C_Item.GetItemCount or GetItemCount, item, bank or false))) or 0
end

local function inLog(quest)
    return (tonumber((read(C_QuestLog and C_QuestLog.GetLogIndexForQuestID, quest))) or 0) > 0
end

-- every writ in the bags or already taken as a quest; goods wanted by several writs are counted once
function Writs.Scan()
    local level, list = read(UnitLevel, "player"), {}
    for item, row in pairs(ns.Writs or {}) do
        local held, taken = count(item), inLog(row[QUEST])
        if held > 0 or taken then
            list[#list + 1] = { item = item, held = held, quest = row[QUEST], goods = row[GOODS], need = row[NEED],
                level = row[LEVEL], stop = row[STOP], low = level and level < row[LEVEL] or false }
        end
    end
    table.sort(list, function(a, b)
        if a.need ~= b.need then return a.need < b.need end
        return a.item < b.item
    end)
    local bags, bank = {}, {}
    for _, w in ipairs(list) do
        local g = w.goods
        if not bags[g] then
            bags[g] = count(g)
            bank[g] = math.max(0, count(g, true) - bags[g])
        end
        w.have = math.min(w.need, bags[g])
        w.bank = bank[g]
        w.ready = not w.low and bags[g] >= w.need
        if w.ready then bags[g] = bags[g] - w.need end
    end
    return list
end

local function worldOf(map, x, y)
    if not (CreateVector2D and C_Map) then return nil end
    local cont, pos = read(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not (cont and pos) then return nil end
    local wx, wy = read(pos.GetXY, pos)
    return wx and wy and { cont, wx, wy } or nil
end

local function playerWorld()
    local map = read(C_Map and C_Map.GetBestMapForUnit, "player")
    local pos = map and read(C_Map.GetPlayerMapPosition, map, "player")
    if not pos then return nil end
    local x, y = read(pos.GetXY, pos)
    return x and y and worldOf(map, x * 100, y * 100) or nil
end

local function leg(a, b)
    if not a or not b then return UNKNOWN_LEG end
    if a[1] ~= b[1] then return FAR end
    return math.sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end

-- nearest first, then turn stretches around while that shortens the walk
function Writs.Order(stops, from)
    local rest, route, at = {}, {}, from
    for i, stop in ipairs(stops) do rest[i] = stop end
    while #rest > 0 do
        local best, bestLeg = 1, nil
        for i, stop in ipairs(rest) do
            local far = leg(at, stop.world)
            if not bestLeg or far < bestLeg then best, bestLeg = i, far end
        end
        at = rest[best].world
        route[#route + 1] = table.remove(rest, best)
    end
    local n = #route
    local function gap(i, j)
        if j > n or (i < 1 and not from) then return 0 end
        return leg(i < 1 and from or route[i].world, route[j].world)
    end
    local better, rounds = true, 0
    while better and rounds < 20 do
        better, rounds = false, rounds + 1
        for i = 1, n - 1 do
            for j = i + 1, n do
                local before = gap(i - 1, i) + gap(j, j + 1)
                local a = i > 1 and route[i - 1].world or from
                local after = (a and leg(a, route[j].world) or 0) + (j < n and leg(route[i].world, route[j + 1].world) or 0)
                if after < before - 0.5 then
                    local lo, hi = i, j
                    while lo < hi do route[lo], route[hi] = route[hi], route[lo]; lo, hi = lo + 1, hi - 1 end
                    better = true
                end
            end
        end
    end
    return route
end

-- { go = stops worth walking to now, in order; short = stops where nothing can be handed in yet; unknown = writs, total, ready }
function Writs.Plan()
    local plan, byStop = { go = {}, short = {}, unknown = {}, total = 0, ready = 0 }, {}
    for _, w in ipairs(Writs.Scan()) do
        plan.total = plan.total + 1
        if w.ready then plan.ready = plan.ready + 1 end
        local place = ns.WritStops and ns.WritStops[w.stop]
        if not place then
            plan.unknown[#plan.unknown + 1] = w
        else
            local stop = byStop[w.stop]
            if not stop then
                if not worlds[w.stop] then worlds[w.stop] = worldOf(place[2], place[3], place[4]) end
                stop = { key = w.stop, place = place, world = worlds[w.stop], writs = {}, ready = 0 }
                byStop[w.stop] = stop
            end
            stop.writs[#stop.writs + 1] = w
            if w.ready then stop.ready = stop.ready + 1 end
        end
    end
    local first
    for key, stop in pairs(byStop) do
        if stop.ready == 0 then plan.short[#plan.short + 1] = stop
        elseif guide and guide.key == key then first = stop
        else plan.go[#plan.go + 1] = stop end
    end
    local function byKey(a, b) return a.key < b.key end
    table.sort(plan.go, byKey)
    table.sort(plan.short, byKey)
    -- the stop being walked to stays first, so the list does not jump around on the way
    plan.go = Writs.Order(plan.go, first and first.world or playerWorld())
    if first then table.insert(plan.go, 1, first) end
    return plan
end

-- the client knows every NPC's name in its own language; our data has Korean, and English for the older ones
function Writs.StopName(stop)
    local place = stop.place
    if ns.ACTIVE_LANG == "ko" and place[5] then return place[5] end
    if ns.ACTIVE_LANG == "en" and place[6] then return place[6] end
    if names[stop.key] then return names[stop.key] end
    if not place[7] then
        local data = read(C_TooltipInfo and C_TooltipInfo.GetHyperlink, ("unit:Creature-0-0-0-0-%d-0000000000"):format(place[1]))
        local line = type(data) == "table" and type(data.lines) == "table" and data.lines[1]
        local name = line and line.leftText
        if type(name) == "string" and not (issecretvalue and issecretvalue(name)) and name ~= "" then
            names[stop.key] = name
            return name
        end
    end
    return place[6] or (place[7] and ns.L.writObject or ns.L.writPerson)
end

function Writs.ZoneText(stop)
    local place = stop.place
    local info = read(C_Map and C_Map.GetMapInfo, place[2])
    return ("%s %.1f, %.1f"):format(type(info) == "table" and info.name or "?", place[3], place[4])
end

local function waypointNow()
    if not (C_Map and read(C_Map.HasUserWaypoint)) then return end
    local point = read(C_Map.GetUserWaypoint)
    local pos = type(point) == "table" and point.position
    if type(pos) ~= "table" then return end
    return point.uiMapID, pos.x, pos.y
end

-- false when the player has set another waypoint since: theirs stays
local function stillOurs()
    local map, x, y = waypointNow()
    if not (map and x and y) then return true end
    return map == guide.map and math.abs(x - guide.x) < 0.002 and math.abs(y - guide.y) < 0.002
end

local function changed() if ns.WritWindow then ns.WritWindow.Refresh() end end

local function point(stop)
    local place, name = stop.place, Writs.StopName(stop)
    local map, x, y = place[2], place[3] / 100, place[4] / 100
    if read(C_Map and C_Map.CanSetUserWaypointOnMap, map) == false or not (UiMapPoint and C_Map and C_Map.SetUserWaypoint) then return false end
    local spot = read(UiMapPoint.CreateFromCoordinates, map, x, y)
    if not spot or not pcall(C_Map.SetUserWaypoint, spot) then return false end
    guide = { key = stop.key, map = map, x = x, y = y }
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
    local arrow = _G.BayzUI_WaypointArrow
    if type(arrow) == "table" then
        if type(arrow.SetLabel) == "function" then pcall(arrow.SetLabel, name, "BayzUI - Professions") end
        if type(arrow.Refresh) == "function" then pcall(arrow.Refresh) end
    end
    print(PREFIX .. ns.L.writNext:format(name, Writs.ZoneText(stop), stop.ready))
    return true
end

function Writs.ActiveKey() return guide and guide.key or nil end
function Writs.Any()
    for item, row in pairs(ns.Writs or {}) do
        if count(item) > 0 or inLog(row[QUEST]) then return true end
    end
    return false
end

-- key: walk to that stop; without it, to the first one of the route
function Writs.Start(key)
    local plan, target = Writs.Plan(), nil
    for _, list in ipairs({ plan.go, plan.short }) do
        for _, stop in ipairs(list) do if stop.key == key then target = stop end end
    end
    target = target or plan.go[1]
    if not target then print(PREFIX .. ns.L.writNoneReady); return false end
    local ok = point(target)
    changed()
    return ok
end

function Writs.Stop()
    if not guide then return end
    if stillOurs() and C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
    guide = nil
    print(PREFIX .. ns.L.writStopped)
    changed()
end

-- after a hand-in: on to the next stop once nothing is left to hand in here
function Writs.Advance()
    if not guide then return end
    if not stillOurs() then guide = nil; changed(); return end
    local plan = Writs.Plan()
    for _, list in ipairs({ plan.go, plan.short }) do
        for _, stop in ipairs(list) do
            -- a stop picked by hand while goods were missing stays until its writs are gone
            if stop.key == guide.key and (stop.ready > 0 or not guide.turned) then return end
        end
    end
    guide = nil
    plan = Writs.Plan()
    if plan.go[1] then point(plan.go[1])
    else
        if C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
        print(PREFIX .. ns.L.writAllDone)
    end
    changed()
end

local queued = false
local events = CreateFrame("Frame")
for _, event in ipairs({ "QUEST_TURNED_IN", "QUEST_REMOVED", "BAG_UPDATE_DELAYED" }) do pcall(events.RegisterEvent, events, event) end
events:SetScript("OnEvent", function(_, event)
    if not guide then return end
    if event == "QUEST_TURNED_IN" then guide.turned = true end
    if queued then return end
    queued = true
    C_Timer.After(0.6, function() queued = false; Writs.Advance() end)
end)
