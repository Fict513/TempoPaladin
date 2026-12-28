-- Only the first witnessed, interchangeable pair on a solo pull is eligible.
-- A completed manual cast supplies the choice. Neither the icon nor an uncast
-- forecast is evidence. No name, GUID, chat message or item link is persisted.
local _,ns=...
local fmt,floor,max=string.format,math.floor,math.max
local limit,ttl=4096,30*86400
local memory,byContext,last,expired,rejected,prior,reward
local modes={off=true,shadow=true,live=true}
local function valid(x,lo,hi) return type(x)=="number" and x>=lo and x<=hi end
local function stamp()
    return ns.Number(ns.GetPublic(GetServerTime or time))
end
local function add(row)
    if #memory==limit then
        local first=table.remove(memory,1)
        local group=byContext[first.context]
        table.remove(group,1)
        if not group[1] then byContext[first.context]=nil end
    end
    memory[#memory+1]=row
    local group=byContext[row.context] or {}
    byContext[row.context]=group
    group[#group+1]=row
end
local function restore(t,now)
    if type(t)~="table" or type(t.context)~="string" or #t.context>256
        or not t.context:match("^%d+:[%w%.:]+$") or not valid(t.at,1,now)
        or (t.actual~="judge" and t.actual~="strike") or not valid(t.seconds,1,90)
        or not valid(t.loss,0,100) or (t.gap~=nil and not valid(t.gap,0,30))
        or (t.xp~=nil and not valid(t.xp,1,1e7)) or (t.dps~=nil and not valid(t.dps,.001,1e8))
        or (t.shadow~=nil and not (valid(t.shadow,1,9) and t.shadow%1==0)) then
        rejected=rejected+1
    elseif now-t.at>ttl then expired=expired+1
    else
        add({context=t.context,at=t.at,actual=t.actual,seconds=t.seconds,loss=t.loss,
            gap=t.gap,xp=t.xp,dps=t.dps,shadow=t.shadow})
    end
end
function ns.InitCadence(clear)
    if clear and ns.ClearTwistStudy then ns.ClearTwistStudy() end
    local db=ns.db
    memory,byContext,last,expired,rejected,prior,reward={},{},nil,0,0,nil,nil
    if not modes[db.cadence] then db.cadence="off" end
    if type(db.playbook)~="boolean" then db.playbook=true end
    if not db.playbook then db.cadence="off" end
    local old,now=db.cadenceRows,stamp()
    if not clear and type(old)=="table" and old~=db and now then
        for i=max(1,#old-limit+1),#old do restore(old[i],now) end
    end
    db.cadenceRows=memory
end
function ns.CadenceBreak() prior,reward=nil,nil end
function ns.CadenceStart(r)
    if prior and prior.key==r.key then
        local gap=r.start-prior.kill
        if gap>=0 and gap<=30 then
            prior.row.gap=gap
            if prior.xp then prior.row.xp=prior.xp end
        end
    end
    ns.CadenceBreak()
end
function ns.CadenceXP(gain,r)
    local t=r or reward
    if not t or not gain or gain<=0 or gain>1e7 or t.kill and GetTime()-t.kill>1.5 then return end
    if t.xp then t.ambiguous=true t.xp=nil
    elseif not t.ambiguous then t.xp,t.xpAt=gain,GetTime() end
end
local function metric(r,s)
    local goal=s.cfg.goal
    if goal=="velocity" then return 1 end
    if goal=="assassin" then return 2 end
    if goal=="survivor" then return 3 end
    if s.health<=.65 or r.hp-s.health>=.20 or s.cfg.strategy=="sustain" then return 4 end
    return r.gap and 5 or 6
end
local function context(r,s)
    local load=ns.loadout
    return table.concat({r.key,s.enemyMax,s.maximum,floor(s.speed*10+.5),load.main and load.main.id or 0,
        s.shieldEquipped and 1 or 0,s.known[s.active],s.known.strike,s.known.judge,
        s.cost.judge,s.cost.strike,floor((s.now-r.start)/3),
        s.arbiter and 1 or 0,s.echoKnown and 1 or 0,s.commandStacks or 0,s.righteousStacks or 0,
        s.cfg.echo and 1 or 0,s.cfg.opener and 1 or 0,s.floor,
        floor(s.health*4-.001),floor(s.mana*4/s.maximum-.001),floor(s.targetHP*4-.001)},":")
end
local function comparison(k,m)
    local rows=byContext[k] or {}
    local recent,now={},stamp()
    for i=max(1,#rows-95),#rows do
        local row=rows[i]
        if now and row.at<=now and now-row.at<=ttl then recent[#recent+1]=row end
    end
    return ns.CadenceCompare(recent,m)
end
local function eligible(r,s,key,reason)
    if not r or r.closed or not r.hp or not r.health or r.kill or r.unsafe or s.now-r.start>5
        or s.twistGuard or s.echoBuild or key~="judge" or reason~="JUDGE" or s.cfg.seal=="manual" or s.hold or not s.melee
        or s.danger or s.cast or s.elite or s.pack or s.recheck or not s.projected or s.projected<=.40
        or not s.targetHP or s.targetHP<=.55 or s.ttk and s.ttk<4 or not s.enemyMax
        or not valid(s.speed,.1,20) or not s.left or s.left<4 or not s.known[s.active]
        or not s.ready.strike or not s.ready.judge or not s.cost.strike or not s.cost.judge
        or not s.floor or s.mana-s.cost.strike-s.cost.judge<s.floor or not s.cfg.playbook
        or s.cfg.targets>1 or s.cfg.strategy=="aoe" or s.markLeft and s.markLeft<=5 then return false end
    return true
end
function ns.CadenceChoice(s,key,reason)
    local r=s.pull
    if not eligible(r,s,key,reason) then
        if r and r.choice and not r.actual then r.closed=true end
        return key,reason
    end
    if not r.choice then
        local now=stamp()
        if not now or not valid(now,1,1e11) then return key,reason end
        local k,m=context(r,s),metric(r,s)
        local x=comparison(k,m)
        x.goal=s.cfg.goal
        last=x
        r.choice={context=k,at=now}
        r.at=s.now
        if s.cfg.cadence~="off" and x.strong then
            r.change=s.cfg.cadence=="live" and x.seen>=3
            if not r.change then r.choice.shadow=x.metric end
        end
    elseif s.now-r.at>3 or r.choice.context~=context(r,s) then
        r.closed=true
        return key,reason
    end
    if r.change then
        s.personal,s.personalEnd=true,math.min(r.at+3,r.start+5,s.expires-4)
        return "strike","STRIKE"
    end
    return key,reason
end
function ns.CadenceCast(r,key)
    if not r or r.closed then return end
    if r.choice and GetTime()-r.at<=3 and (key=="strike" or key=="judge") then r.actual=key end
    r.closed=true
end
function ns.CadenceFinish(r,f,life)
    if not r.choice or not r.actual or not r.health or life<1 or r.unsafe or not ns.db.playbook then return end
    local t=r.choice
    t.actual,t.seconds,t.loss=r.actual,life,max(0,100*(r.hp-r.health))
    if r.xpAt and math.abs(r.xpAt-r.kill)>1.5 then r.xp=nil end
    add(t)
    prior={row=t,kill=r.kill,key=r.key,xp=r.xp,ambiguous=r.ambiguous}
    reward=prior
    f.cadence=t
end
function ns.CadenceLines()
    local d=ns.db
    local lines={fmt("%s  ·  %s  ·  Collection %s",d.cadence,ns.L[d.goal],d.playbook and "on" or "off"),
        fmt("%d / 4096 saved  ·  %d expired  ·  %d rejected",#memory,expired,rejected)}
    if not last or last.goal~=d.goal then
        lines[3]="Compare Judgement and Holy Strike on similar solo pulls."
        lines[4]="Both must be ready, in range and affordable together."
        lines[5]="Learn from 12 kills per choice and three shadow checks."
    else
        lines[3]=last.evidence
        lines[4]=fmt("%s  ·  %d / 3 shadow checks",last.confidence,math.min(3,last.seen))
        lines[5]=last.why or last.experiment
        lines[6]=(last.metric==1 or last.metric==5)
            and "Equal XP rewards needed for XP/h. Gaps include travel." or ns.L[d.goal.."Tip"]
    end
    return lines
end
function ns.CadenceCommand(cmd,arg)
    if cmd=="cadence" and arg=="" then return ns.OpenPanel("cadence") end
    if arg=="list" or arg=="" then
        for _,line in ipairs(ns.CadenceLines()) do ns.Say(line) end
        return
    end
    if InCombatLockdown() then return ns.Say(ns.L.COMBAT) end
    if cmd=="cadence" and ns.ValidOption("goal",arg) then return ns.SetOption("goal",arg) end
    if cmd=="cadence" and modes[arg] then
        ns.db.cadence=arg
        if arg~="off" then ns.db.playbook=true end
    elseif cmd=="playbook" and (arg=="on" or arg=="off") then
        ns.db.playbook=arg=="on"
        if arg=="off" then ns.db.cadence="off" end
    elseif cmd=="playbook" and arg=="clear confirm" then ns.InitCadence(true)
    else return ns.Say("/tpal cadence off / shadow / live / list   ·   playbook on / off / clear confirm") end
    ns.MeterReset()
    ns.SettingsChanged()
    ns.Say(ns.CadenceLines()[1])
end
