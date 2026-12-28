local _,ns=...
local L=ns.L
L.phaseUNLEASH=L.phaseUNLEASH or "UNLEASH"
L.phaseHIT=L.phaseHIT or "HIT"
L.phaseRETURN=L.phaseRETURN or "RETURN"
L.defensiveWarning=L.defensiveWarning or "Defensive   ·   %s"
L.readyWarning=L.readyWarning or "Ready   ·   %s"
L.latencyMS=L.latencyMS or "%d ms"
L.moveSwing=L.moveSwing or "Swing & Echo"
L.moveReminders=L.moveReminders or "Reminders"
L.moveProcs=L.moveProcs or "Effects & charges"

local procs={
    {key="crusader",ids={20007}},
    {key="destiny",ids={17152}},
    {key="vengeance",ids={20050,20052,20053,20054,20055}},
    {key="holyShield",ids=ns.ranks.holyShield},
    {key="redoubt",ids={20128,20131,20132,20133,20134}},
}
local echoes={}
local media="Interface\\AddOns\\TempoPaladin\\Media\\"
local docks,main={},nil
local swing,proc,reminder,bar,band,time,latency,phase,phaseIcon,defIcon
local procRow,echoRow
local lastNetwork,delay
local lastPhase,lastAggro,lastDefense
local lastSound={}
local function setIcon(t,id)
    if id and id~=t.current then t:SetTexture(id) t.current=id end
    local visible=not not id
    if t.displayed~=visible then t:SetShown(visible) t.displayed=visible end
end

-- Reuse the guarded aura reader and the existing cache invalidation timer.
-- All five slots are independent. Keep the summary icon for older reports.
function ns.ReadProcHUD(b,now,aura)
    if not ns.db.procs then return end
    for _,slot in ipairs(procs) do
        local on,at,count=aura(slot.ids)
        if on and (not at or at>now) then
            local id=ns.Number(ns.GetPublic(C_Spell.GetSpellTexture,slot.ids[1]))
            if id and id>0 then
                b.procList=b.procList or {}
                b.procList[slot.key]={icon=id,expires=at,count=count}
                if not b.procIcon then b.procIcon,b.procCount=id,count end
                if at and (not b.procEnd or at<b.procEnd) then b.procEnd=at end
            end
        end
    end
end

-- Ask for standard readiness checks at the alert thresholds without changing
-- the resource warning, survival thresholds, or decision order. The main
-- event loop can still suppress a recently cast spell before we display it.
function ns.ReadDefensiveHUD(s,check)
    local cfg=s.cfg
    if not s.combat or not cfg.defensiveAlert or not cfg.survival or s.hold then return end
    local hp=s.health
    if not hp and not cfg.defensiveReady then return end
    local low=s.low
    if not hp or hp<=cfg.defensiveAt/100 then
        if s.role=="tank" and s.shieldEquipped and s.cool.bulwark==nil then check(s,"bulwark") end
        if s.cool.shield==nil then check(s,"shield") end
        if s.cool.protection==nil then check(s,"protection") end
    end
    if (not hp or hp<=cfg.handsAt/100) and s.cool.hands==nil then check(s,"hands") end
    s.low=low
end

local function defense(s)
    local cfg=s.cfg
    if not cfg.defensiveAlert or not cfg.survival or not s.combat or s.hold or s.pause or s.bubble then return end
    local hp=s.health
    -- Hidden health permits a quiet availability indicator only. Avoid claiming
    -- a shield is usable if a lockout may be active.
    if not hp and not cfg.defensiveReady then return end
    if s.bubble==false and s.forbearance==false and (not hp or hp<=cfg.defensiveAt/100) then
        if s.role=="tank" and s.shieldEquipped and s.ready.bulwark then return "bulwark" end
        if s.ready.shield then return "shield" end
        if s.ready.protection then return "protection" end
    end
    if (not hp or hp<=cfg.handsAt/100) and s.ready.hands then return "hands" end
end

local function text(parent,height,x,y,r,g,b)
    local t=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    t:SetFont(STANDARD_TEXT_FONT,height,"OUTLINE")
    t:SetShadowColor(0,0,0,1)
    t:SetShadowOffset(1,-1)
    t:SetTextColor(r or 1,g or .94,b or .8)
    t:SetPoint("CENTER",parent,"CENTER",x,y)
    if t.SetWordWrap then t:SetWordWrap(false) end
    return t
end

local function offset(n)
    return math.max(-8192,math.min(8192,math.floor(n+.5)))
end
local function position(d)
    local cfg=ns.db
    local scale=cfg[d.key.."Scale"]/100
    d.frame:SetSize(d.width*scale,d.height*scale)
    d.content:SetScale(scale)
    d.frame:ClearAllPoints()
    d.frame:SetPoint("CENTER",main,"CENTER",d.dx+cfg[d.key.."X"],d.dy+cfg[d.key.."Y"])
end
local function finishDrag(d)
    if not d.drag then return end
    d.drag=false
    local f=d.frame
    f:StopMovingOrSizing()
    f:SetUserPlaced(false)
    if ns.db.unlocked and not InCombatLockdown() then
        local x,y=f:GetCenter()
        local mx,my=main:GetCenter()
        if x and y and mx and my then
            ns.db[d.key.."X"],ns.db[d.key.."Y"]=offset(x-mx-d.dx),offset(y-my-d.dy)
        end
    end
    position(d)
end
local function dock(key,w,h,title)
    -- Unscaled hit box keeps drag coordinates in UIParent units. Only the
    -- explicit out-of-combat editor accepts cursor input. No key bindings.
    local f=CreateFrame("Frame",nil,UIParent)
    f:Hide()
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    local content=CreateFrame("Frame",nil,f)
    content:SetSize(w,h)
    content:SetPoint("CENTER")
    content:EnableMouse(false)
    local d={key=key,frame=f,content=content,width=w,height=h}
    docks[#docks+1]=d
    f:SetScript("OnDragStart",function()
        if ns.db.unlocked and not InCombatLockdown() then d.drag=true f:StartMoving() end
    end)
    f:SetScript("OnDragStop",function() finishDrag(d) end)
    local handle=CreateFrame("Frame",nil,f)
    handle:SetAllPoints(f)
    handle:EnableMouse(false)
    local edge=handle:CreateTexture(nil,"BACKGROUND")
    edge:SetAllPoints(handle)
    edge:SetColorTexture(.76,.54,.2,.84)
    local fill=handle:CreateTexture(nil,"BORDER")
    fill:SetPoint("TOPLEFT",handle,"TOPLEFT",1,-1)
    fill:SetPoint("BOTTOMRIGHT",handle,"BOTTOMRIGHT",-1,1)
    fill:SetColorTexture(.05,.08,.12,.97)
    text(handle,13,0,0):SetText(title)
    d.handle=handle
    return d
end

-- Common composition for readable fallback slots and native initializers.
function ns.AuraRegions(f)
    local rim=f:CreateTexture(nil,"BACKGROUND")
    rim:SetAllPoints(f)
    rim:SetColorTexture(.96,.76,.34)
    local icon=f:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("TOPLEFT",f,"TOPLEFT",1,-1)
    icon:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-1,1)
    icon:SetTexCoord(.06,.94,.06,.94)
    local count=text(f,12,0,0,1,.91,.38)
    count:ClearAllPoints()
    count:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",1,-1)
    return icon,count,text(f,11,0,-21)
end

local function row(parent,y)
    local wrap=CreateFrame("Frame",nil,parent)
    wrap:EnableMouse(false)
    wrap:SetSize(170,42)
    wrap:SetPoint("TOP",parent,"TOP",0,y)
    wrap:Hide()
    local result={wrap=wrap}
    for i=1,5 do
        local f=CreateFrame("Frame",nil,parent)
        f:EnableMouse(false)
        f:SetSize(28,28)
        f:SetPoint("TOP",parent,"TOP",(i-3)*34,y)
        local icon,count,duration=ns.AuraRegions(f)
        result[i]={frame=f,icon=icon,count=count,duration=duration}
        f:Hide()
    end
    return result
end

function ns.CreateHUD(frame,makeBar)
    main=frame
    for _,key in ipairs({"command","righteous","lightSeal","wisdomSeal","justiceSeal"}) do
        echoes[#echoes+1]={key=key,ids={ns.echoIDs[key]}}
    end
    proc=dock("proc",174,46,L.moveProcs)
    procRow=row(proc.content,-2)
    reminder=dock("reminder",332,86,L.moveReminders)
    reminder.loss=text(reminder.content,14,0,32,1,.5,.25)
    reminder.loss:SetText(L.lost)
    reminder.defense=text(reminder.content,13,11,10,.42,.9,1)
    defIcon=reminder.content:CreateTexture(nil,"ARTWORK")
    defIcon:SetPoint("RIGHT",reminder.defense,"LEFT",-3,0)
    defIcon:SetSize(20,20)
    reminder.group=text(reminder.content,13,0,-12)
    reminder.supply=text(reminder.content,13,0,-31,1,.81,.42)
    reminder.group:SetWidth(330)
    reminder.supply:SetWidth(330)
    swing=dock("swing",174,92,L.moveSwing)
    local p=swing.content
    echoRow=row(p,-2)
    local track=p:CreateTexture(nil,"BACKGROUND")
    track:SetTexture(media.."Track.tga")
    track:SetSize(174,16)
    track:SetPoint("CENTER",p,"CENTER",0,-10)
    swing.track=track
    bar=makeBar(p,1,.79,.32)
    bar:SetSize(168,12)
    bar:SetPoint("CENTER",track,"CENTER")
    band=bar:CreateTexture(nil,"ARTWORK",nil,3)
    band:SetPoint("RIGHT",bar,"RIGHT",0,0)
    band:SetColorTexture(1,.23,.12,.85)
    time=text(bar,11,0,0)
    latency=text(bar,10,-54,0)
    phase=text(p,14,10,-32,1,.83,.29)
    phaseIcon=p:CreateTexture(nil,"ARTWORK")
    phaseIcon:SetSize(20,20)
    phaseIcon:SetPoint("RIGHT",phase,"LEFT",-5,0)
end

function ns.LayoutHUD(outer)
    local cfg=ns.db
    local margin=math.max(132*cfg.scale/100,outer/2+22)
    -- The two frames grow away from the shared gap. Resizing one never
    -- moves the other, including after either has been dragged.
    swing.dx,swing.dy=-margin-87*cfg.swingScale/100,21-46*cfg.swingScale/100
    proc.dx,proc.dy=-margin-87*cfg.procScale/100,27+23*cfg.procScale/100
    reminder.dx,reminder.dy=0,outer/2+57*cfg.scale/100+43*cfg.reminderScale/100
    for _,d in ipairs(docks) do
        if not cfg.unlocked or InCombatLockdown() then finishDrag(d) end
        d.frame:EnableMouse(cfg.unlocked and not InCombatLockdown())
        if not d.drag then position(d) end
    end
end

local function present(d,visible,edit)
    visible=visible or edit
    if d.edit~=edit then
        d.handle:SetShown(edit)
        d.content:SetShown(not edit)
        d.edit=edit
    end
    if visible then
        local alpha=edit and 1 or (InCombatLockdown() and ns.db.opacity or ns.db.idleopacity)/100
        if d.alpha~=alpha then d.frame:SetAlpha(alpha) d.alpha=alpha end
    end
    if d.visible~=visible then d.frame:SetShown(visible) d.visible=visible end
end
local function ticker(d,fn)
    if d.ticker~=fn then d.frame:SetScript("OnUpdate",fn) d.ticker=fn end
end
function ns.HideHUD(edit)
    if not main then return end
    for _,d in ipairs(docks) do
        if d.drag and not edit then finishDrag(d) end
        present(d,false,edit==true)
        ticker(d,nil)
    end
    lastPhase,lastAggro,lastDefense=nil,nil,nil
    ns.nativeEchoOn,ns.nativeProcsOn=false,false
end

local function timer(cell,now)
    local seconds=cell.expires and math.ceil(cell.expires-now)
    if seconds and seconds<=0 then
        cell.frame:Hide()
        cell.expires=nil
        seconds=nil
    end
    if seconds~=cell.seconds then
        cell.duration:SetText(seconds and tostring(seconds) or "")
        cell.seconds=seconds
    end
end
local function updateRow(r,now)
    if now<(r.nextTick or 0) then return end
    r.nextTick=now+.1
    r.ticking=false
    for _,cell in ipairs(r) do
        if cell.expires then timer(cell,now) end
        if cell.expires then r.ticking=true end
    end
end
local function showRow(r,slots,s,echo,native,enabled)
    local visible=false
    r.ticking=false
    if not r.fallback and (not enabled or native or echo and not s.echoStacks or not echo and not s.procList) then
        return native
    end
    for i,slot in ipairs(slots) do
        local cell=r[i]
        local id,count,at
        if enabled and not native then
            if echo then
                count=s.echoStacks and s.echoStacks[slot.key]
                if count and count>0 then
                    id=ns.book.icons[slot.key]
                    at=s.echoExpires and s.echoExpires[slot.key]
                end
            else
                local effect=s.procList and s.procList[slot.key]
                if effect then id,count,at=effect.icon,effect.count,effect.expires end
            end
        end
        cell.expires=nil
        if id and (not at or at>s.now) then
            setIcon(cell.icon,id)
            if count~=cell.stack then
                cell.count:SetText(count and count>0 and (echo and L.echoCount:format(count) or tostring(count)) or "")
                cell.stack=count
            end
            cell.expires=at
            if at then r.ticking=true end
            timer(cell,s.now)
            visible=true
        end
        cell.frame:SetShown(id~=nil and (not at or at>s.now))
    end
    r.fallback=visible
    return visible or native
end
local function tickProc()
    updateRow(procRow,GetTime())
    if not procRow.ticking then ticker(proc,nil) end
end

-- Share one public network sample between the bar and Echo recovery. It
-- never moves the swing deadline or changes spell readiness.
function ns.NetworkMS(now)
    if GetNetStats and (not lastNetwork or now-lastNetwork>=2) then
        lastNetwork=now
        local ok,_,_,home,world=pcall(GetNetStats)
        delay=ok and (ns.Number(world) or ns.Number(home)) or nil
    end
    if delay and delay>0 and delay<60000 then return delay end
end
local function showBand(now,span)
    local valid=ns.NetworkMS(now)
    if valid then
        band:SetSize(math.max(1,168*math.min(1,delay/(span*1000))),12)
        latency:SetText(L.latencyMS:format(math.floor(delay+.5)))
    end
    band:SetShown(not not valid)
    latency:SetShown(not not (valid and ns.db.timers))
end
local function tickSwing()
    local now=GetTime()
    if swing.expires then
        local left=math.max(0,swing.expires-now)
        bar:SetValue(math.max(0,swing.span-left))
        if ns.db.timers and now>=(swing.nextTick or 0) then
            swing.nextTick=now+.05
            time:SetText(("%.1f"):format(left))
        end
        if left<=0 then
            swing.expires=nil
            bar:Hide()
            swing.track:Hide()
        end
    end
    if echoRow.ticking then updateRow(echoRow,now) end
    if not swing.expires and not echoRow.ticking then ticker(swing,nil) end
end

local function sound(key,kit,now,interval)
    local play=C_Sound and C_Sound.PlaySound or PlaySound
    if not play or not kit or now<(lastSound[key] or 0) then return end
    lastSound[key]=now+interval
    pcall(play,kit)
end
local function alerts(s,stage,lost,def)
    local cfg=s.cfg
    if SOUNDKIT then
        if lost and not lastAggro and cfg.aggroSound then
            sound("aggro",SOUNDKIT.RAID_WARNING,s.now,3)
        end
        if def and not lastDefense and cfg.defensiveSound then
            sound("defense",SOUNDKIT.ALARM_CLOCK_WARNING_3 or SOUNDKIT.RAID_WARNING,s.now,4)
        end
        if stage and stage~=lastPhase and cfg.echoSound then
            local kit=stage=="HIT" and SOUNDKIT.ALARM_CLOCK_WARNING_2
                or stage=="RETURN" and SOUNDKIT.ALARM_CLOCK_WARNING_3 or SOUNDKIT.ALARM_CLOCK_WARNING_1
            sound(stage,kit or SOUNDKIT.RAID_WARNING,s.now,1)
        end
    end
    lastPhase,lastAggro,lastDefense=stage,lost,def
end

function ns.RenderHUD(s)
    if s.pause=="HIDDEN" then return ns.HideHUD() end
    local cfg=s.cfg
    local detailed=cfg.cockpit~="minimal"
    -- Warm both containers before combat, even when no aura is active.
    local nativeProcs=ns.NativeHUD(procRow,procs,false,cfg.procs and cfg.nativeEcho and detailed)
    local nativeEcho=ns.NativeHUD(echoRow,echoes,true,cfg.nativeEcho and cfg.echoMeter and detailed and s.echoKnown)
    ns.nativeEchoOn,ns.nativeProcsOn=nativeEcho,nativeProcs
    local effects=cfg.procs and detailed and s.combat and showRow(procRow,procs,s,false,nativeProcs,true)
    present(proc,effects,false)
    ticker(proc,effects and procRow.ticking and tickProc or nil)
    local meter=showRow(echoRow,echoes,s,true,nativeEcho,cfg.echoMeter and detailed and s.echoKnown)

    local stage=cfg.echo and not s.hold and s.echoPhase
    local showPhase=stage and cfg.echoVisual
    if showPhase then
        phase:SetText(L["phase"..stage])
        if stage=="HIT" then phase:SetTextColor(1,.61,.4)
        elseif stage=="RETURN" then phase:SetTextColor(.38,.96,1)
        else phase:SetTextColor(1,.83,.29) end
    end
    phase:SetShown(not not showPhase)
    local seal=stage=="RETURN" and s.echoReturn or s.echoTo
    setIcon(phaseIcon,showPhase and seal and ns.book.icons[seal])
    local previous=swing.expires
    swing.expires=nil
    if cfg.swingTimer and s.swingEnd and s.swingEnd>s.now and s.swingDuration and s.swingDuration>0 then
        swing.expires,swing.span=s.swingEnd,s.swingDuration
        bar:SetMinMaxValues(0,swing.span)
        showBand(s.now,swing.span)
        if previous~=swing.expires then swing.nextTick=nil end
    end
    time:SetShown(cfg.timers)
    bar:SetShown(swing.expires~=nil)
    swing.track:SetShown(swing.expires~=nil and cfg.style=="ornate")
    present(swing,meter or showPhase or swing.expires~=nil,false)
    ticker(swing,(swing.expires or echoRow.ticking) and tickSwing or nil)
    if swing.expires then tickSwing() end

    local def=defense(s)
    local lost=cfg.aggroAlert and s.lostAggro and not cfg.offtank and s.role=="tank"
    alerts(s,stage,lost,def and s.health~=nil)
    if def then
        local label=ns.book.labels[def] or ("#"..s.known[def])
        reminder.defense:SetWidth(0)
        reminder.defense:SetText((s.health and L.defensiveWarning or L.readyWarning):format(label))
        if reminder.defense.GetStringWidth and reminder.defense:GetStringWidth()>300 then reminder.defense:SetWidth(300) end
        reminder.defense:SetAlpha(s.health and 1 or .76)
    end
    setIcon(defIcon,def and ns.book.icons[def])
    reminder.defense:SetShown(not not def)
    reminder.loss:SetShown(not not lost)
    local group=detailed and s.groupReminder
    local supply=detailed and s.supplyReminder
    if group then reminder.group:SetText(group) end
    if supply then reminder.supply:SetText(supply) end
    reminder.group:SetShown(not not group)
    reminder.supply:SetShown(not not supply)
    present(reminder,not not (lost or def or group or supply),false)
end
