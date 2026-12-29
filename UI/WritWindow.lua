local _, ns = ...

-- The writs this character holds, by turn-in place in walking order.
local Window = {}
ns.WritWindow = Window

local Theme = ns.Style
local W, H, ROW, INNER = 430, 460, 22, 430 - 14 - 34
local GREEN, RED, GREY = { 0.49, 0.86, 0.54 }, { 0.95, 0.52, 0.45 }, { 0.62, 0.69, 0.74 }
local frame

local function button(parent, w, h, tone, onClick)
    return ns.RecipeBrowserWindow.createRecipeFlatButton(parent, w, h, tone, onClick)
end

local function place()
    frame:ClearAllPoints()
    local p = ns.DB and ns.DB.writPos
    if type(p) == "table" and p[1] then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else frame:SetPoint("CENTER", 0, 40) end
end

function Window.ResetPlace()
    if ns.DB then ns.DB.writPos = nil end
    if frame then place() end
end

local function rowTip(self)
    local L, stop, writ = ns.L, self.stop, self.writ
    if not (stop or writ) then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if writ then
        if not (GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, writ.item)) then
            GameTooltip:SetText(ns.ItemName(writ.item))
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L.writGoods:format(ns.ItemName(writ.goods), writ.have, writ.need), 0.93, 0.96, 0.97, true)
        if not writ.ready and writ.bank > 0 then GameTooltip:AddLine(L.writBank:format(writ.bank), 0.93, 0.78, 0.45, true) end
        if writ.low then GameTooltip:AddLine(L.writLevel:format(writ.level), RED[1], RED[2], RED[3], true) end
        if self.unknown then GameTooltip:AddLine(L.writUnknownTip, GREY[1], GREY[2], GREY[3], true) end
    else
        GameTooltip:SetText(ns.WritGuide.StopName(stop), unpack(Theme.accent))
        GameTooltip:AddLine(ns.WritGuide.ZoneText(stop), 0.93, 0.96, 0.97, true)
        GameTooltip:AddLine(L.writClick, GREEN[1], GREEN[2], GREEN[3], true)
    end
    GameTooltip:Show()
end

local function rowAt(i)
    local row = frame.rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, frame.child)
    row:SetSize(INNER, ROW)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetPoint("TOPLEFT", 0, -1)
    row.bg:SetPoint("BOTTOMRIGHT", 0, 1)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 16, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", -6, 0)
    row.right:SetJustifyH("RIGHT")
    row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.left:SetJustifyH("LEFT")
    row.left:SetWordWrap(false)
    row:SetScript("OnEnter", rowTip)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:SetScript("OnClick", function(self) if self.stop then ns.WritGuide.Start(self.stop.key) end end)
    frame.rows[i] = row
    return row
end

local function fill(row, indent, left, right, color, bg)
    row.left:ClearAllPoints()
    row.left:SetPoint("LEFT", indent, 0)
    row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
    row.left:SetText(left)
    row.right:SetText(right or "")
    row.left:SetTextColor(color[1], color[2], color[3])
    row.right:SetTextColor(color[1], color[2], color[3])
    row.bg:SetColorTexture(0.12, 0.17, 0.21, bg or 0)
    row.icon:Hide()
    row.stop, row.writ, row.unknown = nil, nil, nil
    row:Show()
end

function Window.Refresh()
    if not (frame and frame:IsShown()) then return end
    local L, Guide = ns.L, ns.WritGuide
    local plan, n = Guide.Plan(), 0
    local active = Guide.ActiveKey()
    local function add(...)
        n = n + 1
        local row = rowAt(n)
        fill(row, ...)
        return row
    end
    local function writRow(w, unknown)
        local note = w.low and L.writLevel:format(w.level) or ("%d/%d"):format(w.have, w.need)
        if not w.low and not w.ready and w.bank > 0 then note = note .. "  " .. L.writBank:format(w.bank) end
        local row = add(38, ns.ItemName(w.goods), note, w.ready and GREEN or RED)
        row.icon:SetTexture((C_Item and C_Item.GetItemIconByID or GetItemIcon)(w.goods))
        row.icon:Show()
        row.writ, row.unknown = w, unknown
    end
    local function stops(list, title, numbered)
        if #list == 0 then return end
        add(2, title, nil, Theme.accent)
        for i, stop in ipairs(list) do
            local name = (numbered and i .. ". " or "") .. Guide.StopName(stop)
            if stop.key == active then name = "|cff7ddc8a>|r " .. name end
            local row = add(8, name, Guide.ZoneText(stop), { 0.96, 0.90, 0.76 }, stop.key == active and 1 or 0.7)
            row.stop = stop
            for _, w in ipairs(stop.writs) do writRow(w) end
        end
    end
    stops(plan.go, L.writGo, true)
    stops(plan.short, L.writShort)
    if #plan.unknown > 0 then
        add(2, L.writUnknown, nil, Theme.accent)
        for _, w in ipairs(plan.unknown) do writRow(w, true) end
    end
    for i = n + 1, #frame.rows do frame.rows[i]:Hide() end
    frame.child:SetHeight(math.max(1, n * ROW))
    frame.empty:SetShown(n == 0)
    frame.empty:SetText(L.writEmpty)
    frame.title:SetText(L.writTitle)
    frame.summary:SetText(L.writSummary:format(plan.total, plan.ready, #plan.go))
    frame.go:SetText(active and L.writStop or L.writStart)
end

local pending
local function refreshSoon()
    if pending or not frame:IsShown() then return end
    pending = true
    C_Timer.After(0.2, function() pending = nil; Window.Refresh() end)
end

local function build()
    frame = CreateFrame("Frame", "BayzUIProfessionWritFrame", UIParent, "BackdropTemplate")
    frame:SetSize(W, H)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(false)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:Hide()
    ns.UIKit:ApplyBackdrop(frame)
    frame:SetBackdropColor(unpack(Theme.bg))
    frame:SetBackdropBorderColor(unpack(Theme.border))
    if ns.Skin then ns.Skin.Window(frame) end
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, rel, x, y = self:GetPoint()
        ns.DB.writPos = { point, rel, x, y }
    end)
    local band = frame:CreateTexture(nil, "ARTWORK")
    band:SetPoint("TOPLEFT", 1, -1)
    band:SetPoint("TOPRIGHT", -1, -1)
    band:SetHeight(32)
    band:SetColorTexture(Theme.bgSub[1], Theme.bgSub[2], Theme.bgSub[3], 0.98)
    local line = frame:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", band, "BOTTOMLEFT")
    line:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT")
    line:SetHeight(2)
    line:SetColorTexture(unpack(Theme.accent))
    if ns.Skin then ns.Skin.Header(frame, line, band) end
    local close = ns.RecipeBrowserWindow.createCloseButton(frame, 22)
    close:SetPoint("RIGHT", band, "RIGHT", -5, 0)
    close:SetScript("OnClick", function() frame:Hide() end)
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.title:SetPoint("LEFT", band, "LEFT", 12, 0)
    frame.title:SetPoint("RIGHT", close, "LEFT", -8, 0)
    frame.title:SetJustifyH("LEFT")
    frame.title:SetTextColor(unpack(Theme.accent))
    frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.summary:SetPoint("TOPLEFT", 14, -44)
    frame.summary:SetPoint("TOPRIGHT", -14, -44)
    frame.summary:SetJustifyH("LEFT")
    frame.summary:SetWordWrap(false)

    frame.scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", 14, -64)
    frame.scroll:SetPoint("BOTTOMRIGHT", -34, 48)
    frame.child = CreateFrame("Frame", nil, frame.scroll)
    frame.child:SetSize(INNER, 1)
    frame.scroll:SetScrollChild(frame.child)
    frame.rows = {}
    frame.empty = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.empty:SetPoint("TOPLEFT", 24, -90)
    frame.empty:SetPoint("TOPRIGHT", -24, -90)
    frame.empty:SetTextColor(GREY[1], GREY[2], GREY[3])

    frame.go = button(frame, W - 28, 26, "gold", function()
        if ns.WritGuide.ActiveKey() then ns.WritGuide.Stop() else ns.WritGuide.Start() end
    end)
    frame.go:SetPoint("BOTTOM", 0, 12)
    frame.go:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self:GetText(), unpack(Theme.accent))
        GameTooltip:AddLine(ns.L.writStartTip, 0.93, 0.96, 0.97, true)
        GameTooltip:Show()
    end)
    frame.go:HookScript("OnLeave", GameTooltip_Hide)

    for _, event in ipairs({ "BAG_UPDATE_DELAYED", "QUEST_LOG_UPDATE", "PLAYER_LEVEL_UP", "ITEM_DATA_LOAD_RESULT" }) do
        pcall(frame.RegisterEvent, frame, event)
    end
    frame:SetScript("OnEvent", refreshSoon)
    frame:SetScript("OnShow", function() if ns.UpdateTabChecks then ns.UpdateTabChecks() end end)
    frame:SetScript("OnHide", function() if ns.UpdateTabChecks then ns.UpdateTabChecks() end end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "BayzUIProfessionWritFrame" end
    if ns.GamePad and ns.GamePad.RegisterWindow then pcall(ns.GamePad.RegisterWindow, frame) end
    place()
end

function Window.IsShown() return frame ~= nil and frame:IsShown() end

function ns.ToggleWrits()
    if not frame then build() end
    if frame:IsShown() then frame:Hide(); return end
    frame:Show()
    Window.Refresh()
end
