-- Roster slots are transient. No names, assignments
-- or unit identities are persisted or broadcast.
local _,ns=...
local get,num,L=ns.GetPublic,ns.Number,ns.L
local cells,roster,dirty={}, {},true
local threatText,caption,preview,holding,lostAt
local members
local changes={}
local missing={}
local missingCount,layout=0,nil
local function slotUnit(raid,i)
    if raid then return "raid"..i,"R"..i end
    if i==1 then return "player","*" end
    if i<=5 then return "party"..(i-1),"P"..(i-1) end
end
local missingBlessing
local danger={Poison="P",Disease="D",Magic="M"}
local tint={P={.46,1,.49},D={1,.69,.33},M={.4,.78,1}}
local function iconUnit(unit)
    if not (C_Secrets and C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
    if get(UnitExists,unit)~=true or get(UnitIsDeadOrGhost,unit)~=false then return end
    local first
    for i=1,32 do
        if get(C_Secrets.ShouldUnitAuraIndexBeSecret,unit,i,"HARMFUL")~=false then break end
        local a=get(C_UnitAuras.GetAuraDataByIndex,unit,i,"HARMFUL")
        if not a or type(a)~="table" or not canaccesstable or not canaccesstable(a) then break end
        local kind=a.dispelName
        if ns.Readable(kind) and danger[kind] and (kind~="Magic" or ns.book.known.cleanse) then
            if first then return first.."+" end
            first=danger[kind]
        end
    end
    return first
end
function ns.CreateParty(frame)
    local function text(x,y)
        local f=UIParent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        f:SetPoint("TOP",frame,"BOTTOM",x,y)
        f:SetFont(STANDARD_TEXT_FONT,13,"OUTLINE")
        f:Hide()
        return f
    end
    threatText=text(0,-78)
    caption=text(0,-100)
    for i=1,40 do cells[i]=text(((i-1)%10-4.5)*39,-120-math.floor((i-1)/10)*21) end
    ns.dispelCells=cells
end
function ns.PartyReset()
    members=nil
    missingCount,layout=0,nil
    if ns.HideGroupButtons then ns.HideGroupButtons() end
    for unit in pairs(changes) do changes[unit]=nil end
    dirty,holding,lostAt,preview=true,nil,nil,nil
    ns.threatList=nil
    if threatText then
        threatText:Hide() caption:Hide()
        for _,v in ipairs(cells) do v:Hide() end
    end
end
function ns.GroupRefresh() dirty=true end
function ns.PartyPreview()
    if InCombatLockdown() then return end
    if preview then
        ns.PartyReset()
        if ns.last and ns.db.enabled then ns.PartyDisplay(ns.last) end
        return
    end
    ns.PartyReset()
    preview=true
    caption:SetText(L.testHint) caption:Show()
    for i,v in ipairs(cells) do
        local mark=({"P","D","M"})[(i-1)%3+1]
        v:SetText(i..mark) v:SetTextColor(unpack(tint[mark])) v:Show()
    end
end
function ns.GroupDirty(unit)
    if not ns.Readable(unit) or type(unit)~="string" then return end
    if unit=="player" or unit:match("^party%d+$") or unit:match("^raid%d+$") then
        changes[unit]=true
        return ns.db.groupCues or ns.db.secureDispel or ns.db.secureBless
    end
end
local function drawGrid(s)
    if preview then return end
    local raid=s.grouped and get(IsInRaid)==true
    local mode=s.grouped and (raid and "raid" or "party")
    if mode~=layout then
        if layout then ns.HideGroupButtons() end
        layout,dirty=mode,true
    end
    -- A player aura event in solo combat cannot change a roster cell.
    -- Keep the full invalidation path on transitions and first draw.
    if not dirty and not s.grouped then
        for unit in pairs(changes) do changes[unit]=nil end
        return
    end
    if not dirty and not next(changes) then return end
    local count=0
    local enabled=s.grouped and (s.cfg.groupCues or s.cfg.secureDispel) and (s.known.purify or s.known.cleanse)
    local check=s.grouped and not s.combat and not s.pp and (s.cfg.groupCues or s.cfg.secureBless)
    local me=raid and num(get(UnitInRaid,"player"))
    missingCount=0
    for i,f in ipairs(cells) do
        local unit,label=slotUnit(raid,i)
        if dirty or unit and changes[unit] or me==i and changes.player then
            local mark=enabled and unit and iconUnit(unit)
            local color=mark and tint[mark:sub(1,1)]
            missing[i]=check and unit and unit~="player" and (not raid or me and i~=me) and missingBlessing(unit) or nil
            if mark and s.cfg.groupCues then
                local slot=raid and i or (i==1 and "*" or i-1)
                f:SetText(slot..mark) f:SetTextColor(unpack(color)) f:Show()
            else f:Hide() end
            if s.grouped and unit and (s.cfg.secureDispel or s.cfg.secureBless) then
                local blessing=missing[i]
                if check and (unit=="player" or i==me) and s.cfg.secureBless then
                    if s.cfg.blessing=="auto" and s.ppBlessing=="off" then
                        blessing=missingBlessing("player")
                    elseif s.blessed==false and not s.temporaryBlessing then
                        blessing=s.preferredBlessing
                    end
                end
                ns.GroupButton(s,i,unit,label,mark,blessing,color)
            end
        end
        if missing[i] then missingCount=missingCount+1 end
        if f:IsShown() then count=count+1 end
    end
    dirty=false
    for unit in pairs(changes) do changes[unit]=nil end
    if count>0 then caption:SetText(L.dispelHint..L.groupMore) caption:Show() else caption:Hide() end
end
local function threat(unit)
    if not UnitDetailedThreatSituation or not C_Secrets or
        get(C_Secrets.ShouldUnitThreatStateBeSecret,unit,"target")~=false then return end
    local ok,tank,status,scale=pcall(UnitDetailedThreatSituation,unit,"target")
    if not ok or not ns.Readable(tank) or type(tank)~="boolean" or not num(status) then return end
    local value=num(scale)
    if value and value>=0 and value<10000 then return tank,math.floor(value+.5) end
    return tank
end
local function subgroup(i)
    if not i or not GetRaidRosterInfo then return end
    local ok,_,_,group=pcall(GetRaidRosterInfo,i)
    if ok then return num(group) end
end
local function groupUnits()
    if members then return members end
    members={}
    if get(IsInRaid)==true then
        local me=num(get(UnitInRaid,"player"))
        local group=subgroup(me)
        if group then
            for i=1,40 do
                if i~=me and subgroup(i)==group then members[#members+1]={"R"..i,"raid"..i} end
                if #members>=4 then break end
            end
        end
    else
        for i=1,4 do members[i]={"P"..i,"party"..i} end
    end
    return members
end
local blessings={
    [25782]="might",[25916]="might",[25894]="wisdom",[25918]="wisdom",[25898]="kings",
    [1038]="groupSalvation",[25895]="groupSalvation",[19977]="groupLight",[19978]="groupLight",
    [19979]="groupLight",[25890]="groupLight",
}
for _,family in ipairs({"might","wisdom","kings"}) do
    for _,id in ipairs(ns.ranks[family]) do blessings[id]=family end
end
for _,id in ipairs({20911,20912,20913,20914,25899}) do blessings[id]="groupSanctuary" end
for _,id in ipairs({1022,5599,10278,1044,6940,20729}) do blessings[id]="temporary" end
local physical={"might","kings"}
local caster={"wisdom","kings"}
local hybrid={"kings","wisdom","might"}
local order={WARRIOR=physical,ROGUE=physical,PRIEST=caster,MAGE=caster,WARLOCK=caster,
    HUNTER={"might","wisdom","kings"},TANK={"kings","might","wisdom"},HEALER=caster}
local function choose(unit,class,present)
    if not class then return true end
    local role=get(UnitGroupRolesAssigned,unit)
    for _,choice in ipairs(order[role] or order[class] or hybrid) do
        if ns.book.known[choice] and not (present and present[choice]) then return choice end
    end
    if not present then return true end
end
missingBlessing=function(unit)
    if not C_Secrets or not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex or not canaccesstable
        or get(UnitExists,unit)~=true or get(UnitIsDeadOrGhost,unit)~=false
        or UnitIsConnected and get(UnitIsConnected,unit)~=true then return end
    local class=ns.GroupClass(unit)
    local assigned=ns.GroupAssignment(unit,class)
    if assigned=="off" then return end
    local present
    for i=1,40 do
        if get(C_Secrets.ShouldUnitAuraIndexBeSecret,unit,i,"HELPFUL")~=false then return end
        local ok,a=pcall(C_UnitAuras.GetAuraDataByIndex,unit,i,"HELPFUL")
        if not ok or not ns.Readable(a) then return end
        if a==nil then return assigned or choose(unit,class,present) end
        if type(a)~="table" or not canaccesstable(a) or not num(a.spellId) then return end
        local family=blessings[a.spellId]
        if family then
            if family=="temporary" or family==assigned then return end
            -- Only complement another paladin's confirmed blessing. An
            -- unreadable source must never make us replace our own buff.
            if not assigned then
                if not class or not ns.Readable(a.sourceUnit) or type(a.sourceUnit)~="string" or
                    not (a.sourceUnit:match("^party%d+$") or a.sourceUnit:match("^raid%d+$")) or
                    get(C_Secrets.ShouldUnitComparisonBeSecret,a.sourceUnit,"player")~=false or
                    get(UnitIsUnit,a.sourceUnit,"player")~=false then return end
                present=present or {}
                present[family]=true
            end
        end
    end
end
function ns.BlessingReport()
    if ns.PallyPower() then return ns.Say(L.ppActive) end
    ns.GroupReport()
    local missing={}
    if get(IsInGroup)==true then
        local raid=get(IsInRaid)==true
        local me=raid and num(get(UnitInRaid,"player"))
        for i=raid and 1 or 2,raid and 40 or 5 do
            local unit,label=slotUnit(raid,i)
            local b=(not raid or me and i~=me) and missingBlessing(unit)
            if b then missing[#missing+1]=label..(L[b] and " "..L[b] or "") end
        end
    end
    ns.Say(#missing==0 and L.noMissing or L.needsBuff..table.concat(missing,", "))
end
local function partyThreat(s,tank,percent)
    if s.cfg.threat=="off" or s.cfg.threat=="auto" and s.role~="tank" then return end
    local n=0
    local function add(name,aggro,value)
        if not aggro and not value then return end
        n=n+1
        local color=aggro and "58beff" or value>=90 and "ff7955" or value>=70 and "ffcf58" or "dadada"
        roster[n]="|cff"..color..name.." "..(aggro and "TANK" or value.."%").."|r"
    end
    add("You",tank,percent)
    for _,row in ipairs(groupUnits()) do
        if get(UnitExists,row[2])==true then add(row[1],threat(row[2])) end
    end
    if n>0 then return table.concat(roster,"   ",1,n) end
end
function ns.PallyPower()
    return ns.db.followPP and get(IsInGroup)==true and get(C_AddOns and C_AddOns.IsAddOnLoaded,"PallyPower")==true
end
function ns.PartySnapshot(s)
    s.grouped=get(IsInGroup)==true
    s.pp=s.grouped and ns.PallyPower()
    ns.GroupAdvice(s)
    if not (s.grouped and s.valid and s.combat) then holding,lostAt=nil,nil return end
    local tank,pct=threat("player")
    if holding and tank==false then lostAt=s.now end
    if tank~=false then lostAt=nil end
    holding=tank
    s.heldByPlayer=tank
    if lostAt and s.now-lostAt<3 and s.role=="tank" and not s.cfg.offtank then
        s.lostAggro,s.threatEnd=true,lostAt+3
    end
    s.threatText=partyThreat(s,tank,pct)
end
function ns.PartyDisplay(s)
    if s.pause=="HIDDEN" then return ns.PartyReset() end
    drawGrid(s)
    ns.GroupReminder(s,missingCount)
    ns.threatList=s.threatText
    if s.threatText then threatText:SetText(s.threatText) threatText:Show() else threatText:Hide() end
end
