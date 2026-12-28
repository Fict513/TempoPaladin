local _,ns=...
local ui,L=ns.ui,ns.L
local text,rect,button,heading,toggle=ui.text,ui.rect,ui.button,ui.heading,ui.toggle
local pages=ui.pages

local function choice(p,key,x,y,w)
    text(p,x,y+4,w-142,L[key])
    button(p,key,x+w-138,y,138,L[ns.db[key]],ui.cycle(key,ns.choices[key]),false,nil,L[key.."Tip"])
end
local function toggleLock(p,x,y,w)
    local locked=not ns.db.unlocked
    button(p,"lock",x,y,w,locked and L.unlocked or L.lock,locked and "unlock" or "lock")
end
local function modes(p,y)
    button(p,"automatic",185,y,119,L.automatic,function()
        ns.SetOption("automatic",not ns.db.automatic)
    end,ns.db.automatic,nil,L.automaticTip)
    for i,k in ipairs(ns.choices.mode) do
        button(p,k,185+i*129,y,119,L[k],k,not ns.db.automatic and ns.db.mode==k,nil,L[k.."Tip"])
    end
end

function pages.overview(p)
    modes(p,129)
    text(p,185,170,505,ns.db.automatic and L.autoGuide or L[ns.db.strategy].."   ·   "..L[ns.db.strategy.."Tip"],"muted",14,38)
    heading(p,212,L.loadout)
    local icon=ns.book.icons.strike or ns.book.icons.righteous or ns.book.icons.judge
    if icon then ui.icon(p,192,257,68,icon) end
    text(p,282,252,408,L.seal.."    "..L[ns.db.seal].."      "..L.reserve.."    "..ns.db.reserve.."%","gold")
    text(p,282,279,408,L.aura.."    "..L[ns.db.aura].."      "..L.blessing.."    "..L[ns.db.blessing])
    text(p,282,306,408,L.survival.."    "..(ns.db.survival and ns.db.healAt.."%" or L.OFF).."      "..L.stun.."    "..L[ns.db.stun])
    text(p,185,340,505,ns.CompanionHint() or L.manualHint,"muted",14,50)
    toggleLock(p,185,410,119)
    button(p,"center",314,410,119,L.center,"center")
    button(p,"training",443,410,119,L.training,"training")
    button(p,"guides",572,410,119,L.guides,"panel guides",false,"gold")
end
function pages.strategy(p)
    local cfg=ns.db
    for i,k in ipairs(ns.choices.strategy) do
        button(p,k,185+((i-1)%2)*260,126+math.floor((i-1)/2)*39,245,L[k],"strategy "..k,not cfg.automatic and cfg.strategy==k,nil,L[k.."Tip"])
    end
    text(p,185,202,505,cfg.automatic and L.autoGuide or L[cfg.strategy.."Tip"],"muted",14,46)
    ui.step(p,"targets",185,254,245,L.targets,1)
    if cfg.automatic then toggle(p,"automatic",445,254,245,L.automatic)
    else toggle(p,"autoPack",445,254,245,L.autoPack) end
    toggle(p,"adaptiveMana",185,295,245,L.adaptiveMana)
    toggle(p,"economy",445,295,245,L.economy)
    toggle(p,"rest",185,336,245,L.rest)
    button(p,"timing",445,336,245,L.timing,"timing")
    toggle(p,"levelMomentum",185,379,245,L.levelMomentum)
    button(p,"momentum",445,379,245,L.levelingReport,"momentum")
    text(p,185,420,505,L.targetsTip,"muted",13,45)
end
function pages.rotation(p)
    modes(p,125)
    choice(p,"seal",185,172,245)
    choice(p,"aura",445,172,245)
    choice(p,"blessing",185,214,245)
    ui.step(p,"reserve",445,214,245,L.reserve,5,"%")
    ui.step(p,"refresh",185,256,245,L.refresh,1,"s")
    toggle(p,"opener",445,256,245,L.opener)
    toggle(p,"echo",185,298,245,L.echo)
    toggle(p,"exorcism",445,298,245,L.exorcism)
    toggle(p,"swings",185,340,245,L.swings)
    button(p,"hold",445,340,245,ns.hold and L.holdOn or L.holdOff,"hold",ns.hold,nil,L.holding)
    text(p,185,398,505,L.sealTip,"muted",14,60)
end
function pages.survival(p)
    heading(p,130,L.safety)
    toggle(p,"survival",185,177,245,L.survival)
    ui.step(p,"healAt",445,177,245,L.healAt,5,"%")
    text(p,185,219,505,L.safetyHint,"muted",14,63)
    heading(p,300,L.stun)
    choice(p,"stun",185,346,245)
    toggle(p,"dispel",445,346,245,L.dispel)
    text(p,185,390,505,L.stunTip,"muted",14,60)
end
function pages.appearance(p)
    choice(p,"style",185,128,245)
    button(p,"minimap",445,128,245,ns.db.minimapHidden and L.mapShow or L.mapHide,
        ns.db.minimapHidden and "minimap show" or "minimap hide")
    ui.step(p,"size",185,172,245,L.size,2)
    ui.step(p,"scale",445,172,245,L.scale,5,"%")
    ui.step(p,"opacity",185,215,245,L.opacity,5,"%")
    ui.step(p,"idleopacity",445,215,245,L.idleopacity,5,"%")
    for i,key in ipairs({"resources","timers","motion","highlights","contrast","swingTimer","reserveMarker","echoMeter","nextAction","cooldowns"}) do
        toggle(p,key,185+((i-1)%2)*260,253+math.floor((i-1)/2)*36,245,L[key])
    end
    toggle(p,"momentumHUD",185,433,245,L.momentumHUD)
    button(p,"preview",445,433,118,L.preview,"preview next")
    toggleLock(p,572,433,118)
end

local function profileAction(p,action)
    local name=p.nameBox:GetText():lower():match("^%s*(.-)%s*$")
    local saved=type(ns.db.profiles)=="table" and ns.db.profiles~=ns.db and ns.db.profiles[name]~=nil
    if not name:match("^[a-z0-9_-]+$") or #name>24 then
        p.pending=nil
        p.profileNotice=L.profileName
        return ns.RefreshPanel()
    end
    p.profileNotice=nil
    if action=="save" and saved then action="overwrite" end
    local token=action.." "..name
    if saved and (action=="delete" or action=="overwrite") and p.pending~=token then
        p.pending=token
        return ns.RefreshPanel()
    end
    p.pending=nil
    p.nameBox:ClearFocus()
    ns.Command("profile "..token)
end
function pages.profiles(p)
    heading(p,126,L.profiles)
    rect(p,185,170,505,34,"edge")
    rect(p,186,171,503,32,"ink")
    p.nameBox:Show()
    for i,key in ipairs({"save","load","delete"}) do
        local caption=L.profileActions[i]
        local confirm=p.pending and ((key=="save" and p.pending:match("^overwrite ")) or (key=="delete" and p.pending:match("^delete ")))
        if confirm then caption=key=="save" and L.replace or L.remove end
        button(p,key,185+(i-1)*172,215,160,caption,function() profileAction(p,key) end,false,confirm and "red" or nil)
    end
    local hint=p.pending and L.profileConfirm:format(p.pending) or L.profileHelp
    text(p,185,256,505,p.profileNotice or hint,p.profileNotice and "red" or p.pending and "gold" or "muted")
    local names=ns.ProfileNames(ns.db.profiles)
    local count=math.max(1,math.ceil(#names/6))
    local index=math.min(p.listPage or 1,count)
    text(p,185,296,308,#names==0 and L.noProfiles or L.savedProfiles:format(index,count),"gold")
    local function move(step)
        return function() p.listPage=(index-1+step)%count+1 ns.RefreshPanel() end
    end
    if count>1 then
        button(p,"previous",500,292,90,L.previous,move(-1))
        button(p,"next",600,292,90,L.next,move(1))
    end
    for i=1,6 do
        local name=names[(index-1)*6+i]
        if name then
            button(p,"profile"..i,185+(i-1)%2*260,336+math.floor((i-1)/2)*43,245,name,function()
                p.nameBox:SetText(name)
                p.nameBox:ClearFocus()
                p.pending,p.profileNotice=nil,nil
                ns.RefreshPanel()
            end)
        end
    end
end

function pages.insights(p)
    toggle(p,"summary",185,129,245,L.summary)
    toggle(p,"coach",445,129,245,L.coach)
    heading(p,183,L.lastFight)
    local f=ns.history[1]
    if f then
        text(p,185,216,505,ns.FightText(f),"white",13,31)
        text(p,185,246,505,ns.EconomyText(f),"gold",13,30)
        text(p,185,276,505,ns.EfficiencyText(f),"white",13,42)
        text(p,185,321,505,ns.Coaching(f),"muted",14,54)
    else text(p,185,227,505,L.empty,"muted") end
    for i,row in ipairs({{"coachme","coachme"},{"momentum","levelingReport"},{"xp","xpReport"},
        {"trials","trialsReport"},{"scores","scoreReport"},{"supplies","supplyReport"},
        {"session","session"},{"replay","replay","panel replay"}}) do
        button(p,row[1],185+(i-1)%4*129,374+math.floor((i-1)/4)*40,118,L[row[2]],row[3] or row[1])
    end
end
function pages.replay(p)
    p.reviewing=true
    if (ns.replayFight or 1)<=20 then
        button(p,"reviewFight",533,378,157,"Fight review","review "..(ns.replayFight or 1))
    else text(p,533,380,157,"No detailed review","muted",13) end
    local index=ns.replayFight or 1
    local fight=ns.history[index]
    local rows=fight and fight.rows
    if not fight then return text(p,185,141,505,L.noRows,"muted") end
    heading(p,129,("Fight %d / %d    ·    %.1fs"):format(index,#ns.history,fight.duration),260)
    for i,delta in ipairs({1,-1}) do
        local k=index+delta
        while ns.history[k] and #ns.history[k].rows==0 do k=k+delta end
        if ns.history[k] then
            button(p,"fight"..i,460+115*(i-1),125,110,i==1 and "Older" or "Newer","scrub "..k.." 1")
        end
    end
    if #rows==0 then return text(p,185,195,505,L.noRows,"muted") end
    for i,row in ipairs(rows) do
        ui.spellButton(p,"step"..i,185+(i-1)*64,180,row,i,ns.replayStep==i,"replay "..i)
    end
    local row=rows[ns.replayStep or #rows]
    text(p,185,260,505,row.spell.."     +"..string.format("%.1fs",row.time),"gold",17)
    text(p,185,293,505,L.details[row.reason],"white",14,54)
    local hp=row.targetHP and ("Target %.0f%%"):format(100*row.targetHP) or "Target —"
    local player=row.health and ("Health %.0f%%"):format(100*row.health) or "Health —"
    local mana=row.mana and ("Mana %.0f%%"):format(100*row.mana/row.maximum) or "Mana —"
    text(p,185,352,505,hp.."   ·   "..player.."   ·   "..mana,"muted",14,28)
    text(p,185,383,341,"Select a step to see its icon on the HUD.","muted",13,23)
    button(p,"stop",185,415,245,L.stopReplay,"replay off")
    button(p,"why",445,415,245,L.explain,"replay "..(ns.replayStep or #rows))
end
function pages.diagnostics(p)
    heading(p,127,L.detected)
    local names={}
    for _,k in ipairs(ns.spells) do
        local id=ns.book.known[k]
        if id then names[#names+1]=ns.book.labels[k] or ("#"..id) end
    end
    text(p,185,160,505,#names>0 and table.concat(names,"   ·   ") or L.noSpells,"muted",13,140)
    text(p,185,301,505,ns.Readings(),"gold",13,44)
    text(p,185,347,505,L.chatHint,"muted")
    for i,key in ipairs({"check","restrictions","training","talents","weapon","timing"}) do
        button(p,key,185+(i-1)%3*172,383+math.floor((i-1)/3)*39,161,L[key],key)
    end
end
local function stopMove(p)
    if not p.dragging then return end
    p.dragging=nil
    p:StopMovingOrSizing()
    p:SetUserPlaced(false)
    local x,y=p:GetCenter()
    local cx,cy=UIParent:GetCenter()
    local scale=p:GetScale()
    for _,v in ipairs({x,y,cx,cy,scale}) do
        if (issecretvalue and issecretvalue(v)) or (canaccessvalue and not canaccessvalue(v)) then return end
    end
    if x and y and cx and cy and scale>0 then
        ns.db.panelX,ns.db.panelY=x*scale-cx,y*scale-cy
        p:ClearAllPoints()
        p:SetPoint("CENTER",UIParent,"CENTER",ns.db.panelX/scale,ns.db.panelY/scale)
    end
end
local function validOffset(v)
    return type(v)=="number" and math.abs(v)<8192
end

-- Make room for the HUD on wide screens. Persist moves in UIParent units
-- and refit after a scale change without modifying the saved HUD anchor.
local function fit(p)
    if p.dragging then return end
    local width,height=UIParent:GetWidth(),UIParent:GetHeight()
    if not width or not height or width<=24 or height<=24 then return end
    if width==p.lastWidth and height==p.lastHeight then return end
    p.lastWidth,p.lastHeight=width,height
    local scale=math.min(1,(width-24)/720,(height-24)/500)
    local x,y=ns.db.panelX,ns.db.panelY
    if width>=1200 then scale=math.min(scale,(width/2-80)/720) end
    if not validOffset(x) or not validOffset(y) then
        x,y=0,0
        if width>=1200 then
            x=(ns.db.x>=0 and -1 or 1)*(360*scale+66)
        end
    end
    p:SetScale(scale)
    p:ClearAllPoints()
    p:SetPoint("CENTER",UIParent,"CENTER",x/scale,y/scale)
end
local function create()
    local p=ui.window("TempoPaladinPanel",720,500)
    p.tabs={}
    p.version=C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("TempoPaladin","Version")

    local art=p:CreateTexture(nil,"BACKGROUND")
    art:SetAllPoints(p)
    if art:SetTexture("Interface\\AddOns\\TempoPaladin\\Media\\PanelGilded.tga")==false then
        art:SetTexture("Interface\\AddOns\\TempoPaladin\\Media\\Panel.tga")
    end
    p:SetMovable(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart",function()
        if not InCombatLockdown() then p.dragging=true p:StartMoving() end
    end)
    p:SetScript("OnDragStop",stopMove)
    local box=CreateFrame("EditBox",nil,p)
    p.nameBox=box
    box:SetFont(STANDARD_TEXT_FONT,15,"")
    box:SetMaxLetters(24)
    box:SetAutoFocus(false)
    box:EnableMouse(true)
    box:SetTextColor(.97,.93,.85)
    box:SetSize(480,32)
    box:SetPoint("TOPLEFT",p,"TOPLEFT",197,-171)
    box:SetScript("OnTextChanged",function()
        if p.pending or p.profileNotice then
            p.pending,p.profileNotice=nil,nil
            ns.RefreshPanel()
        end
    end)
    box:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    p:SetScript("OnHide",function()
        stopMove(p)
        if p.reviewing and ns.replayStep and not InCombatLockdown() then ns.ReplayCommand("off") end
        p.reviewing=nil
        ns.ClearExport(p)
        box:ClearFocus()
        p.pending=nil
    end)
    for i,name in ipairs(L.panelTabs) do ui.tab(p,name:lower(),i,name) end
    return p
end
function ns.RefreshPanel()
    if ns.quick and ns.quick:IsShown() then ns.DrawQuick() end
    local p=ns.panel
    if not p or not p:IsShown() then return end
    fit(p)
    ui.begin(p)
    ns.ClearExport(p)
    text(p,68,12,182,"TempoPaladin","gold",25,40)
    text(p,258,21,380,L.subtitle,"muted")
    if p.version then text(p,510,21,137,p.version,"muted",13,24,"RIGHT") end
    button(p,"close",667,15,32,"X",function() p:Hide() end,false,"gold")
    text(p,24,456,125,"WoW Forever","muted",13)
    for i,title in ipairs(L.panelTabs) do
        local guide=ns.GuideTitle(p.page)
        local tool=guide or ns.StudioTitle(p.page)
        local active=p.page==title:lower() or (p.page=="review" and title=="Replay") or (guide and title=="Overview" or not guide and title=="Cadence" and tool~=nil)
        p.tabs[title:lower()].update(active)
        if active then text(p,184,77,350,p.page=="review" and "Fight review" or tool or title,"white",22,36) end
    end
    ui.enabled(p,546,80,144)
    if p.page~="profiles" then p.nameBox:ClearFocus() p.nameBox:Hide() end
    pages[p.page](p)
    ui.finish(p)
end
function ns.OpenPanel(page)
    if InCombatLockdown() then return end
    if ns.quick then ns.quick:Hide() end
    ns.panel=ns.panel or create()
    local p=ns.panel
    if p.reviewing and ns.replayStep and page~="replay" then ns.ReplayCommand("off") end
    if page=="reset" then ns.db.panelX,ns.db.panelY,p.lastWidth=nil,nil,nil end
    p.page,p.pending,p.profileNotice=pages[page] and page or "overview",nil,nil
    p.reviewing=page=="replay"
    p:Show()
    ns.RefreshPanel()
end
