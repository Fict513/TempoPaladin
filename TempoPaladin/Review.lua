-- Session-only evidence. The live chooser never reads review rows.
-- Event rows own scalar copies, never the two reusable snapshot tables.
local _,ns=...
local active,fmt= nil,string.format
local maxRows,maxAttempts=24,12
local emergency={HEAL=true,DEFEND=true,RESCUE=true,BULWARK=true,DISPEL=true}
local moves={wrath=true,exorcism=true,holyWrath=true,holy=true,flash=true}
local area={consecrate=true,holyWrath=true,cleave=true}
local function stamp(r) return math.max(0,GetTime()-r.at) end
local function acquire(rows,limit)
    local row
    if #rows==limit then
        row=table.remove(rows,1)
        for k in pairs(row) do row[k]=nil end
    else row={} end
    rows[#rows+1]=row
    return row
end
-- Keep changes in a circular buffer during combat. Rotate only once when
-- combat ends. Adjacent calls can reuse the same observation object safely.
local function nextRow(r,blank)
    local i=(r.cursor or 0)%maxRows+1
    r.cursor=i
    local row=r.rows[i]
    if not row then row={} r.rows[i]=row
    elseif blank then for k in pairs(row) do row[k]=nil end
    else row.atCast,row.cast,row.earlierCost,row.wait=nil,nil,nil,nil end
    return row
end
function ns.ReviewStart(f)
    active={at=f.start,rows={},attempts={}}
    f.review=active
end
local function closeAttempt(r,why)
    local a=r.open
    if a then
        if not a.outcome then
            a.outcome=a.hidden and "unknown" or a.expired and "expiry" or a.avoided and (a.avoid=="SHORT" and "unknown" or "avoidance") or why
        end
        a.ended=stamp(r)
    end
    r.open=nil
end
local function closeHint(r,why)
    local h=r.hint
    if not h then return end
    local a=acquire(r.attempts,maxAttempts)
    a.from,a.to,a.mode,a.request=h.from,h.to,h.mode,h.at
    a.outcome,a.ended=why,stamp(r)
    r.hint=nil
end
function ns.ReviewStop()
    if active then
        closeAttempt(active,"reset")
        closeHint(active,"prompt")
        if active.cursor and active.cursor<#active.rows then
            local ordered={}
            for i=1,maxRows do ordered[i]=active.rows[(active.cursor+i-1)%maxRows+1] end
            active.rows=ordered
        end
        active.cursor,active.back=nil,nil
    end
    active=nil
end
function ns.ReviewReset(kind)
    local r=active
    if not r then return end
    if kind=="target" then r.changed=true end
    if kind=="unknown" then r.unavailable=true end
    closeAttempt(r,kind=="unknown" and "unknown" or "reset")
    closeHint(r,kind=="unknown" and "unknown" or "reset")
    r.back=nil
end
function ns.ReviewSwap(from,to,mode,deadline)
    local r=active
    if not r then return end
    closeAttempt(r,"reset")
    local a=acquire(r.attempts,maxAttempts)
    r.open=a
    a.from,a.to,a.mode,a.swap,a.deadline=from,to,mode,stamp(r),deadline-r.at
    if r.hint and r.hint.from==from and r.hint.to==to then a.request=r.hint.at end
    r.hint=nil
end
function ns.ReviewAvoid(kind)
    local r=active
    local a=r and r.open
    if a and not a.outcome then
        -- A target avoidance event does not identify the attacker.
        a.avoided,a.avoid=stamp(r),kind or "SHORT"
        a.afterAvoid=true
    end
end
function ns.ReviewSwing()
    local r=active
    local a=r and r.open
    if a and not a.outcome then
        if not a.cleared and not a.hidden then a.afterAvoid=nil end
        a.swing=stamp(r)
    end
end
function ns.ReviewStacks(s,t,count,released)
    local r=active
    local a=r and r.open
    if not a or a.outcome then return end
    a.deadline=t.deadline-r.at
    if s.active==t.to then a.confirmed=a.confirmed or stamp(r) end
    if count==nil or s.active==nil or not t.stackEnd then a.hidden=true
    elseif count>0 then
        a.hidden,a.cleared=nil,nil
    elseif count==0 and t.seen and not a.cleared then a.cleared=stamp(r) end
    if t.stackEnd and s.now>=t.stackEnd then a.expired=true end
    if released or s.now>=t.deadline then
        if a.hidden or not a.confirmed then a.outcome="unknown"
        elseif a.expired then a.outcome="expiry"
        elseif a.afterAvoid and a.avoided then a.outcome=a.avoid=="SHORT" and "unknown" or "avoidance"
        elseif s.now>=t.deadline and released then a.outcome="timeout"
        elseif released and s.now<t.deadline and a.swing and a.cleared and math.abs(a.swing-a.cleared)<=1.6 then a.outcome="release"
        elseif released or a.cleared then a.outcome="unknown"
        else a.outcome="timeout" end
        a.ended=stamp(r)
        r.open=nil
        r.back=a
        return a.outcome
    end
end

-- A changed priority and an unobservable spell are different outcomes.
-- Explain only transitions supported by the current public snapshot.
local function cause(r,s,key,reason,previous,prior)
    if r.changed then return "target" end
    if r.unavailable or s.pause=="HIDDEN" then return "unknown" end
    if emergency[reason] then return "emergency" end
    if s.pause=="BUSY" then return "busy" end
    if not s.valid then return "invalid" end
    if not previous then return "first" end
    if s.hold and not previous.hold then return "hold" end
    if s.twistGuard or s.echoPhase then return "echo" end
    if s.danger or reason=="STOPHEAL" or reason=="PRIORITY_CAST" then return "danger" end
    if prior then
        if (s.nearbyControl or s.areaBlocked) and area[prior] then return "control" end
        if s.moving and moves[prior] and not (prior=="exorcism" and s.instantExorcism or prior=="wrath" and s.instantWrath) then return "movement" end
        local due=s.availableAt and s.availableAt[prior]
        if due and due>s.now then return "cooldown" end
        if s.cost[prior] and s.mana and s.floor then
            if s.mana-s.cost[prior]<s.floor then return "reserve" end
            if key and key==previous.key and previous.next==prior and not previous.atCast and s.cost[key]
                and s.mana-s.cost[key]-s.cost[prior]<s.floor then return "reserve",prior,s.cost[key] end
        end
        if not s.mana or not s.targetHP or s.active==nil or s.cool[prior]==nil and previous.ready and prior==previous.key then
            return "unknown"
        end
    end
    if reason=="REFRESH" then return "refresh" end
    if s.melee==false then return "range" end
    if s.mana and s.floor and s.cost.consecrate and s.ready.consecrate and s.cfg.ground
        and s.mana-s.cost.consecrate<s.floor and (previous.next=="consecrate" or previous.key=="consecrate") then
        return "reserve","consecrate"
    end
    if previous.cast then return "cast" end
    return "priority"
end
function ns.ReviewObserve(s,key,reason,base,baseReason)
    local r=active
    if not r or not s.combat then return end
    local prev=r.rows[r.cursor]
    if r.hint and (reason~="ECHO" or r.hint.from~=s.active or r.hint.to~=key) then closeHint(r,"prompt") end
    if reason=="ECHO" and (not r.hint or r.hint.from~=s.active or r.hint.to~=key) then
        r.hint={from=s.active,to=key,mode=s.cfg.twistMode,at=stamp(r)}
    end
    if prev and not r.changed and not r.unavailable and not r.after and prev.key==key and prev.reason==reason
        and prev.next==s.nextKey and prev.phase==s.echoPhase and prev.hold==s.hold then return end
    local prior=prev and (prev.cast and prev.next or prev.key~=key and prev.key or prev.next)
    local why,alternate,firstCost=cause(r,s,key,reason,prev,prior)
    if alternate then prior=alternate end
    local row=nextRow(r)
    row.time,row.key,row.next,row.reason,row.phase=s.now-r.at,key,s.nextKey,reason,s.echoPhase
    row.hold,row.cause,row.prior,row.ready=s.hold,why,prior,s.ready[key]
    row.before,row.firstCost=prev and prev.key,firstCost
    row.mana,row.floor,row.cost=s.mana,s.floor,prior and s.cost[prior]
    row.wasForecast=prev and prior and prev.next==prior or nil
    if prior and s.availableAt and s.availableAt[prior] then row.wait=s.availableAt[prior]-s.now end
    row.alternative=key and s.cost[key]
    if row.prior and prev and not row.cost then
        row.earlierCost=prev.next==prior and prev.nextCost or prev.key==prior and prev.alternative or nil
    end
    row.nextCost=s.nextKey and s.cost[s.nextKey]
    r.after,r.changed,r.unavailable=nil,nil,nil
    if ns.db.captureReview and key and not s.pause and s.valid and (not r.sampleAt or s.now-r.sampleAt>=.25) then
        ns.FreezeDecision(r,s,base,baseReason,key,reason)
        r.sampleAt=s.now
    end
end
function ns.ReviewCast(key)
    local r=active
    if not r then return end
    local a=r.back
    if a and key and ns.echoIDs[key] then
        if key==a.from and (a.mode=="mana" or stamp(r)-a.ended<=4) then a.returned=stamp(r) end
        r.back=nil
    end
    local row=r.rows[r.cursor]
    if not row or row.atCast or r.changed or r.unavailable then
        row=nextRow(r,true)
        row.cause,row.time="unknown",stamp(r)
    end
    row.cast,row.atCast=key or false,stamp(r)
    r.after=true
end
function ns.ReviewTrim(history)
    -- Keep legacy HUD replay for all 100 fights. Keep richer evidence for
    -- the most recent 20 and opt-in decision samples for just the latest 5.
    if history[21] then history[21].review=nil end
    local old=history[6] and history[6].review
    if old then old.samples=nil end
end
function ns.PurgeSamples()
    if active then active.samples=nil end
    for _,f in ipairs(ns.history) do if f.review then f.review.samples=nil end end
end
function ns.ReviewLabel(key)
    if not key then return "—" end
    return ns.book.labels[key] or ns.L[key] or key
end
ns.reviewReason={
    first="First observed cue",target="Target changed",unknown="Reading unavailable",
    invalid="No valid target",emergency="Survival or dispel override",danger="Priority cast",
    movement="Movement blocked a cast",control="Area attack held for control",
    reserve="Spending would cross the reserve",cooldown="Cooldown active",
    refresh="Seal refresh due",range="Outside melee range",busy="Casting or channeling",
    echo="Echo timing",hold="Hold enabled",cast="After your cast",priority="Priority changed"}
ns.reviewOutcome={prompt="No swap observed",release="Release observed",avoidance="Avoidance observed",expiry="Stacks expired",
    timeout="Timeout",reset="Attempt reset",unknown="Reading unavailable"}
function ns.ReviewBudget(row)
    local price=row.cost or row.earlierCost
    if not row.mana or not row.floor or not price then return "Cost or reserve unavailable" end
    local remaining=row.mana-price-(row.firstCost or 0)
    return fmt("%s%.0f − %.0f = %.0f mana   ·   Reserve %.0f   ·   %s",
        row.firstCost and fmt("%.0f − ",row.mana) or row.earlierCost and "Earlier cost   " or "",row.firstCost or row.mana,price,remaining,row.floor,
        remaining>=row.floor and "Fits" or "Short "..math.ceil(row.floor-remaining))
end
