local _, addon = ...
local fields = {
    ITEM_MOD_STRENGTH_SHORT = "StatStrength",
    ITEM_MOD_AGILITY_SHORT = "StatAgility",
    ITEM_MOD_STAMINA_SHORT = "StatStamina",
    ITEM_MOD_INTELLECT_SHORT = "StatIntellect",
    ITEM_MOD_SPIRIT_SHORT = "StatSpirit",
    RESISTANCE0_NAME = "StatArmor",
    ITEM_MOD_ARMOR_SHORT = "StatArmor",
    ITEM_MOD_BONUS_ARMOR_SHORT = "StatBonusArmor",
    ITEM_MOD_ATTACK_POWER_SHORT = "StatAttackPower",
    ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "StatRangedAttackPower",
    ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "StatFeralAttackPower",
    ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "StatSpellDamage",
    ITEM_MOD_SPELL_HEALING_DONE_SHORT = "StatHealingPower",
    ITEM_MOD_ARCANE_SPELL_DAMAGE_DONE_SHORT = "StatArcaneDamage",
    ITEM_MOD_FIRE_SPELL_DAMAGE_DONE_SHORT = "StatFireDamage",
    ITEM_MOD_FROST_SPELL_DAMAGE_DONE_SHORT = "StatFrostDamage",
    ITEM_MOD_HOLY_SPELL_DAMAGE_DONE_SHORT = "StatHolyDamage",
    ITEM_MOD_NATURE_SPELL_DAMAGE_DONE_SHORT = "StatNatureDamage",
    ITEM_MOD_SHADOW_SPELL_DAMAGE_DONE_SHORT = "StatShadowDamage",
    ITEM_MOD_SPELL_PENETRATION_SHORT = "StatSpellPiercing",
    ITEM_MOD_MANA_REGENERATION_SHORT = "StatMP5",
    ITEM_MOD_POWER_REGEN0_SHORT = "StatMP5",
    ITEM_MOD_CRIT_RATING_SHORT = "StatCritRating",
    ITEM_MOD_HIT_RATING_SHORT = "StatHitRating",
    ITEM_MOD_HASTE_RATING_SHORT = "StatHasteRating",
    ITEM_MOD_EXPERTISE_RATING_SHORT = "StatExpertiseRating",
    ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = "StatArmorPenetration",
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "StatDefenseRating",
    ITEM_MOD_DODGE_RATING_SHORT = "StatDodgeRating",
    ITEM_MOD_PARRY_RATING_SHORT = "StatParryRating",
    ITEM_MOD_BLOCK_RATING_SHORT = "StatBlockRating",
    ITEM_MOD_BLOCK_VALUE_SHORT = "StatBlockValue",
}
local specificRatings = {
    ITEM_MOD_CRIT_MELEE_RATING_SHORT = {"PseudoStatMeleeCritPercent", 14},
    ITEM_MOD_CRIT_RANGED_RATING_SHORT = {"PseudoStatRangedCritPercent", 14},
    ITEM_MOD_CRIT_SPELL_RATING_SHORT = {"PseudoStatSpellCritPercent", 14},
    ITEM_MOD_HIT_MELEE_RATING_SHORT = {"PseudoStatMeleeHitPercent", 10},
    ITEM_MOD_HIT_RANGED_RATING_SHORT = {"PseudoStatRangedHitPercent", 10},
    ITEM_MOD_HIT_SPELL_RATING_SHORT = {"PseudoStatSpellHitPercent", 10},
    ITEM_MOD_HASTE_MELEE_RATING_SHORT = {"PseudoStatMeleeHastePercent", 10},
    ITEM_MOD_HASTE_SPELL_RATING_SHORT = {"PseudoStatSpellHastePercent", 10},
}

local slots = {
    INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3},
    INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5}, INVTYPE_WAIST = {6},
    INVTYPE_LEGS = {7}, INVTYPE_FEET = {8}, INVTYPE_WRIST = {9},
    INVTYPE_HAND = {10}, INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14},
    INVTYPE_CLOAK = {15}, INVTYPE_WEAPON = {16}, INVTYPE_WEAPONMAINHAND = {16},
    INVTYPE_2HWEAPON = {16}, INVTYPE_HOLDABLE = {17}, INVTYPE_SHIELD = {17},
    INVTYPE_RELIC = {18},
}
local melee = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_2HWEAPON = true }
local ranged = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }
slots.INVTYPE_RANGED = {18}
slots.INVTYPE_RANGEDRIGHT = {18}
slots.INVTYPE_THROWN = {18}
slots.INVTYPE_WEAPONOFFHAND = {17}

local function readable(value)
    return not (issecretvalue and issecretvalue(value))
end

local function statWeight(key, ep, equip)
    if key == "ITEM_MOD_SPELL_POWER_SHORT" then
        return (ep.StatSpellDamage or 0) + (ep.StatHealingPower or 0)
    end
    if key == "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" then
        if melee[equip] then return ep.PseudoStatMainHandDps or 0 end
        if equip == "INVTYPE_WEAPONOFFHAND" then return ep.PseudoStatOffHandDps or 0 end
        if ranged[equip] then return ep.PseudoStatRangedDps or 0 end
    end
    local rating = specificRatings[key]
    if rating then return (ep[rating[1]] or 0) / rating[2] end
    local stat = fields[key]
    return stat and ep[stat] or 0
end

local speedLabel = type(ITEM_SPEED) == "string" and ITEM_SPEED:match("^([^%%]+)")
speedLabel = speedLabel and speedLabel:match("^%s*(.-)%s*$")
local localizedSpeed = GetLocale() == "koKR" and "속도" or "Speed"

local function speedOnLine(text)
    if not readable(text) or type(text) ~= "string" then return end
    local clean = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
    local label = speedLabel
    if not label or label == "" or clean:sub(1, #label) ~= label then label = localizedSpeed end
    if clean:sub(1, #label) ~= label then return end
    local amount = clean:sub(#label + 1):match("^%s*:?%s*(%d+[.,]%d+)%s*$")
    if amount then return tonumber((amount:gsub(",", "."))) end
end

local function weaponSpeed(link)
    if not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then return end
    local data = C_TooltipInfo.GetHyperlink(link)
    if not readable(data) or type(data) ~= "table" then return end
    local lines = data.lines
    if not readable(lines) or type(lines) ~= "table" then return end
    for _, line in ipairs(lines) do
        if readable(line) and type(line) == "table" then
            local speed = speedOnLine(line.rightText) or speedOnLine(line.leftText)
            if speed then return speed end
        end
    end
end

local function itemData(link)
    local _, _, _, equip = C_Item.GetItemInfoInstant(link)
    if not readable(equip) or not slots[equip] then return end
    local stats = C_Item.GetItemStats(link)
    if not readable(stats) or type(stats) ~= "table" then return end
    local speed
    if melee[equip] or ranged[equip] or equip == "INVTYPE_WEAPONOFFHAND" then
        speed = weaponSpeed(link)
    end
    return {stats = stats, equip = equip, speed = speed}
end

local hitKey = "ITEM_MOD_HIT_RATING_SHORT"
local expertiseKey = "ITEM_MOD_EXPERTISE_RATING_SHORT"

local function rating(item, key)
    local amount = item and item.stats[key]
    if readable(amount) and type(amount) == "number" then return amount end
    return 0
end

local function usefulRating(current, removed, added, cap)
    -- Forever uses 10 rating per percentage point for these stats.
    return math.min(math.max(0, 10 * (cap - current) + removed), added)
end

local function capAdjustment(item, ep, caps, first, second)
    local adjustment = 0
    local shared = rating(item, hitKey)
    local removedShared = rating(first, hitKey) + rating(second, hitKey)
    local sharedAvailable = true
    for _, channel in ipairs(caps.channels) do
        if (channel.shared ~= 0 or (channel.special or 0) ~= 0) and not channel.current then sharedAvailable = false end
    end
    if sharedAvailable then adjustment = -shared * (ep.StatHitRating or 0) end
    for _, channel in ipairs(caps.channels) do
        local specific = rating(item, channel.key)
        local added = shared + specific
        if channel.current and added > 0 then
            local removed = removedShared + rating(first, channel.key) + rating(second, channel.key)
            local fraction = usefulRating(channel.current, removed, added, channel.cap) / added
            local sharedWeight, specificWeight = channel.shared * fraction, channel.specific * fraction
            if channel.special and channel.special > 0 then
                local specialFraction = usefulRating(channel.current, removed, added, 8) / added
                sharedWeight = sharedWeight + channel.special * specialFraction
                specificWeight = specificWeight + channel.special * specialFraction
            end
            if sharedAvailable then adjustment = adjustment + shared * sharedWeight end
            adjustment = adjustment + specific * (specificWeight - statWeight(channel.key, ep, item.equip))
        end
    end
    local expertise = rating(item, expertiseKey)
    if caps.currentExpertise and expertise > 0 then
        local removed = rating(first, expertiseKey) + rating(second, expertiseKey)
        local useful = usefulRating(caps.currentExpertise, removed, expertise, 6.5)
        if caps.front then
            useful = (useful + usefulRating(caps.currentExpertise, removed, expertise, 14)) / 2
        end
        adjustment = adjustment + useful * caps.expertise - expertise * (ep.StatExpertiseRating or 0)
    end
    return adjustment
end

local function itemScore(item, ep, caps, first, second)
    if not item then return 0 end
    local total = 0
    for key, amount in pairs(item.stats) do
        if readable(amount) and type(amount) == "number" then
            total = total + amount * statWeight(key, ep, item.equip)
        end
    end
    if item.speed then
        -- Speed weights are per second of base swing time. Center them so the
        -- weapon's entire swing timer does not count as a bonus from zero.
        if melee[item.equip] then
            total = total + (item.speed - 3.0) * (ep.PseudoStatMainHandSpeed or 0)
        elseif item.equip == "INVTYPE_WEAPONOFFHAND" then
            total = total + (item.speed - 1.8) * (ep.PseudoStatOffHandSpeed or 0)
        elseif ranged[item.equip] then
            total = total + (item.speed - 2.8) * (ep.PseudoStatRangedSpeed or 0)
        end
    end
    return total + (caps and capAdjustment(item, ep, caps, first, second) or 0)
end

local label = GetLocale() == "koKR" and "스탯 가중치" or "Stat Weights"

local function round(score)
    if score < 0 then return math.ceil(score - 0.5) end
    return math.floor(score + 0.5)
end

local function equippedItem(slot)
    local link = GetInventoryItemLink("player", slot)
    if not readable(link) then return end
    if not link then return nil, true end
    local item = itemData(link)
    return item, item ~= nil, link
end

local function scoreForSlot(item, ep, caps, slot, offHand)
    local first, available, firstLink = equippedItem(slot)
    if not available then return end
    local second
    if offHand then
        second, available = equippedItem(17)
        if not available then return end
    end
    local total = itemScore(item, ep, caps, first, second)
    local reference = itemScore(first, ep) + itemScore(second, ep)
    if caps then
        local ratings = {
            [hitKey] = rating(first, hitKey) + rating(second, hitKey),
            [expertiseKey] = rating(first, expertiseKey) + rating(second, expertiseKey),
        }
        for _, channel in ipairs(caps.channels) do
            ratings[channel.key] = rating(first, channel.key) + rating(second, channel.key)
        end
        reference = reference + capAdjustment({stats = ratings}, ep, caps, first, second)
    end
    return total, reference, firstLink
end

local function comparisonScores(item, link, equipped, ep, caps)
    local candidates = slots[item.equip]
    local total, reference, firstLink = scoreForSlot(item, ep, caps, candidates[1], item.equip == "INVTYPE_2HWEAPON")
    if candidates[2] then
        local other, otherReference, secondLink = scoreForSlot(item, ep, caps, candidates[2])
        if not total or not other then return end
        local useSecond = equipped and link ~= firstLink and link == secondLink
        if useSecond or (not equipped and other - otherReference > total - reference) then
            return other, otherReference
        end
    end
    return total, reference
end

local function isEquippedTooltip(tooltip)
    if tooltip.isShopping or tooltip == ShoppingTooltip1 or tooltip == ShoppingTooltip2
        or tooltip == ItemRefShoppingTooltip1 or tooltip == ItemRefShoppingTooltip2 then
        return true
    end
    local info = tooltip.GetProcessingTooltipInfo and tooltip:GetProcessingTooltipInfo()
    if not info or info.getterName ~= "GetInventoryItem" then return false end
    local unit = info.getterArgs and info.getterArgs[1]
    return readable(unit) and unit == "player"
end

local function show(tooltip, link)
    local item = itemData(link)
    local ep, caps = addon.GetWeights()
    if not item or not ep then return end
    local equipped = isEquippedTooltip(tooltip)
    local total, reference = comparisonScores(item, link, equipped, ep, caps)
    total = total or itemScore(item, ep)
    local settings = addon.GetSettings()
    local precision = settings.precision
    if precision ~= 1 and precision ~= 2 then precision = 0 end
    local scale = 10 ^ precision
    local rounded = round(total * scale)
    local formatScore = "%+." .. precision .. "f"
    local text = label .. " " .. formatScore:format(rounded / scale)
    if not equipped then
        if reference ~= nil then
            local delta = rounded - round(reference * scale)
            local color = delta > 0 and "|cff00ff00" or delta < 0 and "|cffff4040" or "|cffffffff"
            local difference = delta == 0 and ("%." .. precision .. "f"):format(0)
                or formatScore:format(delta / scale)
            text = text .. " " .. color .. "(" .. difference .. ")|r"
        end
    end
    local component = settings.color == "gold" and 0.82 or 1
    tooltip:AddLine(text, 1, component, settings.color == "gold" and 0 or 1)
end

local pending = setmetatable({}, { __mode = "k" })
local durabilityPrefix = type(DURABILITY_TEMPLATE) == "string" and DURABILITY_TEMPLATE:match("^([^%%]+)") or nil
local requiredLevelPrefix = type(ITEM_MIN_LEVEL) == "string" and ITEM_MIN_LEVEL:match("^([^%%]+)") or nil
local sellPriceType = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
local blankType = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.Blank

local function isSetHeader(text)
    if not readable(text) or type(text) ~= "string" then return false end
    local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return plain:match("%S%s+%(%s*%d+%s*/%s*%d+%s*%)%s*$") ~= nil
end

local function isBlankLine(line)
    if not line then return false end
    local kind, text = line.type, line.leftText
    if blankType and readable(kind) and kind == blankType then return true end
    return readable(text) and type(text) == "string" and text:match("^%s*$") ~= nil
end

local function isFooterLine(line)
    local lineType = line.type
    if sellPriceType and readable(lineType) and lineType == sellPriceType then return true end
    local text = line.leftText
    if not readable(text) or type(text) ~= "string" then return false end
    if isSetHeader(text) then return true end
    return (durabilityPrefix and text:sub(1, #durabilityPrefix) == durabilityPrefix)
        or (requiredLevelPrefix and text:sub(1, #requiredLevelPrefix) == requiredLevelPrefix)
        or text:match("^내구도%s*[:：]") or text:match("^Durability%s*:")
        or text:match("^최소 요구 레벨") or text:match("^Requires Level")
        or text:match("^판매 가격%s*[:：]") or text:match("^Sell Price%s*:")
end

local function supported(tooltip)
    return tooltip and (tooltip == GameTooltip or tooltip == ItemRefTooltip
        or tooltip == ShoppingTooltip1 or tooltip == ShoppingTooltip2
        or tooltip == ItemRefShoppingTooltip1 or tooltip == ItemRefShoppingTooltip2
        or tooltip.isShopping == true)
        and not tooltip:IsForbidden()
end

local function itemLink(tooltip, data, beforeRender)
    local link = data and data.hyperlink
    if readable(link) and type(link) == "string" then return link end
    local guid = data and (data.guid or data.itemGUID)
    if readable(guid) and type(guid) == "string" and C_Item.GetItemLinkByGUID then
        local ok, equippedLink = pcall(C_Item.GetItemLinkByGUID, guid)
        if ok and readable(equippedLink) and type(equippedLink) == "string" then return equippedLink end
    end
    local info = tooltip.GetProcessingTooltipInfo and tooltip:GetProcessingTooltipInfo()
    if info and info.getterName == "GetInventoryItem" then
        local args = info.getterArgs
        local unit, slot = args and args[1], args and args[2]
        if readable(unit) and readable(slot) and type(unit) == "string" and type(slot) == "number" then
            local equippedLink = GetInventoryItemLink(unit, slot)
            if readable(equippedLink) and type(equippedLink) == "string" then return equippedLink end
        end
    end
    if not beforeRender and readable(link) and type(link) ~= "string" and tooltip.GetItem then
        local _, shown = tooltip:GetItem()
        link = shown
    end
    if readable(link) and type(link) == "string" then return link end
end

local function beforeItem(tooltip, data)
    if supported(tooltip) then
        if addon.GetSettings().position == "bottom" then
            pending[tooltip] = nil
            return
        end
        local state = { link = itemLink(tooltip, data, true) }
        pending[tooltip] = state
        local lines = data and data.lines
        if not readable(lines) or type(lines) ~= "table" then return end
        for i, line in ipairs(lines) do
            if isSetHeader(line.leftText) then
                local j = i - 1
                while isBlankLine(lines[j]) do
                    state.setSpacer = lines[j]
                    j = j - 1
                end
                break
            end
        end
    end
end

local function beforeLine(tooltip, line)
    local state = pending[tooltip]
    if not state or state.added or not line or not supported(tooltip) then return end
    if not isFooterLine(line) and line ~= state.setSpacer then return end
    local link = state.link or itemLink(tooltip)
    if link then
        state.added = pcall(show, tooltip, link)
    end
end

local function afterItem(tooltip, data)
    local state = pending[tooltip]
    pending[tooltip] = nil
    if (state and state.added) or not supported(tooltip) then return end
    local link = itemLink(tooltip, data)
    if link then pcall(show, tooltip, link) end
end

if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
    and C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemStats then
    local processor = TooltipDataProcessor
    if processor.AddTooltipPreCall and processor.AddLinePreCall and processor.AllTypes then
        processor.AddTooltipPreCall(Enum.TooltipDataType.Item, beforeItem)
        processor.AddLinePreCall(processor.AllTypes, beforeLine)
    end
    processor.AddTooltipPostCall(Enum.TooltipDataType.Item, afterItem)
end
