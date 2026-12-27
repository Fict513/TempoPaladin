local _,ns=...
local L=ns.L
local frame,icon,rim,title,name,detail,resources
local media="Interface\\AddOns\\TempoPaladin\\Media\\"
local metal,leftWing,rightWing,sealTrack,manaTrack,sealBar,manaBar
local halo,flat,ticking,pulse,highlight
local marker,echo,follow,following,nextLabel,swing,cd,rest
local keyLabel,proc,procTime,procEnd,swingTime,clockTick
local swingEnd,swingSpan,cdEnd,cdSpan
local markerX,previewIcon,laterIcon
local third,fourth,alertText
local dragging=false
local refit,textScale
local lastID,lastTitle,lastName,lastDetail,lastColor,lastAlpha,lastFormat
local gold={1,.81,.31}
local passive={SWING=true,SAVE=true,CLOSE=true,REGEN=true,NEXT_PULL=true}
local blue,bright,alert={.32,.74,1},{.38,.95,1},{1,.96,.16}
local colors={
    TAUNT={1,.55,.16},BULWARK={.41,.86,1},
    FINISH={1,.55,.19},STUN={1,.39,.24},STOPHEAL={1,.39,.24},PRIORITY_CAST={1,.39,.24},
    HEAL={.45,1,.66},DEFEND={.41,.86,1},RESCUE={.45,1,.66},
    REFRESH={.41,.98,.86},ECHO={1,.65,.88},TEST={.41,.98,.86},
}
local dim={.86,.80,.68}
local function tint(reason)
    if passive[reason] then return dim end
    if ns.db.contrast or ns.db.style=="high" then
        if reason=="STUN" or reason=="STOPHEAL" or reason=="PRIORITY_CAST" then return alert end
        if colors[reason] then return bright end
    end
    if reason=="BLOCK" or reason=="DISPEL" or reason=="WISDOM" then return blue end
    return colors[reason] or gold
end

-- A single contextual detail, updated only while the observed deadline exists.
local deadline, formatTime, nextTick
local function countdown(now)
    if not deadline then return end
    local left=deadline-now
    if left<=0 then deadline=nil return end
    nextTick=now+0.095
    return formatTime:format(math.max(1,math.ceil(left*10-0.00001))/10)
end

-- Custom art is decorative. The only ARTWORK layer on the HUD is the
-- live ability, using the file ID resolved from the player's spellbook.
local function art(parent, layer, index, texture)
    local t = parent:CreateTexture(nil, layer, nil, index)
    t:SetTexture(media .. texture .. ".tga")
    return t
end

local function label(template)
    local font = frame:CreateFontString(nil, "OVERLAY", template)
    font:SetShadowColor(0, 0, 0, 1)
    font:SetShadowOffset(1, -1)
    font:SetJustifyH("CENTER")
    if font.SetWordWrap then font:SetWordWrap(false) end
    return font
end

local function typeSize(font, height)
    local path, current, flags = font:GetFont()
    if path and (current~=height or flags~="OUTLINE") then
        font:SetFont(path, height, "OUTLINE")
    end
end

local function bar(parent, r, g, b)
    local f = CreateFrame("StatusBar", nil, parent)
    f:EnableMouse(false)
    f:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    f:SetStatusBarColor(r,g,b)
    local background=f:CreateTexture(nil,"BACKGROUND")
    background:SetAllPoints(f)
    background:SetColorTexture(.04,.06,.10,.95)
    return f
end

local expires
local function animate(self,elapsed)
    local now=GetTime()
    if pulse then
        pulse=math.max(0,pulse-elapsed)
        halo:SetAlpha(.52+.48*(pulse/.36)^2)
        if pulse==0 then pulse=nil end
    end
    if expires then
        sealBar:SetValue(math.max(0,expires-now))
        if now>=expires then expires=nil end
    end
    if swingEnd then
        swing:SetValue(math.max(0,math.min(swingSpan,swingSpan-swingEnd+now)))
        if now>=swingEnd then swingEnd=nil swing:Hide() swingTime:Hide() end
    end
    if (swingEnd or procEnd) and now>=(clockTick or 0) then
        clockTick=now+.1
        if swingEnd then swingTime:SetText(("%.1f"):format(math.max(0,swingEnd-now))) end
        if procEnd then procTime:SetText(tostring(math.max(0,math.ceil(procEnd-now)))) end
    end
    if cdEnd then
        cd:SetValue(math.max(0,cdEnd-now))
        if now>=cdEnd then cdEnd=nil cd:Hide() end
    end
    if deadline and (now>=nextTick or now>=deadline) then
        lastDetail=countdown(now)
        detail:SetText(lastDetail or "")
        detail:SetShown(lastDetail~=nil)
    end
    if not (pulse or expires or deadline or swingEnd or cdEnd or procEnd) then self:SetScript("OnUpdate",nil) ticking=false end
end
local function resetEffects()
    if ticking then frame:SetScript("OnUpdate",nil) end
    ticking,highlight,pulse,deadline,expires=nil,nil,nil,nil,nil
    swingEnd,cdEnd,procEnd=nil,nil,nil
    halo:Hide()
end
local function stopDrag()
    if not dragging then return end
    dragging = false
    frame:StopMovingOrSizing()
    frame:SetUserPlaced(false)
    if not ns.db.unlocked or InCombatLockdown() then return end
    local x, y = frame:GetCenter()
    local cx, cy = UIParent:GetCenter()
    if x and cx then ns.SetPosition(x - cx, y - cy) end
end

function ns.CreateDisplay()
    if frame then return end
    frame = CreateFrame("Frame", nil, UIParent)
    frame:Hide()
    frame:SetFrameStrata("MEDIUM")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        if ns.db.unlocked and not InCombatLockdown() then
            dragging = true
            frame:StartMoving()
        end
    end)
    frame:SetScript("OnDragStop", stopDrag)
    halo = art(frame,"BACKGROUND",0,"Halo")
    halo:SetPoint("CENTER",frame,"CENTER")
    halo:SetBlendMode("ADD")
    flat = frame:CreateTexture(nil,"BORDER")
    flat:SetPoint("CENTER",frame,"CENTER")
    flat:SetColorTexture(1,1,1,1)
    icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(frame)
    icon:SetTexCoord(0.04, 0.96, 0.04, 0.96)
    metal = art(frame,"OVERLAY",1,"Frame")
    metal:SetPoint("CENTER", frame, "CENTER")
    rim = art(frame,"OVERLAY",2,"Edge")
    rim:SetAllPoints(metal)

    title = label("GameFontNormalSmall")
    name = label("GameFontHighlight")
    name:SetTextColor(1,0.94,0.82)
    detail = label("GameFontHighlightSmall")
    detail:SetTextColor(1, 0.84, 0.48)
    leftWing = art(frame,"OVERLAY",1,"Wing")
    rightWing = art(frame,"OVERLAY",1,"Wing")
    rightWing:SetTexCoord(1,0,0,1)

    resources = CreateFrame("Frame", nil, frame)
    resources:EnableMouse(false)
    sealTrack=art(resources,"BACKGROUND",0,"Track")
    manaTrack=art(resources,"BACKGROUND",0,"Track")
    sealBar=bar(resources,1,.70,.23)
    manaBar=bar(resources,.19,.58,1)
    marker=manaBar:CreateTexture(nil,"OVERLAY")
    marker:SetColorTexture(1,1,1,1)
    echo=label("GameFontHighlight")
    echo:SetTextColor(1,.88,.44)
    keyLabel=label("GameFontHighlight")
    keyLabel:SetTextColor(1,.93,.64)
    proc=frame:CreateTexture(nil,"OVERLAY",nil,3)
    procTime=label("GameFontHighlight")
    swingTime=label("GameFontHighlight")
    ns.CreateParty(frame)
    follow=frame:CreateTexture(nil,"OVERLAY",nil,3)
    follow:SetTexCoord(.05,.95,.05,.95)
    follow:SetAlpha(.76)
    following=frame:CreateTexture(nil,"OVERLAY",nil,3)
    following:SetTexCoord(.05,.95,.05,.95)
    following:SetAlpha(.55)
    third=frame:CreateTexture(nil,"OVERLAY",nil,3)
    fourth=frame:CreateTexture(nil,"OVERLAY",nil,3)
    for i,t in ipairs({third,fourth}) do
        t:SetTexCoord(.05,.95,.05,.95)
        t:SetAlpha(i==1 and .46 or .38)
    end
    alertText=label("GameFontNormalSmall")
    alertText:SetTextColor(1,.62,.26)
    nextLabel=label("GameFontNormalSmall")
    nextLabel:SetText(L.nextHint)
    nextLabel:SetTextColor(.68,.86,1)
    swing=bar(frame,1,.86,.56)
    cd=bar(frame,.31,.86,1)
    rest=UIParent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    rest:SetTextColor(.42,.82,1)
    rest:Hide()
    sealBar:SetPoint("TOP",resources,"TOP")
    manaBar:SetPoint("BOTTOM",resources,"BOTTOM")
    ns.Layout()
end

local function place(t, point, target, anchor, x, y)
    t:ClearAllPoints()
    t:SetPoint(point,target,anchor,x,y)
end

function ns.Layout()
    if not frame then return end
    resetEffects()
    local db = ns.db
    local factor = db.scale/100
    textScale,refit = factor,true
    -- Scale the geometry in UIParent units so the saved center and drag
    -- coordinates are unchanged across HUD scales and client UI scales.
    local function px(n) return math.floor(n*factor+0.5) end
    local size = px(db.size)
    local ornate = db.style=="ornate"
    if dragging and not db.unlocked then stopDrag() end
    frame:EnableMouse(db.unlocked and not InCombatLockdown())
    frame:SetSize(size,size)
    local outer = size + 2*math.floor(size/16+0.5)
    metal:SetSize(outer,outer)
    metal:SetShown(ornate)
    rim:SetShown(ornate)
    local border=db.style=="high" and 4 or 2
    flat:SetSize(size+2*px(border),size+2*px(border))
    flat:SetShown(not ornate)
    local diameter = math.floor((ornate and outer or size+2*px(2))*84/72+0.5)
    halo:SetSize(diameter,diameter)
    local limitX = math.max(0, UIParent:GetWidth()/2-px(db.momentumHUD and 190 or 180))
    local limitY = math.max(0, UIParent:GetHeight()/2-outer/2-px(110))
    if not dragging then
        place(frame,"CENTER",UIParent,"CENTER",math.min(limitX,math.max(-limitX,db.x)),
            math.min(limitY,math.max(-limitY,db.y)))
    end
    local width=px(math.max(86,db.size*116/64))
    local ph=px(math.max(8,db.size*10/64))
    local eh=px(math.max(6,db.size*7/64))
    local gap=px(2)
    local height=ph+eh+2*gap+px(3)
    local clearance=math.max(px(5),math.ceil((diameter-outer)/2)+px(1))
    local below=clearance+gap
    local swingSpace=db.swingTimer and px(7) or 0
    resources:SetSize(width,height)
    place(resources,"TOP",metal,"BOTTOM",0,-below)
    sealTrack:SetSize(width+px(6),ph+2*gap)
    manaTrack:SetSize(width+px(6),eh+2*gap)
    place(sealTrack,"TOP",resources,"TOP",0,gap)
    place(manaTrack,"BOTTOM",resources,"BOTTOM",0,-gap)
    sealTrack:SetShown(ornate)
    manaTrack:SetShown(ornate)
    sealBar:SetSize(width,ph)
    manaBar:SetSize(width,eh)
    marker:SetSize(math.max(2,px(2)),eh+px(4))
    swing:SetSize(width,px(3))
    cd:SetSize(math.floor(size*.82),px(3))
    place(cd,"BOTTOM",frame,"BOTTOM",0,px(4))
    place(swing,"TOP",metal,"BOTTOM",0,-below-(db.resources and height+px(4) or 0))
    place(echo,"TOPRIGHT",frame,"TOPRIGHT",-px(3),-px(2))
    typeSize(echo,math.max(11,px(13)))
    place(keyLabel,"TOPLEFT",frame,"TOPLEFT",px(3),-px(2))
    typeSize(keyLabel,math.max(10,px(12)))
    place(swingTime,"BOTTOM",frame,"BOTTOM",0,px(7))
    typeSize(swingTime,math.max(10,px(11)))
    proc:SetSize(px(28),px(28))
    place(proc,"RIGHT",metal,"LEFT",-px(10),0)
    place(procTime,"BOTTOM",proc,"BOTTOM",0,px(1))
    typeSize(procTime,math.max(10,px(11)))
    local side=math.max(px(23),math.floor(size*.52))
    follow:SetSize(side,side)
    place(follow,"LEFT",metal,"RIGHT",px(12),0)
    following:SetSize(side,side)
    place(following,"LEFT",follow,"RIGHT",px(5),0)
    third:SetSize(side,side)
    fourth:SetSize(side,side)
    place(third,"LEFT",following,"RIGHT",px(5),0)
    place(fourth,"LEFT",third,"RIGHT",px(5),0)
    local available=UIParent:GetWidth()/2-math.min(limitX,math.max(-limitX,db.x))-outer/2-px(12)
    ns.queueLimit=math.max(0,math.min(4,math.floor(available/(side+px(5)))))
    place(alertText,"BOTTOM",title,"TOP",0,px(3))
    typeSize(alertText,math.max(11,px(13)))
    typeSize(nextLabel,math.max(10,px(11)))
    place(nextLabel,"TOP",follow,"BOTTOM",0,-px(2))
    place(rest,"CENTER",frame,"CENTER",0,0)
    typeSize(rest,math.max(12,px(16)))
    if db.style=="high" then
        manaBar:SetStatusBarColor(.08,.8,1)
        sealBar:SetStatusBarColor(1,.96,.09)
    else
        manaBar:SetStatusBarColor(.19,.58,1)
        sealBar:SetStatusBarColor(1,.7,.23)
    end
    resources:SetShown(db.resources)
    typeSize(title,math.max(11,px(13)))
    typeSize(name,px(16))
    typeSize(detail,math.max(10,px(12)))
    place(title,"BOTTOM",metal,"TOP",0,clearance)
    place(detail,"TOP",name,"BOTTOM",0,-px(3))
    leftWing:SetSize(px(17),px(10))
    rightWing:SetSize(px(17),px(10))
    place(leftWing,"RIGHT",name,"LEFT",-px(4),0)
    place(rightWing,"LEFT",name,"RIGHT",px(4),0)
    leftWing:SetShown(ornate)
    rightWing:SetShown(ornate)
    place(name,"TOP",metal,"BOTTOM",0,(db.resources and -(below+height+gap+px(5)) or -clearance)-swingSpace)
end

function ns.Hide()
    if frame then resetEffects() frame:Hide() rest:Hide() end
end

-- Measure only when the text or layout changes. Leave space for the
-- mirrored ornaments and keep the full mode description in /tpal status.
local function fit(font,base,room,compact)
    if not font.GetStringWidth then return end
    font:SetWidth(0)
    local height=math.max(font==detail and 10 or 11,math.floor(base*textScale+0.5))
    typeSize(font,height)
    local width=font:GetStringWidth()
    if width>room and compact then
        font:SetText(compact)
        width=font:GetStringWidth()
    end
    if width>room then
        typeSize(font,math.max(10,math.floor(height*room/width)))
        if font:GetStringWidth()>room then font:SetWidth(room) end
    end
end

-- Reserve a stable left edge for the prefix, including across 10.0 -> 9.9.
-- Only the digits change on ticks. Ordinary footers remain centered.
local function showDetail(text)
    local fmt=deadline and formatTime
    if not refit and text==lastDetail and fmt==lastFormat then return end
    if fmt then
        if refit or fmt~=lastFormat then
            detail:SetJustifyH("LEFT")
            detail:SetWidth(0)
            typeSize(detail,math.max(10,math.floor(12*textScale+0.5)))
            if detail.GetStringWidth then
                detail:SetText(fmt:format(deadline-GetTime()>=99.9 and 8888.8 or 88.8))
                local reserve=detail:GetStringWidth()
                detail:SetWidth(math.ceil(reserve+4*textScale))
            end
        end
        detail:SetText(text)
    elseif text then
        detail:SetJustifyH("CENTER")
        detail:SetText(text)
        fit(detail,12,math.min(260*textScale,UIParent:GetWidth()-32*textScale))
    else
        detail:SetText("")
    end
    detail:SetShown(text~=nil)
    lastDetail,lastFormat=text,fmt
end

local function paint(s,texture,reason,heading,caption,extra,history)
    if not texture and reason~="TEST" then return ns.Hide() end
    local color=tint(reason)
    local cfg=ns.db
    rest:Hide()
    if not texture then icon:SetColorTexture(.08,.09,.10,.96) lastID=nil
    elseif texture~=lastID then icon:SetTexture(texture) lastID=texture end
    if lastColor~=color then
        halo:SetVertexColor(unpack(color))
        rim:SetVertexColor(unpack(color))
        flat:SetVertexColor(unpack(color))
        title:SetTextColor(unpack(color))
        icon:SetDesaturated(passive[reason]==true)
        lastColor=color
    end
    local glow=cfg.highlights and (reason=="STUN" or reason=="STOPHEAL" or reason=="PRIORITY_CAST" or reason=="FINISH" or
        reason=="HEAL" or reason=="DEFEND" or reason=="RESCUE" or reason=="BULWARK" or reason=="TAUNT") and reason
    if glow~=highlight then
        highlight=glow
        pulse=glow and cfg.motion and .36 or nil
        halo:SetAlpha(pulse and 1 or .52)
        halo:SetShown(not not glow)
    end
    if refit or lastTitle~=heading then
        title:SetText(heading)
        fit(title,13,math.max(170,220*textScale))
        lastTitle=heading
    end
    if refit or lastName~=caption then
        name:SetText(caption)
        fit(name,16,math.min(300*textScale,UIParent:GetWidth()-48*textScale))
        lastName=caption
    end

    expires,deadline=nil,nil
    if cfg.resources then
        local showSeal=s.left~=nil and s.span~=nil
        local showMana=s.mana~=nil and s.maximum~=nil
        sealTrack:SetShown(showSeal and cfg.style=="ornate")
        manaTrack:SetShown(showMana and cfg.style=="ornate")
        sealBar:SetShown(showSeal)
        manaBar:SetShown(showMana)
        if showSeal then
            sealBar:SetMinMaxValues(0,s.span)
            sealBar:SetValue(s.left)
            if not history then expires=s.expires end
        end
        if showMana then
            manaBar:SetMinMaxValues(0,s.maximum)
            manaBar:SetValue(s.mana)
        end
        if showMana and cfg.reserveMarker and s.floor and s.floor>0 then
            local x=manaBar:GetWidth()*s.floor/s.maximum
            if x~=markerX then place(marker,"CENTER",manaBar,"LEFT",x,0) markerX=x end
            marker:Show()
        else marker:Hide() end
    end
    local stacks=math.max(s.commandStacks or 0,s.righteousStacks or 0)
    local hint=s.keyHint
    if hint then keyLabel:SetText(hint) end
    keyLabel:SetShown(hint~=nil)
    procEnd=not history and cfg.cockpit~="minimal" and s.procEnd or nil
    if procEnd then
        proc:SetTexture(s.procIcon)
        procTime:SetText(tostring(math.ceil(procEnd-s.now)))
    end
    proc:SetShown(procEnd~=nil) procTime:SetShown(procEnd~=nil)
    if cfg.echoMeter and stacks>0 then echo:SetText(L.echoCount:format(stacks)) echo:Show() else echo:Hide() end
    local nextIcon=s.nextKey and ns.book.icons[s.nextKey]
    local secondIcon=nextIcon and s.laterKey and ns.book.icons[s.laterKey]
    if nextIcon and nextIcon~=previewIcon then follow:SetTexture(nextIcon) previewIcon=nextIcon end
    follow:SetShown(not not nextIcon)
    nextLabel:SetShown(not not nextIcon)
    if secondIcon and secondIcon~=laterIcon then following:SetTexture(secondIcon) laterIcon=secondIcon end
    following:SetShown(not not secondIcon)
    if s.thirdKey then third:SetTexture(ns.book.icons[s.thirdKey]) end
    if s.fourthKey then fourth:SetTexture(ns.book.icons[s.fourthKey]) end
    third:SetShown(s.thirdKey~=nil)
    fourth:SetShown(s.fourthKey~=nil)
    local warning=cfg.warnings and cfg.cockpit~="minimal" and s.warning
    if not history and cfg.cockpit~="minimal" then
        if s.lostAggro then warning=L.lost
        elseif s.rfUp==false and s.role=="tank" then warning=L.rfMissing
        elseif s.rfUp==true and s.role~="tank" then warning=L.rfActive end
    end
    if warning then alertText:SetText(warning) fit(alertText,13,240*textScale) end
    alertText:SetShown(not not warning)
    swingEnd,cdEnd=nil,nil
    if cfg.swingTimer and s.swingEnd and not history then
        swingEnd,swingSpan=s.swingEnd,s.swingDuration
        swing:SetMinMaxValues(0,swingSpan)
        swing:SetValue(math.max(0,swingSpan-swingEnd+GetTime()))
    end
    swing:SetShown(swingEnd~=nil)
    if swingEnd then swingTime:SetText(("%.1f"):format(math.max(0,swingEnd-GetTime()))) end
    swingTime:SetShown(swingEnd~=nil and cfg.timers)
    if cfg.cooldowns and s.cdEnd and not history then
        cdEnd,cdSpan=s.cdEnd,s.cdSpan
        cd:SetMinMaxValues(0,cdSpan)
        cd:SetValue(math.max(0,cdEnd-GetTime()))
    end
    cd:SetShown(cdEnd~=nil)
    if not history and cfg.timers then
        if (reason=="STUN" or reason=="STOPHEAL" or reason=="PRIORITY_CAST") and s.castEnd then deadline,formatTime=s.castEnd,L.castTime
        elseif s.forbearanceEnd and s.health and s.health<.35 then deadline,formatTime=s.forbearanceEnd,L.lockoutTime
        elseif s.regenAt and (reason=="REGEN" or reason=="SAVE") then deadline,formatTime=s.regenAt,L.regenTime
        elseif s.markEnd and (not s.left or s.left>5) then deadline,formatTime=s.markEnd,L.markTime
        elseif s.expires then deadline,formatTime=s.expires,L.sealTime end
        if deadline then extra=countdown(GetTime()) end
    end
    showDetail(extra)
    refit=false
    local alpha=(InCombatLockdown() and cfg.opacity or cfg.idleopacity)/100
    if lastAlpha~=alpha then frame:SetAlpha(alpha) lastAlpha=alpha end
    if not ticking and (deadline or pulse or expires or swingEnd or cdEnd or procEnd) then frame:SetScript("OnUpdate",animate) ticking=true end
    frame:Show()
end

function ns.Render(s,key,reason)
    if reason=="REST" then
        ns.Hide()
        rest:SetText(L.restHUD:format(math.floor(100*s.mana/s.maximum+.5)))
        rest:Show()
        return
    end
    if not key or not ns.book.icons[key] then
        ns.Hide()
        if s.cfg.warnings and s.cfg.cockpit~="minimal" and s.warning then
            rest:SetText(s.warning) rest:Show()
        elseif reason=="RANGE" and s.cfg.cockpit~="minimal" then
            rest:SetText("|cffff7955"..L.rangeHint.."|r") rest:Show()
        elseif not s.combat and s.pause==nil and s.rfUp~=nil and s.rfUp~=(s.role=="tank") then
            rest:SetText(s.rfUp and L.rfActive or L.rfMissing) rest:Show()
        end
        return
    end
    local id,texture,caption=ns.Resolve(s,key)
    if s.cfg.keyHints and ns.keyByID and not passive[reason] then
        local hint=ns.keyByID[id]
        if hint and #hint<=6 and (ns.db.size>=54 or #hint<=2) then s.keyHint=hint end
    end
    if passive[reason] then caption=L.passive end
    local context=L[s.pack and "pack" or s.cfg.mode]
    if s.cfg.automatic then
        context=L.auto.." "..(s.cfg.mode=="level" and s.cfg.strategy=="sustain" and L.sustain or context)
    end
    local heading=L[reason].."  ·  "..(s.personal and "Cadence" or context)
    paint(s,texture,reason,heading,caption)
end
local preview=1
function ns.PreviewNext()
    preview=preview%#ns.spells+1
end
function ns.Preview()
    for i=1,#ns.spells do
        local key=ns.spells[preview]
        if ns.book.icons[key] then
            return paint({left=18,span=30,mana=72,maximum=100,floor=25,commandStacks=2},ns.book.icons[key],"TEST",
                L.TEST,ns.book.labels[key] or ("#"..ns.book.known[key]),L.drag,true)
        end
        ns.PreviewNext()
    end
    paint({},nil,"TEST",L.TEST,L.noSpells,L.drag,true)
end
function ns.RenderReplay(row,index,count)
    local context=L[row.mode]
    if row.automatic then context=L.auto.." "..context.." / "..L[row.strategy] end
    paint(row,row.texture,row.reason,L.replay.."  "..index.."/"..count.."  ·  "..L[row.reason],
        row.spell,string.format("+%.1fs  ·  %s",row.time,context),true)
end
