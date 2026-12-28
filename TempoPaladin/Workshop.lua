local _,ns=...
local fmt,min,max=string.format,math.min,math.max
local get,num=ns.GetPublic,ns.Number
local scenario={level={30,1,16},dungeon={45,3,12},boss={90,1,130}}
local mode,recent,sheet,targetHP="level",{}
local job,lastMonte

-- 1.60.1.71619 base tooltip values at rank acquisition, rounded to
-- midpoints. See https://foreverdb.net/spell/<id> for IDs in Spells.lua.
-- No spell power, AP, armor, crit, enchants, shield effects or incoming
-- damage. Only paid, readable learned ranks enter the model.
local strikePct={25,29,32,36,39,43,46,50}
local strikeBase={12.5,17,19,24,31,53,68.5,93}
local righteousLow={1,2,4,6,9,12,16,21}
local righteousHigh={4,8,14,21,31,43,56,75}
local judgement={righteous={15,26,41,60,82,107,137,178.5},command={48,76,107,137,178}}
local consecrate={48,80,136,224,312} -- eight ticks on each of up to three enemies
local wrath={288,388,498}
local function bounded(n,lo,hi)
    if num(n) and n>=lo and n<=hi then return n end
end
local function weapon(item)
    if not ns.Readable(item) or type(item)~="table" or not canaccesstable or not canaccesstable(item) then return end
    if bounded(item.dps,.1,1000) and bounded(item.speed,.5,8)
        and bounded(item.id,1,2147483647) and type(item.twoHand)=="boolean" then
        return {id=item.id,dps=item.dps,speed=item.speed,twoHand=item.twoHand}
    end
end

-- Called after the companion has checked the item type and level. Keep
-- numeric base stats only, never the original link or a live item object.
function ns.WorkshopWeapon(item)
    if InCombatLockdown() then return end
    local w=weapon(item)
    local t=ns.loadout
    if not w or not t.level or t.main and t.main.id==w.id then return end
    w.level=t.level
    for i=#recent,1,-1 do if recent[i].id==w.id then table.remove(recent,i) end end
    table.insert(recent,1,w)
    recent[4]=nil
end

local function targets(m)
    if targetHP then return {targetHP},"worksheet" end
    local list,ref={}
    if mode=="level" then
        for _,f in ipairs(ns.history or {}) do
            if f.soloLife and f.family and f.enemyLevel and f.playerLevel==m.level
                and bounded(f.enemyMax,1,10000000) then
                ref=ref or f
                if f.family==ref.family and f.enemyLevel==ref.enemyLevel then
                    list[#list+1]=f.enemyMax
                    if #list==12 then break end
                end
            end
        end
    end
    if #list>0 then return list,"solo" end
    return {max(1,math.floor(m.gear[1].dps*scenario[mode][3]+.5))},"practice"
end

local function inputs()
    local t,db,book=ns.loadout,ns.db,ns.book
    if not t or not book or not db or not bounded(t.level,1,100) then
        return nil,"Wait for your level and spellbook."
    end
    local main=weapon(t.main)
    if not main and not sheet then
        return nil,"Need weapon DPS and speed. Try /tpal workshop weapon 20 3.6 2h"
    end
    local mana=Enum.PowerType.Mana
    if not C_Secrets or get(C_Secrets.ShouldUnitPowerMaxBeSecret,"player",mana)~=false
        or get(C_Secrets.ShouldUnitPowerBeSecret,"player",mana)~=false then
        return nil,"Mana is restricted. Try again between pulls."
    end
    local cap=bounded(get(UnitPowerMax,"player",mana),1,1000000)
    if not cap then return nil,"Maximum mana unavailable." end
    local m={mode=mode,limit=scenario[mode][1],count=scenario[mode][2],gear={},level=t.level,
        cap=cap,cost={},known={},ranks={},seals={},goal=db.goal or "adaptive",response=db.response or 300,
        shield=t.shield,instant=t.instantWrath,arbiter=t.sacredArbiter,regen=0,casting=0,avoid=0,
        cfg={strategy=db.strategy,refresh=db.refresh,reserve=db.reserve,survival=db.survival,
            adaptiveMana=db.adaptiveMana,healAt=db.healAt,swings=true},seal=db.seal}
    -- Freeze the character's readable observations once per worksheet.
    -- The Monte Carlo job continues with the same timings across frames.
    local function ms(values,k,fallback)
        local d=values and bounded(values[k],1.61,3600) or nil
        return math.floor((d or fallback)*1000+.5)
    end
    m.timing={judge=ms(db.learnedCD,"judge",10),strike=ms(db.learnedCD,"strike",10),
        consecrate=ms(db.learnedCD,"consecrate",8),wrath=ms(db.learnedCD,"wrath",6),
        command=ms(db.learnedSeal,"command",30),righteous=ms(db.learnedSeal,"righteous",30)}
    if main then main.tag="Equipped" m.gear[1]=main end
    if sheet then m.gear[#m.gear+1]=sheet end
    for _,w in ipairs(recent) do
        if w.level==t.level and (not main or main.id~=w.id) then
            w.tag="#"..w.id
            m.gear[#m.gear+1]=w
        end
    end
    local regen=GetManaRegen or GetPowerRegen
    if regen and get(C_Secrets.ShouldUnitStatsBeSecret)==false then
        local ok,normal,casting=pcall(regen)
        if ok then
            local base=bounded(normal,0,cap)
            local active=base and bounded(casting,0,base)
            m.regen,m.casting=base or 0,active or 0
            m.baseRead,m.activeRead=base~=nil,active~=nil
        end
    end
    if ns.ClockModel then
        local miss,dodge,parry=ns.ClockModel()
        m.avoid=min(1,((miss or 0)+(dodge or 0)+(parry or 0))/100)
    end
    for _,key in ipairs({"righteous","command","judge","strike","consecrate","wrath","flash","holy"}) do
        local id=book.known[key]
        if id then
            local price=bounded(ns.SpellCost(id),0,1000000)
            local rank
            for i,base in ipairs(ns.ranks[key]) do
                if base==book.order[key] then rank=key=="righteous" and max(1,i-1) or i end
            end
            if rank and price then
                m.known[key],m.cost[key],m.ranks[key]=id,price,rank
                if judgement[key] then m.seals[#m.seals+1]=key end
            else m.partial=true end
        end
    end
    if #m.seals==0 then m.seals[1]="none" end
    m.hp,m.source=targets(m)
    return m
end

local labels={balanced="Balance",speed="Speed",sustain="Sustain",aoe="Area",
    noJudge="Hold J",noStrike="Hold S",noArea="Single"}
local seals={command="Cmd",righteous="Right",none="None"}
local function plan(m,w,seal,strategy,arbiter)
    local cfg={}
    for key,v in pairs(m.cfg) do cfg[key]=v end
    cfg.seal=seal
    cfg.strategy=strategy:match("^no") and "balanced" or strategy
    cfg.mode=m.mode=="dungeon" and "pack" or m.mode
    local r=m.ranks
    local hit=w.dps*w.speed
    local strike=r.strike and (strikeBase[r.strike]+hit*strikePct[r.strike]/100) or 0
    local bonus,proc=0,0
    if seal=="righteous" then
        -- Approximate the tooltip's speed scaling across 1.0 to 4.0 s.
        local lo,hi=righteousLow[r.righteous],righteousHigh[r.righteous]
        bonus=lo+(hi-lo)*min(1,max(0,(w.speed-1)/3))
    elseif seal=="command" then
        bonus,proc=hit*.70,min(1,w.speed*7/60)
    end
    return {cfg=cfg,w=w,seal=seal,strategy=strategy,arbiter=arbiter,
        name=labels[strategy].." "..seals[seal],speed=math.floor(w.speed*1000+.5),
        hit=hit,bonus=bonus,proc=proc,strike=strike*(arbiter and 1.2 or 1),
        judge=judgement[seal] and judgement[seal][r[seal]] or 0}
end

-- Advance to the next real event in integer milliseconds. The ordinary
-- chooser sees a private combat state. It never touches the live HUD,
-- tracking, cooldown API or spellbook. Judgement leaves the seal active.
local function run(m,p,hp,roll,sequence)
    local cost,ready=m.cost,{}
    local s={cfg=p.cfg,known=m.known,cost=cost,ready=ready,cool={},valid=true,combat=true,
        melee=true,moving=false,health=1,active=false,mana=m.cap,maximum=m.cap,speed=p.w.speed}
    s.floor=ns.Reserve(s)
    local limit=m.limit*1000
    local t,decision,swing,expiry,lock=0,m.response,p.speed,0,0
    local tick,ticks,hammer,hammerTarget=math.huge,0,math.huge
    local judge,strike,ground,finish=0,0,0,0
    local damage,spent,swings,strikes,casts=0,0,0,0,0
    local enemies,focus={},1
    for i=1,m.count do enemies[i]=hp end
    local function deal(i,amount)
        local dealt=min(enemies[i],amount)
        damage=damage+dealt
        enemies[i]=enemies[i]-dealt
    end
    local function pay(k)
        if sequence and #sequence<6 then sequence[#sequence+1]=k end
        local price=cost[k]
        s.mana=s.mana-price
        spent=spent+price
        casts=casts+1
        if price>0 then lock=t+5000 end
    end
    if cost[p.seal] and s.mana-cost[p.seal]>=s.floor then
        pay(p.seal)
        s.active,expiry=p.seal,m.timing[p.seal]
    end
    while t<limit and focus<=m.count do
        local nextTime=min(limit,decision,swing,tick,hammer)
        local interrupted=max(0,min(lock,nextTime)-t)
        local regen=(interrupted*m.casting+(nextTime-t-interrupted)*m.regen)/1000
        s.mana=min(m.cap,s.mana+regen)
        t=nextTime
        if t>=expiry then s.active=false end
        if t==tick then
            local amount=consecrate[m.ranks.consecrate]/8
            for i=focus,m.count do deal(i,amount) end
            ticks=ticks-1
            tick=ticks>0 and t+1000 or math.huge
        end
        if t==hammer then
            if focus==hammerTarget then deal(focus,wrath[m.ranks.wrath]) end
            hammer=math.huge
        end
        if t==swing then
            swings=swings+1
            local hit,extra=p.hit,s.active and p.bonus or 0
            if roll then
                hit=hit*(.9+.2*roll("weapon",swings))
                if p.proc>0 and roll("proc",swings)>=p.proc then extra=0 end
                if roll("avoid",swings)>=m.avoid then deal(focus,hit+extra) end
            else
                if p.proc>0 then extra=extra*p.proc end
                deal(focus,(hit+extra)*(1-m.avoid))
            end
            swing=t+p.speed
        end
        while focus<=m.count and enemies[focus]<=0 do focus=focus+1 end
        if focus<=m.count and t==decision and t<limit then
            s.now,s.targetHP=t/1000,enemies[focus]/hp
            s.left=s.active and (expiry-t)/1000 or nil
            s.ttk=enemies[focus]/p.w.dps
            s.enemies,s.pack=m.count-focus+1,focus<m.count
            s.regenAt=t<lock and lock/1000 or nil
            ready[p.seal]=expiry<limit and cost[p.seal] and cost[p.seal]<=s.mana
            ready.judge=p.strategy~="noJudge" and t>=judge and cost.judge and cost.judge<=s.mana
            ready.strike=p.strategy~="noStrike" and t>=strike and cost.strike and cost.strike<=s.mana
            ready.consecrate=s.pack and p.strategy~="noArea" and t>=ground and cost.consecrate and cost.consecrate<=s.mana
            ready.wrath=t>=finish and (m.instant or t+1000<=limit) and cost.wrath and cost.wrath<=s.mana
            local k,why=ns.Choose(s)
            local cast=k and (k~=s.active or why=="REFRESH") and cost[k] and s.mana-cost[k]>=s.floor
            if cast then
                pay(k)
                if k==p.seal then
                    s.active,expiry=k,t+m.timing[k]
                elseif k=="judge" then
                    deal(focus,p.judge)
                    judge=t+m.timing.judge
                elseif k=="strike" then
                    strikes=strikes+1
                    if not roll then deal(focus,p.strike*(1-m.avoid))
                    elseif roll("strike",strikes)>=m.avoid then deal(focus,p.strike) end
                    strike=t+m.timing.strike
                elseif k=="consecrate" then
                    tick,ticks,ground=t+1000,8,t+m.timing.consecrate
                elseif k=="wrath" then
                    if m.instant then deal(focus,wrath[m.ranks.wrath])
                    else hammer,hammerTarget=t+1000,focus end
                    finish=t+m.timing.wrath
                end
                decision=t+m.response+(k=="judge" and 0 or 1500)
                while focus<=m.count and enemies[focus]<=0 do focus=focus+1 end
            else
                -- Re-evaluate around cooldowns, regen and target changes.
                decision=t+500
            end
        end
    end
    local time=t/1000
    local missing=m.cap-s.mana
    local pause=max(0,lock-t)/1000
    local rest=0
    if missing>0 and m.regen>0 then
        if m.casting>0 and missing<=pause*m.casting then rest=missing/m.casting
        else rest=pause+max(0,missing-pause*m.casting)/m.regen end
    end
    return {time=time,dps=damage/time,mana=100*s.mana/m.cap,spent=spent,clear=focus>m.count and 1 or 0,
        cycle=time+rest,casts=casts,swings=swings}
end

local function score(m,p,targets)
    local totals={time=0,dps=0,mana=0,spent=0,clear=0,cycle=0,casts=0,swings=0}
    for _,hp in ipairs(targets) do
        local r=run(m,p,hp)
        for key,v in pairs(totals) do totals[key]=v+r[key] end
    end
    for key,v in pairs(totals) do totals[key]=v/#targets end
    totals.plan=p
    return totals
end

local function metric(m)
    if m.goal=="survivor" then return "mana","mana left" end
    if m.goal=="assassin" then return "dps","DPS" end
    if m.goal=="velocity" and m.regen>0 then return "cycle","time + refill" end
    return "time","clear time"
end
local function better(a,b,key)
    if a.clear~=b.clear then return a.clear>b.clear end
    if key=="mana" and a.mana~=b.mana then return a.mana>b.mana end
    if key=="cycle" and a.clear>0 and a.cycle~=b.cycle then return a.cycle<b.cycle end
    if key~="dps" and a.time~=b.time then return a.time<b.time end
    if a.dps~=b.dps then return a.dps>b.dps end
    if a.mana~=b.mana then return a.mana>b.mana end
    return a.order<b.order
end

-- Screen each weapon on the same median HP. Compare the best plan per
-- weapon and the reference on every selected target. Talent changes
-- stay separate so they cannot masquerade as a gear improvement.
local function compare(m,rotations)
    local targets={}
    for i,hp in ipairs(m.hp) do targets[i]=hp end
    table.sort(targets)
    local screen=rotations and targets or {targets[math.ceil(#targets/2)]}
    local key=metric(m)
    local rows,count,baseline={},0
    for i,w in ipairs(m.gear) do
        if rotations and i>1 then break end
        local first=m.seal
        if not judgement[first] or not m.known[first] then
            first=w.twoHand and w.speed>=3.4 and m.known.command and "command" or m.seals[1]
        end
        local winner
        for _,seal in ipairs(m.seals) do
            local strategies={"balanced","speed","sustain"}
            if m.count>1 or m.cfg.strategy=="aoe" then strategies[#strategies+1]="aoe" end
            if m.known.judge and seal~="none" then strategies[#strategies+1]="noJudge" end
            if m.known.strike then strategies[#strategies+1]="noStrike" end
            if m.count>1 and m.known.consecrate then strategies[#strategies+1]="noArea" end
            for _,strategy in ipairs(strategies) do
                local p=plan(m,w,seal,strategy,m.arbiter)
                local r=score(m,p,screen)
                local ref=first==seal and strategy==m.cfg.strategy
                count=count+1
                r.order=ref and 0 or count
                if ref and i==1 then baseline=r end
                if rotations then rows[#rows+1]=r end
                if not winner or better(r,winner,key) then winner=r end
            end
        end
        if not rotations then
            local final=#targets>1 and score(m,winner.plan,targets) or winner
            final.order=i
            rows[#rows+1]=final
        end
    end
    if not rotations and #targets>1 then baseline=score(m,baseline.plan,targets) end
    table.sort(rows,function(a,b) return better(a,b,key) end)
    local talent
    if not rotations and m.arbiter==false and m.level>=25 and m.known.strike and rows[1].plan.strategy~="noStrike" then
        local p=rows[1].plan
        talent=score(m,plan(m,p.w,p.seal,p.strategy,true),targets)
    end
    return rows,baseline,talent,count
end

local function describe(m)
    local hp=#m.hp==1 and m.hp[1].." HP" or #m.hp.." HP samples"
    return fmt("%s %ds x%d  %s  %s  Est.",m.mode,m.limit,m.count,hp,m.source)
end
local function row(r,label,refill)
    local prefix=label and label.." " or ""
    local elapsed=refill and fmt("%.0fs total",r.cycle) or fmt("%.1fs",r.time)
    return fmt("%s%s  %.0f DPS  %s  %.0f%% clear  %.0f%% MP",
        prefix,r.plan.name,r.dps,elapsed,100*r.clear,r.mana)
end
local function assumptions(m)
    local regen=m.baseRead and fmt("%.1f/",m.regen)..(m.activeRead and fmt("%.1f",m.casting) or "0*").." per s"
        or "assume 0"
    return fmt("Full MP %d  regen %s  avoid %.0f%%  %dms",m.cap,regen,100*m.avoid,m.response)
end

-- Avoid filling the panel with strategies that produced the same result
-- on the same seal. Chat still lists every plan, including ties.
local function panelPlans(rows,baseline)
    local chosen,seen={baseline},{}
    local function signature(r)
        return fmt("%s %.0f %.1f %.0f %.0f",r.plan.seal,r.dps,r.time,r.clear*100,r.mana)
    end
    seen[signature(baseline)]=true
    for i,r in ipairs(rows) do
        local key=signature(r)
        if r~=baseline and (i==1 or not seen[key]) then
            chosen[#chosen+1]=r
            seen[key]=true
            if #chosen==4 then break end
        end
    end
    return chosen
end

local function report(m,rotations,chat)
    local rows,baseline,talent,count=compare(m,rotations)
    local key,goal=metric(m)
    local lines={describe(m),fmt("%d plans  Clears then %s  %s",count,goal,
        m.partial and "Missing costs skipped" or "Base damage")}
    local best=rows[1]
    if rotations then
        local w=m.gear[1]
        lines[#lines+1]=fmt("%s  %.1f DPS  %.2fs  %s  J = Judge, S = Strike",
            w.tag,w.dps,w.speed,w.twoHand and "2H" or "1H")
    else
        lines[#lines+1]=row(baseline,"Ref",key=="cycle")
    end
    local selected=rotations and not chat and panelPlans(rows,baseline) or rows
    for i,r in ipairs(selected) do
        if chat or i<=4 then
            local tag=r.plan.w.tag
            if rotations then tag=r==baseline and (r==best and "Ref/Top" or "Ref") or r==best and "Top" or nil end
            lines[#lines+1]=row(r,tag,key=="cycle")
        end
    end
    if talent then
        lines[#lines+1]=fmt("Top + Sacred Arbiter R1? %+.1f DPS  Check access",talent.dps-best.dps)
    elseif m.arbiter and m.known.strike then lines[#lines+1]="Sacred Arbiter R1 included in Holy Strike damage."
    else lines[#lines+1]=assumptions(m) end
    if rotations then
        lines[#lines+1]=fmt("Top  %.0f casts  %.0f swings  %.0f mana spent%s",best.casts,best.swings,best.spent,
            m.regen>0 and fmt("  %.0fs incl. refill",best.cycle) or "")
    else
        lines[#lines+1]=m.shield and "2H drops shield. Check defenses, skills and item effects."
            or not chat and #rows>4 and "Showing four setups. /tpal optimize lists all five."
            or "Add /tpal weapon ID or /tpal workshop weapon 20 3.6 2h"
    end
    if chat then
        if m.arbiter and m.known.strike or talent then lines[#lines+1]=assumptions(m) end
        if m.baseRead and not m.activeRead then lines[#lines+1]="* No casting regen reading. Assumed zero for 5s after spending." end
        local sequence={}
        run(m,best.plan,m.hp[1],nil,sequence)
        lines[#lines+1]=fmt("Top plan on %d HP  %s",m.hp[1],#sequence>0 and table.concat(sequence," > ") or "Auto attacks only")
        if not rotations then
            lines[#lines+1]=fmt("Top vs ref  %+.1f DPS  %+.0f mana spent",best.dps-baseline.dps,best.spent-baseline.spent)
            for _,w in ipairs(m.gear) do
                lines[#lines+1]=fmt("%s  %.1f DPS  %.2fs  %s",w.tag,w.dps,w.speed,w.twoHand and "2H" or "1H")
            end
        end
        lines[#lines+1]="Ref uses your strategy and a damage seal. Right = Righteousness, Cmd = Command."
        local times=m.timing
        lines[#lines+1]=fmt("Model seconds   Judge %.2f   Strike %.2f   Right %.2f   Cmd %.2f",
            times.judge/1000,times.strike/1000,times.righteous/1000,times.command/1000)
        lines[#lines+1]="Estimated swings and learned attacks only. See /tpal workshop help."
    end
    return lines
end

-- Each pair shares per-event draws even when the two plans cast in
-- different orders. No calls to the game's global random generator.
local function draws(index)
    local seed=(71542+index*7919)%2147483647
    local streams={weapon={},proc={},avoid={},strike={}}
    return function(kind,i)
        local list=streams[kind]
        if not list[i] then
            seed=(48271*seed)%2147483647
            list[i]=seed/2147483647
        end
        return list[i]
    end
end
local function say(lines)
    for _,line in ipairs(lines) do ns.Say(line) end
end
function ns.CancelWorkshop()
    if job then
        if job.timer then job.timer:Cancel() end
        lastMonte={"Trials cancelled. Start again between pulls."}
        job=nil
    end
end
local function finishTrials(j)
    local lines={describe(j.model),fmt("%d trials each  Seed 71542  Modeled DPS p10 / p50 / p90",j.n)}
    for i,b in ipairs(j.builds) do
        local d=b.values
        table.sort(d)
        lines[#lines+1]=(i==1 and "A  " or "B  ")..b.plan.w.tag.."  "..b.plan.name
        lines[#lines+1]=fmt("%.0f / %.0f / %.0f DPS   %.0f%% clear   %.0f%% MP left",
            d[math.ceil(j.n*.1)],d[math.ceil(j.n*.5)],d[math.ceil(j.n*.9)],100*b.clear/j.n,b.mana/j.n)
    end
    lines[#lines+1]=assumptions(j.model)
    lines[#lines+1]="Swing spread +/-10%, Command and modeled melee avoidance."
    lines[#lines+1]="Practice estimates. No incoming damage or item effects."
    job,lastMonte=nil,lines
    say(lines)
    ns.RefreshPanel()
end
local function batch(j)
    if job~=j then return end
    if InCombatLockdown() then return ns.CancelWorkshop() end
    local m=j.model
    for i=j.done+1,min(j.n,j.done+8) do
        local roll=draws(i)
        for _,b in ipairs(j.builds) do
            local r=run(m,b.plan,m.hp[(i-1)%#m.hp+1],roll)
            b.values[i]=r.dps
            b.clear,b.mana=b.clear+r.clear,b.mana+r.mana
        end
        j.done=i
    end
    if j.done==j.n then return finishTrials(j) end
    j.timer=C_Timer.NewTimer(.01,function() batch(j) end)
end
local function monte(m,n)
    if not C_Timer or not C_Timer.NewTimer then return ns.Say("Trials need the client timer.") end
    local rows,base=compare(m,false)
    local a,b=base.plan,rows[1].plan
    if a==b then
        if rows[2] then b=rows[2].plan
        else
            for _,other in ipairs(compare(m,true)) do
                local p=other.plan
                if p.seal~=a.seal or other.spent~=base.spent or other.dps~=base.dps then b=p break end
                if p.strategy~=a.strategy and b==a then b=p end
            end
        end
    end
    local j={n=n,model=m,done=0,builds={}}
    for _,p in ipairs({a,b}) do
        j.builds[#j.builds+1]={plan=p,values={},clear=0,mana=0}
    end
    job=j
    ns.Say(fmt("Running %d trials per build. /tpal monte stop cancels.",n))
    batch(j)
end

local help={
    "/tpal rotations or optimize  level, dungeon or boss",
    "/tpal weapon ID compares and retains three recent weapons.",
    "/tpal workshop weapon 20 3.6 2h  (DPS, speed, 1h or 2h)",
    "/tpal workshop hp 500 or hp auto   /tpal workshop clear",
    "/tpal monte 64  (1 to 1000) or monte stop. Session only.",
    "Full mana, paid seal, 5s regen delay, unmodified cooldowns.",
    "Right scales with speed. Cmd assumes 7 procs per minute.",
    "No armor, stats, procs from gear, incoming hits or healing.",
    "Mana left is a reserve estimate. Check actual survivability.",
}
function ns.WorkshopLines(page)
    if InCombatLockdown() then return {ns.L.COMBAT} end
    if page=="monte" then
        if job then return {fmt("%d / %d trials per build",job.done,job.n),"/tpal monte stop"} end
        return lastMonte or {"Compare your reference with a finalist via /tpal monte 64."}
    end
    local m,reason=inputs()
    if not m then return {reason,help[1],help[3],help[4],help[5]} end
    return report(m,page=="rotations")
end

function ns.WorkshopCommand(msg)
    local cmd,arg=msg:match("^(%S+)%s*(.-)%s*$")
    if cmd~="rotations" and cmd~="optimize" and cmd~="workshop" and cmd~="monte" then return false end
    if InCombatLockdown() then ns.Say(ns.L.COMBAT) return true end
    if cmd=="monte" and arg=="stop" then
        ns.CancelWorkshop()
        ns.Say("Trials stopped.")
        return true
    end
    local n
    if cmd=="monte" then
        n=arg=="" and 64 or arg:match("^%d+$") and bounded(tonumber(arg),1,1000)
        if not n then ns.Say(help[5]) return true end
    elseif scenario[arg] then mode=arg
    elseif cmd=="workshop" and arg=="clear" then
        ns.CancelWorkshop()
        recent,sheet,targetHP,lastMonte,mode={},nil,nil,nil,"level"
        ns.Say("Session worksheet and trial results cleared.")
        return true
    elseif cmd=="workshop" and arg:match("^hp ") then
        local raw=arg:match("^hp +(%d+)$")
        local hp=raw and bounded(tonumber(raw),1,10000000)
        if not hp and arg~="hp auto" then ns.Say(help[4]) return true end
        targetHP=hp
    elseif cmd=="workshop" and arg:match("^weapon ") then
        local d,s,h=arg:match("^weapon +([%d.]+) +([%d.]+) +([12]h)$")
        if not d or not bounded(tonumber(d),.1,1000) or not bounded(tonumber(s),.5,8) then
            ns.Say(help[3]) return true
        end
        sheet={tag="Sheet",dps=tonumber(d),speed=tonumber(s),twoHand=h=="2h"}
    elseif arg~="" then say(help) return true end
    ns.CancelWorkshop()
    local m,reason=inputs()
    if not m then ns.Say(reason)
    elseif n then monte(m,n)
    else say(report(m,cmd=="rotations",true)) end
    return true
end
