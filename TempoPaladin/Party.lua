-- Passive indicators. Roster slots are transient. No names, assignments
-- or unit identities are persisted or broadcast.
local _,ns=...
local get,num,L=ns.GetPublic,ns.Number,ns.L
local cells,roster,dirty={}, {},true
local threatText,caption,preview,holding,lostAt
local members
local changes={}
local danger={Poison="P",Disease="D",Magic="M"}
local tint={P={.46,1,.49},D={1,.69,.33},M={.4,.78,1}}
local function iconUnit(unit)
    if not (C_Secrets and C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
    if get(UnitExists,unit)~=true or get(UnitIsDeadOrGhost,unit)~=false then return end
    for i=1,32 do
        if get(C_Secrets.ShouldUnitAuraIndexBeSecret,unit,i,"HARMFUL")~=false then return end
        local a=get(C_UnitAuras.GetAuraDataByIndex,unit,i,"HARMFUL")
        if not a or type(a)~="table" or not canaccesstable or not canaccesstable(a) then return end
        local kind=a.dispelName
        if ns.Readable(kind) and danger[kind] and (kind~="Magic" or ns.book.known.cleanse) then return danger[kind] end
    end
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
    for unit in pairs(changes) do changes[unit]=nil end
    dirty,holding,lostAt,preview=true,nil,nil,nil
    ns.threatList=nil
    if threatText then
        threatText:Hide() caption:Hide()
        for _,v in ipairs(cells) do v:Hide() end
    end
end
function ns.PartyPreview()
    if InCombatLockdown() then return end
    if preview then ns.PartyReset() return end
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
        return ns.db.groupCues
    end
end
local function drawGrid(s)
    if preview or not dirty and not next(changes) then return end
    local count=0
    local enabled=s.grouped and s.cfg.groupCues and (s.known.purify or s.known.cleanse)
    local raid=enabled and get(IsInRaid)==true
    local me=raid and changes.player and num(get(UnitInRaid,"player"))
    for i,f in ipairs(cells) do
        local unit=raid and "raid"..i or (i==1 and "player" or i<6 and "party"..(i-1))
        if dirty or unit and changes[unit] or me==i then
            local mark=enabled and unit and iconUnit(unit)
            if mark then
                local slot=raid and i or (i==1 and "*" or i-1)
                f:SetText(slot..mark) f:SetTextColor(unpack(tint[mark])) f:Show()
            else f:Hide() end
        end
        if f:IsShown() then count=count+1 end
    end
    dirty=false
    for unit in pairs(changes) do changes[unit]=nil end
    if count>0 then caption:SetText(L.dispelHint) caption:Show() else caption:Hide() end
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
local blessings={}
for _,family in ipairs({"might","wisdom","kings"}) do
    for _,id in ipairs(ns.ranks[family]) do blessings[id]=true end
end
for _,id in ipairs({20911,20912,20913,20914,25782,25916,25894,25918,25898,25899,1022,5599,10278,1044,6940,20729}) do
    blessings[id]=true
end
local function missingBlessing(unit)
    if not C_Secrets or not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex or not canaccesstable
        or get(UnitIsDeadOrGhost,unit)~=false then return end
    for i=1,40 do
        if get(C_Secrets.ShouldUnitAuraIndexBeSecret,unit,i,"HELPFUL")~=false then return end
        local ok,a=pcall(C_UnitAuras.GetAuraDataByIndex,unit,i,"HELPFUL")
        if not ok or not ns.Readable(a) then return end
        if a==nil then return true end
        if type(a)~="table" or not canaccesstable(a) or not num(a.spellId) or blessings[a.spellId] then return end
    end
end
function ns.BlessingReport()
    if ns.PallyPower() then return ns.Say(L.ppActive) end
    local missing={}
    if get(IsInGroup)==true then
        for _,row in ipairs(groupUnits()) do
            if get(UnitExists,row[2])==true and missingBlessing(row[2]) then missing[#missing+1]=row[1] end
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
    ns.threatList=s.threatText
    if s.threatText then threatText:SetText(s.threatText) threatText:Show() else threatText:Hide() end
end
