-- Assignment protocol and class IDs adapted from ForeverRet's PallyPowerSync
-- (MIT, see ForeverRet-LICENSE.txt). No roster data goes in SavedVariables.
local _,ns=...
local get,num,L=ns.GetPublic,ns.Number,ns.L
local strings={
    groupAssigned="Assigned   %s",groupRestore="Restore %s",groupMissing="Blessings missing   %d",
    groupSyncWait="Listening for PallyPower assignments.",groupSyncOff="PallyPower sync unavailable.",
    groupFP="ForeverPower",groupRaidFire="Fire Resistance for this raid",
    groupClick="Left click   %s",groupMore="   ·   + Multiple",
    groupUnsupported="Secure group buttons unavailable. Use your spellbook or action bar.",
    groupSalvation="Salvation",groupLight="Light",groupSanctuary="Sanctuary",
    groupShadow="Shadow Resistance",groupFrost="Frost Resistance",
}
for key,value in pairs(strings) do L[key]=L[key] or value end

local classes={"WARRIOR","ROGUE","PRIEST","DRUID","PALADIN","HUNTER","MAGE","WARLOCK","SHAMAN"}
local cid={}
for i,class in ipairs(classes) do cid[class]=i end
local blessings={"wisdom","might","kings","groupSalvation","groupLight","groupSanctuary"}
local fpSpecial={salvation="groupSalvation",light="groupLight",sanctuary="groupSanctuary"}
local auras={"devotion","retribution","concentration","groupShadow","groupFrost","resistance","sanctity"}
local prefix="PLPWR"
local byClass,byName,aura={},{}
local events,queue,channel,pending,nextRequest,registered,deferred
local restoreUntil,lastBlessing,lastAura,lastRaid

local function clean(v)
    if ns.Readable(v) and type(v)=="string" and #v>0 and #v<=100 and not v:find("[|@%c]") then return v end
end
local function key(v)
    if clean(v) then return (v:gsub("_"," "):lower()) end
end
local function public(unit)
    return get(C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret,unit)==false
end
function ns.GroupClass(unit)
    if not public(unit) then return end
    local ok,_,c=pcall(UnitClass,unit)
    if ok and clean(c) and cid[c] then return c end
end
function ns.GroupName(unit)
    if public(unit) then return clean(get(GetUnitName,unit,true)) or clean(get(UnitName,unit)) end
end
local function matches(unit,k)
    if not k or not public(unit) then return false end
    local full=key(ns.GroupName(unit))
    if full==k then return true end
    local ok,name,realm=pcall(UnitFullName or UnitName,unit)
    if ok and clean(name) then
        if k==key(name) then return true end
        realm=clean(realm) or clean(get(GetNormalizedRealmName))
        if realm and k==key(name.."-"..realm) then return true end
    end
    return false
end
local function member(k)
    if not k then return end
    if matches("player",k) then return "player" end
    local raid=get(IsInRaid)==true
    for i=1,raid and 40 or 4 do
        local unit=(raid and "raid" or "party")..i
        if get(UnitExists,unit)==true and matches(unit,k) then return unit end
    end
end
-- Normalize short and realm-qualified names to the same roster identity.
-- Keep the full realm when present, even when the UI drops the suffix.
local function rosterKey(unit)
    if not unit or not public(unit) then return end
    local ok,name,realm=pcall(UnitFullName or UnitName,unit)
    if ok and clean(name) and clean(realm) then return key(name.."-"..realm) end
    return key(ns.GroupName(unit))
end
local function fp()
    local api=ForeverPowerAPI
    if ns.db.followPP and ns.Readable(api) and type(api)=="table" and canaccesstable and canaccesstable(api)
        and type(api.GetMyAssignment)=="function" and get(api.IsActive)==true then return api end
end
local function mine(name)
    return matches("player",key(name))
end
local function clear()
    byClass,byName,aura={},{},nil
end
local function parse(msg,sender)
    if msg=="CLEAR" then clear() return true end
    local cmd,data=msg:match("^(%u+) (.+)$")
    if not cmd then return end
    if cmd=="ASSIGN" then
        local name,c,b=data:match("^(.+) ([1-9]) ([0-6])$")
        if mine(name) then byClass[tonumber(c)]=tonumber(b) return true end
    elseif cmd=="MASSIGN" then
        local name,b=data:match("^(.+) ([0-6])$")
        if mine(name) then for i=1,9 do byClass[i]=tonumber(b) end return true end
    elseif cmd=="PASSIGN" or cmd=="SELF" and sender=="player" then
        -- Only the first nine class slots apply on Forever. Some peers
        -- include additional slots or another @-delimited protocol field.
        local name,values=data:match("^([^@]*)@([^@]+)")
        if values and #values>=9 and values:match("^[0-6n]+$") and (cmd=="SELF" or mine(name)) then
            for i=1,9 do byClass[i]=tonumber(values:sub(i,i)) or 0 end
            return true
        end
    elseif cmd=="NASSIGN" then
        local changed
        for entry in data:gmatch("[^@]+") do
            local name,c,target,b=entry:match("^(%S+) ([1-9]) (%S+) ([0-6])$")
            local targetKey=mine(name) and rosterKey(member(key(target)))
            if targetKey then
                byName[targetKey]=b~="0" and {tonumber(c),tonumber(b)} or nil
                changed=true
            end
        end
        return changed
    elseif cmd=="AASSIGN" then
        local name,a=data:match("^(.+) ([0-7])$")
        if mine(name) then aura=tonumber(a) return true end
    elseif cmd=="ASELF" and sender=="player" then
        local a=data:match("@([0-7])@") or data:match("@([0-7])$")
        if a then aura=tonumber(a) return true end
    end
end

local function activeChannel()
    if not ns.db.enabled or not ns.db.syncPP or get(IsInGroup)~=true or not C_ChatInfo
        or get(C_AddOns and C_AddOns.IsAddOnLoaded,"PallyPower")==true then return end
    if get(IsInGroup,LE_PARTY_CATEGORY_INSTANCE or 2)==true and get(IsInGroup,LE_PARTY_CATEGORY_HOME or 1)==false then
        return "INSTANCE_CHAT"
    end
    return get(IsInRaid)==true and "RAID" or "PARTY"
end
local function request()
    pending=nil
    if not channel or channel~=activeChannel() then return end
    if get(InCombatLockdown)~=false then deferred=true return end
    if get(C_ChatInfo.InChatMessagingLockdown)~=false then return end
    nextRequest=GetTime()+30
    get(C_ChatInfo.SendAddonMessage,prefix,"REQ",channel)
end
local function refresh()
    local current=activeChannel()
    if current==channel then return end
    local convert=channel and current and channel~="INSTANCE_CHAT" and current~="INSTANCE_CHAT"
    channel=current
    if convert then return end
    if pending then pending:Cancel() pending=nil end
    deferred=nil
    clear()
    if not current then return end
    if not registered then
        local code=get(C_ChatInfo.RegisterAddonMessagePrefix,prefix)
        registered=code==0 or code==1 or code==true
        if registered then events:RegisterEvent("CHAT_MSG_ADDON") end
    end
    if not registered then return end
    -- No names, group data or assignments sent. Never request in lockdown.
    pending=C_Timer.NewTimer(math.max(3,(nextRequest or 0)-GetTime()),request)
end
function ns.GroupChanged()
    restoreUntil=nil
    refresh()
end
function ns.GroupStart(callback)
    queue=callback
    events=CreateFrame("Frame")
    for _,e in ipairs({"GROUP_ROSTER_UPDATE","GROUP_LEFT","PLAYER_ENTERING_WORLD","ADDON_LOADED",
        "UNIT_FLAGS","UNIT_CONNECTION","UNIT_NAME_UPDATE","PLAYER_REGEN_ENABLED"}) do
        events:RegisterEvent(e)
    end
    events:SetScript("OnEvent",function(_,e,p,msg,dist,sender)
        if e=="UNIT_FLAGS" or e=="UNIT_CONNECTION" or e=="UNIT_NAME_UPDATE" then
            if ns.db.enabled and ns.GroupDirty(p) then queue() end
            return
        elseif e=="PLAYER_REGEN_ENABLED" then
            if deferred then deferred=nil request() end
            return
        elseif e=="CHAT_MSG_ADDON" then
            if not channel or get(C_ChatInfo.InChatMessagingLockdown)~=false
                or not ns.Readable(p) or p~=prefix or not ns.Readable(dist)
                or (dist~=channel and dist~="WHISPER") or not ns.Readable(msg) or type(msg)~="string"
                or #msg>255 or msg:find("[|%c]") or activeChannel()~=channel then return end
            local unit=member(key(sender))
            if not unit or not parse(msg,unit) then return end
        else
            if e=="ADDON_LOADED" and (not ns.Readable(p) or p~="PallyPower" and p~="ForeverPower") then return end
            if e=="GROUP_LEFT" then
                channel,deferred=nil,nil
                if pending then pending:Cancel() pending=nil end
                clear()
            else refresh() end
            if e=="PLAYER_ENTERING_WORLD" then restoreUntil=nil end
        end
        ns.GroupRefresh()
        ns.InvalidateBuffs()
        queue()
    end)
    refresh()
end

local function assignment(unit,class,api)
    if api then
        local value=clean(get(api.GetMyAssignment,class))
        value=value and value:lower()
        if value=="kings" or value=="might" or value=="wisdom" then return value end
        return fpSpecial[value] or "off"
    end
    if not channel then return end
    local c=cid[class]
    if not c then return end
    if next(byName) then
        local row=byName[rosterKey(unit)]
        if row and row[1]==c then return blessings[row[2]] end
    end
    if byClass[c]~=nil then return blessings[byClass[c]] or "off" end
end
function ns.GroupAssignment(unit,class)
    if class then return assignment(unit,class,fp()) end
end
-- ForeverPower has no required change event. Compare all class assignments
-- on group refreshes, before collapsing assignment-only spells to "off".
local fpClasses={}
local function refreshFP(s,api)
    if s.combat or not (s.cfg.secureBless or s.cfg.groupCues) then return end
    if not api and not next(fpClasses) then return end
    local changed=false
    for _,class in ipairs(classes) do
        local value=api and assignment(nil,class,api) or nil
        if fpClasses[class]~=value then
            fpClasses[class]=value
            changed=true
        end
    end
    if changed then ns.GroupRefresh() end
end
function ns.GroupAdvice(s)
    if s.grouped then
        refresh()
        if not s.pp then
            local api=fp()
            refreshFP(s,api)
            local b=assignment("player","PALADIN",api)
            local a=channel and auras[aura]
            if b then s.ppBlessing=ns.ranks[b] and b or "off" end
            if a then s.ppAura=ns.ranks[a] and a or "off" end
            local label=b and b~="off" and L[b]
            if a then label=label and (L[a].." · "..label) or L[a] end
            if label then s.groupReminder=L.groupAssigned:format(label) end
        end
    elseif channel then refresh() end
    if s.cfg.raidAura and s.cfg.aura=="auto" and not s.pp and not s.ppAura and s.known.resistance and GetInstanceInfo then
        local ok,_,_,_,_,_,_,_,id=pcall(GetInstanceInfo)
        if ok and (num(id)==409 or num(id)==249) then s.raidAura="resistance" end
    end
    -- A local assignment or zone can change without a player aura event.
    if lastBlessing~=s.ppBlessing or lastAura~=s.ppAura or lastRaid~=s.raidAura then
        lastBlessing,lastAura,lastRaid=s.ppBlessing,s.ppAura,s.raidAura
        ns.InvalidateBuffs("player")
        ns.GroupRefresh()
    end
end
function ns.RestorePending()
    return restoreUntil~=nil
end
function ns.GroupReminder(s,count)
    local k=s.preferredBlessing
    if not s.cfg.rebless or s.cfg.blessing=="off" or s.pp and s.cfg.blessing=="auto" then
        restoreUntil=nil
    elseif s.temporaryBlessing then
        restoreUntil=s.now+45
    elseif restoreUntil and (s.now>=restoreUntil or s.blessed) then
        restoreUntil=nil
    elseif restoreUntil and s.temporaryBlessing==false and s.blessed==false and k and s.known[k] then
        s.groupReminder=L.groupRestore:format(L[k])
        s.restoreUntil=restoreUntil
        return
    end
    if s.raidAura and s.hasAura==false and not s.combat
        and not (s.occupiedAuras and s.occupiedAuras.resistance) then s.groupReminder=L.groupRaidFire
    elseif count>0 and s.cfg.groupCues and not s.combat and not s.groupReminder then
        s.groupReminder=L.groupMissing:format(count)
    end
end
function ns.GroupReport()
    if get(IsInGroup)~=true then return end
    local api=fp()
    if api then ns.Say(L.groupFP.."   "..L[assignment("player","PALADIN",api)]) end
    if not ns.db.syncPP then return end
    if not channel or not registered then return ns.Say(L.groupSyncOff) end
    local rows={}
    for i,class in ipairs(classes) do
        local b=blessings[byClass[i]]
        if b then rows[#rows+1]=((LOCALIZED_CLASS_NAMES_MALE or {})[class] or class).." · "..L[b] end
    end
    if auras[aura] then rows[#rows+1]=L[auras[aura]] end
    for k,row in pairs(byName) do
        local unit=member(k)
        if unit then rows[#rows+1]=unit.." · "..L[blessings[row[2]]] end
    end
    ns.Say(#rows>0 and L.groupAssigned:format(table.concat(rows,", ")) or L.groupSyncWait)
end
