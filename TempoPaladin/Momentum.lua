local _,ns=...
local L=ns.L
local xp,pull,previous,chain,samples=nil,nil,nil,nil,{}
local totals={kills=0,combat=0,returns=0,gap=0,holds=0}
local function push(list,value,limit)
    if #list==limit then table.remove(list,1) end
    list[#list+1]=value
end

local function median(values)
    local sorted={}
    for i,value in ipairs(values) do sorted[i]=value end
    table.sort(sorted)
    return sorted[math.floor((#sorted+1)/2)]
end

function ns.SampleXP()
    local get=ns.GetPublic
    local current=ns.Number(get(UnitXP,"player"))
    local cap=ns.Number(get(UnitXPMax,"player"))
    local level=ns.Number(get(UnitLevel,"player"))
    if not ns.db.enabled or not current or not cap or not level or level<1
        or current<0 or cap<=0 or cap==math.huge or current>cap then
        xp=nil
        ns.RouteSample()
        return
    end
    local gain
    if xp then
        if level==xp.level and cap==xp.cap and current>=xp.current then
            gain=current-xp.current
        elseif level==xp.level+1 then
            gain=xp.cap-xp.current+current
        end
    end
    if not gain then xp={start=GetTime(),total=0}
    else xp.total=xp.total+gain end
    xp.current,xp.cap,xp.level=current,cap,level
    ns.RouteSample(xp,gain)
    ns.CadenceXP(gain,pull)
    ns.TwistXP(gain,pull)
end

function ns.XPText()
    if not xp then return L.xpMissing end
    local elapsed=GetTime()-xp.start
    if elapsed<60 then return L.xpEarly:format(xp.total) end
    return L.xpPace:format(xp.total*3600/elapsed,xp.total,elapsed/60)
end

function ns.BreakPulls()
    pull,previous,chain=nil,nil,nil
    ns.CadenceBreak()
    ns.TwistBreak()
end

function ns.PullTargetChanged()
    if pull and not pull.kill then ns.BreakPulls() end
end

function ns.StartPull(now)
    pull={start=now}
    ns.MeterStart()
end
function ns.PullCast(key)
    ns.CadenceCast(pull,key)
    ns.TwistCast(pull,ns.last,key)
end

local function targetGUID()
    local secret=C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret
    if ns.GetPublic(secret,"target")~=false then return end
    local guid=ns.GetPublic(UnitGUID,"target")
    if type(guid)=="string" then return guid end
end

local function firstSample(s)
    local get=ns.GetPublic
    if get(IsInInstance)~=false or get(IsInGroup)~=false or s.cfg.mode~="level" or s.pack
        or not s.valid or not s.targetHP or s.targetHP<.85 or not s.mana then return end
    local guid=targetGUID()
    local family=guid and guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    local level=ns.Number(get(UnitLevel,"target"))
    local playerLevel=ns.Number(get(UnitLevel,"player"))
    if not family or not level or level<=0 or not playerLevel or playerLevel<1 then return end
    local trial=table.concat({family,level,playerLevel,s.cfg.seal,s.cfg.targets},":")
    if s.cfg.automatic then trial=trial..":auto" end
    if s.role and s.role~="ret" then trial=trial..":"..s.role end
    -- Branch only for changed tactics. Ordinary Revision 2 pulls keep
    -- their original keys, including their saved Cadence evidence.
    local cfg=s.cfg
    if cfg.role~="auto" then trial=trial..":explicit" end
    if cfg.echo and s.echoKnown then trial=trial..":"..cfg.twistMode..cfg.echoAt end
    if cfg.ground then
        local threshold=s.role=="tank" and cfg.tankMana or s.role=="shock" and cfg.shockMana or cfg.groundMana
        trial=trial..":ground"..threshold
    end
    if s.role=="ret" and s.known.holyShock and not cfg.retShock then trial=trial..":noShock" end
    return guid,trial..":"..s.cfg.strategy,trial,family,level,playerLevel
end

-- Require consecutive clean field pulls. Recent live health still governs
-- the current enemy. The previous fights only inform the next-pull budget.
function ns.ObservePull(s)
    if not pull or not s.combat or pull.kill then return end
    local first=not pull.guid
    if first then
        local guid,key,trial,family,level,playerLevel=firstSample(s)
        if not guid then ns.BreakPulls() return end
        pull.guid,pull.key,pull.trial=guid,key,trial
        pull.family,pull.enemyLevel,pull.playerLevel,pull.enemyMax=family,level,playerLevel,s.enemyMax
        pull.hp=s.health
        ns.CadenceStart(pull)
        pull.maximum,pull.lastHP=s.maximum,s.targetHP
        local gap=previous and pull.start-previous.at
        if gap and gap>=0 and gap<=30 and previous.key==key then pull.routeGap=gap end
        if gap and gap>=0 and gap<=8 and previous.key==key and chain and chain.key==key then
            pull.gap=gap
            if #chain.gaps>=2 then
                pull.next={gap=median(chain.gaps),life=median(chain.lives),spend=median(chain.spent)}
            end
        else
            chain={key=key,gaps={},lives={},spent={}}
        end
        previous=nil
    end
    -- A death update can arrive before PARTY_KILL. Only the matching kill
    -- event can credit the pull. A target swap or an uncredited end drops it.
    if not s.valid and ns.GetPublic(UnitIsDeadOrGhost,"target")==true and targetGUID()==pull.guid then return end
    if s.pack or not s.valid or not s.targetHP or not s.mana or s.maximum~=pull.maximum
        or s.enemyMax~=pull.enemyMax
        or s.targetHP>pull.lastHP+.02 then
        ns.BreakPulls()
        return
    end
    if not s.health or s.targetHP>pull.lastHP or s.danger or s.enemies and s.enemies>1
        or UnitIsTapDenied and ns.GetPublic(UnitIsTapDenied,"target")~=false then pull.unsafe=true end
    pull.lastHP,pull.health=s.targetHP,s.health
    s.pull=pull
    if first then ns.TwistStart(pull,s)
    elseif pull.study and (s.hold or s.areaBlocked or pull.unsafe) then pull.study=nil end
    if s.ttk and s.targetHP>=.35 and s.targetHP<=.65 and not pull.prediction then
        pull.prediction=s.now-pull.start+s.ttk
    end
    if pull.next and pull.gap and math.abs(pull.gap-pull.next.gap)<=2 then
        s.recovery=pull.next
        s.recoveryUsed=pull.held and pull.held~=s.swingEnd
    end
end

function ns.MatchPullKill(target)
    if not pull or not pull.guid or not ns.Readable(target) or type(target)~="string" then return end
    if target==pull.guid then pull.kill=GetTime() end
end

function ns.FinishPull(fight)
    local finished=pull
    pull=nil
    if not finished or not finished.kill or fight.mixed or fight.kills~=1 or fight.partial then
        ns.BreakPulls()
        return
    end
    local life=finished.kill-finished.start
    if life<=0 or life>90 then ns.BreakPulls() return end
    fight.soloLife,fight.family,fight.enemyMax=life,finished.family,finished.enemyMax
    fight.playerLevel,fight.enemyLevel=finished.playerLevel,finished.enemyLevel
    fight.prediction=finished.prediction
    ns.CadenceFinish(finished,fight,life)
    ns.TwistFinish(finished,fight,life)
    ns.RouteKill(fight,finished.routeGap)
    totals.kills,totals.combat=totals.kills+1,totals.combat+life
    if finished.gap then
        totals.returns,totals.gap=totals.returns+1,totals.gap+finished.gap
        push(chain.gaps,finished.gap,7)
    end
    push(chain.lives,life,7)
    push(chain.spent,fight.spent,7)
    push(samples,{trial=finished.trial,strategy=fight.strategy,life=life,spent=fight.spent,gap=finished.gap},24)
    previous={at=GetTime(),key=finished.key}
end

function ns.CountRecoveryHold(swingEnd)
    if not pull or pull.held then return end
    pull.held=swingEnd
    totals.holds=totals.holds+1
end

function ns.MomentumText()
    if totals.kills==0 then return L.routeMissing end
    local gap=totals.returns>0 and ("%.1fs"):format(totals.gap/totals.returns) or L.missing
    return L.routeStats:format(totals.kills,totals.combat/totals.kills,gap,totals.returns,totals.holds)
end

function ns.Trials()
    local latest=samples[#samples]
    if not latest then return ns.Say(L.routeMissing) end
    local count=0
    for _,strategy in ipairs(ns.choices.strategy) do
        local kills,life,spent,cycles,cycleTime=0,0,0,0,0
        for _,sample in ipairs(samples) do
            if sample.trial==latest.trial and sample.strategy==strategy then
                kills,life,spent=kills+1,life+sample.life,spent+sample.spent
                if sample.gap then
                    cycles,cycleTime=cycles+1,cycleTime+sample.gap+sample.life
                end
            end
        end
        if kills>=3 then
            count=count+1
            local cycle=cycles>0 and ("%.1fs"):format(cycleTime/cycles) or L.missing
            ns.Say(L.trialRow:format(L[strategy],kills,life/kills,spent/kills,cycle,cycles))
        end
    end
    if count<2 then ns.Say(L.trialMore) end
end

function ns.ResetTrials()
    ns.BreakPulls()
    ns.ClearTwistStudy()
    samples={}
end

function ns.Id(text)
    local id=type(text)=="string" and text:match("^%d+$") and tonumber(text)
    if id and id>=1 and id<100000000 then return id end
end

function ns.NormalizeDanger()
    local clean={}
    local old=ns.db.dangerIDs
    if type(old)=="table" then
        local count=0
        for id,on in pairs(old) do
            if type(id)=="number" and id>=1 and id<100000000 and id%1==0 and on==true then
                clean[id]=true
                count=count+1
                if count==32 then break end
            end
        end
    end
    ns.db.dangerIDs=clean
end

function ns.DangerCommand(arg)
    local ids=ns.db.dangerIDs
    local list={}
    for id in pairs(ids) do list[#list+1]=id end
    if arg=="" then
        table.sort(list)
        return ns.Say(L.dangerList:format(#list>0 and table.concat(list,", ") or L.missing))
    end
    if InCombatLockdown() then return ns.Say(L.COMBAT) end
    local raw,mode=arg:match("^(%d+)%s*(%a*)$")
    local id=ns.Id(raw)
    if not id or mode~="" and mode~="off" then return ns.Say(L.dangerHelp) end
    if mode=="off" then ids[id]=nil
    elseif #list<32 or ids[id] then ids[id]=true
    else return ns.Say(L.dangerFull) end
    ns.SettingsChanged()
    ns.Say(L.dangerSet:format(id,ids[id] and L.ON or L.OFF))
end

function ns.SuppliesText()
    local id=ns.db.drinkItem
    if id==0 then return L.drinkHelp end
    local item=C_Item
    local count=ns.Number(ns.GetPublic(item and item.GetItemCount,id,false,false))
    if not count or count<0 or count==math.huge then return L.drinkUnknown:format(id) end
    return L.drinkCount:format(id,count),count
end

function ns.CheckSupplies()
    if InCombatLockdown() or not ns.db.enabled or not ns.db.supplies or
        (not ns.db.automatic and ns.db.mode~="level") then return end
    local message,count=ns.SuppliesText()
    if count==0 and ns.warnedDrink~=ns.db.drinkItem then
        ns.warnedDrink=ns.db.drinkItem
        ns.Say(message)
    elseif count and count>0 then ns.warnedDrink=nil end
end
