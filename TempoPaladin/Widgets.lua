-- Native, unprotected controls. Each window retains only the largest page
-- it has displayed, and never allocates frames on a combat update.
local _,ns=...
local ui={pages={}}
ns.ui=ui
local colors={
    white={.97,.93,.85}, gold={.93,.76,.48}, muted={.75,.71,.65}, green={.52,.86,.61},
    line={.35,.29,.22}, edge={.41,.34,.25}, ink={.068,.071,.078}, dark={.15,.15,.144},
    selected={.28,.2,.11}, amber={.81,.58,.26}, hover={.255,.225,.18}, red={1,.53,.38},
    blue={.33,.71,1},
}

local function place(region,parent,x,y,w,h)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    region:SetSize(w,h)
    region:Show()
    return region
end
local function label(parent)
    return parent:CreateFontString(nil,"OVERLAY","GameFontNormal")
end
local function write(t,value,size,color,align)
    t:SetFont(STANDARD_TEXT_FONT,size or 14,"")
    t:SetJustifyH(align or "LEFT")
    t:SetTextColor(unpack(colors[color or "white"]))
    t:SetText(value)
end
local function leave(b)
    if GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    b.fill:SetColorTexture(unpack(colors[b.active and "selected" or b.tab and "ink" or "dark"]))
end
local function enter(b)
    b.fill:SetColorTexture(unpack(colors.hover))
    if not b.hint or not GameTooltip then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    if b.itemID and GameTooltip.SetItemByID then pcall(GameTooltip.SetItemByID,GameTooltip,b.itemID)
    elseif b.spellID and GameTooltip.SetSpellByID then pcall(GameTooltip.SetSpellByID,GameTooltip,b.spellID) end
    GameTooltip:AddLine(b.hint,1,.91,.75,true)
    GameTooltip:Show()
end
local function button(parent)
    local b=CreateFrame("Button",nil,parent)
    b.edge=b:CreateTexture(nil,"BACKGROUND")
    b.edge:SetAllPoints(b)
    b.fill=b:CreateTexture(nil,"BORDER")
    b.fill:SetPoint("TOPLEFT",b,"TOPLEFT",1,-1)
    b.fill:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-1,1)
    b.caption=label(b)
    b:SetScript("OnEnter",enter)
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",leave)
    b:SetScript("OnClick",function(self)
        if InCombatLockdown() or not self.action then return end
        leave(self)
        if (self.itemID or self.spellID) and ns.GetPublic(IsShiftKeyDown) and ChatEdit_InsertLink then
            local link
            if self.itemID and C_Item and C_Item.GetItemInfo then
                local ok,_,value=pcall(C_Item.GetItemInfo,self.itemID)
                if ok and ns.Readable(value) then link=value end
            elseif self.spellID then link=ns.GetPublic(C_Spell and C_Spell.GetSpellLink,self.spellID) end
            if type(link)=="string" and ChatEdit_InsertLink(link) then return end
        end
        local action=self.action
        if type(action)=="string" then ns.Command(action) else action() end
    end)
    return b
end
local function style(b,name,active,color,tab)
    b.active=active
    b.edge:SetColorTexture(unpack(colors[active and "amber" or "edge"]))
    leave(b)
    local offset=tab and 12 or 4
    place(b.caption,b,offset,0,b:GetWidth()-offset-4,b:GetHeight())
    write(b.caption,name,14,active and "gold" or color,tab and "LEFT" or "CENTER")
end

local constructors={
    text=label,button=button,
    bar=function(p) return p:CreateTexture(nil,"BORDER") end,
    art=function(p) return p:CreateTexture(nil,"ARTWORK") end,
}
local function take(p,kind,x,y,w,h)
    local list=p.pool[kind]
    local n=list.used+1
    list.used=n
    if not list[n] then list[n]=constructors[kind](p) end
    return place(list[n],p,x,y,w,h)
end
function ui.window(name,w,h)
    local p=CreateFrame("Frame",name,UIParent)
    p:Hide()
    p:EnableMouse(true)
    p:SetClampedToScreen(true)
    p:SetSize(w,h)
    p:SetFrameStrata("DIALOG")
    p.controls,p.pool={},{}
    for key in pairs(constructors) do p.pool[key]={used=0} end
    if UISpecialFrames then table.insert(UISpecialFrames,name) end
    return p
end
function ui.begin(p)
    for _,list in pairs(p.pool) do list.used=0 end
    for key in pairs(p.controls) do p.controls[key]=nil end
end
function ui.finish(p)
    for key,list in pairs(p.pool) do
        for i=list.used+1,#list do
            if key=="button" then list[i].action=nil end
            list[i]:Hide()
        end
    end
end
function ui.text(p,x,y,w,value,color,size,h,align)
    local t=take(p,"text",x,y,w,h or 24)
    write(t,value,size,color,align)
    return t
end
function ui.rect(p,x,y,w,h,color)
    if w<=0 or h<=0 then return end
    local r=take(p,"bar",x,y,w,h)
    r:SetColorTexture(unpack(colors[color]))
end
function ui.icon(p,x,y,size,texture)
    take(p,"art",x,y,size,size):SetTexture(texture)
end
function ui.button(p,key,x,y,w,name,action,active,color,hint,h)
    local b=take(p,"button",x,y,w,h or 32)
    p.controls[key]=b
    b.action,b.hint=action,hint
    b.itemID,b.spellID=nil,nil
    if b.icon then b.icon:Hide() end
    style(b,name,active,color)
    return b
end
function ui.spellButton(p,key,x,y,row,slot,selected,action)
    local b=ui.button(p,key,x,y,57,"",action,selected,nil,
        string.format("+%.1fs   %s   %s",row.time,row.spell,ns.L[row.reason] or ns.L.UNKNOWN),56)
    b.icon=b.icon or b:CreateTexture(nil,"ARTWORK")
    place(b.icon,b,5,5,47,46)
    b.icon:SetTexture(row.texture)
    place(b.caption,b,3,25,49,28)
    b.caption:SetJustifyH("RIGHT")
    b.caption:SetFont(STANDARD_TEXT_FONT,14,"OUTLINE")
    b.caption:SetText(tostring(slot))
end
function ui.tab(p,key,index,title)
    local b=place(button(p),p,12,81+(index-1)*37,142,35)
    b.tab=true
    local stripe=b:CreateTexture(nil,"ARTWORK")
    place(stripe,b,0,0,3,35)
    stripe:SetColorTexture(unpack(colors.gold))
    b.action=function() ns.OpenPanel(key) end
    p.tabs[key]=b
    b.update=function(active)
        style(b,"•   "..title,active,"muted",true)
        stripe:SetShown(active)
        if not active then
            b.edge:SetColorTexture(0,0,0,0)
            b.fill:SetColorTexture(unpack(colors.ink))
        end
    end
end
function ui.heading(p,y,title,w)
    ui.text(p,185,y,w or 505,title,"gold",15)
    ui.rect(p,185,y+26,w or 505,1,"line")
end
function ui.toggle(p,key,x,y,width,title)
    local on=ns.db[key]
    ui.text(p,x,y+4,width-76,title)
    ui.button(p,key,x+width-68,y,68,on and ns.L.ON or ns.L.OFF,
        function() ns.SetOption(key,not on) end,false,on and "green" or "muted",ns.L[key.."Tip"])
end
function ui.step(p,key,x,y,width,title,step,suffix)
    local value=ns.db[key]
    local range=ns.ranges[key]
    ui.text(p,x,y+4,width-142,title)
    local function change(direction)
        return function()
            local n=math.min(range[2],math.max(range[1],value+direction*step))
            ns.SetOption(key,n)
        end
    end
    local left=x+width-132
    ui.button(p,key.."Minus",left,y,32,"-",change(-1),false,value<=range[1] and "muted" or "gold",ns.L[key.."Tip"])
    local str=key=="targets" and value==0 and ns.L.autoCount or tostring(value)
    ui.text(p,left+32,y,68,str..(suffix or ""),nil,14,32,"CENTER")
    ui.button(p,key.."Plus",left+100,y,32,"+",change(1),false,value>=range[2] and "muted" or "gold",ns.L[key.."Tip"])
end
function ui.cycle(key,values)
    return function()
        for i,v in ipairs(values) do
            if v==ns.db[key] then return ns.SetOption(key,values[i%#values+1]) end
        end
    end
end
function ui.enabled(p,x,y,w)
    local on=ns.db.enabled
    ui.button(p,"enabled",x,y,w,on and ns.L.hudOn or ns.L.hudOff,on and "off" or "on",false,on and "green" or "muted",ns.L.enabledTip)
end
