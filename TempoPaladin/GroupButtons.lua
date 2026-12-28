-- Optional, hardware-clicked actions. No binding changes, macro text or target
-- changes. Never anchor the movable HUD to a protected frame (or vice versa).
local _,ns=...
local get,L=ns.GetPublic,ns.L
local dispels,blessings={},{}
local warned,blessParent
local function allowed(f)
    return get(InCombatLockdown)==false and C_RestrictedActions and
        get(C_RestrictedActions.CheckAllowProtectedFunctions,f,true)==true
end
local function warn()
    if not warned then ns.Say(L.groupUnsupported) warned=true end
end
local function tooltip(b)
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    GameTooltip:AddLine(ns.GroupName(b.rosterUnit) or b.rosterUnit)
    GameTooltip:AddLine(L.groupClick:format(b.actionLabel),1,.85,.5)
    GameTooltip:AddLine(b.rosterUnit,1,1,1)
    GameTooltip:Show()
end
-- The game may draw an eligible harmful aura over the spell icon. This
-- display is never inspected, even for visibility, and never drives actions.
local function initOverlay(tile)
    tile:EnableMouse(false)
    tile:ClearAllPoints()
    tile:SetAllPoints()
    local icon=tile:CreateTexture(nil,"ARTWORK")
    icon:SetAllPoints()
    icon:SetTexCoord(.09,.91,.09,.91)
    tile:SetIcon(icon)
    local styles=Enum.CustomAuraButtonDispelTypeTextureStyle
    if styles and styles.BorderWithIcon and tile.AddDispelTypeTexture then
        local border=tile:CreateTexture(nil,"OVERLAY")
        border:SetAllPoints()
        tile:AddDispelTypeTexture(border,{style=styles.BorderWithIcon,showWhenHarmful=true,showWhenHelpful=false})
    end
end
local function overlay(b,k)
    if not CustomAuraContainerAuraProcessingPolicy or b.overlay==false then return end
    local filter={includeDispelTypes={Poison=true,Disease=true,Magic=k=="cleanse"}}
    local c=b.overlay
    if not c then
        b.overlay=false
        c=CreateFrame("AuraContainer",nil,b,"CustomAuraContainerTemplate")
        c:SetEnabled(false)
        c:EnableMouse(false)
        c:SetSize(21,21)
        c:SetPoint("LEFT",b,"LEFT",3,0)
        c:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
        c:SetUnit(b.rosterUnit)
        local initialized=false
        c:AddAuraSlot("Dispel","HARMFUL|RAID_PLAYER_DISPELLABLE",{
            candidateFilters=filter,initializeFrame=function(tile) initialized=pcall(initOverlay,tile) end,
        })
        if not initialized then return end
        c:SetAuraSlotEnabled("Dispel",true)
        b.overlay=c
    else
        c:SetEnabled(false)
        c:SetUnit(b.rosterUnit)
        c:SetAuraSlotCandidateFilters("Dispel",filter)
    end
    c:SetEnabled(true)
end
local function create(bless,i)
    if bless and not blessParent then
        if not RegisterStateDriver then return end
        local frame=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
        if not allowed(frame) then return end
        frame:SetSize(1,1)
        frame:SetPoint("LEFT",UIParent,"LEFT",0,0)
        RegisterStateDriver(frame,"visibility","[combat] hide; show")
        blessParent=frame
    end
    local b=CreateFrame("Button",nil,bless and blessParent or UIParent,"SecureActionButtonTemplate")
    if not allowed(b) or not b.SetAttribute then return end
    b:Hide()
    b:SetSize(66,31)
    b:RegisterForClicks("LeftButtonUp","LeftButtonDown")
    b:SetAttribute("type1","spell")
    b:SetAttribute("checkselfcast",false)
    b:SetAttribute("checkfocuscast",false)
    b:SetAttribute("checkmouseovercast",false)
    local rim=b:CreateTexture(nil,"BACKGROUND")
    rim:SetAllPoints()
    rim:SetColorTexture(.72,.49,.17,.95)
    local face=b:CreateTexture(nil,"BORDER")
    face:SetPoint("TOPLEFT",b,"TOPLEFT",1,-1)
    face:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-1,1)
    face:SetColorTexture(.05,.08,.12,.97)
    b.symbol=b:CreateTexture(nil,"ARTWORK")
    b.symbol:SetSize(19,19)
    b.symbol:SetPoint("LEFT",b,"LEFT",4,0)
    b.symbol:SetTexCoord(.09,.91,.09,.91)
    local highlight=b:CreateTexture(nil,"HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1,.84,.45,.24)
    b.label=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    b.label:SetPoint("TOP",b,"TOP",11,-3)
    b.nameText=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    b.nameText:SetPoint("BOTTOM",b,"BOTTOM",11,2)
    b.nameText:SetWidth(40)
    if b.nameText.SetWordWrap then b.nameText:SetWordWrap(false) end
    b:SetScript("OnEnter",tooltip)
    b:SetScript("OnLeave",function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    return b
end
local function describe(b,label,mark,color)
    b.label:SetText(label..(mark and " "..mark or ""))
    if color then b.label:SetTextColor(unpack(color)) else b.label:SetTextColor(1,.82,.47) end
    local unit=b.rosterUnit
    local class=ns.GroupClass(unit)
    local tint=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if tint then b.nameText:SetTextColor(tint.r,tint.g,tint.b) else b.nameText:SetTextColor(.92,.9,.79) end
    b.nameText:SetText(ns.GroupName(unit) or "")
end
local function hide(b)
    if b and allowed(b) then b:Hide() end
end
-- Assignment-only spells stay outside the rotation and action-bar catalog.
local extra={groupSalvation={1038},groupLight={19979,19978,19977},groupSanctuary={20914,20913,20912,20911}}
local function spell(k)
    if not k then return end
    if ns.book.known[k] then return ns.book.known[k],ns.book.icons[k],ns.book.labels[k] end
    if extra[k] and C_SpellBook and C_Spell then
        for _,id in ipairs(extra[k]) do
            if get(C_SpellBook.IsSpellKnown,id)==true then
                local icon=ns.Number(get(C_Spell.GetSpellTexture,id))
                local name=get(C_Spell.GetSpellName,id)
                if icon and icon>0 and type(name)=="string" then return id,icon,name end
                return
            end
        end
    end
end
local function configure(pool,i,unit,label,k,mark,color)
    local b=pool[i]
    local id,icon,name=spell(k)
    if not id or not icon or not name or get(UnitExists,unit)~=true then return hide(b) end
    if not b then
        b=create(pool==blessings,i)
        if not b then return warn() end
        pool[i]=b
    end
    if not allowed(b) then return warn() end
    local paired=ns.db.secureBless and ns.db.secureDispel
    if b.paired~=paired then
        b.paired=paired
        local top=paired and 252 or 158
        local y=top-math.floor((i-1)/5)*(paired and 68 or 34)-(paired and pool==blessings and 33 or 0)
        b:ClearAllPoints()
        b:SetPoint("LEFT",UIParent,"LEFT",18+((i-1)%5)*69,y)
    end
    if b.rosterUnit~=unit or b.actionID~=id then
        b:Hide()
        b:SetAttribute("unit",unit)
        b:SetAttribute("spell",tostring(id))
        b.rosterUnit,b.actionID,b.actionLabel,b.slot=unit,id,name,label
        b.symbol:SetTexture(icon)
        if pool==dispels then pcall(overlay,b,k) end
    end
    describe(b,label,mark,color)
    b:Show()
end
function ns.HideGroupButtons()
    if InCombatLockdown() then
        -- Text only. Never conceal an active hit region or change its action.
        for _,b in pairs(dispels) do b.label:SetText(b.slot) b.nameText:SetText("") end
        return
    end
    for _,pool in ipairs({dispels,blessings}) do
        for _,b in pairs(pool) do hide(b) end
    end
end
function ns.GroupButton(s,i,unit,label,mark,missing,color)
    if get(InCombatLockdown)~=false then
        local b=dispels[i]
        if b and b.rosterUnit==unit then describe(b,label,mark,color) end
        return
    end
    if not C_RestrictedActions or not C_RestrictedActions.CheckAllowProtectedFunctions then return warn() end
    local dispel=s.cfg.secureDispel and s.grouped and (s.known.cleanse and "cleanse" or "purify")
    local ok=pcall(configure,dispels,i,unit,label,dispel,mark,color)
    if not ok then warn() end
    ok=pcall(configure,blessings,i,unit,label,s.cfg.secureBless and missing)
    if not ok then warn() end
end
