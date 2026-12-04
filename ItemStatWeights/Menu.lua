local _, addon = ...
local korean = GetLocale() == "koKR"
local function tr(ko, en)
    return korean and ko or en
end

local tanks = {prot_paladin = true, prot_warrior = true, feral_bear = true}
local tankModes = {
    {"threat", tr("위협", "Threat")},
    {"mitigation", tr("피해 경감", "Mitigation")},
    {"balanced", tr("균형", "Balanced")},
}
local tankModeLabels = {}
for _, mode in ipairs(tankModes) do tankModeLabels[mode[1]] = mode[2] end
local hitStats = {"PseudoStatMeleeHitPercent", "PseudoStatRangedHitPercent", "PseudoStatSpellHitPercent"}
local hitTypes = {
    feral = "physical", feral_bear = "physical", beast_mastery = "ranged", marksmanship = "ranged", survival_weave = "physical",
    prot_paladin = "hybrid", retribution = "hybrid", retribution_classic = "hybrid",
    mutilate = "dual", combat_swords = "dual", subtlety = "dual", enhancement = "hybrid",
    arms = "physical", fury = "dual", prot_warrior = "physical",
}
local hitBands = {
    spell = {
        {"under", tr("주문 적중 17% 미만", "Below 17% spell hit")},
        {"full", tr("주문 적중 17% 이상", "17%+ spell hit")},
    },
    physical = {
        {"under", tr("물리 적중 8% 미만", "Below 8% physical hit")},
        {"full", tr("물리 적중 8% 이상", "8%+ physical hit")},
    },
    ranged = {
        {"under", tr("원거리 적중 8% 미만", "Below 8% ranged hit")},
        {"full", tr("원거리 적중 8% 이상", "8%+ ranged hit")},
    },
    hybrid = {
        {"under", tr("물리 적중 8% 미만", "Below 8% physical hit")},
        {"physical", tr("물리 8% 이상 · 주문 17% 미만", "8%+ physical, below 17% spell"), {true, true, false}},
        {"full", tr("물리 8% 이상 · 주문 17% 이상", "8%+ physical and 17%+ spell")},
    },
    dual = {
        {"under", tr("기술 적중 8% 미만", "Below 8% special attack hit")},
        {"physical", tr("기술 8% 이상 · 쌍수 평타 27% 미만", "8%+ specials, below 27% dual-wield swings"), {false, true, true}},
        {"full", tr("쌍수 평타 적중 27% 이상", "27%+ dual-wield swing hit")},
    },
}
local menus = {
    DRUID = {{"balance", "조화", "Balance"}, {"feral", "야성", "Feral"},
        {"feral_bear", "야성 탱커", "Feral Tank"}, {"resto_druid", "회복", "Restoration"}},
    HUNTER = {{"beast_mastery", "야수", "Beast Mastery"}, {"marksmanship", "사격", "Marksmanship"}, {"survival_weave", "생존", "Survival"}},
    MAGE = {{"arcane", "비전", "Arcane"}, {"fire", "화염", "Fire"}, {"frost", "냉기", "Frost"}},
    PALADIN = {{"holy", "신성", "Holy"}, {"prot_paladin", "보호", "Protection"},
        {"retribution", "징벌", "Retribution"}, {"retribution_classic", "클래식 징벌", "Classic Retribution"}},
    PRIEST = {{"disc_priest", "수양", "Discipline"}, {"priest_healer", "신성", "Holy"}, {"shadow", "암흑", "Shadow"}},
    ROGUE = {{"mutilate", "암살", "Assassination"}, {"combat_swords", "전투", "Combat"}, {"subtlety", "잠행", "Subtlety"}},
    SHAMAN = {{"elemental", "정기", "Elemental"}, {"enhancement", "고양", "Enhancement"}, {"resto_shaman", "복원", "Restoration"}},
    WARLOCK = {{"affliction", "고통", "Affliction"}, {"demonology", "악마", "Demonology"}, {"destruction", "파괴", "Destruction"}},
    WARRIOR = {{"arms", "무기", "Arms"}, {"fury", "분노", "Fury"}, {"prot_warrior", "방어", "Protection"}},
}

local tooltipDefaults = {color = "gold", position = "inline", precision = 0}

function addon.GetSettings()
    if type(ItemStatWeightsCharacter) ~= "table" then ItemStatWeightsCharacter = {} end
    local saved = ItemStatWeightsCharacter
    for key, value in pairs(tooltipDefaults) do
        if saved[key] == nil then saved[key] = value end
    end
    return saved
end

local function selection()
    local _, class = UnitClass("player")
    local builds = addon.weights[class]
    if not builds then return end
    local saved = addon.GetSettings()
    local key = saved.build
    if not builds[key] and not (class == "DRUID" and key == "feral_bear") then
        key = class == "PALADIN" and "retribution" or menus[class][1][1]
    end
    local minutes = saved.minutes
    if minutes ~= 1 and minutes ~= 2 and minutes ~= 3 then minutes = 3 end
    local mode
    if tanks[key] then mode = tankModeLabels[saved.tankMode] and saved.tankMode or "threat" end
    return class, key, minutes, saved.bosses == 3 and 3 or 1, mode
end

local function hitBand(build, savedValue)
    local kind = hitTypes[build] or "spell"
    if savedValue == "spell" then savedValue = kind == "dual" and "physical" or "full" end
    if savedValue == "physical" and (kind == "physical" or kind == "ranged") then savedValue = "full" end
    local bands = hitBands[kind]
    for _, band in ipairs(bands) do
        if band[1] == savedValue then return band end
    end
    return bands[1]
end

local function publicNumber(value)
    return not (issecretvalue and issecretvalue(value)) and type(value) == "number"
end

local function hitPercent(rating, getModifier)
    if not (rating and GetCombatRatingBonus and getModifier) then return end
    local bonus, modifier = GetCombatRatingBonus(rating), getModifier()
    if publicNumber(bonus) and publicNumber(modifier) then return bonus + modifier end
end

local function automaticHitBand(build)
    local kind = hitTypes[build] or "spell"
    if kind == "spell" then
        local spell = hitPercent(CR_HIT_SPELL, GetSpellHitModifier)
        if spell then return spell >= 17 and "full" or "under" end
        return
    end

    local rating = kind == "ranged" and CR_HIT_RANGED or CR_HIT_MELEE
    local physical = hitPercent(rating, GetHitModifier)
    if not physical then return end
    if physical < 8 then return "under" end
    if kind == "dual" then return physical >= 27 and "full" or "physical" end
    if kind == "hybrid" then
        local spell = hitPercent(CR_HIT_SPELL, GetSpellHitModifier)
        if spell then return spell >= 17 and "full" or "physical" end
        return
    end
    return "full"
end

local function expertisePercent(build)
    if not GetExpertisePercent then return end
    local mainHand, offHand = GetExpertisePercent()
    if not publicNumber(mainHand) then return end
    if hitTypes[build] == "dual" and publicNumber(offHand) and IsDualWielding and IsDualWielding() then
        mainHand = math.min(mainHand, offHand)
    end
    return mainHand
end

local function automaticExpertiseBand(build)
    local expertise = expertisePercent(build)
    if not expertise then return end
    if expertise < 6.5 then return "under" end
    if tanks[build] and expertise >= 14 then return "full" end
    return "dodge"
end

local function activeCaps(saved, build)
    local caps = type(saved.capWeights) == "table" and saved.capWeights[build] or {}
    local hit = saved.autoCaps and automaticHitBand(build)
    local expertise = saved.autoCaps and automaticExpertiseBand(build)
    return hitBand(build, hit or caps.hit)[1], expertise or caps.expertise or "under", hit, expertise
end

local function missingPhysicalHitWeight(ep, build)
    local shared = ep.StatHitRating or 0
    if shared <= 0 then return 0 end
    local kind = hitTypes[build]
    if kind == "dual" then
        return math.max(0, (ep.PseudoStatMeleeHitPercent or 0) / 10)
    end
    local spell = (ep.PseudoStatSpellHitPercent or 0) / 10
    if kind == "hybrid" and math.abs(spell - shared) < 0.00011 then
        -- A shared weight matching the spell weight reports no separate
        -- pre-cap physical gain. Estimate it from the available hit weights.
        return math.max(shared, (ep.PseudoStatMeleeHitPercent or 0) / 10,
            (ep.PseudoStatRangedHitPercent or 0) / 10)
    end
    return 0
end

local function applyCapWeights(ep, build, hit, expertise, physicalWeight)
    local adjusted = {}
    for stat, weight in pairs(ep) do adjusted[stat] = weight end
    local band = hitBand(build, hit)
    local capped = band[3] or (hit == "full" and {true, true, true} or {})
    local spellOnly = hitTypes[build] == "hybrid" and physicalWeight > 0
    do
        local total, remaining = 0, 0
        for index, stat in ipairs(hitStats) do
            local weight = math.max(0, ep[stat] or 0)
            if not spellOnly or index == 3 then
                total = total + weight
                if not capped[index] then remaining = remaining + weight end
            end
            if capped[index] then adjusted[stat] = 0 end
        end
        if ep.StatHitRating then
            local share = total > 0 and remaining / total or (capped[3] and 0 or 1)
            local weight = ep.StatHitRating * share
            if hit == "under" then
                weight = weight + physicalWeight
                if hitTypes[build] == "dual" and physicalWeight > 0 then
                    adjusted[hitStats[1]] = (adjusted[hitStats[1]] or 0) + physicalWeight * 10
                end
            end
            adjusted.StatHitRating = weight
        end
    end
    if ep.StatExpertiseRating then
        if expertise == "full" then
            adjusted.StatExpertiseRating = 0
        elseif expertise == "dodge" then
            adjusted.StatExpertiseRating = tanks[build] and ep.StatExpertiseRating / 2 or 0
        end
    end
    return adjusted
end

local function capContext(ep, build, physicalWeight)
    local kind = hitTypes[build] or "spell"
    local spellOnly = kind == "hybrid" and physicalWeight > 0
    local channels = {
        {key = "ITEM_MOD_HIT_MELEE_RATING_SHORT", cap = kind == "dual" and 27 or 8},
        {key = "ITEM_MOD_HIT_RANGED_RATING_SHORT", cap = 8},
        {key = "ITEM_MOD_HIT_SPELL_RATING_SHORT", cap = 17},
    }
    local modifiers = {GetHitModifier, GetHitModifier, GetSpellHitModifier}
    local ratings = {CR_HIT_MELEE, CR_HIT_RANGED, CR_HIT_SPELL}
    local total = 0
    for index, stat in ipairs(hitStats) do
        local channel = channels[index]
        channel.specific = (ep[stat] or 0) / 10
        channel.share = math.max(0, channel.specific)
        if spellOnly and index ~= 3 then channel.share = 0 end
        total = total + channel.share
    end
    if total == 0 and ep.StatHitRating then
        local index = kind == "spell" and 3 or kind == "ranged" and 2 or 1
        channels[index].share, total = 1, 1
    end
    for index, channel in ipairs(channels) do
        channel.shared = total > 0 and (ep.StatHitRating or 0) * channel.share / total or 0
        if index == 1 then
            if spellOnly then channel.shared = physicalWeight end
            if kind == "dual" then channel.special = physicalWeight end
        end
        if channel.shared ~= 0 or channel.specific ~= 0 then
            channel.current = hitPercent(ratings[index], modifiers[index])
        end
    end
    return {
        channels = channels,
        expertise = ep.StatExpertiseRating,
        currentExpertise = ep.StatExpertiseRating and expertisePercent(build),
        front = tanks[build],
    }
end

function addon.GetWeights()
    local saved = addon.GetSettings()
    local custom = type(saved.customProfiles) == "table" and saved.customProfiles[saved.custom]
    if type(custom) == "table" then return custom end
    local class, key, minutes, bosses, mode = selection()
    local faction = UnitFactionGroup("player") == "Horde" and "horde" or "alliance"
    local profile
    if mode and (mode ~= "threat" or key == "feral_bear") then
        profile = addon.tankWeights[key][mode][bosses][minutes][faction]
    elseif class then
        local weights = bosses == 3 and addon.cleaveWeights or addon.weights
        profile = weights[class][key][minutes][faction]
    end
    if not profile then return end
    local hit, expertise = activeCaps(saved, key)
    local ep = profile.ep
    local physicalWeight = missingPhysicalHitWeight(ep, key)
    if key == "retribution_classic" and faction == "horde" and bosses == 1 and minutes == 3 then
        -- The 7% to 8% trial measured 29.6 Strength per percentage point.
        -- Keep the published spell contribution and replace the physical estimate.
        physicalWeight = 2.96 - ep.StatHitRating
    end
    local weights = applyCapWeights(ep, key, hit, expertise, physicalWeight)
    return weights, saved.autoCaps and capContext(ep, key, physicalWeight)
end

local function activeLabel()
    local saved = addon.GetSettings()
    if saved.custom and saved.customProfiles and saved.customProfiles[saved.custom] then return saved.custom end
    local class, key, minutes, bosses, mode = selection()
    if not class then return end
    local fight = bosses == 1 and tr("단일 보스", "Single boss") or tr("보스 3마리", "3 bosses")
    for _, spec in ipairs(menus[class]) do
        if spec[1] == key then
            local name = spec[korean and 2 or 3]
            if mode then name = name .. " · " .. tankModeLabels[mode] end
            return name .. " · " .. fight .. " · " .. minutes .. tr("분", " min")
        end
    end
end

local fields = {
    {"StatStrength","힘","Strength"}, {"StatAgility","민첩성","Agility"}, {"StatStamina","체력","Stamina"},
    {"StatIntellect","지능","Intellect"}, {"StatSpirit","정신력","Spirit"},
    {"StatAttackPower","전투력","Attack power"}, {"StatRangedAttackPower","원거리 전투력","Ranged attack power"},
    {"StatFeralAttackPower","야성 전투력","Feral attack power"},
    {"StatSpellDamage","주문 피해","Spell damage"}, {"StatHealingPower","치유량","Healing"},
    {"StatCritRating","치명타 적중도","Crit rating"}, {"StatHitRating","적중도","Hit rating"},
    {"StatHasteRating","가속도","Haste rating"}, {"StatExpertiseRating","숙련도","Expertise rating"},
    {"StatArmorPenetration","방어구 관통","Armor penetration"}, {"StatSpellPiercing","주문 관통","Spell penetration"},
    {"StatArmor","방어도","Armor"}, {"StatBonusArmor","추가 방어도","Bonus armor"},
    {"StatDefenseRating","방어 숙련도","Defense rating"}, {"StatDodgeRating","회피 숙련도","Dodge rating"},
    {"StatParryRating","무기 막기 숙련도","Parry rating"}, {"StatBlockRating","방패 막기 숙련도","Block rating"},
    {"StatBlockValue","피해 방어량","Block value"}, {"StatMP5","5초당 마나","Mana per 5 sec"},
    {"StatArcaneDamage","비전 주문 피해","Arcane damage"}, {"StatFireDamage","화염 주문 피해","Fire damage"},
    {"StatFrostDamage","냉기 주문 피해","Frost damage"}, {"StatHolyDamage","신성 주문 피해","Holy damage"},
    {"StatNatureDamage","자연 주문 피해","Nature damage"}, {"StatShadowDamage","암흑 주문 피해","Shadow damage"},
    {"PseudoStatMainHandDps","주무기 DPS","Main-hand DPS"}, {"PseudoStatOffHandDps","보조무기 DPS","Off-hand DPS"},
    {"PseudoStatRangedDps","원거리 무기 DPS","Ranged DPS"},
    {"PseudoStatMeleeCritPercent","근접 치명타 1%","Melee crit per 1%"},
    {"PseudoStatRangedCritPercent","원거리 치명타 1%","Ranged crit per 1%"},
    {"PseudoStatSpellCritPercent","주문 극대화 1%","Spell crit per 1%"},
    {"PseudoStatMeleeHitPercent","근접 적중 1%","Melee hit per 1%"},
    {"PseudoStatRangedHitPercent","원거리 적중 1%","Ranged hit per 1%"},
    {"PseudoStatSpellHitPercent","주문 적중 1%","Spell hit per 1%"},
    {"PseudoStatMeleeHastePercent","근접 가속 1%","Melee haste per 1%"},
    {"PseudoStatSpellHastePercent","주문 가속 1%","Spell haste per 1%"},
}

local editor
local function openEditor(onSaved)
    if not editor then
        local panel = CreateFrame("Frame", "ItemStatWeightsProfileEditor", UIParent, "BasicFrameTemplateWithInset")
        panel:SetSize(400, 430)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("FULLSCREEN_DIALOG")
        panel.TitleText:SetText(tr("사용자 지정 가중치 추가", "Add custom weights"))
        tinsert(UISpecialFrames, panel:GetName())
        local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        title:SetPoint("TOPLEFT", 20, -38)
        title:SetText(tr("프로필 이름", "Profile name"))
        local name = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
        name:SetPoint("TOPLEFT", 26, -57)
        name:SetSize(347, 24)
        name:SetAutoFocus(false)
        name:SetMaxLetters(48)
        local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        help:SetPoint("TOPLEFT", 20, -89)
        help:SetText(tr("스탯 1점당 가중치. 비워 두면 0으로 계산해요.", "Weight per point. Blank fields count as zero."))
        local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 18, -110)
        scroll:SetPoint("BOTTOMRIGHT", -30, 68)
        local content = CreateFrame("Frame", nil, scroll)
        content:SetSize(344, #fields * 27 + 4)
        scroll:SetScrollChild(content)
        local inputs = {}
        for i, field in ipairs(fields) do
            local label = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            label:SetPoint("TOPLEFT", 4, -(i - 1) * 27 - 4)
            label:SetText(field[korean and 2 or 3])
            local box = CreateFrame("EditBox", nil, content, "InputBoxTemplate")
            box:SetPoint("TOPRIGHT", -9, -(i - 1) * 27)
            box:SetSize(100, 22)
            box:SetAutoFocus(false)
            box:SetMaxLetters(24)
            box:SetScript("OnEscapePressed", box.ClearFocus)
            inputs[i] = box
        end
        local errorText = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        errorText:SetPoint("BOTTOM", 0, 43)
        errorText:SetTextColor(1, 0.35, 0.35)
        local save = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        save:SetSize(145, 24)
        save:SetPoint("BOTTOM", 0, 14)
        save:SetText(tr("저장 및 사용", "Save and use"))
        save:SetScript("OnClick", function()
            local key = name:GetText():match("^%s*(.-)%s*$")
            if key == "" or key:find("|", 1, true) then
                errorText:SetText(tr("사용할 프로필 이름을 입력하세요.", "Enter a valid profile name."))
                return
            end
            local saved = addon.GetSettings()
            if saved.customProfiles and saved.customProfiles[key] then
                errorText:SetText(tr("같은 이름의 프로필이 있어요.", "That name is already in use."))
                return
            end
            local values = {}
            for i, box in ipairs(inputs) do
                local text = box:GetText():match("^%s*(.-)%s*$")
                if text ~= "" then
                    local number = tonumber((text:gsub(",", ".")))
                    if not number or number ~= number or math.abs(number) > 1000000 then
                        errorText:SetText(tr("숫자를 확인하세요: ", "Check the number for ") .. fields[i][korean and 2 or 3])
                        return
                    end
                    values[fields[i][1]] = number
                end
            end
            if not next(values) then
                errorText:SetText(tr("가중치를 하나 이상 입력하세요.", "Enter at least one weight."))
                return
            end
            saved.customProfiles = saved.customProfiles or {}
            saved.customProfiles[key], saved.custom = values, key
            panel:Hide()
            if panel.onSaved then panel.onSaved() end
        end)
        editor = panel
        panel:SetScript("OnShow", function()
            name:SetText("")
            for _, box in ipairs(inputs) do box:SetText("") end
            scroll:SetVerticalScroll(0)
            errorText:SetText("")
        end)
        panel:Hide()
    end
    editor.onSaved = onSaved
    editor:Show()
end

local openMenu
local button
local settingsWindow

StaticPopupDialogs.ITEM_STAT_WEIGHTS_DELETE_PROFILE = {
    text = tr("사용자 지정 가중치 ‘%s’를 삭제할까요?", "Delete the custom weights '%s'?"),
    button1 = tr("삭제", "Delete"),
    button2 = CANCEL,
    OnAccept = function(_, data)
        local saved = addon.GetSettings()
        if not data or not saved.customProfiles then return end
        saved.customProfiles[data.name] = nil
        if saved.custom == data.name then saved.custom = nil end
        if settingsWindow then settingsWindow.refresh() end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local function openSettings()
    if not settingsWindow then
        local panel = CreateFrame("Frame", "ItemStatWeightsSettings", UIParent, "BasicFrameTemplateWithInset")
        panel:SetSize(380, 380)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel.TitleText:SetText("Item Stat Weights")
        tinsert(UISpecialFrames, panel:GetName())
        local groups = {
            {"color", tr("글자 색", "Text color"), {"gold", tr("노란색", "Yellow")}, {"white", tr("흰색", "White")}},
            {"position", tr("툴팁 위치", "Tooltip position"), {"inline", tr("기존 위치", "Inline")}, {"bottom", tr("맨 아래", "Bottom")}},
            {"precision", tr("소수점 자리", "Decimal places"), {0, tr("정수", "Integer")},
                {1, tr("첫째 자리", "1 decimal")}, {2, tr("둘째 자리", "2 decimals")}},
        }
        local buttons = {}
        local profile = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        profile:SetSize(340, 25)
        profile:SetPoint("TOPLEFT", 20, -37)
        profile:SetScript("OnClick", function(self) openMenu(self, false) end)
        local create = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        create:SetSize(222, 24)
        create:SetPoint("TOPLEFT", profile, "BOTTOMLEFT", 0, -8)
        create:SetText(tr("사용자 지정 가중치 추가", "Add custom weights"))
        local delete = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        delete:SetSize(112, 24)
        delete:SetPoint("LEFT", create, "RIGHT", 6, 0)
        delete:SetText(tr("선택 항목 삭제", "Delete selected"))
        local minimap = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        minimap:SetPoint("BOTTOMLEFT", 16, 12)
        local minimapLabel = minimap:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        minimapLabel:SetPoint("LEFT", minimap, "RIGHT", 1, 0)
        minimapLabel:SetText(tr("미니맵 버튼 표시", "Show minimap button"))
        local automatic = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        automatic:SetPoint("BOTTOMLEFT", minimap, "TOPLEFT", 0, 0)
        local automaticLabel = automatic:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        automaticLabel:SetPoint("LEFT", automatic, "RIGHT", 1, 0)
        automaticLabel:SetText(tr("현재 스탯으로 적중·숙련 구간 자동 선택", "Automatically select hit and expertise bands"))
        automatic:SetScript("OnClick", function(self)
            addon.GetSettings().autoCaps = self:GetChecked()
        end)
        local function refresh()
            local saved = addon.GetSettings()
            local active = activeLabel()
            profile:SetText(active and (tr("프로필: ", "Profile: ") .. active)
                or tr("가중치 프로필 선택", "Choose weight profile"))
            minimap:SetChecked(not saved.hideMinimap)
            automatic:SetChecked(saved.autoCaps == true)
            delete:SetEnabled(saved.custom ~= nil and type(saved.customProfiles) == "table"
                and saved.customProfiles[saved.custom] ~= nil)
            for _, control in ipairs(buttons) do
                local active = (saved[control.key] or control.default) == control.value
                if active then control.button:LockHighlight() else control.button:UnlockHighlight() end
            end
        end
        create:SetScript("OnClick", function() openEditor(refresh) end)
        delete:SetScript("OnClick", function()
            local saved = addon.GetSettings()
            local name = saved.custom
            if name and saved.customProfiles and saved.customProfiles[name] then
                StaticPopup_Show("ITEM_STAT_WEIGHTS_DELETE_PROFILE", name, nil, { name = name })
            end
        end)
        minimap:SetScript("OnClick", function(self)
            addon.GetSettings().hideMinimap = not self:GetChecked()
            if self:GetChecked() then button:Show() else button:Hide() end
        end)
        for i, group in ipairs(groups) do
            local key, title, default = group[1], group[2], group[3][1]
            local heading = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            local y = -110 - (i - 1) * 60
            heading:SetPoint("TOPLEFT", 20, y)
            heading:SetText(title)
            for j = 3, #group do
                local choice = group[j]
                local value = choice[1]
                local control = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
                control:SetSize(101, 24)
                control:SetPoint("TOPLEFT", 20 + (j - 3) * 107, y - 20)
                control:SetText(choice[2])
                buttons[#buttons + 1] = { button = control, key = key, value = value, default = default }
                control:SetScript("OnClick", function()
                    addon.GetSettings()[key] = value
                    refresh()
                end)
            end
        end
        panel:SetScript("OnShow", refresh)
        panel.refresh = refresh
        settingsWindow = panel
        refresh()
    end
    settingsWindow:Show()
end

local function preferLeftMenus(root, owner)
    if not (root.AddMenuAcquiredCallback and root.AddMenuReleasedCallback) then return end
    local pending = {}
    local first = true
    root:AddMenuAcquiredCallback(function(menu)
        local isRoot = first
        first = false
        -- Blizzard anchors and lays out the menu after invoking the acquired callback.
        pending[menu] = C_Timer.NewTimer(0, function()
            pending[menu] = nil
            if not menu:IsShown() then return end
            local _, row = menu:GetPoint()
            if isRoot then row = owner end
            local left = row and row:GetLeft()
            local top = menu:GetTop()
            if not left or not top then return end

            local scale = menu:GetEffectiveScale()
            local screenScale = UIParent:GetEffectiveScale()
            local screenLeft = UIParent:GetLeft() * screenScale / scale
            local screenBottom = UIParent:GetBottom() * screenScale / scale
            local targetLeft = left * row:GetEffectiveScale() / scale - menu:GetWidth() - 4
            if targetLeft < screenLeft then return end
            menu:ClearAllPoints()
            menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", targetLeft - screenLeft, top - screenBottom)
        end)
    end)
    root:AddMenuReleasedCallback(function(menu)
        if pending[menu] then
            pending[menu]:Cancel()
            pending[menu] = nil
        end
    end)
end

openMenu = function(owner, includeSettings)
    local class, activeKey, activeMinutes, activeBosses, activeMode = selection()
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    local saved = addon.GetSettings()
    local function refresh()
        if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
        if settingsWindow and settingsWindow:IsShown() then settingsWindow.refresh() end
    end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        if owner == button then preferLeftMenus(root, owner) end
        root:CreateTitle("Item Stat Weights")
        local function addChoice(parent, text, key, bosses, minutes, mode)
            parent:CreateRadio(text, function()
                return not saved.custom and activeKey == key and activeBosses == bosses
                    and activeMinutes == minutes and activeMode == mode
            end, function()
                saved.custom = nil
                saved.build, saved.bosses, saved.minutes = key, bosses, minutes
                saved.tankMode = mode
                refresh()
            end)
        end
        local function addFights(parent, key, mode)
            for _, bosses in ipairs({1, 3}) do
                local fight = parent:CreateButton(bosses == 1 and tr("단일 보스", "Single boss") or tr("보스 3마리", "3 bosses"))
                for minutes = 1, 3 do
                    local duration = minutes .. tr("분", " min")
                    addChoice(fight, duration, key, bosses, minutes, mode)
                end
            end
        end
        for _, spec in ipairs(menus[class] or {}) do
            local key = spec[1]
            local submenu = root:CreateButton(spec[korean and 2 or 3])
            if tanks[key] then
                for _, mode in ipairs(tankModes) do
                    addFights(submenu:CreateButton(mode[2]), key, mode[1])
                end
            else
                addFights(submenu, key)
            end
        end
        local names = {}
        for name in pairs(saved.customProfiles or {}) do names[#names + 1] = name end
        table.sort(names)
        for _, name in ipairs(names) do
            local key = name
            root:CreateRadio(key, function() return saved.custom == key end, function()
                saved.custom = key
                refresh()
            end)
        end
        if activeKey and not saved.custom then
            root:CreateDivider()
            local hit, expertise, autoHit, autoExpertise = activeCaps(saved, activeKey)
            local function capMenu(title, key, choices, selected, automatic)
                if automatic then title = title .. tr(" (자동)", " (Auto)") end
                local submenu = root:CreateButton(title)
                for _, choice in ipairs(choices) do
                    local value, label = choice[1], choice[2]
                    if automatic then
                        if value == selected then submenu:CreateTitle(label) end
                    else
                        submenu:CreateRadio(label, function() return selected == value end, function()
                            if type(saved.capWeights) ~= "table" then saved.capWeights = {} end
                            local caps = saved.capWeights[activeKey] or {}
                            caps[key] = value
                            saved.capWeights[activeKey] = caps
                            selected = value
                            refresh()
                        end)
                    end
                end
            end

            capMenu(tr("적중", "Hit"), "hit", hitBands[hitTypes[activeKey] or "spell"], hit, autoHit)

            local expertiseChoices = {
                {"under", tr("회피 감소 6.5% 미만", "Below 6.5% dodge reduction")},
                {"dodge", tr("회피 감소 6.5% 이상", "6.5%+ dodge reduction")},
            }
            if tanks[activeKey] then
                expertiseChoices[2][2] = tr("6.5% 이상 · 14% 미만", "6.5% to below 14%")
                expertiseChoices[3] = {"full", tr("무기 막기 감소 14% 이상", "14%+ parry reduction")}
            end
            capMenu(tr("숙련", "Expertise"), "expertise", expertiseChoices, expertise, autoExpertise)
        end
        if includeSettings then
            root:CreateDivider()
            root:CreateButton(tr("설정", "Settings"), openSettings)
        end
    end)
end

SLASH_ITEMSTATWEIGHTS1 = "/isw"
SlashCmdList.ITEMSTATWEIGHTS = openSettings

button = CreateFrame("Button", "LibDBIcon10_ItemStatWeights", Minimap)
button:SetSize(31, 31)
button:SetPoint("CENTER", Minimap, "CENTER", -57, -57)
button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
button:RegisterForClicks("RightButtonUp")
button:RegisterForDrag("LeftButton")
button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local background = button:CreateTexture(nil, "BACKGROUND")
button.background = background
background:SetSize(20, 20)
background:SetPoint("TOPLEFT", 7, -5)
background:SetTexture(136467)
local icon = button:CreateTexture(nil, "ARTWORK")
button.icon = icon
icon:SetSize(17, 17)
icon:SetPoint("TOPLEFT", 7, -6)
icon:SetTexture("Interface\\AddOns\\ItemStatWeights\\Icon")
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
local border = button:CreateTexture(nil, "OVERLAY")
button.border = border
border:SetSize(53, 53)
border:SetPoint("TOPLEFT", 0, 0)
border:SetTexture(136430)
button:SetScript("OnClick", function(self) openMenu(self, true) end)

local function placeButton(self, angle)
    if self:GetParent() ~= Minimap then return end
    local radians = math.rad(angle)
    local x = math.cos(radians) * (Minimap:GetWidth() / 2 + 5)
    local y = math.sin(radians) * (Minimap:GetHeight() / 2 + 5)
    self:ClearAllPoints()
    self:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function stopDragging(self)
    self:SetScript("OnUpdate", nil)
    self:UnlockHighlight()
end

local function showFirstRun()
    local saved = addon.GetSettings()
    if saved.firstRunComplete or saved.build or saved.custom then return end
    local _, class = UnitClass("player")
    local choices = menus[class]
    if not choices then return end

    local panel = CreateFrame("Frame", "ItemStatWeightsFirstRun", UIParent, "BasicFrameTemplateWithInset")
    panel:SetSize(560, 288)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:EnableMouse(true)
    panel.TitleText:SetText("Item Stat Weights")
    tinsert(UISpecialFrames, panel:GetName())

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -40)
    title:SetText(tr("가중치를 표시할 특성을 선택하세요", "Choose the specialization to score gear for"))
    local description = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    description:SetPoint("TOP", title, "BOTTOM", 0, -10)
    description:SetWidth(508)
    description:SetText(tr("단일 보스 · 3분 가중치로 시작합니다. /isw 또는 미니맵 우클릭 메뉴에서 바꿀 수 있습니다.",
        "Starts with Single Boss · 3 Minutes. Change the profile later with /isw or the minimap right-click menu."))

    local cardWidth = 120
    local gap = 10
    local rowWidth = #choices * cardWidth + (#choices - 1) * gap
    for index, spec in ipairs(choices) do
        local key = spec[1]
        local card = CreateFrame("Button", nil, panel, "BackdropTemplate")
        card:SetSize(cardWidth, 68)
        card:SetPoint("TOPLEFT", (560 - rowWidth) / 2 + (index - 1) * (cardWidth + gap), -112)
        card:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
            insets = {left = 3, right = 3, top = 3, bottom = 3},
        })
        card:SetBackdropColor(0.13, 0.14, 0.17, 1)
        card:SetBackdropBorderColor(0.68, 0.52, 0.26, 1)
        card:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
        local name = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        name:SetPoint("CENTER")
        name:SetWidth(cardWidth - 14)
        name:SetText(spec[korean and 2 or 3])
        card:SetScript("OnClick", function()
            saved.build, saved.bosses, saved.minutes = key, 1, 3
            saved.firstRunComplete = true
            panel:Hide()
            if settingsWindow and settingsWindow:IsShown() then settingsWindow.refresh() end
        end)
    end

    local warningTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    warningTitle:SetPoint("TOPLEFT", 26, -198)
    warningTitle:SetText(tr("적중도 비교 주의", "Hit rating comparison"))
    local warning = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    warning:SetPoint("TOPLEFT", warningTitle, "BOTTOMLEFT", 0, -7)
    warning:SetWidth(508)
    warning:SetJustifyH("LEFT")
    warning:SetText(tr("적중도 캡 전후의 가중치는 아직 검증 중입니다. 두 장비의 적중도가 다르면 점수가 부정확할 수 있습니다. 적중도가 같거나 둘 다 없는 장비끼리 비교하세요. 향후 업데이트에서 구간별 검증을 추가할 예정입니다.",
        "Hit weights before and after the cap are still being verified. Scores may be inaccurate when the items have different hit values. Compare items with equal hit or no hit on either item. More cap testing is planned for a future update."))
    panel:Show()
end

local function updateDrag(self)
    if not IsMouseButtonDown("LeftButton") or self:GetParent() ~= Minimap then
        stopDragging(self)
        return
    end
    local x, y = Minimap:GetCenter()
    if not x or not y then return end
    local cursorX, cursorY = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local angle = math.deg(math.atan2(cursorY / scale - y, cursorX / scale - x)) % 360
    addon.GetSettings().minimapAngle = angle
    placeButton(self, angle)
end

button:SetScript("OnDragStart", function(self)
    if not IsShiftKeyDown() or self:GetParent() ~= Minimap then return end
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    self:LockHighlight()
    self:SetScript("OnUpdate", updateDrag)
end)
button:SetScript("OnDragStop", stopDragging)
button:SetScript("OnHide", stopDragging)
button:RegisterEvent("PLAYER_LOGIN")
button:SetScript("OnEvent", function(self)
    local angle = tonumber(addon.GetSettings().minimapAngle) or 225
    placeButton(self, angle)
    if addon.GetSettings().hideMinimap then self:Hide() end
    showFirstRun()
end)

button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Item Stat Weights")
    local selected = activeLabel()
    if selected then GameTooltip:AddLine(selected, 1, 1, 1) end
    GameTooltip:AddLine(tr("우클릭: 메뉴 표시", "Right-click: show menu"))
    if self:GetParent() == Minimap then
        GameTooltip:AddLine(tr("Shift + 좌클릭 드래그: 위치 이동", "Shift + left-drag: move button"))
    end
    GameTooltip:Show()
end)
button:SetScript("OnLeave", function(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end)
