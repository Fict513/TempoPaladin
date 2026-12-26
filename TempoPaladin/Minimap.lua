local _,ns=...
local L=ns.L
local home=315
local function number(n)
    return not (issecretvalue and issecretvalue(n)) and (not canaccessvalue or canaccessvalue(n))
        and type(n)=="number" and n==n and math.abs(n)<1000000
end

local function position(button)
    local a=math.rad(ns.db.minimapAngle)
    local w,h=Minimap:GetWidth(),Minimap:GetHeight()
    if not number(w) or not number(h) then return end
    local x,y=math.cos(a),math.sin(a)
    local shape=GetMinimapShape and GetMinimapShape()
    if not (issecretvalue and issecretvalue(shape)) and shape=="SQUARE" then
        local scale=math.max(math.abs(x),math.abs(y))
        x,y=x/scale,y/scale
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER",Minimap,"CENTER",x*(w/2+6),y*(h/2+6))
end

local function stop(button)
    if button.dragging then button.dragging=nil button:SetScript("OnUpdate",nil) end
end
local function drag(button)
    if InCombatLockdown() then return stop(button) end
    local x,y=GetCursorPosition()
    local cx,cy=Minimap:GetCenter()
    local scale=Minimap:GetEffectiveScale()
    if not (number(x) and number(y) and number(cx) and number(cy) and number(scale) and scale>0) then return end
    x,y=x/scale-cx,y/scale-cy
    if x*x+y*y<1 then return end
    ns.db.minimapAngle=math.deg(math.atan2(y,x))%360
    position(button)
end

local function leave(button)
    if GameTooltip and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end
local function tooltip(button)
    if not GameTooltip or button.dragging then return end
    local cfg=ns.db
    GameTooltip:SetOwner(button,"ANCHOR_LEFT")
    GameTooltip:AddLine("TempoPaladin",1,.8,.45)
    if cfg.automatic then GameTooltip:AddLine(ns.AutoStatus(),1,.95,.85,true)
    else GameTooltip:AddLine(L[cfg.strategy].."  /  "..L[cfg.mode].."  /  "..L[cfg.seal],1,.95,.85) end
    if ns.hold then GameTooltip:AddLine(L.holding,1,.8,.45) end
    GameTooltip:AddLine(cfg.enabled and L.hudOn or L.hudOff,cfg.enabled and .5 or 1,.85,.6)
    if InCombatLockdown() then
        GameTooltip:AddLine(L.COMBAT,1,.8,.45)
        GameTooltip:AddLine(L.mapActions[3],1,.8,.45)
    else
        for _,line in ipairs(L.mapActions) do GameTooltip:AddLine(line,1,.8,.45) end
    end
    GameTooltip:Show()
end

function ns.CloseControls()
    if ns.minimap then stop(ns.minimap) leave(ns.minimap) end
    if ns.quick then ns.quick:Hide() end
    if ns.panel then ns.panel:Hide() end
end
function ns.RefreshControls()
    local b=ns.minimap
    if b and GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(b) then tooltip(b) end
    if ns.RefreshPanel and not InCombatLockdown() then ns.RefreshPanel() end
end

function ns.InitMinimap()
    local db=ns.db
    if not number(db.minimapAngle) then db.minimapAngle=home end
    db.minimapAngle=db.minimapAngle%360
    db.minimapHidden=db.minimapHidden==true
    if not Minimap then return end
    local b=ns.minimap
    if not b then
        b=CreateFrame("Button","TempoPaladinMinimap",Minimap)
        ns.minimap=b
        b:SetSize(34,34)
        b:SetFrameStrata("MEDIUM")
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:RegisterForDrag("LeftButton")
        local art=b:CreateTexture(nil,"ARTWORK")
        art:SetAllPoints(b)
        art:SetTexture("Interface\\AddOns\\TempoPaladin\\Media\\Badge.tga")
        b:SetScript("OnEnter",tooltip)
        b:SetScript("OnLeave",leave)
        b:SetScript("OnHide",function(self) stop(self) leave(self) end)
        b:SetScript("OnDragStart",function(self)
            if InCombatLockdown() then return end
            leave(self)
            if ns.quick then ns.quick:Hide() end
            self.dragging=true
            self:SetScript("OnUpdate",drag)
        end)
        b:SetScript("OnDragStop",stop)
        b:SetScript("OnClick",function(self,button)
            leave(self)
            if button=="LeftButton" and IsShiftKeyDown() then
                return ns.Command(db.enabled and "off" or "on")
            end
            if InCombatLockdown() then return end
            if button=="RightButton" then return ns.ToggleQuick() end
            if ns.panel and ns.panel:IsShown() then ns.panel:Hide() else ns.OpenPanel() end
        end)
    end
    position(b)
    if db.minimapHidden then b:Hide() else b:Show() end
end

function ns.MinimapCommand(arg)
    if arg=="reset" then ns.db.minimapAngle=home
    elseif arg~="show" and arg~="hide" then return print(L.mapHelp) end
    ns.db.minimapHidden=arg=="hide"
    if ns.quick then ns.quick:Hide() end
    ns.InitMinimap()
    ns.RefreshControls()
end
