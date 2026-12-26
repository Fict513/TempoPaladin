local _,ns=...
local ui,L=ns.ui,ns.L

function ns.DrawQuick()
    local p,db=ns.quick,ns.db
    ui.begin(p)
    ui.rect(p,0,0,272,390,"amber")
    ui.rect(p,1,1,270,388,"ink")
    ui.text(p,14,10,210,"TempoPaladin","gold",19,30)
    ui.button(p,"close",230,9,30,"X",function() p:Hide() end,false,"gold",nil,30)
    ui.enabled(p,12,49,248)
    for i,key in ipairs({"level","boss","pack","hold"}) do
        local name=L[key]
        if key=="hold" then name=ns.hold and L.holdOn or L.holdOff end
        ui.button(p,key,12+(i-1)%2*127,88+math.floor((i-1)/2)*38,121,name,
            key,not db.automatic and db.mode==key or (key=="hold" and ns.hold),nil,L[key.."Tip"])
    end
    ui.button(p,"strategy",12,164,248,L.strategy.."   "..(db.automatic and L.auto or L[db.strategy]),ui.cycle("strategy",ns.choices.strategy),false,nil,L.strategyTip)
    ui.toggle(p,"survival",12,202,248,L.survival)
    ui.button(p,"stun",12,240,248,L.stun.."   "..L[db.stun],ui.cycle("stun",ns.choices.stun),false,nil,L.stunTip)
    ui.rect(p,12,284,248,1,"line")
    ui.button(p,"insights",12,296,121,L.insights,"panel insights")
    ui.button(p,"unlocked",139,296,121,db.unlocked and L.lock or L.unlocked,function()
        p:Hide()
        ns.Command(db.unlocked and "lock" or "unlock")
    end)
    ui.button(p,"panel",12,337,121,L.openPanel,"panel",false,"gold")
    ui.button(p,"hide",139,337,121,L.hide,"minimap hide",false,"muted",L.mapHelp)
    ui.finish(p)
end

function ns.ToggleQuick()
    if InCombatLockdown() then return end
    if ns.panel then ns.panel:Hide() end
    ns.quick=ns.quick or ui.window("TempoPaladinQuick",272,390)
    local p=ns.quick
    if p:IsShown() then return p:Hide() end
    p:ClearAllPoints()
    -- Anchor to UIParent, so a minimap skin cannot drag an open window
    -- with it. Choose the roomier side and let the frame clamp vertically.
    local x,y=ns.minimap:GetCenter()
    local scale=ns.minimap:GetEffectiveScale()
    local base=UIParent:GetEffectiveScale()
    local safe=true
    for _,v in ipairs({x,y,scale,base}) do
        if (issecretvalue and issecretvalue(v)) or (canaccessvalue and not canaccessvalue(v)) then safe=false break end
    end
    if safe and x and y and scale and base and base>0 then
        x,y=x*scale/base,y*scale/base
        local left=x>UIParent:GetWidth()/2
        p:SetPoint(left and "TOPRIGHT" or "TOPLEFT",UIParent,"BOTTOMLEFT",x+(left and -24 or 24),y+20)
    else
        p:SetPoint("CENTER",UIParent,"CENTER",0,0)
    end
    p:Show()
    ns.DrawQuick()
end
