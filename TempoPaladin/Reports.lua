local _,ns=...
local L=ns.L
local fight
local history={}
local score={casts=0,matched=0,provided=0,checked=0,agree=0}
-- Compare keys at both ends. Passive seal icons and rescue cues are
-- deliberately outside this offensive rotation measure.
local eligible={judge=true,strike=true,crusaderStrike=true,exorcism=true,wrath=true,
    consecrate=true,cleave=true,holyShock=true,holyWrath=true,holyShield=true,swift=true}
ns.history=history
local function pct(n,d)
    if not n or not d or d<=0 then return "—" end
    return math.floor(100*n/d+.5).."%"
end
local function flag(v) return v==nil and "?" or v and L.ON or L.OFF end

function ns.StartFight()
    if fight then return end
    local now=GetTime()
    fight={start=now,mode=ns.db.mode,strategy=ns.db.strategy,last=now,observed=0,sealed=0,eligible=0,
        early=0,missed=0,kills=0,spent=0,healCost=0,healBase=0,
        judges=0,strikes=0,heals=0,rows={}}
    ns.ReviewStart(fight)
end
function ns.CancelFight() ns.ReviewStop() fight=nil end
function ns.RecordKill(attacker,target)
    if not fight or not ns.Readable(attacker) or type(attacker)~="string" or attacker=="" then return end
    if not C_Secrets or ns.GetPublic(C_Secrets.ShouldUnitIdentityBeSecret,"player")~=false then return end
    -- No identities are retained or printed. Party members' kills do not count.
    if ns.GetPublic(UnitGUID,"player")==attacker then
        fight.kills=fight.kills+1
        ns.MatchPullKill(target)
    end
end
function ns.Success(key,id,amount)
    if not fight then return end
    if eligible[key] and id and fight.lastSuccess==id and GetTime()-fight.lastAt<.1 then return end
    fight.forecast=nil
    if eligible[key] and id then fight.lastSuccess,fight.lastAt=id,GetTime() end
    if fight.cue and eligible[key] and id then
        score.casts=score.casts+1
        if id==fight.cue then
            score.matched=score.matched+1
            if fight.follow then
                score.provided=score.provided+1
                fight.forecast={key=fight.follow,after=GetTime()+.35,untilTime=GetTime()+3}
            end
        end
    end
    fight.cue,fight.follow=nil,nil
    if amount then fight.spent=fight.spent+amount else fight.partial=true end
    if key=="judge" then
        fight.judges=fight.judges+1
        fight.opportunity=nil
    elseif key=="strike" then fight.strikes=fight.strikes+1
    elseif key=="flash" or key=="holy" or key=="hands" then
        fight.heals=fight.heals+1
        if amount and amount>0 and ns.book.minHeal[id] then
            fight.healCost=fight.healCost+amount
            fight.healBase=fight.healBase+ns.book.minHeal[id]
        end
    elseif key and key==fight.active and fight.expires and
        fight.expires-GetTime()>ns.db.refresh+1 then fight.early=fight.early+1 end
end
local function endOpportunity(now)
    if fight.opportunity and now-fight.opportunity>=2 then fight.missed=fight.missed+1 end
    fight.opportunity=nil
end
function ns.EndTarget()
    if fight then
        endOpportunity(GetTime())
        fight.cue,fight.follow,fight.forecast=nil,nil,nil
    end
end

function ns.ScoreText()
    return L.cueScore:format(score.matched,score.casts,score.provided,score.matched,score.agree,score.checked).." · Different "..(score.casts-score.matched)
end

local function closeInterval(now)
    local dt=math.max(0,now-fight.last)
    if fight.valid then
        fight.eligible=fight.eligible+dt
        if fight.active~=nil then
            fight.observed=fight.observed+dt
            if fight.active then fight.sealed=fight.sealed+dt end
        end
    end
    fight.last=now
end
function ns.Observe(s,key,reason,now)
    if not fight then return end
    closeInterval(now)
    fight.valid,fight.active,fight.expires=s.valid,s.active,s.expires
    -- Bind to the first real target, then exclude mixed fights from trials.
    -- Target death can precede the kill event and must not change the plan.
    if s.valid then
        if not fight.bound then
            fight.mode,fight.strategy,fight.automatic,fight.bound=s.cfg.mode,s.cfg.strategy,s.cfg.automatic,true
        elseif s.cfg.mode~=fight.mode or s.cfg.strategy~=fight.strategy or s.cfg.automatic~=fight.automatic then
            fight.mixed=true
        end
    end
    if reason=="JUDGE" or reason=="MARK" then
        fight.opportunity=fight.opportunity or now
    else endOpportunity(now) end
    if s.mana then fight.low=math.min(fight.low or 1,s.mana/s.maximum) end
    local id,texture,spell=ns.Resolve(s,key)
    fight.cue,fight.follow=nil,nil
    if id and eligible[key] and s.valid and s.ready[key] then fight.cue,fight.follow=id,s.nextKey end
    local forecast=fight.forecast
    if forecast then
        if not s.valid or now>forecast.untilTime or s.cast or s.danger then fight.forecast=nil
        elseif now>=forecast.after and fight.cue then
            score.checked=score.checked+1
            if forecast.key==key then score.agree=score.agree+1 end
            fight.forecast=nil
        end
    end
    if id and texture and (id~=fight.prev or reason~=fight.reason or s.echoPhase~=fight.phase or s.cfg.mode~=fight.prevMode
        or s.cfg.strategy~=fight.prevStrategy or s.cfg.automatic~=fight.prevAuto) then
        local rows=fight.rows
        -- These rows never escape until the fight is complete. Reuse the
        -- oldest entry and overwrite every optional value on each pass.
        local row=#rows==8 and table.remove(rows,1) or {}
        rows[#rows+1]=row
        row.time,row.reason,row.spell=now-fight.start,reason,spell
        row.targetHP,row.health=s.targetHP,s.health
        row.echoPhase,row.echoCount=s.echoPhase,s.echoStacks and s.echoStacks[s.active]
        row.forecast1,row.forecast2=ns.book.icons[s.nextKey],ns.book.icons[s.laterKey]
        row.forecast3,row.forecast4=ns.book.icons[s.thirdKey],ns.book.icons[s.fourthKey]
        row.texture,row.floor,row.commandStacks,row.righteousStacks=texture,s.floor,s.commandStacks,s.righteousStacks
        row.mana,row.maximum,row.left,row.span=s.mana,s.maximum,s.left,s.span
        row.mode,row.strategy,row.automatic=s.cfg.mode,s.cfg.strategy,s.cfg.automatic
    end
    fight.prev,fight.reason,fight.prevMode,fight.phase=id,reason,s.cfg.mode,s.echoPhase
    fight.prevStrategy,fight.prevAuto=s.cfg.strategy,s.cfg.automatic
end

function ns.FightText(f)
    return string.format(L.fightLine,L[f.mode],f.duration,pct(f.sealed,f.observed),
        pct(f.observed,f.eligible),pct(f.low,1))
end
local function ratio(n,d)
    if not d or d<=0 then return L.missing end
    return string.format("%.1f",n/d)
end
function ns.EconomyText(f)
    return string.format(L.economyLine,f.partial and L.missing or f.spent,f.kills>0 and f.kills or L.missing,
        ratio(f.duration,f.kills),f.partial and L.missing or ratio(f.spent,f.kills))
end
function ns.EfficiencyText(f)
    return string.format(L.efficiencyLine,f.early,f.missed,ratio(f.healBase,f.healCost))
end
function ns.Personal()
    local cfg=ns.last and ns.last.cfg or ns.db
    local n,early,missed,low,seal=0,0,0,0,0
    for _,f in ipairs(history) do
        if not f.mixed and f.mode==cfg.mode and f.strategy==cfg.strategy
            and f.eligible>=5 and f.observed>=.8*f.eligible then
            n=n+1
            if f.low and f.low<.1 then low=low+1 end
            if f.early>0 then early=early+1 end
            if f.missed>0 then missed=missed+1 end
            if f.sealed<.8*f.observed then seal=seal+1 end
        end
    end
    if n<3 then return L.needHistory end
    local tip=low*2>=n and L.tipMana or seal*2>=n and L.tipSeal or early*2>=n and L.tipRefresh
        or missed*2>=n and L.tipJudge or L.tipGood
    return L.personalLine:format(n,tip)
end
function ns.Coaching(f)
    if f.observed<5 or f.observed<.8*f.eligible then return L.tooLittle end
    if f.sealed<.8*f.observed then return L.checkSeal end
    if f.low and f.low<.1 then return L.lowMana end
    return L.steady
end
function ns.FinishFight()
    if not fight then return end
    local now=GetTime()
    closeInterval(now)
    endOpportunity(now)
    local f=fight
    ns.ReviewStop()
    fight=nil
    f.duration=now-f.start
    ns.FinishPull(f)
    ns.MeterFinish(f.cadence,f.duration)
    if f.duration<=0 then return end
    table.insert(history,1,f)
    history[101]=nil
    ns.ReviewTrim(history)
    if ns.db.summary then ns.Say(ns.FightText(f)) end
    if ns.db.coach then
        local tip=ns.Personal()
        ns.Say(tip==L.needHistory and ns.Coaching(f) or tip)
    end
end

function ns.Scrub(arg)
    if InCombatLockdown() then return ns.Say(L.COMBAT) end
    local f,step=arg:match("^(%d+)%s*(%d*)$")
    if arg=="" then f,step="1","1" end
    f,step=tonumber(f),step=="" and 1 or tonumber(step)
    local fight=history[f]
    if not fight or not fight.rows[step] then return ns.Say("/tpal scrub FIGHT STEP  ·  1 is the latest fight.") end
    if not ns.db.enabled or ns.db.unlocked then return ns.Say(L.lockFirst) end
    ns.replayFight=f
    ns.ReplayCommand(tostring(step))
    ns.OpenPanel("replay")
end
function ns.ReplayCommand(arg)
    if InCombatLockdown() then return ns.Say(L.COMBAT) end
    if arg=="off" then
        ns.replayStep,ns.replayFight=nil,nil
        return ns.SettingsChanged()
    end
    if not ns.db.enabled or ns.db.unlocked then return ns.Say(L.lockFirst) end
    local selected=history[ns.replayFight or 1]
    local rows=selected and selected.rows
    if not rows or #rows==0 then return ns.Say(L.noRows) end
    local i=tonumber(arg)
    if arg=="" or arg=="next" then i=(ns.replayStep or 0)%#rows+1 end
    if arg=="prev" then i=((ns.replayStep or 1)-2)%#rows+1 end
    if not i or not rows[i] then return ns.Say(L.replayHelp) end
    ns.replayStep=i
    ns.RenderReplay(rows[i],i,#rows)
    ns.RefreshControls()
end

local function label(k)
    return ns.book.labels[k] or ("#"..ns.book.known[k])
end
function ns.Readings()
    local s=ns.last or {}
    return string.format(L.readings,pct(s.mana,s.maximum),pct(s.health,1),pct(s.targetHP,1),
        s.active and label(s.active) or flag(s.active))
end
function ns.Status()
    if ns.db.automatic then
        return table.concat({ns.AutoStatus(),L[ns.db.seal],ns.db.enabled and L.hudOn or L.hudOff,
            ns.hold and L.holdOn or L.holdOff},"   ·   ")
    end
    return table.concat({L[ns.db.strategy],L[ns.db.mode],L[ns.db.seal],ns.db.enabled and L.hudOn or L.hudOff,
        ns.hold and L.holdOn or L.holdOff},"   ·   ")
end

function ns.Report(cmd)
    local say=ns.Say
    if cmd=="why" or cmd=="explain" then
        if ns.db.automatic and not ns.replayStep and not ns.db.unlocked then say(ns.AutoStatus()) end
        if not ns.replayStep and not ns.db.unlocked and ns.last and ns.last.personal then
            return say("Cadence favors Holy Strike first on comparable solo pulls. /tpal cadence list shows the evidence.")
        end
        local reason=ns.reason
        if ns.replayStep then reason=history[ns.replayFight or 1].rows[ns.replayStep].reason
        elseif ns.db.unlocked then reason="TEST" end
        return say(L.details[reason] or L.details.IDLE)
    end
    if cmd=="coachme" then return say(ns.Personal()) end
    if cmd=="timing" then
        local s=ns.last or {}
        local function time(t) return t and string.format("%.1fs",math.max(0,t-GetTime())) or L.missing end
        say(L.combatTime:format(s.ttk and string.format("%.1fs",s.ttk) or L.missing,
            s.lossRate and pct(s.lossRate,1).."/s" or L.missing,s.enemies or L.missing,pct(s.floor,s.maximum)))
        say(L.windows:format(time(s.markEnd),time(s.forbearanceEnd),time(s.regenAt),time(s.swingEnd)))
        return say(L.defenseLine:format(ns.DefenseStatus("shield"),ns.DefenseStatus("protection"),ns.DefenseStatus("hands")))
    end
    if cmd=="status" then return say(ns.Status()) end
    if cmd=="restrictions" then
        say(ns.Readings())
        return say(L.unknownHint)
    end
    if cmd=="check" then
        local version,build,_,interface=GetBuildInfo()
        say(string.format(L.clientBuild,version,build,interface))
        local addon=C_AddOns and ns.GetPublic(C_AddOns.GetAddOnMetadata,"TempoPaladin","Version")
        if type(addon)=="string" then say(L.loaded:format(addon)) end
        say(ns.Status())
        say(L.roleLine:format(L[ns.CombatRole(ns.book.known,ns.loadout.shield)],L[ns.db.build]))
        for _,k in ipairs(ns.spells) do
            if ns.book.known[k] then say(string.format(L.rank,label(k),ns.book.known[k],ns.book.icons[k] or "?")) end
        end
        say(L.echo.."   "..flag(ns.book.echo))
        say(L.nativeEcho.."   "..flag(ns.nativeEchoOn).."   ·   "..L.procs.."   "..flag(ns.nativeProcsOn))
        local cds,seals=0,0
        for _ in pairs(ns.db.learnedCD) do cds=cds+1 end
        for _ in pairs(ns.db.learnedSeal) do seals=seals+1 end
        say(("Learned cooldowns   %d   ·   Seal durations   %d"):format(cds,seals))
        if ns.last and ns.last.twistGuard then
            say(L.echo.."   "..(ns.last.echoPhase or "Waiting").."   ·   "..L[ns.db.twistMode])
        end
        return say(ns.Readings())
    end
    if not history[1] then return say(L.empty) end
    if cmd=="session" then
        local totals={duration=0,kills=0,spent=0}
        for i,f in ipairs(history) do
            if i<=10 then say(ns.FightText(f).."   ·   "..ns.EconomyText(f)) end
            if f.kills>0 then
                totals.duration=totals.duration+f.duration
                totals.kills=totals.kills+f.kills
                totals.spent=totals.spent+f.spent
                totals.partial=totals.partial or f.partial
            end
        end
        say(("Session · %d fights · "):format(#history)..ns.EconomyText(totals))
        say(ns.Personal())
    else
        local f=history[1]
        say(ns.FightText(f))
        say(string.format(L.counts,f.judges,f.strikes,f.heals))
        say(ns.EconomyText(f))
        say(ns.EfficiencyText(f))
        say(ns.Coaching(f))
        say(ns.Personal())
    end
end
