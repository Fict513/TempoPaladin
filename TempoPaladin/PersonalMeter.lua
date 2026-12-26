-- Adapted from SinisterTempo Outcomes. Never use group totals, pet totals,
-- a stale session or a creature health delta as personal damage.
local _,ns=...
local baseline,token
local abs,max=math.abs,math.max
local function readable(x)
    return issecretvalue and not issecretvalue(x) and canaccessvalue and canaccessvalue(x)
end
local function number(x)
    if readable(x) and type(x)=="number" and x>=0 and x<math.huge then return x end
end
local function plain(t)
    return readable(t) and type(t)=="table" and canaccesstable and canaccesstable(t)
end
local function query(f,...)
    if not f then return end
    local ok,v=pcall(f,...)
    if ok and readable(v) then return v end
end
local function outside()
    return C_DamageMeter and Enum and Enum.DamageMeterType and not InCombatLockdown()
        and query(UnitAffectingCombat,"player")==false and query(C_DamageMeter.IsDamageMeterAvailable)==true
end
-- Keep a set of IDs only in memory. A new, unique session with matching
-- duration is required before reading this player's spell totals.
local function sessions()
    if not outside() then return end
    local list=query(C_DamageMeter.GetAvailableCombatSessions)
    if not plain(list) or #list>256 then return end
    local seen={}
    for i=1,#list do
        local row=list[i]
        if not plain(row) then return end
        local id=number(row.sessionID)
        if not id or id<=0 or seen[id] then return end
        seen[id]=number(row.durationSeconds) or -1
    end
    return seen
end
local function spells(id)
    local kind=Enum.DamageMeterType.DamageDone
    if not number(kind) then return end
    local session=query(C_DamageMeter.GetCombatSessionFromID,id,kind)
    if not plain(session) or not plain(session.combatSources) or #session.combatSources>100 then return end
    local guid
    for _,v in ipairs(session.combatSources) do
        if not plain(v) or not readable(v.isLocalPlayer) then return end
        if v.isLocalPlayer==true then
            if guid or not readable(v.sourceGUID) or type(v.sourceGUID)~="string" or v.sourceGUID=="" then return end
            guid=v.sourceGUID
        end
    end
    if not guid then return end
    local data=query(C_DamageMeter.GetCombatSessionSourceFromID,id,kind,guid,nil)
    if not plain(data) or not plain(data.combatSpells) or #data.combatSpells>256 then return end
    local totals={}
    for _,row in ipairs(data.combatSpells) do
        if not plain(row) then return end
        local spell,total=number(row.spellID),number(row.totalAmount)
        if not spell or not total or totals[spell] then return end
        totals[spell]=total
    end
    return totals
end

function ns.MeterReset()
    token,baseline=nil,nil
    if ns.db.playbook and ns.db.enabled then baseline=sessions() end
end
function ns.MeterFinish(row,elapsed)
    if not ns.db.playbook or not ns.db.enabled or not C_DamageMeter then return end
    -- A new combat, zone or privacy change cancels the pending association.
    local old=baseline
    baseline=nil
    local current={}
    token=current
    C_Timer.NewTimer(.5,function()
        if token~=current then return end
        ns.MeterReset()
        if not old or not baseline or not row or elapsed<1 then return end
        local id
        for k,duration in pairs(baseline) do
            if not old[k] then
                if id or duration<=0 or abs(duration-elapsed)>max(1,elapsed*.15) then return end
                id=k
            end
        end
        if not id then return end
        local totals=spells(id)
        if not totals then return end
        local amount=0
        for _,value in pairs(totals) do amount=amount+value end
        local dps=amount/baseline[id]
        if dps>0 and dps<1e8 then row.dps=dps end
    end)
end
function ns.MeterStart()
    if token then token,baseline=nil,nil end
end
