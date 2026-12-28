-- Session routes. Each XP delta belongs to a single segment. The route clock
-- already includes combat, rest and travel, so never add the return gap to it.
local _,ns=...
local fmt=string.format
local route,field,current,archive="default","quest",nil,{}
function ns.TwistRoute() return current end
local function close()
    if not current then return end
    current.elapsed=GetTime()-current.start
    if current.elapsed>=60 and current.gain>0 then
        table.insert(archive,1,current)
        archive[21]=nil
    end
    current=nil
end
local function mark(t,now)
    local points=t.points
    if not points[1] or now-points[#points].time>=30 then
        if #points>=61 then table.remove(points,1) end
        points[#points+1]={time=now,gain=t.gain}
    end
end
function ns.RouteSample(xp,gain)
    if not xp then current=nil return end
    local now=GetTime()
    if current and not gain then current=nil end
    if current and current.level~=xp.level then
        current.gain=current.gain+math.max(0,gain-xp.current)
        close()
    end
    if not current then
        current={name=route,field=field,level=xp.level,start=now,gain=0,kills=0,seconds=0,
            returns=0,gaps=0,points={},bands={}}
    else current.gain=current.gain+gain end
    current.left=xp.cap-xp.current
    mark(current,now)
end
function ns.RouteKill(f,gap)
    local r=current
    if not r or r.level~=f.playerLevel or f.start<r.start then return end
    r.kills,r.seconds=r.kills+1,r.seconds+f.soloLife
    if gap and f.start-gap>=r.start then r.returns,r.gaps=r.returns+1,r.gaps+gap end
    local band=math.max(-3,math.min(3,f.enemyLevel-f.playerLevel))
    local b=r.bands[band] or {seconds=0,n=0}
    b.n,b.seconds=b.n+1,b.seconds+f.soloLife
    r.bands[band]=b
end
local function recent(t,window,now)
    for _,p in ipairs(t.points) do
        local elapsed=now-p.time
        if elapsed<=window and elapsed>=60 then return 3600*(t.gain-p.gain)/elapsed end
    end
end
local function rate(v) return v and fmt("%.0f",v) or "—" end
local function estimate(t,a,b,c)
    if not a or a<=0 or t.left<=0 then return "ETA unavailable until the route has a positive rate." end
    local lo,hi=math.min(a,b or a,c or a),math.max(a,b or a,c or a)
    if lo<=0 then return "No recent gain. The upper ETA is unknown." end
    local fast,slow=math.ceil(60*t.left/hi),math.ceil(60*t.left/lo)
    local range=fast==slow and ("about "..fast) or (fast.."–"..slow)
    return fmt("Time to level  ·  %s min  ·  %d XP left",range,t.left)
end
function ns.PaceLines()
    ns.SampleXP()
    local t=current
    if not t then return {ns.L.xpMissing,"A new route window starts with the next readable XP value."} end
    local now=GetTime()
    local elapsed=now-t.start
    local a=elapsed>=60 and t.gain*3600/elapsed or nil
    local b,c=recent(t,300,now),recent(t,900,now)
    local lines={
        fmt("%s  ·  %s  ·  Level %d  ·  +%d XP",t.name,t.field,t.level,t.gain),
        fmt("XP/h   Route %s   ·   Last 5 min %s   ·   15 min %s",rate(a),rate(b),rate(c)),
        elapsed<60 and "Rates appear after one minute. Travel and rests count." or estimate(t,a,b,c),
        fmt("%d solo kills   ·   %.1fs fighting   ·   %.1fs between pulls",t.kills,t.seconds,t.gaps)}
    local worst,value
    for band,x in pairs(t.bands) do
        if x.n>=3 and (not value or x.seconds/x.n>value) then worst,value=band,x.seconds/x.n end
    end
    local band=worst==0 and "same level" or worst and fmt("%+d levels%s",worst,math.abs(worst)==3 and " or farther" or "")
    lines[5]=worst and fmt("Slowest enemies  ·  %s  ·  %.1fs per kill",band,value) or "Need three kills per enemy level band."
    local seen={}
    for _,r in ipairs(archive) do
        if r.level==t.level and not seen[r.field] then
            lines[#lines+1]=fmt("Previous %s  ·  %s  ·  %.0f XP/h",r.field,r.name,3600*r.gain/r.elapsed)
            seen[r.field]=true
        end
    end
    lines[#lines+1]="Start a fresh route with /tpal pathfinder NAME."
    return lines
end
function ns.RouteCommand(cmd,arg)
    if cmd=="field" and arg~="quest" and arg~="grind" then return ns.Say("/tpal field quest / grind") end
    if cmd=="pathfinder" and (#arg>24 or not arg:match("^[a-z0-9_-]+$")) then
        return ns.Say("/tpal pathfinder NAME  ·  Use 1–24 letters, digits, - or _.")
    end
    ns.SampleXP()
    if cmd=="pathfinder" then close() route=arg
    elseif field~=arg then close() field=arg end
    ns.SampleXP()
    ns.Say("Route  ·  "..route.."  ·  "..field)
    ns.RefreshPanel()
end

function ns.AuditLines()
    local errors,sum,absolute={},0,0
    local last
    for _,f in ipairs(ns.history) do
        if f.prediction and f.soloLife then
            local delta=f.prediction-f.soloLife
            last=last or fmt("Last estimate %.1fs  ·  actual %.1fs",f.prediction,f.soloLife)
            errors[#errors+1]=math.abs(delta)
            sum,absolute=sum+delta,absolute+math.abs(delta)
        end
    end
    local n=#errors
    table.sort(errors)
    local lines={fmt("%d / 100 session fights   ·   %d forecasts checked",#ns.history,n),
        "One forecast at 35–65% health per comparable solo kill.",
        last or "No qualifying forecast yet."}
    if n>0 then
        lines[4]=fmt("Mean error %.1fs  ·  bias %+.1fs  ·  90th pct %.1fs",absolute/n,sum/n,errors[math.ceil(.9*n)])
        lines[5]="A positive bias means the estimate was too long."
    end
    lines[#lines+1]="Use /tpal scores for agreement with the next cue."
    return lines
end
