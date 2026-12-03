local _, addon = ...
local korean = GetLocale() == "koKR"
local menus = {
    DRUID = {{"balance", "조화", "Balance"}, {"feral", "야성", "Feral"}, {"resto_druid", "회복", "Restoration"}},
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

function addon.GetSettings()
    if type(ItemStatWeightsCharacter) ~= "table" then ItemStatWeightsCharacter = {} end
    return ItemStatWeightsCharacter
end

local function selection()
    local _, class = UnitClass("player")
    local builds = addon.weights[class]
    if not builds then return end
    local saved = addon.GetSettings()
    local key = builds[saved.build] and saved.build or (class == "PALADIN" and "retribution" or menus[class][1][1])
    local minutes = builds[key][saved.minutes] and saved.minutes or 1
    return class, key, minutes, saved.bosses == 3 and 3 or 1
end

function addon.GetWeights()
    local saved = addon.GetSettings()
    local custom = type(saved.customProfiles) == "table" and saved.customProfiles[saved.custom]
    if type(custom) == "table" then return custom end
    local class, key, minutes, bosses = selection()
    local faction = UnitFactionGroup("player") == "Horde" and "horde" or "alliance"
    local weights = bosses == 3 and addon.cleaveWeights or addon.weights
    local profile = class and weights[class][key][minutes][faction]
    return profile and profile.ep
end

local function tr(ko, en)
    return korean and ko or en
end

local function activeLabel()
    local saved = addon.GetSettings()
    if saved.custom and saved.customProfiles and saved.customProfiles[saved.custom] then return saved.custom end
    local class, key, minutes, bosses = selection()
    if not class then return end
    local fight = bosses == 1 and tr("단일 보스", "Single boss") or tr("보스 3마리", "3 bosses")
    for _, spec in ipairs(menus[class]) do
        if spec[1] == key then
            return spec[korean and 2 or 3] .. " · " .. fight .. " · " .. minutes .. tr("분", " min")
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
        panel:SetSize(380, 350)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel.TitleText:SetText("Item Stat Weights")
        tinsert(UISpecialFrames, panel:GetName())
        local groups = {
            {"color", tr("글자 색", "Text color"), {"white", tr("흰색", "White")}, {"gold", tr("노란색", "Yellow")}},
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
        local function refresh()
            local saved = addon.GetSettings()
            local active = activeLabel()
            profile:SetText(active and (tr("프로필: ", "Profile: ") .. active)
                or tr("가중치 프로필 선택", "Choose weight profile"))
            minimap:SetChecked(not saved.hideMinimap)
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

openMenu = function(owner, includeSettings)
    local class, activeKey, activeMinutes, activeBosses = selection()
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    local saved = addon.GetSettings()
    local function refresh()
        if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
        if settingsWindow and settingsWindow:IsShown() then settingsWindow.refresh() end
    end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("Item Stat Weights")
        local function addChoice(parent, text, key, bosses, minutes)
            parent:CreateRadio(text, function()
                return not saved.custom and activeKey == key and activeBosses == bosses and activeMinutes == minutes
            end, function()
                saved.custom = nil
                saved.build, saved.bosses, saved.minutes = key, bosses, minutes
                refresh()
            end)
        end
        for _, spec in ipairs(menus[class] or {}) do
            local key = spec[1]
            local text = spec[korean and 2 or 3]
            local submenu = root:CreateButton(text)
            for _, bosses in ipairs({1, 3}) do
                local fight = submenu:CreateButton(bosses == 1 and tr("단일 보스", "Single boss") or tr("보스 3마리", "3 bosses"))
                for minutes = 1, 3 do
                    local duration = minutes .. tr("분", " min")
                    addChoice(fight, duration, key, bosses, minutes)
                end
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
icon:SetTexture("Interface\\Icons\\Spell_Holy_AuraOfLight")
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
