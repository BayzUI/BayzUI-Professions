local _, ns = ...

-- Sellers in this zone with a recipe this character can learn now: one chat line per zone and marks on the map.
local Vendors = {}
ns.RecipeVendorGuide = Vendors

local CreateFrame = (ns.GamePad and ns.GamePad.MakeFrame) or CreateFrame
local PREFIX = "|cffeba86aBayzUI - Professions|r: "
local MAP, X, Y, KO, EN, SOLD = 1, 2, 3, 4, 5, 6
local FAVOR = { Alliance = 2586, Horde = 2587 }
local LINE_MAX, TIP_MAX = 3, 12
local WAIT = 6            -- seconds after the zone change
local ICON = "Interface\\Icons\\INV_Scroll_03"
local DISC = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local told, pins, asked, held = {}, {}, 0, nil

local function read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok or (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return nil end
    return a, b
end

local function fighting() return InCombatLockdown and InCombatLockdown() or false end
function Vendors.On() return ns.DB ~= nil and ns.DB.recipeVendors ~= false end

-- 5 friendly, 6 honored ...; nil when the client does not say
local function reaction(faction)
    local data = read(C_Reputation and C_Reputation.GetFactionDataByID, faction)
    return type(data) == "table" and tonumber(data.reaction) or nil
end

-- [spell] = recipe row: every recipe the character has the skill for and has not learned
function Vendors.Learnable()
    local status, list = ns.RecipeStatus, {}
    local mine = status and status.myRecord()
    if not mine then return list end
    local open = {}
    for line, rank in pairs(status.currentRanks()) do
        local prof = mine.profs[line]
        -- nothing is known until the profession window was open once: then stay quiet instead of guessing
        if type(prof) == "table" and type(prof.spells) == "table" and next(prof.spells) then
            open[line] = { rank = rank, spells = prof.spells }
        end
    end
    if not next(open) then return list end
    if ns.EnsureRecipeData then ns.EnsureRecipeData() end
    local side = read(UnitFactionGroup, "player")
    local otherSide = side == "Alliance" and ns.F_HORDE or ns.F_ALLIANCE
    local favor = FAVOR[side or ""] and reaction(FAVOR[side])
    for line, prof in pairs(open) do
        for _, row in ipairs(ns.Data and ns.Data[line] and ns.Data[line].recipes or {}) do
            local spell, rep = row[ns.R_SPELL], row[ns.R_REP]
            local ok = (row[ns.R_ORANGE] or 0) <= prof.rank and not prof.spells[spell]
                and not ns.HasBitwiseRecipeFlag(row, otherSide) and read(IsPlayerSpell, spell) ~= true
            if ok and type(rep) == "table" and type(rep[1]) == "number" then
                ok = (reaction(rep[1]) or 0) > (tonumber(rep[2]) or 3)
            end
            local standing = ns.RecipeFavorStanding and ns.RecipeFavorStanding[spell]
            if ok and standing then ok = (favor or 0) >= standing end
            if ok then list[spell] = row end
        end
    end
    return list
end

-- sellers on this map with something to learn: { row, recipes }, most recipes first
function Vendors.ForMap(map)
    local here = {}
    for _, row in ipairs(ns.RecipeVendors or {}) do
        if row[MAP] == map then here[#here + 1] = row end
    end
    if #here == 0 then return {} end
    if not held then held = Vendors.Learnable() end
    local side = ({ Alliance = 1, Horde = 2 })[read(UnitFactionGroup, "player") or ""]
    local list = {}
    for _, row in ipairs(here) do
        local recipes, sold = {}, row[SOLD]
        for i = 1, #sold, 2 do
            if held[sold[i]] and (sold[i + 1] == 0 or sold[i + 1] == side) then recipes[#recipes + 1] = held[sold[i]] end
        end
        if #recipes > 0 then
            table.sort(recipes, function(a, b) return (a[ns.R_ORANGE] or 0) > (b[ns.R_ORANGE] or 0) end)
            list[#list + 1] = { row = row, recipes = recipes }
        end
    end
    table.sort(list, function(a, b)
        if #a.recipes ~= #b.recipes then return #a.recipes > #b.recipes end
        return a.row[EN] < b.row[EN]
    end)
    return list
end

function Vendors.Name(row) return ns.ACTIVE_LANG == "ko" and row[KO] or row[EN] end

local function recipeName(row)
    local name = read(C_Spell and C_Spell.GetSpellName or GetSpellInfo, row[ns.R_SPELL])
    if type(name) == "string" and name ~= "" then return name end
    return ns.IS_KO and row[ns.R_NAME_KO] or row[ns.R_NAME_EN] or "?"
end

local function hasStop(map)
    for _, row in ipairs(ns.RecipeVendors or {}) do if row[MAP] == map then return true end end
    return false
end

function Vendors.Check()
    if not Vendors.On() or fighting() or read(IsInInstance) or read(UnitOnTaxi, "player") then return end
    local map = read(C_Map and C_Map.GetBestMapForUnit, "player")
    for _ = 1, 4 do
        if not map or hasStop(map) then break end
        local info = read(C_Map.GetMapInfo, map)
        map = type(info) == "table" and info.parentMapID or nil
    end
    if not map or told[map] then return end
    local list = Vendors.ForMap(map)
    if #list == 0 then return end
    told[map] = true
    local parts = {}
    for i = 1, math.min(LINE_MAX, #list) do
        local row = list[i].row
        parts[i] = ns.L.recipeVendorEntry:format(Vendors.Name(row), row[X], row[Y], #list[i].recipes)
    end
    local text = ns.L.recipeVendorNear:format(table.concat(parts, ", "))
    if #list > LINE_MAX then text = text .. " " .. ns.L.recipeVendorMore:format(#list - LINE_MAX) end
    print(PREFIX .. text)
end

local function marksOn()
    local share = _G.BayzUI_Share
    if type(share) ~= "table" or type(share.MapMarksOn) ~= "function" then return true end
    return read(share.MapMarksOn) ~= false
end

local function showTip(self)
    local stop = self.stop
    if not stop then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(Vendors.Name(stop.row), 0.92, 0.66, 0.42)
    GameTooltip:AddLine(ns.L.recipeVendorTip:format(#stop.recipes), 0.93, 0.96, 0.97, true)
    for i = 1, math.min(TIP_MAX, #stop.recipes) do
        local recipe = stop.recipes[i]
        GameTooltip:AddDoubleLine(recipeName(recipe), tostring(recipe[ns.R_ORANGE] or ""), 1, 0.82, 0, 0.65, 0.73, 0.78)
    end
    if #stop.recipes > TIP_MAX then
        GameTooltip:AddLine(ns.L.recipeVendorMoreRecipes:format(#stop.recipes - TIP_MAX), 0.65, 0.73, 0.78)
    end
    GameTooltip:AddLine(ns.L.recipeVendorClick, 0.65, 0.73, 0.78, true)
    GameTooltip:AddDoubleLine(" ", "BayzUI - Professions", 0, 0, 0, 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

local function click(self)
    local stop = self.stop
    if not stop or fighting() or not (UiMapPoint and C_Map and C_Map.SetUserWaypoint) then return end
    local row = stop.row
    if read(C_Map.CanSetUserWaypointOnMap, row[MAP]) == false then return end
    local spot = read(UiMapPoint.CreateFromCoordinates, row[MAP], row[X] / 100, row[Y] / 100)
    if not spot or not pcall(C_Map.SetUserWaypoint, spot) then return end
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
    local arrow = _G.BayzUI_WaypointArrow
    if type(arrow) == "table" then
        if type(arrow.SetLabel) == "function" then pcall(arrow.SetLabel, Vendors.Name(row), "BayzUI - Professions") end
        if type(arrow.Refresh) == "function" then pcall(arrow.Refresh) end
    end
end

local function pinAt(index, canvas)
    local pin = pins[index]
    if pin then return pin end
    pin = CreateFrame("Button", nil, canvas)
    if ns.GamePad and ns.GamePad.MapMark then ns.GamePad.MapMark(pin) end
    pin:SetSize(16, 16)
    pin:SetFrameStrata("HIGH")
    pin:RegisterForClicks("LeftButtonUp")
    if pin.SetPassThroughButtons and not fighting() then pcall(pin.SetPassThroughButtons, pin, "RightButton") end
    local rim = pin:CreateTexture(nil, "BACKGROUND")
    rim:SetTexture(DISC)
    rim:SetAllPoints()
    rim:SetVertexColor(0.92, 0.66, 0.42, 1)
    local icon = pin:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("CENTER")
    icon:SetSize(13, 13)
    if pin.CreateMaskTexture and icon.AddMaskTexture then
        local mask = pin:CreateMaskTexture()
        mask:SetTexture(DISC, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end
    pin:SetScript("OnEnter", showTip)
    pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pin:SetScript("OnClick", click)
    pins[index] = pin
    return pin
end

local function place(pin, canvas, scale)
    local row = pin.stop.row
    pin:SetScale(1 / scale)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvas, "TOPLEFT", row[X] / 100 * canvas:GetWidth() * scale, -row[Y] / 100 * canvas:GetHeight() * scale)
end

local function canvasNow()
    if not (WorldMapFrame and WorldMapFrame:IsShown() and WorldMapFrame.GetCanvas) then return nil end
    local canvas = WorldMapFrame:GetCanvas()
    local scale = read(WorldMapFrame.GetCanvasScale, WorldMapFrame) or 1
    if not canvas or scale <= 0 then return nil end
    return canvas, scale
end

function Vendors.Refresh()
    for _, pin in ipairs(pins) do pin:Hide() end
    if not Vendors.On() or not marksOn() then return end
    local canvas, scale = canvasNow()
    local map = canvas and read(WorldMapFrame.GetMapID, WorldMapFrame)
    if not map then return end
    for i, stop in ipairs(Vendors.ForMap(map)) do
        local pin = pinAt(i, canvas)
        pin:SetParent(canvas)
        pin:SetFrameLevel((canvas:GetFrameLevel() or 10) + 185)
        pin.stop = stop
        place(pin, canvas, scale)
        pin:Show()
    end
end

function Vendors.Rescale()
    local canvas, scale = canvasNow()
    if not canvas then return end
    for _, pin in ipairs(pins) do
        if pin:IsShown() then place(pin, canvas, scale) end
    end
end

local hooked = false
local function hookMap()
    if hooked or not WorldMapFrame then return end
    hooked = true
    if WorldMapFrame.OnMapChanged then hooksecurefunc(WorldMapFrame, "OnMapChanged", Vendors.Refresh) end
    if WorldMapFrame.OnCanvasScaleChanged then hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", Vendors.Rescale) end
    -- skill, standing and learned recipes may have changed since the last look
    WorldMapFrame:HookScript("OnShow", function() held = nil; Vendors.Refresh() end)
end

local frame = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "NEW_RECIPE_LEARNED", "SKILL_LINES_CHANGED", "PLAYER_REGEN_ENABLED" }) do
    pcall(frame.RegisterEvent, frame, event)
end
-- the saved list is only read from an open profession window: a recipe learned from a scroll is added here
function Vendors.Learned(spell)
    local mine = ns.RecipeStatus and ns.RecipeStatus.myRecord()
    if type(spell) ~= "number" or not mine then return end
    for line, prof in pairs(mine.profs) do
        for _, row in ipairs(type(prof) == "table" and type(prof.spells) == "table" and ns.Data and ns.Data[line] and ns.Data[line].recipes or {}) do
            if row[ns.R_SPELL] == spell then prof.spells[spell] = true end
        end
    end
end

frame:SetScript("OnEvent", function(_, event, spell)
    held = nil
    hookMap()
    if event == "NEW_RECIPE_LEARNED" then
        Vendors.Learned(read(function() return spell end))
        if C_Timer and C_Timer.After then C_Timer.After(1.5, function() held = nil; Vendors.Refresh() end) end
        return
    end
    if not (C_Timer and C_Timer.After) then return end
    asked = asked + 1
    local mine = asked
    C_Timer.After(WAIT, function() if mine == asked then Vendors.Check() end end)
end)
