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

-- Offer only distinct actions already usable at this snapshot. Cumulative
-- spending, seal time, lifetime and the visible screen can each shorten it.
local plans={BLOCK={"consecrate","judge","strike","exorcism"},AREA={"judge","strike","exorcism"},
    JUDGE={"strike","exorcism"},STRIKE={"judge","exorcism"},FINISH={"judge","strike","exorcism"}}
local function advanced(s,key,why)
    local plan=plans[why]
    if not plan or s.hold or not s.combat or not s.melee or s.cast or s.danger or not s.health or not s.targetHP
        or not s.mana or not s.floor or not s.cost[key] or not s.left or s.nearbyControl or s.targetHP<=.08 then return end
    local balance=s.mana-s.cost[key]
    local a,b,c,d,n=nil,nil,nil,nil,0
    for _,k in ipairs(plan) do
        if n>=(ns.queueLimit or 0) then break end
        if s.ready[k] and s.cost[k] and (k~="judge" or s.active=="command" or s.active=="righteous")
            and (k~="exorcism" or s.undeadOrDemon and s.cfg.exorcism)
            and (k~="consecrate" or s.pack and s.cfg.strategy=="aoe") then
            local delay=(n+1)*1.5+s.cfg.response/1000
            if balance-s.cost[k]<s.floor or delay+s.cfg.refresh>=s.left or s.ttk and delay>=s.ttk then break end
            n,balance=n+1,balance-s.cost[k]
            if n==1 then a=k elseif n==2 then b=k elseif n==3 then c=k else d=k end
        end
    end
    return a,b,c,d
end
function ns.ForecastQueue(s,key,why)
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
