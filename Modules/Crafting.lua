local _, ns = ...
local type, pairs, ipairs, tonumber, pcall, floor, max, min =
    type, pairs, ipairs, tonumber, pcall, math.floor, math.max, math.min

-- Crafting from our own window. The game only crafts while the profession is open, so when it is
-- not, the first press opens it and our window is laid over the game's window.
local Crafting = {}
ns.Crafting = Crafting

local R_SPELL, R_ITEM = ns.R_SPELL, ns.R_ITEM
local PREFIX = "|cffeba86aBayzUI - Professions|r: "
local MAX_COUNT = 999
local OPEN_WAIT = 3
local ENCHANT_LINE = 333
local LIST_ROWS = 12
local wanted, bar, picker

local function L(key) return ns.L and ns.L[key] or key end
local function say(key) print(PREFIX .. L(key)) end
local function browser() return ns.RecipeBrowserWindow or {} end
local function now() return GetTime and GetTime() or 0 end

local function plain(v)
    if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
    return v
end

local function ask(name, ...)
    local fn = C_TradeSkillUI and C_TradeSkillUI[name]
    if type(fn) ~= "function" then return nil end
    local ok, a = pcall(fn, ...)
    if ok then return plain(a) end
    return nil
end

function Crafting.LineOf(r)
    local map = ns.ResolveRecipeProfessionKey and ns.ResolveRecipeProfessionKey()
    return map and map[r] or (ns.GetSelectedProfessionKey and ns.GetSelectedProfessionKey()) or nil
end

function Crafting.IsOpen(line)
    local host = _G.ProfessionsFrame
    if not (line and host and host:IsShown()) then return false end
    local b = browser()
    if b.isLinkedTradeSkill and b.isLinkedTradeSkill() then return false end
    return b.resolveCurrentTradeSkillLine ~= nil and b.resolveCurrentTradeSkillLine() == line
end

function Crafting.IsKnown(r)
    local b = browser()
    if b.hasLearned and b.hasLearned(r) then return true end
    local status = ns.RecipeStatus
    local rec = status and status.myRecord and status.myRecord()
    local prof = rec and rec.profs and rec.profs[Crafting.LineOf(r)]
    return type(prof) == "table" and type(prof.spells) == "table" and prof.spells[r[R_SPELL]] == true
end

function Crafting.IsEnchant(r)
    local kinds = Enum and Enum.TradeskillRecipeType
    local s = ask("GetRecipeSchematic", r[R_SPELL], false)
    if kinds and kinds.Enchant and type(s) == "table" and s.recipeType ~= nil then
        return s.recipeType == kinds.Enchant
    end
    return Crafting.LineOf(r) == ENCHANT_LINE and (tonumber(r[R_ITEM]) or 0) <= 0
end

-- The game's own answer while the profession is open, else what the bags hold.
function Crafting.Available(r)
    if Crafting.IsOpen(Crafting.LineOf(r)) then
        local info = ask("GetRecipeInfo", r[R_SPELL])
        local n = type(info) == "table" and tonumber(plain(info.numAvailable))
        if n then return max(0, floor(n)) end
    end
    local b = browser()
    return b.craftableCounts and (b.craftableCounts(r)) or 0
end

local function busy()
    if type(UnitCastingInfo) ~= "function" then return false end
    local name = UnitCastingInfo("player")
    if issecretvalue and issecretvalue(name) then return true end
    return name ~= nil
end

-- True while the profession we asked for is on its way: our window must not close itself then.
function Crafting.Opening()
    return wanted ~= nil and now() - wanted.at <= OPEN_WAIT
end

function Crafting.Open(line)
    if InCombatLockdown and InCombatLockdown() then say("craftCombat") return false end
    local fn = C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill
    if type(fn) ~= "function" then say("openProfFirst") return false end
    wanted = { line = line, at = now() }
    local ok, opened = pcall(fn, line)
    if not ok or plain(opened) == false then
        wanted = nil
        say("openProfFirst")
        return false
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.1, Crafting.OnOpened)
        C_Timer.After(0.6, Crafting.OnOpened)
        C_Timer.After(OPEN_WAIT, function()
            if wanted and now() - wanted.at >= OPEN_WAIT - 0.1 then wanted = nil end
        end)
    end
    return true
end

function Crafting.OnOpened()
    if not wanted or not Crafting.IsOpen(wanted.line) then return end
    local win = ns.GetBrowserMainFrame and ns.GetBrowserMainFrame()
    if not win or not win:IsShown() then return end
    if win.attached then
        if ns.Refresh then ns.Refresh() end
        return
    end
    browser().dockBrowserToTradeSkillFrame()
    if ns.switcher then ns.switcher:Hide() end
    if win.Relayout then win.Relayout() end
    if ns.LayoutTabs then ns.LayoutTabs() end
    if ns.UpdateTabChecks then ns.UpdateTabChecks() end
end

-- count nil = everything the reagents allow
function Crafting.Make(r, count)
    if not r or not Crafting.IsKnown(r) then return false end
    local line = Crafting.LineOf(r)
    if not Crafting.IsOpen(line) then
        if Crafting.Open(line) then say("craftOpened") end
        return false
    end
    if busy() then return false end
    if Crafting.IsEnchant(r) then
        Crafting.PickTarget(r)
        return false
    end
    local can = Crafting.Available(r)
    if can < 1 then say("craftNoMats") return false end
    count = min(can, max(1, floor(tonumber(count) or can)), MAX_COUNT)
    local fn = C_TradeSkillUI and C_TradeSkillUI.CraftRecipe
    if type(fn) ~= "function" then return false end
    pcall(fn, r[R_SPELL], count)
    return true, count
end

function Crafting.Enchant(r, loc)
    local fn = C_TradeSkillUI and C_TradeSkillUI.CraftEnchant
    if type(fn) ~= "function" or busy() then return false end
    if Crafting.Available(r) < 1 then say("craftNoMats") return false end
    pcall(fn, r[R_SPELL], 1, {}, loc)
    return true
end

-- What the enchant fits: worn items first, then the bags.
function Crafting.Targets(r)
    local list = {}
    local guids = ask("GetEnchantItems", r[R_SPELL])
    if type(guids) ~= "table" or not (C_Item and C_Item.GetItemLocation) then return list end
    for _, guid in ipairs(guids) do
        local ok, loc = pcall(C_Item.GetItemLocation, guid)
        local okValid, valid = false, false
        if ok and type(loc) == "table" and loc.IsValid then okValid, valid = pcall(loc.IsValid, loc) end
        if okValid and valid then
            local okWorn, worn = pcall(loc.IsEquipmentSlot, loc)
            local okLink, link = pcall(C_Item.GetItemLink, loc)
            local okIcon, icon = pcall(C_Item.GetItemIcon, loc)
            list[#list + 1] = { loc = loc, worn = okWorn and worn == true, order = #list,
                link = okLink and plain(link) or "?", icon = okIcon and plain(icon) or 134400 }
        end
    end
    table.sort(list, function(a, b)
        if a.worn ~= b.worn then return a.worn end
        return a.order < b.order
    end)
    return list
end

local function paintPicker()
    local list = picker.list
    picker.offset = max(0, min(picker.offset, #list - LIST_ROWS))
    for i, row in ipairs(picker.rows) do
        local entry = list[i + picker.offset]
        row.entry = entry
        row:SetShown(entry ~= nil)
        if entry then
            row.icon:SetTexture(entry.icon)
            row.text:SetText(entry.link .. (entry.worn and (" |cff8fa3b0" .. L("craftWorn") .. "|r") or ""))
        end
    end
    picker.more:SetText(#list > LIST_ROWS and ((picker.offset + 1) .. "-" .. min(#list, picker.offset + LIST_ROWS) .. " / " .. #list) or "")
    picker:SetHeight(46 + min(#list, LIST_ROWS) * 24)
end

local function buildPicker(parent)
    picker = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    picker:SetWidth(300)
    picker:SetFrameStrata("DIALOG")
    picker:EnableMouse(true)
    picker:Hide()
    ns.UIKit:ApplyBackdrop(picker, 1, 1)
    picker:SetBackdropColor(0.055, 0.075, 0.095, 1)
    picker:SetBackdropBorderColor(0.922, 0.659, 0.416, 1)
    picker.title = picker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    picker.title:SetPoint("TOPLEFT", 10, -10)
    picker.title:SetPoint("RIGHT", -34, 0)
    picker.title:SetJustifyH("LEFT")
    picker.title:SetWordWrap(false)
    picker.more = picker:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    picker.more:SetPoint("BOTTOMRIGHT", -10, 5)
    local close = ns.CreateStyledButton(picker, 20, 20, "steel", function() picker:Hide() end)
    close:SetPoint("TOPRIGHT", -6, -6)
    close:SetText("x")
    picker.rows = {}
    for i = 1, LIST_ROWS do
        local row = CreateFrame("Button", nil, picker)
        row:SetHeight(24)
        row:SetPoint("TOPLEFT", 8, -30 - (i - 1) * 24)
        row:SetPoint("RIGHT", -8, 0)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20)
        row.icon:SetPoint("LEFT", 2, 0)
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
        row.text:SetPoint("RIGHT", -2, 0)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row:SetScript("OnClick", function(self)
            local entry, recipe = self.entry, picker.recipe
            picker:Hide()
            if entry and recipe then Crafting.Enchant(recipe, entry.loc) end
        end)
        picker.rows[i] = row
    end
    picker:EnableMouseWheel(true)
    picker:SetScript("OnMouseWheel", function(_, delta)
        picker.offset = picker.offset - delta
        paintPicker()
    end)
end

function Crafting.PickTarget(r)
    if picker and picker:IsShown() then picker:Hide() return end
    local list = Crafting.Targets(r)
    if #list == 0 then say("craftNoTarget") return end
    if not picker then buildPicker(ns.GetBrowserMainFrame()) end
    picker.list, picker.recipe, picker.offset = list, r, 0
    picker.title:SetText(L("craftPick"))
    picker:ClearAllPoints()
    picker:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -4)
    paintPicker()
    picker:Show()
end

local function readCount()
    return min(MAX_COUNT, max(1, floor(tonumber(bar.count:GetText()) or 1)))
end

local function step(delta)
    bar.count:ClearFocus()
    bar.count:SetText(tostring(min(MAX_COUNT, max(1, readCount() + delta * (IsShiftKeyDown and IsShiftKeyDown() and 5 or 1)))))
end

local function tip(button, title, body)
    button:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L(title), 0.62, 0.93, 0.76)
        GameTooltip:AddLine(L(body), 0.929, 0.957, 0.969, true)
        GameTooltip:Show()
    end)
    button:HookScript("OnLeave", GameTooltip_Hide)
end

function Crafting.Build(detail)
    local make = ns.CreateStyledButton
    bar = CreateFrame("Frame", nil, detail)
    bar:SetHeight(24)
    bar:SetPoint("TOPLEFT", detail.actionBar, "BOTTOMLEFT", 0, -6)
    bar:SetPoint("RIGHT", detail, "RIGHT", -14, 0)
    bar:Hide()
    bar:SetScript("OnHide", function() if picker then picker:Hide() end end)

    bar.less = make(bar, 24, 24, "steel", function() step(-1) end)
    bar.less:SetPoint("LEFT")
    bar.less:SetText("-")
    local box = CreateFrame("EditBox", nil, bar, "BackdropTemplate")
    box:SetSize(44, 24)
    box:SetPoint("LEFT", bar.less, "RIGHT", 3, 0)
    ns.UIKit:ApplyBackdrop(box, 1, 1)
    box:SetBackdropColor(0.055, 0.075, 0.095, 1)
    box:SetBackdropBorderColor(0.294, 0.361, 0.416, 1)
    box:SetFontObject("GameFontHighlight")
    box:SetJustifyH("CENTER")
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    box:SetMaxLetters(3)
    box:SetText("1")
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    box:SetScript("OnEditFocusLost", function(self)
        self:HighlightText(0, 0)
        self:SetText(tostring(readCount()))
    end)
    bar.count = box
    bar.more = make(bar, 24, 24, "steel", function() step(1) end)
    bar.more:SetPoint("LEFT", box, "RIGHT", 3, 0)
    bar.more:SetText("+")
    bar.make = make(bar, 90, 24, "green", function()
        local n = readCount()
        box:ClearFocus()
        Crafting.Make(bar.recipe, n)
    end)
    bar.all = make(bar, 120, 24, "gold", function()
        box:ClearFocus()
        Crafting.Make(bar.recipe, nil)
    end)
    bar.all:SetPoint("LEFT", bar.make, "RIGHT", 6, 0)
    tip(bar.make, "craftMake", "craftMakeTip")
    tip(bar.all, "craftAll", "craftAllTip")
    detail.craftBar = bar
    return bar
end

-- Returns true when the row is shown, so the text below moves down.
function Crafting.Refresh(detail, r)
    if not bar then Crafting.Build(detail) end
    local known = Crafting.IsKnown(r)
    if bar.recipe ~= r then
        bar.recipe = r
        bar.count:SetText("1")
        if picker then picker:Hide() end
    end
    bar:SetShown(known)
    if not known then return false end
    local enchant = Crafting.IsEnchant(r)
    local can = Crafting.Available(r)
    for _, part in ipairs({ bar.less, bar.count, bar.more, bar.all }) do part:SetShown(not enchant) end
    bar.make:ClearAllPoints()
    if enchant then
        bar.make:SetWidth(150)
        bar.make:SetPoint("LEFT")
        bar.make:SetText(L("craftEnchant"))
    else
        bar.make:SetWidth(90)
        bar.make:SetPoint("LEFT", bar.more, "RIGHT", 8, 0)
        bar.make:SetText(L("craftMake"))
        bar.all:SetText(L("craftAll") .. " (" .. can .. ")")
    end
    bar.make:SetDisabledVisual(can < 1)
    bar.all:SetDisabledVisual(can < 1)
    return true
end
