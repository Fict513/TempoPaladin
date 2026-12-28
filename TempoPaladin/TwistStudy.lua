-- Descriptive session evidence only. No saved rows or input to the chooser.
local _,ns=...
local fmt,floor=string.format,math.floor
local minimum,limit=3,96
local rows,pending={}
-- Each Pathfinder or field change starts a new window. Keep only an opaque
-- token per window in the observations, never its player-supplied label.
local windows=setmetatable({},{__mode="k"})
local function window()
    local route=ns.TwistRoute()
    if not route then return end
    if not windows[route] then windows[route]={} end
    return windows[route]
end

function ns.ClearTwistStudy() rows,pending={},nil end
function ns.TwistBreak() pending=nil end

local function flag(value) return value and 1 or 0 end
local function context(r,s)
    local c,gear=s.cfg,ns.loadout
    if not c.playbook or not c.echo or not s.echoKnown or c.seal=="manual" or s.hold
        or s.role~="ret" and s.role~="shock" or c.strategy=="aoe" or c.targets>1
        or r.unsafe or s.areaBlocked or s.elite or s.boss or not UnitIsTapDenied
        or not r.enemyMax or not r.hp or not s.maximum or not s.speed or s.speed<=0
        or not gear.main or not gear.main.id or s.twoHand==nil or s.shieldEquipped==nil then return end
    -- Equipment, spellbook and talent events also clear the entire sample,
    -- including changes away from the two weapon slots. Omit only twistMode.
    return table.concat({r.family,r.enemyLevel,r.enemyMax,r.playerLevel,
        s.role,c.role,c.build,c.strategy,c.targets,flag(c.automatic),c.seal,c.echoAt,
        gear.main.id,s.speed,flag(s.twoHand),flag(s.shieldEquipped),s.maximum,
        c.reserve,c.healAt,flag(c.adaptiveMana),flag(c.survival),flag(c.levelMomentum),
        c.refresh,flag(c.opener),flag(c.retShock),flag(c.exorcism),flag(c.ground),c.groundMana,c.shockMana,
        flag(c.economy),flag(c.swings),c.cadence,c.goal,
        floor(r.hp*4-.001),floor(s.mana*4/s.maximum-.001)},":")
end

function ns.TwistStart(r,s)
    local last=pending
    pending=nil
    local key=context(r,s)
    if not key then return end
    local route=window()
    if not route then return end
    local mode=s.cfg.twistMode
    if last and last.key==key and last.route==route and last.mode==mode then
        local gap=r.start-last.kill
        if gap>=0 and gap<=30 then last.gap=gap end
    end
    r.study={key=key,route=route,mode=mode}
end

-- Track the actual effective reserve on the successful manual swap. A cue
-- by itself, a missed swing or a timeout cannot complete the observation.
function ns.TwistCast(r,s,key)
    local t=r and r.study
    if not t or t.pair or not ns.echoIDs[key] or not s or s.pull~=r then return end
    t.reserve=nil
    if s.floor and ns.MatchedEchoCast(s,key) then
        if s.cfg.adaptiveMana and s.cfg.survival and s.cfg.reserve>0
            and (s.known.flash or s.known.holy) and not (s.cost.flash or s.cost.holy) then return end
        t.reserve=s.floor
    end
end

function ns.TwistReleased(s,from,to)
    local t=s.pull and s.pull.study
    if t and not t.pair and t.reserve and s.active==to and not s.hold and s.known[from] and s.known[to] then
        t.pair=table.concat({s.known[from],s.known[to],t.reserve},":")
    end
end

function ns.TwistFinish(r,f,life)
    local t=r.study
    if not t or not t.pair or r.unsafe or life<1 or not r.health or not ns.db.playbook
        or not ns.Number(f.spent) or t.route~=window() then return end
    t.kill,t.life,t.mana=r.kill,life,f.spent
    t.loss=math.max(0,100*(r.hp-r.health))
    -- Cadence observed any award before combat ended. Accept a single
    -- positive delta close to this kill, including a delayed XP update.
    if t.ambiguous or r.ambiguous or r.xpAt and math.abs(r.xpAt-r.kill)>1.5 then t.ambiguous=true
    else t.xp=r.xp end
    if #rows==limit then table.remove(rows,1) end
    rows[#rows+1],pending=t,t
end

function ns.TwistXP(gain,r)
    if not gain or gain<=0 then return end
    local t=pending
    if r then t=r.study end
    if not t then return end
    -- Cadence ignores late awards. For cycle XP/h a second award anywhere
    -- in the cycle makes its reward conditions ambiguous, even during travel.
    local kill=r and r.kill or t.kill
    if gain>1e7 or kill and GetTime()-kill>1.5 then t.xp,t.ambiguous=nil,true
    elseif not r then ns.CadenceXP(gain,t) end
end

local function median(list)
    table.sort(list)
    local n=#list
    return (list[floor((n+1)/2)]+list[floor((n+2)/2)])/2
end
local function summarize(out,list,reward)
    local life,gap,loss,mana,total={},{},{},{},0
    for i,t in ipairs(list) do
        life[i],gap[i],loss[i],mana[i]=t.life,t.gap,t.loss,t.mana
        total=total+t.life+t.gap
    end
    out.life,out.gap,out.loss,out.mana=median(life),median(gap),median(loss),median(mana)
    out.xph=3600*reward*out.n/total
end

function ns.TwistStudy()
    local x={fast={kills=0,n=0},mana={kills=0,n=0},min=minimum,enough=false,
        note=fmt("Insufficient evidence. Need %d matched cycles per mode.",minimum)}
    if not ns.db.playbook then
        x.note="Insufficient evidence. Record pulls is off."
        return x
    end
    local latest=rows[#rows]
    if not latest or latest.route~=window() then return x end
    local lists={fast={},mana={}}
    local mismatch=false
    for _,t in ipairs(rows) do
        if t.route==latest.route and t.key==latest.key and t.pair==latest.pair and t.xp==latest.xp then
            local out,list=x[t.mode],lists[t.mode]
            out.kills=out.kills+1
            if t.gap and t.xp then
                out.n=out.n+1
                list[out.n]=t
            end
        elseif t.mode~=latest.mode then mismatch=true end
    end
    if not latest.xp then
        x.note="Insufficient evidence. Need one readable XP gain per kill."
    elseif math.min(x.fast.n,x.mana.n)>=minimum then
        x.enough=true
        summarize(x.fast,lists.fast,latest.xp)
        summarize(x.mana,lists.mana,latest.xp)
        x.note=fmt("Advisory only. %d XP per kill. Recovery includes travel.",latest.xp)
    elseif mismatch then
        x.note="Insufficient evidence. Pull conditions or XP differ."
    end
    return x
end

function ns.TwistStudyLines()
    local x=ns.TwistStudy()
    local function line(label,t)
        local counts=fmt("%s  ·  %d kills  ·  %d cycles",label,t.kills,t.n)
        if not x.enough then return counts end
        return counts..fmt("  ·  %.1fs fight  ·  %.1fs recovery  ·  %.1f pp HP lost  ·  %.1f mana spent  ·  %.0f XP/h",
            t.life,t.gap,t.loss,t.mana,t.xph)
    end
    return {"Fast vs Mana saving  ·  Session medians and cycle XP/h",
        line("Fast",x.fast),line("Mana saving",x.mana),x.note}
end
