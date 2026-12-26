-- SinisterTempo 16.0 Cadence comparison, specialized for the two Paladin openers.
-- Rows arrive oldest first. Compute recent medians before sorting the full sets.
local _,ns=...
local fmt,abs,min,max,floor,ceil=string.format,math.abs,math.min,math.max,math.floor,math.ceil
local metrics={"cycle time proxy","personal DPS","health loss","health loss","cycle time proxy",
    "kill time","XP/h","XP/h","recovery time"}
ns.CadenceMetrics=metrics
local function median(t)
    table.sort(t)
    local n=#t
    return (t[floor((n+1)/2)]+t[ceil((n+1)/2)])/2
end
local function recent(t)
    local n=#t
    return median({t[n-3],t[n-2],t[n-1],t[n]})
end
local function value(row,metric)
    if metric==1 or metric==5 then return row.gap and row.seconds+row.gap end
    if metric==7 or metric==8 then return row.xp and 3600*row.xp/(row.seconds+row.gap) end
    if metric==2 then return row.dps end
    if metric==3 or metric==4 then return row.loss end
    if metric==9 then return row.gap end
    return row.seconds
end

-- Never compare unequal rewards (e.g. rested vs normal XP). A reward
-- change or sparse coverage keeps time as an explicitly labelled proxy.
-- Survivor may favor a faster recovery only with comparable health loss.
local function selectMetric(rows,metric,needed)
    if metric~=1 and metric~=5 and metric~=3 then return metric end
    local xp,left,right,healthA,healthB,gapA,gapB=nil,0,0,{},{},{},{}
    for _,row in ipairs(rows) do
        local side=row.actual=="judge"
        if metric==3 then
            local t=side and healthA or healthB
            t[#t+1]=row.loss
            if row.gap then
                local gaps=side and gapA or gapB
                gaps[#gaps+1]=row.gap
            end
        elseif row.xp and row.gap then
            if xp and row.xp~=xp then return metric end
            xp=row.xp
        end
        if row.gap and (metric==3 or row.xp) then
            if side then left=left+1 else right=right+1 end
        end
    end
    if min(left,right)>=needed then
        if metric==3 then
            if abs(median(healthA)-median(healthB))<=2 and abs(median(gapA)-median(gapB))>=.35 then return 9 end
        else return metric==1 and 7 or 8,xp end
    end
    return metric
end
local function outcome(x,a,b,lossA,lossB,gapA,gapB,switches,reward)
    local metric=x.metric
    if switches<2 then x.why="Need two switches to limit order bias." return end
    local lastA,lastB=recent(a),recent(b)
    local recentLoss=recent(lossB)-recent(lossA)
    local left,right=median(a),median(b)
    local xp=metric==7 or metric==8
    local sign=(metric==2 or xp) and 1 or -1
    local gain=(right-left)*sign
    x.lead=gain/max(1,abs(left),abs(right))
    local health=metric==3 or metric==4
    local unit=health and " pct points" or metric==2 and " DPS" or xp and " XP/h" or "s"
    x.evidence=x.evidence..fmt(" · %.1f vs %.1f%s",left,right,unit)
    local low,high=a,b
    if left>right then low,high=b,a end
    local difference=xp and abs(3600*reward/left-3600*reward/right) or abs(gain)
    if gain~=0 and (lastB-lastA)*sign*gain<=0 then
        x.stale,x.why=true,"Recent results no longer agree with the earlier lead."
    elseif low[ceil(#low*.75)]>=high[ceil(#high*.25)] or abs(x.lead)<.08
        or difference<(health and 5 or metric==2 and 0 or .35) then
        x.why="Small lead or overlapping middle ranges."
    elseif gain<0 then x.why="Matched results support the normal choice."
    elseif median(lossB)>median(lossA)+(metric==9 and 2 or 4)
        or lossB[ceil(#lossB*.75)]>lossA[ceil(#lossA*.75)]+5 then
        x.why="The alternative costs too much health."
    elseif recentLoss>4 then
        x.stale,x.why=true,"Recent pulls cost too much health. Keep the normal choice."
    elseif health and min(#gapA,#gapB)>=6 then
        local change=recent(gapB)-recent(gapA)
        if median(gapB)>median(gapA)+1 then
            x.why="The alternative needs longer recovery between pulls."
        elseif change>1 then
            x.stale,x.why=true,"Recent recovery slowed down. Keep the normal choice."
        end
    end
end
function ns.CadenceCompare(rows,requested)
    local needed,checks=12,3
    local metric,reward=selectMetric(rows,requested,needed)
    local a,b,lossA,lossB,gapA,gapB={},{},{},{},{},{}
    local previous,switches,seen=nil,0,0
    for _,row in ipairs(rows) do
        local n=value(row,metric)
        if n then
            local actual=row.actual
            local side=actual=="judge"
            local t,loss,gap=side and a or b,side and lossA or lossB,side and gapA or gapB
            t[#t+1],loss[#loss+1]=n,row.loss
            if row.gap then gap[#gap+1]=row.gap end
            if previous and previous~=actual then switches=switches+1 end
            previous=actual
            if row.shadow==metric then seen=seen+1 end
        end
    end
    local x={a=#a,b=#b,n=min(#a,#b),seen=seen,confidence="Learning",lead=0,metric=metric}
    x.evidence=fmt("Judgement %d / Holy Strike %d · %s",#a,#b,metrics[metric])
    x.experiment=fmt("Need %d more %s and %d more %s on matched pulls.",max(0,needed-#a),"Judgements",max(0,needed-#b),"Holy Strikes")
    if x.n<needed then
        if metric==2 then x.why="Need matched readings from your personal damage meter."
        elseif metric==1 or metric==5 then x.why="Cycle time requires a similar next pull within 30 seconds."
        else x.why="Need 12 recent pulls per action under the same conditions." end
        return x
    end
    x.confidence="Unclear"
    x.experiment="Alternate comparable choices on the same enemy when safe."
    outcome(x,a,b,lossA,lossB,gapA,gapB,switches,reward)
    if not x.why then
        x.strong,x.confidence=true,"Strong"
        x.experiment=seen<checks and "Complete three shadow checks before changing an icon."
            or "Keep checking these results on comparable pulls."
    end
    return x
end
