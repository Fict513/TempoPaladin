-- Paladin Cadence uses a main-hand clock and a five-second regeneration
-- window. Neither the window nor a target event proves a mana gain or hit.
local _,ns=...
local fmt,min,max=string.format,math.min,math.max
local disruption,watch,encounter,observed
local pair,reverse,quiet
local miss,dodge,parry=0,0,0
function ns.ClockModel() return miss,dodge,parry end
function ns.ClockCommand(arg)
    if arg=="reset" then
        miss,dodge,parry=0,0,0
        ns.SetOption("response",ns.defaults.response)
    else
        local a,b,c,d=arg:match("^model (%d+) (%d+) (%d+) (%d+)$")
        a,b,c,d=tonumber(a),tonumber(b),tonumber(c),tonumber(d)
        if not a or a+b+c>=100 or not ns.ValidOption("response",d) then
            return ns.Say("/tpal clocks model MISS DODGE PARRY RESPONSE_MS  ·  clocks reset")
        end
        miss,dodge,parry=a,b,c
        ns.SetOption("response",d)
    end
    ns.Say(fmt("Trials only   %d%% miss  ·  %d%% dodge  ·  %d%% parry",miss,dodge,parry))
end
function ns.ClockReset(event)
    pair,reverse,quiet,disruption,encounter=nil,nil,nil,nil,nil
    if event=="ADDON_RESTRICTION_STATE_CHANGED" or event=="PLAYER_LEAVING_WORLD"
        or event=="off" or event=="PLAYER_ENTERING_WORLD" then watch,observed=nil,nil end
end
function ns.Disruption(kind)
    if not ns.Readable(kind) or (kind~="MISS" and kind~="PARRY" and kind~="IMMUNE" and kind~="DODGE") then return end
    ns.ClearSwing()
    ns.EchoMiss(kind)
    disruption=GetTime()+min(.65,.25+ns.db.response/1000)
    return true
end
function ns.EncounterTarget(s)
    if disruption and disruption>s.now then
        s.recheck=disruption
        s.swingEnd,s.swingDuration,s.swingConfirmed=nil,nil,nil
    end
    if not s.valid or not s.combat then return end
    if encounter==nil then
        local get=ns.GetPublic
        local guid=C_Secrets and get(C_Secrets.ShouldUnitIdentityBeSecret,"target")==false and get(UnitGUID,"target")
        local id=type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        encounter=ns.roster[id] or false
    end
    s.encounter=encounter or nil
    if encounter then observed=encounter end
end
local function readThreat()
    if not C_Secrets or ns.GetPublic(IsInGroup)~=true or
        ns.GetPublic(C_Secrets.ShouldUnitThreatStateBeSecret,"player","target")~=false then return end
    return ns.Number(ns.GetPublic(UnitThreatSituation,"player","target"))
end
function ns.AssessCast(s)
    local e=s.encounter
    local warning=e and e.spell and s.castID==e.spell and s.castEnd and e.warning
    if warning then s.warning=warning end
    if s.cast and (s.priorityCast or s.healing or warning) then
        local response=s.cfg.response/1000
        local left=s.castEnd and s.castEnd-s.now
        local wait=s.ready.stun and 0 or s.stunEnd and s.stunEnd-s.now
        local margin=left and wait and left-wait-response
        local status=not s.known.stun and "Hammer of Justice unlearned"
            or s.stunRange==false and "Outside stun range"
            or s.stunRange~=true and "Stun range unknown"
            or s.ready.stun and "Hammer of Justice ready"
            or wait and fmt("Cooldown %.2fs",wait) or "Stun readiness unknown"
        local line=margin and fmt("Time to spare %+.2fs",margin) or "Time to spare unknown"
        local backup=not s.ready.stun or not margin or margin<=0
        watch={fmt("Observed %s  ·  %s",s.castID and "#"..s.castID or "cast",s.healing and "heal" or "priority"),
            status,line..fmt("  ·  Budget %d ms",s.cfg.response),
            backup and "Check backup control or defense." or "Check stun immunity and your assignment.",
            e and e.name or "No matching encounter",warning or e and e.hint or "Only readable target casts are timed."}
        if backup then s.warning=s.warning or "Check backup control" end
        if left and left>response then s.responseAt=s.castEnd-response end
    end
    if not s.cfg.warnings or s.cfg.cockpit=="minimal" then return end
    local threat=s.combat and s.valid and readThreat()
    if s.danger then s.warning="Check health"
    elseif not s.warning then
        s.warning=s.nearbyControl and "Hold area damage" or threat and threat>=2 and "Check threat"
            or s.recheck and "Recheck swing" or s.floor and s.mana and s.mana<s.floor and "Below mana reserve"
    end
end
function ns.WatchLines()
    local t={}
    for i,v in ipairs(watch or {"No readable priority cast yet.","Use /tpal danger SPELLID to mark a cast."}) do t[i]=v end
    if observed then
        t[#t+1]="Last encounter  ·  "..observed.name
        t[#t+1]=observed.hint
    end
    return t
end
function ns.ClockLines()
    local s=ns.last or {}
    local function remaining(t) return t and t>GetTime() and fmt("%.2fs",t-GetTime()) or "—" end
    return {
        fmt("Main hand   %s  ·  %s",remaining(s.swingEnd),s.swingConfirmed and "confirmed" or "unconfirmed"),
        "Next mana regeneration window   "..remaining(s.regenAt),
        fmt("Seal   %s  ·  Earliest cooldown   %s",remaining(s.expires),remaining(s.cdEnd)),
        fmt("Response budget   %d ms",ns.db.response),
        fmt("Trials   %d%% miss  ·  %d%% dodge  ·  %d%% parry",miss,dodge,parry),
        "Use /tpal clocks model 5 3 2 300 to test different rates.",
        "Target avoidance clears the clock. It cannot identify the attacker."}
end

-- Use the same role rules at each projected time. Only include spells
-- positively checked by the adapter. Timings never replace live readiness.
-- Fallback lengths are from ForeverRet Data.lua, see ForeverRet-LICENSE.txt.
local lengths={judge=10,strike=10,crusaderStrike=6,wrath=6,holyShock=15,exorcism=15,
    holyShield=10,consecrate=8,holyWrath=60,cleave=math.huge}
local function duration(s,key)
    local learned=s.cfg.learnedCD
    local value=type(learned)=="table" and learned[key]
    if type(value)=="number" and value>1.6 and value<=3600 then return value end
    return lengths[key]
end
local function advance(s,sim,slot,gcd,when)
    local soonest=math.huge
    for k,due in pairs(when) do
        if k~="judge" then due=max(gcd,due) end
        soonest=min(soonest,max(slot,due))
    end
    -- Allow a short idle gap, but don't carry a snapshot far into a fight.
    if soonest>max(slot,gcd)+1.5 or soonest>s.now+6 then return end
    local delay=soonest-s.now
    local horizon=delay+s.cfg.response/1000
    if horizon+s.cfg.refresh>=sim.sealLife-1e-6 or s.ttk and horizon>=s.ttk then return end
    sim.now,sim.left=soonest,sim.sealLife-delay
    if s.ttk then sim.ttk=s.ttk-delay end
    if s.markLeft then sim.markLeft=s.markLeft-delay end
    if s.regenAt and soonest>=s.regenAt then sim.regenAt=false end
    for k,due in pairs(when) do
        sim.ready[k]=due<=soonest and (k=="judge" or gcd<=soonest)
    end
    return soonest
end
-- The projection is private to this synchronous chooser. No references to
-- it escape into the live snapshot, reports or subsequent frames.
local when,projection={},{}
local sim=setmetatable({ready={},floor=0},projection)
local function advanced(s,key,why)
    local life=s.left or s.estimatedSealEnd and s.estimatedSealEnd-s.now
    if not lengths[key] or why=="TAUNT" or why=="MARK" or not s.ready[key] or s.hold or not s.valid
        or not s.combat or not s.melee or not s.health or not s.targetHP or s.targetHP<=.08 or not s.active
        or not s.mana or not s.floor or not s.cost[key] or not life or s.nearbyControl or s.areaBlocked then return end
    local a,b,c,d
    for k in pairs(lengths) do
        when[k],sim.ready[k]=nil,nil
        if s.known[k] and s.cost[k] then when[k]=s.ready[k] and s.now or s.future[k] end
    end
    -- Reserve is checked against the whole sequence after each choice.
    -- Never substitute an unrelated cheaper spell after a failed budget.
    projection.__index=s
    sim.sealLife,sim.mana=life,s.mana
    sim.holyShieldUp,sim.ttk,sim.markLeft,sim.regenAt=nil,nil,nil,nil
    local at,gcd=s.now,s.gcdEnd or s.now
    for i=1,min(4,ns.queueLimit or 0) do
        sim.mana=sim.mana-s.cost[key]
        if sim.mana<s.floor then break end
        when[key]=at+duration(s,key)
        if key~="judge" then gcd=at+1.5 end
        if key=="holyShield" then sim.holyShieldUp=true end
        -- Judgement does not start or clear an existing global cooldown.
        -- The reaction gap is shared. Only on-GCD actions wait for gcd.
        at=advance(s,sim,at+.1,gcd,when)
        if not at then break end
        key=ns.Choose(sim)
        if not lengths[key] or not sim.ready[key] or sim.mana-s.cost[key]<s.floor then break end
        if i==1 then a=key elseif i==2 then b=key elseif i==3 then c=key else d=key end
    end
    projection.__index=nil
    return a,b,c,d
end
function ns.ForecastQueue(s,key,why)
    if why=="ECHO" then s.echoPhase,s.echoFrom,s.echoTo="UNLEASH",s.active,key end
    if s.twistGuard or s.echoPhase then return end
    if s.cfg.cockpit=="minimal" or s.recheck or s.cast or s.danger then return end
    local a,b,c,d
    if s.cfg.cockpit=="advanced" then a,b,c,d=advanced(s,key,why)
    else a,b=ns.FollowUp(s,key,why) end
    if not a then return end
    -- Suppress an A/B/A reversal without delaying the actual first icon.
    if pair and pair.key==a and pair.next==key and s.now-pair.at<.55 then
        if reverse and s.now-reverse<.55 then quiet=s.now+.55 end
        reverse=s.now
    end
    if not pair or pair.key~=key or pair.next~=a then pair={key=key,next=a,at=s.now} end
    if quiet and s.now<quiet then s.quiet=quiet return end
    return a,b,c,d
end
