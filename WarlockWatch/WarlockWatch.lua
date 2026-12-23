local name, Watch = ...
local _, class = UnitClass("player")
if class ~= "WARLOCK" then return end
Watch.enabled = true

Watch.icon = "Interface\\Icons\\Spell_Shadow_RagingScream"
Watch.iconSizes = {24, 32, 40, 44, 48, 56, 64, 72, 80}
Watch.alertModes = {{"missing", "When missing"}, {"active", "When active"}, {"off", "No reminder"}}

local defaults = {
    alertMode = "missing", combatOnly = false, hideMounted = true, sound = true,
    iconSize = 44, x = 0, y = 160,
    petAlert = true, petBuffAlert = true, petCombatOnly = false, petHideMounted = true, petSound = true,
    petIconSize = 44, petX = 64, petY = 160, petWarningDuration = 6,
}
Watch.petWarningDurations = {}
for seconds = 4, 15 do
    Watch.petWarningDurations[#Watch.petWarningDurations + 1] = {seconds, ("%d s"):format(seconds)}
end
local skin = {[687] = true, [696] = true}
local armor = {[706] = true, [1086] = true, [11733] = true, [11734] = true, [11735] = true}
local secret = issecretvalue or function() return false end
local db, knowsSummon
local combatArmorCast
local armorInstanceID, armorRemoved
local skinActive, armorActive
local summonSpells = {688, 697, 712, 691, 30146}

local function scanArmorAuras()
    local protected, uncertain, armorInstance
    for index = 1, 255 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", index, "HELPFUL")
        if not ok or secret(aura) then return nil, protected, armorInstance end
        if not aura then
            if uncertain then return nil, protected, armorInstance end
            return false, protected, armorInstance
        end
        local id = aura.spellId
        if secret(id) or not id then
            uncertain = true
        elseif skin[id] then
            return true, protected, aura.auraInstanceID
        elseif armor[id] then
            protected = true
            armorInstance = aura.auraInstanceID
        end
    end
    return nil, protected, armorInstance
end

local function auraStatus()
    local active, protected, instanceID = scanArmorAuras()
    if active ~= nil or protected then
        combatArmorCast, armorRemoved = nil, nil
        armorInstanceID = not secret(instanceID) and instanceID or nil
    elseif combatArmorCast then
        -- A successful self-cast can be visible even when the aura IDs are restricted.
        return skin[combatArmorCast] == true, armor[combatArmorCast] == true
    elseif armorRemoved then
        return false, false
    end
    return active, protected
end

local function createReminder(title, texture, combatKey, mountedKey, soundKey, sizeKey, xKey, yKey, condition, announce, alertSpell)
    local reminder = {}
    local preview, dismissed, wanted, reason
    local hud = CreateFrame("Button", nil, UIParent, "InsecureActionButtonTemplate")
    hud:RegisterForClicks("LeftButtonUp")
    hud:SetAttribute("useOnKeyDown", false)
    hud:SetAttribute("type1", "spell")
    hud:SetAttribute("unit", "player")
    hud:SetFrameStrata("HIGH")
    hud:SetClampedToScreen(true)
    hud:SetMovable(true)
    hud:RegisterForDrag("LeftButton")
    local icon = hud:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture(texture)
    local ok, glow = pcall(CreateFrame, "Frame", nil, hud, "ActionButtonSpellAlertTemplate")
    if ok and glow then glow:Hide() end
    if not ok or not glow or not glow.ProcStartAnim or not glow.ProcLoop then glow = nil end
    local pulse
    if glow then
        glow:SetPoint("CENTER", hud, "CENTER")
    else
        pulse = icon:CreateAnimationGroup()
        pulse:SetLooping("BOUNCE")
        local fade = pulse:CreateAnimation("Alpha")
        fade:SetFromAlpha(1)
        fade:SetToAlpha(0.65)
        fade:SetDuration(0.65)
    end
    hud:Hide()

    local function render()
        local show = not not (Watch.moving or preview or (wanted and not dismissed))
        if show == hud:IsShown() then return end
        hud:SetShown(show)
        hud:EnableMouse(show)
        if not show and GameTooltip:IsOwned(hud) then GameTooltip:Hide() end
        if glow then
            if show and not glow:IsShown() then
                glow:Show()
                glow.ProcStartAnim:Play()
            elseif not show and glow:IsShown() then
                glow:Hide()
                glow.ProcStartAnim:Stop()
                glow.ProcLoop:Stop()
            end
        elseif show then
            if not pulse:IsPlaying() then pulse:Play() end
        else
            pulse:Stop()
        end
    end

    local function ping()
        if db[soundKey] then PlaySound(SOUNDKIT.RAID_WARNING or 8959, "Master") end
    end

    function reminder.Update()
        local previous = wanted
        wanted = false
        if not UnitIsDeadOrGhost("player")
            and (not db[combatKey] or UnitAffectingCombat("player"))
            and (not db[mountedKey] or not IsMounted()) then
            wanted, reason = condition(previous)
        end
        if wanted ~= previous then
            dismissed = nil
            if wanted then
                if announce then announce(wanted) end
                ping()
            end
        end
        render()
    end

    function reminder.ResetDismissal()
        dismissed = nil
    end

    function reminder.Apply()
        if not announce then wanted, dismissed = false, nil end
        reminder.Update()
    end

    function reminder.Place()
        hud:ClearAllPoints()
        hud:SetPoint("CENTER", UIParent, "CENTER", db[xKey], db[yKey])
    end

    function reminder.SetIconSize()
        hud:SetSize(db[sizeKey], db[sizeKey])
        if glow then glow:SetSize(db[sizeKey] * 1.4, db[sizeKey] * 1.4) end
    end

    function reminder.RefreshMove()
        if not Watch.moving then hud:StopMovingOrSizing() end
        render()
    end

    function reminder.ResetPosition()
        db[xKey], db[yKey] = defaults[xKey], defaults[yKey]
        reminder.Place()
    end

    function reminder.RestoreOptions(keys)
        for _, key in ipairs(keys) do db[key] = defaults[key] end
        reminder.SetIconSize()
        reminder.Apply()
    end

    function reminder.Test()
        local token = {}
        preview = token
        render()
        if announce then announce(nil, true) end
        ping()
        C_Timer.After(5, function()
            if preview ~= token then return end
            preview = nil
            render()
        end)
    end

    hud:SetScript("OnDragStart", function(self)
        if Watch.moving then self:StartMoving() end
    end)
    hud:SetScript("OnDragStop", function(self)
        if not Watch.moving then return end
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if x and y and cx and cy then db[xKey], db[yKey] = x - cx, y - cy end
        reminder.Place()
    end)
    local function getAlertSpell()
        if alertSpell and not Watch.moving and not preview and wanted and not dismissed then
            return alertSpell(wanted)
        end
    end

    hud:SetScript("PreClick", function(self)
        if not InCombatLockdown() then
            self:SetAttribute("spell", getAlertSpell())
        end
    end)
    hud:SetScript("OnMouseUp", function(_, button)
        if Watch.moving or button ~= "RightButton" then return end
        if preview then preview = nil else dismissed = true end
        render()
    end)
    hud:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title)
        GameTooltip:AddLine(Watch.moving and "Drag to move." or preview and "Test alert." or reason, 1, 1, 1)
        if not Watch.moving then
            if not InCombatLockdown() and getAlertSpell() then GameTooltip:AddLine("LMB: Cast spell") end
            GameTooltip:AddLine("RMB: Dismiss alert")
        end
        GameTooltip:Show()
    end)
    hud:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return reminder
end

local function skinCondition(previous)
    local wanted, reason
    if db.alertMode ~= "off" then
        local active, protected = skinActive, armorActive
        if db.alertMode == "active" then
            wanted = active == true
            reason = "Demon Skin is active."
        else
            wanted = active == false and not protected
            reason = "Demon Skin is missing."
        end
        if active == nil then
            wanted = previous and not (db.alertMode == "missing" and protected)
        end
    end
    return wanted, reason
end

local function refreshSummons()
    knowsSummon = false
    for _, spell in ipairs(summonSpells) do
        local known = C_SpellBook.IsSpellKnown(spell)
        if not secret(known) and known then
            knowsSummon = true
            return
        end
    end
end

local function petStatus()
    local exists = UnitExists("pet")
    if secret(exists) then return "unavailable" end
    if not exists then return knowsSummon and "missing" or "no summon spell learned" end
    local dead = UnitIsDeadOrGhost("pet")
    if secret(dead) then return "unavailable" end
    return dead and "dead" or "active"
end

local petWarnings = {
    missing = {"Missing", "Your pet is missing."},
    dead = {"Dead", "Your pet is dead."},
    bloodPact = {"Blood Pact missing", "Blood Pact is missing."},
    paranoia = {"Paranoia missing", "Paranoia is missing."},
}

local petBuffs = {
    {key = "bloodPact", name = "Blood Pact", spells = {[6307] = true, [7804] = true,
        [7805] = true, [11766] = true, [11767] = true}},
    {key = "paranoia", name = "Paranoia", spells = {[19480] = true}},
}
local expectedPetBuff, petBuffActive, petBuffTimer, petAlive

local function knownPetBuff()
    for _, buff in ipairs(petBuffs) do
        for id in pairs(buff.spells) do
            local known = C_SpellBook.IsSpellKnown(id, Enum.SpellBookSpellBank.Pet)
            if not secret(known) and known then return buff end
        end
    end
end

local function scanPetBuff(buff)
    local uncertain
    for index = 1, 255 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", index, "HELPFUL")
        if not ok or secret(aura) then return nil end
        if not aura then
            if uncertain then return nil end
            return false
        end
        local id = aura.spellId
        if secret(id) or not id then
            uncertain = true
        elseif buff.spells[id] then
            return true
        end
    end
end

local function announcePet(status, test)
    local detail = petWarnings[test and "dead" or status]
    local prefix = test and "Test · " or ""
    RaidWarningUtil.AddMessage(prefix .. "Pet Alert: " .. detail[1], ChatTypeInfo.RAID_WARNING, db.petWarningDuration)
    local chatPrefix = test and "|cff9a9a9a" .. prefix .. "|r" or ""
    DEFAULT_CHAT_FRAME:AddMessage(chatPrefix .. "|cffffd100WW - Pet Alert:|r " .. detail[2], 1, 1, 1)
end

local function petCondition(previous)
    local status = petStatus()
    if db.petAlert and petWarnings[status] then return status, petWarnings[status][2] end
    if status == "active" and db.petBuffAlert and expectedPetBuff then
        local key = expectedPetBuff.key
        if (petBuffActive == false and not petBuffTimer) or (petBuffActive ~= true and previous == key) then
            return key, petWarnings[key][2]
        end
    elseif status == "unavailable" and db.petAlert and (previous == "missing" or previous == "dead") then
        return previous, "Pet status is unavailable."
    end
    return false
end

local function knownSpell(id)
    local known = C_SpellBook.IsSpellKnown(id)
    return not secret(known) and known
end

local function skinAlertSpell()
    if knownSpell(696) then return 696 end
    if knownSpell(687) then return 687 end
end

local function petAlertSpell(status)
    if status ~= "missing" and status ~= "dead" then return end
    local onlySummon, multipleSummons
    for _, spell in ipairs(summonSpells) do
        if knownSpell(spell) then
            if spell == db.lastSummon then return spell end
            if onlySummon then multipleSummons = true end
            onlySummon = spell
        end
    end
    if not multipleSummons then return onlySummon end
end

local skinReminder = createReminder("Demon Skin", Watch.icon,
    "combatOnly", "hideMounted", "sound", "iconSize", "x", "y", skinCondition, nil, skinAlertSpell)
local petReminder = createReminder("Pet", "Interface\\Icons\\Spell_Shadow_SummonImp",
    "petCombatOnly", "petHideMounted", "petSound", "petIconSize", "petX", "petY", petCondition, announcePet, petAlertSpell)
Watch.skinReminder, Watch.petReminder = skinReminder, petReminder

local function updateSkinReminder()
    skinActive, armorActive = auraStatus()
    skinReminder.Update()
end

local function refreshPetBuff(refreshSpellbook)
    local active
    local buff = expectedPetBuff
    petAlive = petStatus() == "active"
    if petAlive then
        if refreshSpellbook then buff = knownPetBuff() end
        if buff then active = scanPetBuff(buff) end
    else
        buff = nil
    end
    if buff == expectedPetBuff and active == petBuffActive then return end
    if petBuffTimer then
        petBuffTimer:Cancel()
        petBuffTimer = nil
    end
    expectedPetBuff, petBuffActive = buff, active
    if active == false then
        -- Allow the area aura to arrive after the pet or spellbook update.
        petBuffTimer = C_Timer.NewTimer(1, function()
            petBuffTimer = nil
            petReminder.Update()
        end)
    end
end

function Watch.ToggleMove()
    Watch.moving = not Watch.moving
    skinReminder.RefreshMove()
    petReminder.RefreshMove()
end

function Watch.CheckPet()
    local status = petStatus()
    local message = "WW - Pet: " .. status
    local buff = status == "active" and knownPetBuff()
    if buff then
        local active = scanPetBuff(buff)
        local buffStatus = active == nil and "unavailable" or active and "active" or "missing"
        message = message .. ". " .. buff.name .. ": " .. buffStatus
    end
    DEFAULT_CHAT_FRAME:AddMessage(message, 1, 1, 1)
end

function Watch.Check()
    local active, protected = auraStatus()
    local status = active and "active" or (active == nil and "unavailable" or "missing")
    local alternative = protected and " (Demon Armor active)" or ""
    DEFAULT_CHAT_FRAME:AddMessage("WW - Demon Skin: " .. status .. alternative, 1, 1, 1)
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, unit, arg2, spellID)
    if event == "ADDON_LOADED" then
        if unit ~= name then return end
        db = type(WarlockWatchDB) == "table" and WarlockWatchDB or {}
        WarlockWatchDB, Watch.db = db, db
        for key, value in pairs(defaults) do
            if type(db[key]) ~= type(value) then db[key] = value end
        end
        if db.alertMode ~= "active" and db.alertMode ~= "off" then db.alertMode = defaults.alertMode end
        local duration = db.petWarningDuration
        if duration < 4 or duration > 15 or duration ~= math.floor(duration) then
            db.petWarningDuration = defaults.petWarningDuration
        end
        for _, key in ipairs({"iconSize", "petIconSize"}) do
            local validSize
            for _, size in ipairs(Watch.iconSizes) do
                if db[key] == size then validSize = true end
            end
            if not validSize then db[key] = defaults[key] end
        end
        skinReminder.SetIconSize()
        petReminder.SetIconSize()
        skinReminder.Place()
        petReminder.Place()
        refreshSummons()
        Watch.CreateOptions()
        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterUnitEvent("UNIT_AURA", "player")
        self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        self:RegisterUnitEvent("UNIT_PET", "player")
        self:RegisterUnitEvent("UNIT_FLAGS", "pet")
        self:RegisterUnitEvent("UNIT_HEALTH", "pet")
        self:RegisterEvent("PET_BAR_UPDATE")
        self:RegisterEvent("SPELLS_CHANGED")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("PLAYER_REGEN_DISABLED")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        self:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
        self:RegisterEvent("PLAYER_DEAD")
        self:RegisterEvent("PLAYER_ALIVE")
        self:RegisterEvent("PLAYER_UNGHOST")
        if not IsLoggedIn() then return end
        refreshPetBuff(true)
    elseif event == "UNIT_AURA" then
        -- Removal IDs can still be readable when the remaining aura spell IDs are restricted.
        if armorInstanceID and not secret(arg2) and arg2 then
            local removed = arg2.removedAuraInstanceIDs
            if not secret(removed) and removed then
                for _, instanceID in ipairs(removed) do
                    if not secret(instanceID) and instanceID == armorInstanceID then
                        armorInstanceID, armorRemoved = nil, true
                        break
                    end
                end
            end
        end
        updateSkinReminder()
        if expectedPetBuff then
            refreshPetBuff(false)
            petReminder.Update()
        end
        return
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if not secret(spellID) then
            for _, spell in ipairs(summonSpells) do
                if spellID == spell then
                    db.lastSummon = spell
                    break
                end
            end
        end
        if not secret(spellID) and (skin[spellID] or armor[spellID]) and UnitAffectingCombat("player") then
            combatArmorCast = spellID
            updateSkinReminder()
        end
        return
    elseif event == "UNIT_HEALTH" or event == "UNIT_FLAGS" then
        if (petStatus() == "active") ~= petAlive then refreshPetBuff(true) end
        petReminder.Update()
        return
    elseif event == "UNIT_PET" or event == "PET_BAR_UPDATE" then
        refreshPetBuff(true)
        petReminder.Update()
        return
    elseif event == "SPELLS_CHANGED" then
        refreshSummons()
        refreshPetBuff(true)
        petReminder.Update()
        return
    elseif event == "PLAYER_ENTERING_WORLD" then
        combatArmorCast, armorInstanceID, armorRemoved = nil, nil, nil
        refreshSummons()
        refreshPetBuff(true)
        skinReminder.ResetDismissal()
        petReminder.ResetDismissal()
        if unit or arg2 then Watch.Check() end
    elseif event == "PLAYER_DEAD" then
        combatArmorCast, armorInstanceID, armorRemoved = nil, nil, nil
    elseif event == "PLAYER_REGEN_ENABLED" then
        combatArmorCast = nil
    end
    updateSkinReminder()
    petReminder.Update()
end)
