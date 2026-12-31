local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, pcall, rawget, select =
    type, pairs, ipairs, tonumber, tostring, pcall, rawget, select
local floor, min, max, format, sort, concat =
    math.floor, math.min, math.max, string.format, table.sort, table.concat

local AltCD = {}
ns.AltCooldowns = AltCD

local MIN_TRACKED_CD = 300
local RESTED_CAP_PCT = 150
local RESTED_PER_SEC_INN = 5.0 / (8 * 3600)
local RESTED_PER_SEC_OUT = RESTED_PER_SEC_INN * 0.25

local KNOWN_CD_SPELLS = {
    { id = 18560, ko = "달빛 옷감",       en = "Mooncloth" },
    { id = 17187, ko = "변환: 아케이나이트", en = "Transmute: Arcanite" },
    { id = 1317279, ko = "변환: 군단석", en = "Transmute: Legionite" },
    { id = 11479, ko = "변환: 철 → 금",   en = "Transmute: Iron to Gold" },
    { id = 11480, ko = "변환: 미스릴 → 진은", en = "Transmute: Mithril to Truesilver" },
    { id = 17559, ko = "변환: 대기 → 불", en = "Transmute: Air to Fire" },
    { id = 17560, ko = "변환: 불 → 대지", en = "Transmute: Fire to Earth" },
    { id = 17561, ko = "변환: 대지 → 물", en = "Transmute: Earth to Water" },
    { id = 17562, ko = "변환: 물 → 대기", en = "Transmute: Water to Air" },
    { id = 17563, ko = "변환: 불사 → 물", en = "Transmute: Undeath to Water" },
    { id = 17564, ko = "변환: 물 → 불사", en = "Transmute: Water to Undeath" },
    { id = 17565, ko = "변환: 생명 → 대지", en = "Transmute: Life to Earth" },
    { id = 17566, ko = "변환: 대지 → 생명", en = "Transmute: Earth to Life" },
}

-- These transmutes start the cooldown of each other. (Iron to Gold and Mithril to Truesilver have their own.)
local SHARED = { [17187] = true, [1317279] = true }
for id = 17559, 17566 do SHARED[id] = true end
local SAME_TIME = 120

local boardFrame = nil
local loginAnnounced = false

local function isSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function safeNum(v)
    if isSecret(v) then return nil end
    local n = tonumber(v)
    if not n or n ~= n or n == math.huge or n == -math.huge then return nil end
    return n
end

local function safeStr(v)
    if type(v) ~= "string" or isSecret(v) or v == "" then return nil end
    return v
end

local function nowEpoch()
    if type(GetServerTime) == "function" then
        local ok, t = pcall(GetServerTime)
        t = ok and safeNum(t) or nil
        if t and t > 0 then return floor(t) end
    end
    return (type(time) == "function" and floor(time())) or 0
end

local function isKo()
    return ns.ACTIVE_LANG == "ko" or ns.ACTIVE_LANG == "koKR"
        or (ns.ACTIVE_LANG == nil and type(GetLocale) == "function" and GetLocale() == "koKR")
end

-- A spell's name as the game writes it, or ours when the game does not tell.
local function spellLabel(id, known)
    local cs = rawget(_G, "C_Spell")
    if type(cs) == "table" and type(cs.GetSpellName) == "function" then
        local ok, name = pcall(cs.GetSpellName, id)
        name = ok and safeStr(name) or nil
        if name then return name end
    end
    return known and (isKo() and known.ko or known.en) or nil
end

-- Every name one of the tracked spells has been saved under.
local function idsByName()
    local ids = {}
    for _, sp in ipairs(KNOWN_CD_SPELLS) do
        ids[sp.ko], ids[sp.en] = sp.id, sp.id
        local name = spellLabel(sp.id)
        if name then ids[name] = sp.id end
    end
    return ids
end

-- One entry for one spell: by its id where it is known, by the recipe's name otherwise.
local function put(cooldowns, id, name, entry)
    local have = id and cooldowns[id]
    if id and name and cooldowns[name] then
        local old = cooldowns[name]
        cooldowns[name] = nil
        if type(old) == "table" and (type(have) ~= "table" or (safeNum(old.updated) or 0) > (safeNum(have.updated) or 0)) then
            have = old
            cooldowns[id] = old
        end
    end
    if entry then cooldowns[id or name] = entry end
    return cooldowns[id or name]
end

local merged = nil
local function store()
    if type(ns.DB) ~= "table" then return nil end
    if type(ns.DB.altTimers) ~= "table" then ns.DB.altTimers = {} end
    local db = ns.DB.altTimers
    if merged ~= db then
        merged = db
        local ids = idsByName()
        for _, rec in pairs(db) do
            if type(rec) == "table" and type(rec.cooldowns) == "table" then
                for name, id in pairs(ids) do
                    if rec.cooldowns[name] then put(rec.cooldowns, id, name) end
                end
            end
        end
    end
    return db
end

local function currentCharKey()
    if ns.RecipeStatus and type(ns.RecipeStatus.playerKey) == "function" then
        local k = ns.RecipeStatus.playerKey()
        if safeStr(k) then return k end
    end
    local nm = type(UnitName) == "function" and safeStr(UnitName("player")) or nil
    if not nm then return nil end
    local rm = type(GetRealmName) == "function" and safeStr(GetRealmName()) or ""
    return nm .. "-" .. (rm or "")
end

local function myEntry()
    local db, key = store(), currentCharKey()
    if not (db and key) then return nil end
    local rec = db[key]
    if type(rec) ~= "table" then
        rec = { key = key, cooldowns = {} }
        db[key] = rec
    end
    if type(rec.cooldowns) ~= "table" then rec.cooldowns = {} end
    local nm = type(UnitName) == "function" and safeStr(UnitName("player")) or nil
    if nm then rec.name = nm end
    if ns.RecipeStatus and type(ns.RecipeStatus.surname) == "function" then
        rec.surname = ns.RecipeStatus.surname() or rec.surname
    end
    if type(UnitClass) == "function" then
        local ok, _, cFile = pcall(UnitClass, "player")
        if ok and safeStr(cFile) then rec.class = cFile end
    end
    return rec, key
end

function AltCD.ScanXP()
    local rec = myEntry()
    if not rec then return nil end
    local lvl = type(UnitLevel) == "function" and safeNum(UnitLevel("player")) or nil
    local maxLvl = type(GetMaxPlayerLevel) == "function" and safeNum(GetMaxPlayerLevel()) or 60
    local xpMax = type(UnitXPMax) == "function" and safeNum(UnitXPMax("player")) or 0
    local ex = type(GetXPExhaustion) == "function" and safeNum(GetXPExhaustion()) or 0
    local resting = type(IsResting) == "function" and (select(2, pcall(IsResting)) == true) or false
    rec.level = lvl or rec.level or 1
    rec.maxLevel = maxLvl or 60
    rec.restedPct = (xpMax and xpMax > 0) and min(RESTED_CAP_PCT, (ex / xpMax) * 100) or 0
    rec.resting = resting
    rec.xpAt = nowEpoch()
    return rec
end

local function isSpellKnownSafe(spellID)
    local csb = rawget(_G, "C_SpellBook")
    if type(csb) == "table" and type(csb.IsSpellKnown) == "function" then
        local ok, res = pcall(csb.IsSpellKnown, spellID)
        if ok and not isSecret(res) and res ~= nil then return res == true end
    end
    if type(IsPlayerSpell) == "function" then
        local ok, res = pcall(IsPlayerSpell, spellID)
        if ok and not isSecret(res) and res ~= nil then return res == true end
    end
    if type(IsSpellKnown) == "function" then
        local ok, res = pcall(IsSpellKnown, spellID)
        if ok and not isSecret(res) then return res == true end
    end
    return false
end

local function spellCooldownSafe(spellID)
    local cs = rawget(_G, "C_Spell")
    if type(cs) == "table" and type(cs.GetSpellCooldown) == "function" then
        local ok, info = pcall(cs.GetSpellCooldown, spellID)
        if ok and type(info) == "table" then
            return safeNum(info.startTime) or 0, safeNum(info.duration) or 0
        end
    end
    if type(GetSpellCooldown) == "function" then
        local ok, start, dur = pcall(GetSpellCooldown, spellID)
        if ok then return safeNum(start) or 0, safeNum(dur) or 0 end
    end
    return 0, 0
end

function AltCD.ScanTradeSkillCooldowns()
    local rec = myEntry()
    if not rec then return 0 end
    local now = nowEpoch()
    local found, ids = 0, idsByName()
    local counted = {}

    -- rem: seconds left, or nil when it is ready. What is ready on this character needs no telling later.
    local function note(id, name, rem)
        id = id or ids[name]
        if rem then
            put(rec.cooldowns, id, name, { name = name, readyAt = floor(now + rem), updated = now })
            if not counted[id or name] then
                counted[id or name] = true
                found = found + 1
            end
        else
            local have = put(rec.cooldowns, id, name)
            if type(have) == "table" and not counted[id or name] then
                have.readyAt, have.updated, have.told = min(safeNum(have.readyAt) or now, now), now, true
            end
        end
    end

    if type(GetNumTradeSkills) == "function" and type(GetTradeSkillInfo) == "function" and type(GetTradeSkillCooldown) == "function" then
        local okN, n = pcall(GetNumTradeSkills)
        n = okN and safeNum(n) or 0
        for i = 1, min(600, floor(n)) do
            local okI, skillName, skillType = pcall(GetTradeSkillInfo, i)
            skillName = okI and safeStr(skillName) or nil
            if skillName and skillType ~= "header" then
                local okC, rem = pcall(GetTradeSkillCooldown, i)
                rem = okC and safeNum(rem) or nil
                note(nil, skillName, rem and rem >= MIN_TRACKED_CD and rem or nil)
            end
        end
    elseif type(rawget(_G, "C_TradeSkillUI")) == "table" then
        local cts = rawget(_G, "C_TradeSkillUI")
        if type(cts.GetAllRecipeIDs) == "function" and type(cts.GetRecipeCooldown) == "function" then
            local okR, ids = pcall(cts.GetAllRecipeIDs)
            if okR and type(ids) == "table" then
                for i = 1, min(600, #ids) do
                    local rid = safeNum(ids[i])
                    if rid then
                        local okC, rem = pcall(cts.GetRecipeCooldown, rid)
                        rem = okC and safeNum(rem) or nil
                        local info = type(cts.GetRecipeInfo) == "function" and select(2, pcall(cts.GetRecipeInfo, rid)) or nil
                        local rName = type(info) == "table" and safeStr(info.name) or nil
                        if rName then note(rid, rName, rem and rem >= MIN_TRACKED_CD and rem or nil) end
                    end
                end
            end
        end
    end

    if type(GetTime) == "function" then
        local gt = safeNum(GetTime()) or 0
        for _, sp in ipairs(KNOWN_CD_SPELLS) do
            if isSpellKnownSafe(sp.id) then
                local start, dur = spellCooldownSafe(sp.id)
                local label = spellLabel(sp.id, sp)
                if dur and dur >= MIN_TRACKED_CD and start and start > 0 then
                    local rem = max(0, (start + dur) - gt)
                    if rem >= 1 then note(sp.id, label, rem) end
                else
                    note(sp.id, label, nil)
                end
            end
        end
    end
    return found
end

function AltCD.ProjectRestedPct(rec, now)
    if type(rec) ~= "table" then return 0, false end
    local maxLvl = safeNum(rec.maxLevel) or 60
    if (safeNum(rec.level) or 1) >= maxLvl then return 0, true end
    now = now or nowEpoch()
    local base = safeNum(rec.restedPct) or 0
    local dt = max(0, now - (safeNum(rec.xpAt) or now))
    local rate = rec.resting and RESTED_PER_SEC_INN or RESTED_PER_SEC_OUT
    return min(RESTED_CAP_PCT, floor(base + dt * rate + 0.5)), false
end

function AltCD.FormatDuration(sec)
    sec = max(0, floor(sec or 0))
    if sec <= 0 then return (ns.L and ns.L.altReady) or (isKo() and "준비 완료!" or "Ready!") end
    local d = floor(sec / 86400)
    local h = floor((sec % 86400) / 3600)
    local m = floor((sec % 3600) / 60)
    if d > 0 then return isKo() and format("%d일 %d시간", d, h) or format("%dd %dh", d, h) end
    if h > 0 then return isKo() and format("%d시간 %d분", h, m) or format("%dh %dm", h, m) end
    return isKo() and format("%d분", max(1, m)) or format("%dm", max(1, m))
end

function AltCD.BuildRows(now)
    local db = store()
    if not db then return {} end
    now = now or nowEpoch()
    local me = currentCharKey()
    local rows = {}
    for key, rec in pairs(db) do
        if type(rec) == "table" then
            local restedPct, isMax = AltCD.ProjectRestedPct(rec, now)
            local cds, readyCount, newCount = {}, 0, 0
            local shared, sharedNew = {}, {}
            local function first(id, at, times)
                if not SHARED[id] then return true end
                for i = 1, #times do
                    if at - times[i] <= SAME_TIME and times[i] - at <= SAME_TIME then return false end
                end
                times[#times + 1] = at
                return true
            end
            for id, cd in pairs(type(rec.cooldowns) == "table" and rec.cooldowns or {}) do
                if type(cd) == "table" and safeStr(cd.name) then
                    local left = max(0, (safeNum(cd.readyAt) or 0) - now)
                    if left <= 0 then
                        local at = safeNum(cd.readyAt) or 0
                        if first(id, at, shared) then readyCount = readyCount + 1 end
                        if not cd.told and first(id, at, sharedNew) then newCount = newCount + 1 end
                    end
                    cds[#cds + 1] = { name = cd.name, left = left, ready = (left <= 0) }
                end
            end
            sort(cds, function(a, b)
                if a.ready ~= b.ready then return a.ready end
                if a.left ~= b.left then return a.left < b.left end
                return a.name < b.name
            end)
            rows[#rows + 1] = {
                key = key,
                name = ns.RecipeStatus and type(ns.RecipeStatus.fullName) == "function"
                    and safeStr(ns.RecipeStatus.fullName(rec)) or safeStr(rec.name) or key:gsub("%s*%-[^%-]*$", ""),
                class = safeStr(rec.class),
                level = safeNum(rec.level) or 1,
                isMax = isMax,
                restedPct = restedPct,
                cooldowns = cds,
                readyCount = readyCount,
                newCount = newCount,
                isSelf = (key == me),
            }
        end
    end
    sort(rows, function(a, b)
        if a.readyCount ~= b.readyCount then return a.readyCount > b.readyCount end
        if a.restedPct ~= b.restedPct then return a.restedPct > b.restedPct end
        if a.name ~= b.name then return a.name < b.name end
        return a.key < b.key
    end)
    return rows
end

function AltCD.ReadySummaryText(now)
    if ns.DB and ns.DB.altCooldownAlert == false then return nil end
    local rows = AltCD.BuildRows(now)
    local readyAlts = {}
    for _, r in ipairs(rows) do
        if not r.isSelf and r.newCount > 0 then
            readyAlts[#readyAlts + 1] = format("%s(%d)", r.name, r.newCount)
        end
    end
    if #readyAlts == 0 then return nil end
    local fmt = (ns.L and ns.L.altLoginReadyFmt) or (isKo() and "부캐 전문기술 쿨타임 완료: %s" or "Alt profession cooldowns ready: %s")
    return format(fmt, concat(readyAlts, ", "))
end

-- What the login line has told once is not told again until it was used again. The board still shows it.
function AltCD.MarkTold(now)
    now = now or nowEpoch()
    for _, rec in pairs(store() or {}) do
        for _, cd in pairs(type(rec) == "table" and type(rec.cooldowns) == "table" and rec.cooldowns or {}) do
            if type(cd) == "table" and (safeNum(cd.readyAt) or 0) <= now then cd.told = true end
        end
    end
end

local function ensureBoard()
    if boardFrame then return boardFrame end
    if type(CreateFrame) ~= "function" or not UIParent then return nil end
    local ok, f = pcall(CreateFrame, "Frame", "BayzUIAltTimersFrame", UIParent, "BackdropTemplate")
    if not ok or not f then ok, f = pcall(CreateFrame, "Frame", "BayzUIAltTimersFrame", UIParent) end
    if not ok or not f then return nil end
    f:SetSize(440, 290)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    if f.SetBackdrop then
        pcall(f.SetBackdrop, f, { bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        pcall(f.SetBackdropColor, f, 0.07, 0.09, 0.12, 0.96)
        pcall(f.SetBackdropBorderColor, f, 0.25, 0.36, 0.46, 0.96)
    end
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    f.title = title
    local close = CreateFrame("Button", nil, f)
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", -8, -8)
    local cf = close:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    cf:SetPoint("CENTER")
    cf:SetText("×")
    close:SetScript("OnClick", function() f:Hide() end)
    f.rows = {}
    for i = 1, 9 do
        local line = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        line:SetPoint("TOPLEFT", 12, -34 - (i - 1) * 26)
        line:SetPoint("TOPRIGHT", -12, -34 - (i - 1) * 26)
        if line.SetJustifyH then line:SetJustifyH("LEFT") end
        if line.SetWordWrap then line:SetWordWrap(false) end
        f.rows[i] = line
    end
    f:Hide()
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "BayzUIAltTimersFrame" end
    local function tabs() if ns.UpdateTabChecks then ns.UpdateTabChecks() end end
    f:SetScript("OnShow", tabs)
    f:SetScript("OnHide", tabs)
    boardFrame = f
    return f
end

function AltCD.ToggleBoard()
    local f = ensureBoard()
    if not f then return false end
    if f:IsShown() then f:Hide(); return false end
    AltCD.ScanXP()
    AltCD.ScanTradeSkillCooldowns()
    f.title:SetText((ns.L and ns.L.altBoardTitle) or (isKo() and "전 캐릭터 전문기술 쿨타임 · 휴식 경험치" or "Alt Profession Cooldowns & Rested XP"))
    f.title:SetTextColor(0.55, 0.80, 1.0)
    local rows = AltCD.BuildRows()
    if #rows == 0 then
        f.rows[1]:SetText((ns.L and ns.L.altNoData) or (isKo() and "기록된 캐릭터가 없습니다." or "No recorded characters yet."))
        f.rows[1]:SetTextColor(0.65, 0.72, 0.78)
        f.rows[1]:Show()
        for i = 2, #f.rows do f.rows[i]:Hide() end
    else
        for i = 1, #f.rows do
            local r = rows[i]
            if r then
                local restTxt = r.isMax
                    and ((ns.L and ns.L.altMaxLevel) or "MAX")
                    or format((ns.L and ns.L.altRestedFmt) or "Rested %d%%", r.restedPct)
                local cdParts = {}
                for j = 1, min(3, #r.cooldowns) do
                    local c = r.cooldowns[j]
                    local color = c.ready and "|cff48eb70" or "|cffffcc44"
                    cdParts[#cdParts + 1] = format("%s%s: %s|r", color, c.name, AltCD.FormatDuration(c.left))
                end
                local cdText = #cdParts > 0 and (" · " .. concat(cdParts, ", ")) or ""
                f.rows[i]:SetText(format("[%d] %s  |cff7cc6ff%s|r%s", r.level, r.name, restTxt, cdText))
                f.rows[i]:SetTextColor(0.93, 0.96, 0.97)
                f.rows[i]:Show()
            else
                f.rows[i]:Hide()
            end
        end
    end
    f:Show()
    return true
end

function AltCD.IsShown() return boardFrame ~= nil and boardFrame:IsShown() and true or false end

ns.ToggleAltCooldowns = AltCD.ToggleBoard

local evFrame = type(CreateFrame) == "function" and CreateFrame("Frame") or nil
if evFrame then
    local lastXpScanAt, lastCdScanAt = 0, 0
    for _, ev in ipairs({
        "PLAYER_LOGIN", "PLAYER_UPDATE_RESTING", "PLAYER_XP_UPDATE", "PLAYER_LOGOUT",
        "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE",
    }) do
        pcall(evFrame.RegisterEvent, evFrame, ev)
    end
    evFrame:SetScript("OnEvent", function(_, ev)
        local nowT = (type(GetTime) == "function" and safeNum(GetTime())) or 0
        if ev == "PLAYER_LOGIN" then
            lastXpScanAt, lastCdScanAt = nowT, nowT
            pcall(AltCD.ScanXP)
            pcall(AltCD.ScanTradeSkillCooldowns)
            if not loginAnnounced then
                loginAnnounced = true
                local msg = AltCD.ReadySummaryText()
                if msg and DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
                    DEFAULT_CHAT_FRAME:AddMessage("|cff6eb8ffBayzUI - Professions|r " .. msg)
                    AltCD.MarkTold()
                end
            end
        elseif ev == "PLAYER_LOGOUT" then
            pcall(AltCD.ScanXP)
        elseif ev == "PLAYER_UPDATE_RESTING" or ev == "PLAYER_XP_UPDATE" then
            if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
            if nowT > 0 and (nowT - lastXpScanAt) < 5 then return end
            lastXpScanAt = nowT
            pcall(AltCD.ScanXP)
        else
            if type(InCombatLockdown) == "function" and InCombatLockdown() then return end
            local minGap = (ev == "TRADE_SKILL_SHOW") and 1 or 5
            if nowT > 0 and (nowT - lastCdScanAt) < minGap then return end
            lastCdScanAt = nowT
            pcall(AltCD.ScanTradeSkillCooldowns)
        end
    end)
end
