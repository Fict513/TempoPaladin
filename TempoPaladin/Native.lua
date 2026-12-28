local _,ns=...

-- Forever's CustomAuraContainerTemplate owns each button after initializeFrame.
-- Only static filters go in. No queries, hooks, visibility tests or callbacks
-- on its display elements are used to infer aura state.
local function formatter(rules)
    local f=C_StringUtil.CreateNumericRuleFormatter()
    f:SetBreakpoints(rules)
    return f
end

local function register(container,index,slot,counts,seconds)
    local filter={}
    for _,id in ipairs(slot.ids) do filter[id]=true end
    local initialized=false
    local function setup(button)
        button:EnableMouse(false)
        button:ClearAllPoints()
        button:SetSize(28,28)
        button:SetPoint("TOP",container,"TOP",(index-3)*34,0)
        local icon,count,timer=ns.AuraRegions(button)
        button:SetIcon(icon)
        button:SetApplicationCount(count,{formatter=counts})
        button:SetDurationText(timer,{textFormatter=seconds})
    end
    container:AddAuraSlot(slot.key,"HELPFUL",{
        candidateFilters={includeSpellIDs=filter},
        initializeFrame=function(button)
            initialized=pcall(setup,button)
        end,
    })
    -- The client dispatches the initializer with securecallfunction. An
    -- unsupported method can fail there without propagating to AddAuraSlot.
    if not initialized then return false end
    container:SetAuraSlotEnabled(slot.key,true)
    return true
end

local function build(row,slots,echo)
    local counts=formatter({
        {threshold=0,format=""},
        {threshold=1,format=echo and ns.L.echoCount or "%d",step=1},
    })
    local seconds=formatter({{threshold=0,format="%d",step=1,
        rounding=Enum.NumericRuleFormatRounding and Enum.NumericRuleFormatRounding.Up}})
    local c=CreateFrame("AuraContainer",nil,row.wrap,"CustomAuraContainerTemplate")
    c:SetEnabled(false)
    c:EnableMouse(false)
    c:SetAllPoints(row.wrap)
    c:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
    c:SetUnit("player")
    for i,slot in ipairs(slots) do
        if not register(c,i,slot,counts,seconds) then return false end
    end
    c:SetEnabled(true)
    return true
end

-- Build once per row. Toggles, drag, scale and combat changes affect only
-- addon-owned parents. A partial row stays hidden and falls back as a unit.
function ns.NativeHUD(row,slots,echo,enabled)
    if enabled and row.available==nil and not InCombatLockdown()
        and CustomAuraContainerAuraProcessingPolicy and C_StringUtil and C_StringUtil.CreateNumericRuleFormatter then
        local ok,ready=pcall(build,row,slots,echo)
        row.available=ok and ready==true
    end
    local active=enabled and row.available==true
    if row.active~=active then row.wrap:SetShown(active) row.active=active end
    return active
end
