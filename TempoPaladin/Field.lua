-- Companion operations run outside combat. No spell, action slot or trainer
-- service is modified. See ForeverRet-LICENSE.txt for the reference tables.
local _,ns=...
local get,num,L=ns.GetPublic,ns.Number,ns.L
local function str(v) return ns.Readable(v) and type(v)=="string" and v~="" and v or nil end
local function spellName(id)
    return str(get(C_Spell and C_Spell.GetSpellName,id))
end
local function learned(id)
    return get(C_SpellBook and C_SpellBook.IsSpellKnown,id)
end
function ns.CombatRole(known,shield)
    if ns.db.role~="auto" then return ns.db.role end
    if known.holyShield and shield then return "tank" end
    return known.holyShock and "shock" or "ret"
end
function ns.BuildStep(level,goal)
    local ranks,at={},10
    for _,step in ipairs(ns.buildOrder[goal=="tank" and "tank" or "ret"]) do
        local tree,talent,n=unpack(step)
        if level>=at and level<at+n then
            local id=ns.talentIDs[talent]
            return tree,id and spellName(id) or talent,(ranks[talent] or 0)+level-at+1,ns.talentMax[talent],id
        end
        ranks[talent]=(ranks[talent] or 0)+n
        at=at+n
    end
end
function ns.PointHint(level)
    if not ns.db.levelTips then return end
    if ns.db.build=="shock" and level==60 then return L.shockRespec end
    local tree,name,rank,cap=ns.BuildStep(level,ns.db.build)
    if name then return L.point:format(tree,name,rank,cap) end
end

-- Recognize standard action pages by action ID. An intentional downrank or
-- a macro that cannot be resolved must never inherit the top rank's key.
local bars={[25]=3,[37]=4,[49]=2,[61]=1,[145]=5,[157]=6,[169]=7}
local dirty,notify=true,true
local function prefix(slot,page)
    local button=(slot-1)%12+1
    if page and page<=2 and slot-button==(page-1)*12 then return "ACTIONBUTTON"..button end
    local bar=bars[slot-button+1]
    if bar then return "MULTIACTIONBAR"..bar.."BUTTON"..button end
end
function ns.MarkBars(report)
    dirty,notify=true,report or notify
    ns.keyByID=nil
end
-- Out of combat, associate only a readable action ID with the button's
-- binding. Never infer a spell by icon or by its localized display name.
local function shortKey(key)
    return (key:gsub("SHIFT%-","S-"):gsub("CTRL%-","C-"):gsub("ALT%-","A-")
        :gsub("NUMPAD","N"):gsub("BUTTON","M"):gsub("MOUSEWHEELUP","WU"):gsub("MOUSEWHEELDOWN","WD"))
end
local suffixes={":LeftButton",":Keybind",":HOTKEY"}
local function externalBars(slots,keys)
    local function inspect(name)
        local b=_G[name]
        if not ns.Readable(b) or type(b)~="table" or not canaccesstable or not canaccesstable(b)
            or get(b.IsForbidden,b) then return end
        local slot=num(get(b.GetAttribute,b,"action")) or num(b._state_action) or num(b.action)
        local id=slot and slots[slot]
        if not id or keys[id] then return end
        for _,suffix in ipairs(suffixes) do
            local key=str(get(GetBindingKey,"CLICK "..name..suffix))
            if key then keys[id]=shortKey(key) return end
        end
        local label=b.HotKey
        if not ns.Readable(label) then return end
        label=label or _G[name.."HotKey"]
        if ns.Readable(label) and type(label)=="table" and canaccesstable(label) then
            local shown=str(get(label.GetText,label))
            if shown and #shown<=12 and not shown:find("|",1,true) and shown~=RANGE_INDICATOR
                and shown~="●" and shown:find("%S") then keys[id]=shown end
        end
    end
    for _,stem in ipairs({"BT4Button","DominosActionButton","ElvUI_Bar"}) do
        if _G[stem=="ElvUI_Bar" and stem.."1Button1" or stem.."1"] or
            get(C_AddOns and C_AddOns.IsAddOnLoaded,({BT4Button="Bartender4",DominosActionButton="Dominos",ElvUI_Bar="ElvUI"})[stem]) then
            for i=1,180 do
                local name=stem=="ElvUI_Bar" and stem..(math.floor((i-1)/12)+1).."Button"..((i-1)%12+1) or stem..i
                pcall(inspect,name)
            end
        end
    end
end
local previous
function ns.ScanBars(force)
    if InCombatLockdown() or not ns.book or not (force or dirty) then return end
    dirty=false
    ns.outdated,ns.keyByID=nil,nil
    if not GetActionInfo or not (force or ns.db.keyHints or ns.db.rankAlerts) then return end
    local upgrades,old,keys,slots={},{},{},{}
    for k,ids in pairs(ns.ranks) do
        local highest=ns.book.order[k]
        if highest then
            for _,id in ipairs(ids) do
                if id==highest then break end
                if not (k=="righteous" and highest==20154) then upgrades[id]=k end
            end
        end
    end
    local pageAPI=C_ActionBar and C_ActionBar.GetActionBarPage or GetActionBarPage
    local page=num(get(pageAPI))
    if not pageAPI then page=1 end
    local readable=false
    for slot=1,180 do
        local ok,kind,id=pcall(GetActionInfo,slot)
        if ok and ns.Readable(kind) and ns.Readable(id) then
            readable=true
            if kind=="macro" and num(id) then id=get(GetMacroSpell,id)
            elseif kind~="spell" then id=nil end
            if num(id) then
                slots[slot]=id
                local bind=prefix(slot,page)
                local key=bind and str(get(GetBindingKey,bind))
                if key and not keys[id] then
                    keys[id]=shortKey(key)

                end
                local k=kind=="spell" and upgrades[id]
                if k and learned(id)==true then
                    old[#old+1]={slot=slot,old=id,id=ns.book.order[k],name=ns.book.labels[k] or "#"..id}
                end
            end
        end
    end
    if readable and ns.db.barAddons and ns.db.keyHints then externalBars(slots,keys) end
    if readable then ns.outdated,ns.keyByID=old,keys end
    local notice=old[1] and L.rankWarning:format(#old,old[1].slot,old[1].name)
    if notify and ns.db.rankAlerts and ns.db.enabled and notice and notice~=previous then ns.Say(notice) end
    previous,notify=notice,false
end
function ns.RankReport()
    ns.ScanBars(true)
    if not ns.outdated then return ns.Say(L.noBarAccess) end
    if #ns.outdated==0 then return ns.Say(L.noOldRanks) end
    for _,r in ipairs(ns.outdated) do ns.Say(L.slotRank:format(r.slot,r.name,r.old,r.id)) end
    ns.Say(L.keepRanks)
end

-- Save prices by recognized spell ID only. Never change the trainer filters.
function ns.ScanTrainer()
    if InCombatLockdown() or not GetTrainerServiceInfo or get(IsTradeskillTrainer)==true then return end
    local n=num(get(GetNumTrainerServices))
    if not n then return end
    local prices=type(ns.db.trainerPrices)=="table" and ns.db.trainerPrices or {}
    if prices==ns.db then prices={} end
    local index={}
    for key,ids in pairs(ns.ranks) do
        for i,id in ipairs(ids) do
            local name=spellName(id)
            if name then
                index[name]=index[name] or {}
                index[name][key=="righteous" and math.max(1,i-1) or i]=id
            end
        end
    end
    for i=1,math.min(500,n) do
        local ok,name,sub,kind=pcall(GetTrainerServiceInfo,i)
        if ok and str(name) and ns.Readable(sub) and str(kind) and (kind=="available" or kind=="unavailable") then
            local rank=str(sub) and tonumber(sub:match("%d+")) or 1
            local id=index[name] and index[name][rank]
            local level=num(get(GetTrainerServiceLevelReq,i))
            local cost=num(get(GetTrainerServiceCost,i))
            if id and level and level>=1 and level<=60 and cost and cost>=0 and cost<1e10 then
                prices[id]={level=level,cost=cost}
            end
        end
    end
    ns.db.trainerPrices=prices
end
function ns.TrainerPrice(id)
    local db=ns.db.trainerPrices
    local row=type(db)=="table" and db[id]
    if type(row)~="table" or not num(row.level) or row.level<1 or row.level>60 or not num(row.cost) or row.cost<0 or row.cost>=1e10 then return end
    return ("%dg %ds %dc"):format(math.floor(row.cost/10000),math.floor(row.cost/100)%100,row.cost%100),row.level
end
function ns.TrainerReport()
    local level=num(get(UnitLevel,"player"))
    local rows={}
    for _,ids in pairs(ns.ranks) do
        for _,id in ipairs(ids) do
            local price,at=ns.TrainerPrice(id)
            if price and level and at<=level and learned(id)==false then
                rows[#rows+1]=("%02d   %s   #%d   ·   %s"):format(at,spellName(id) or "?",id,price)
            end
        end
    end
    if #rows==0 then ns.Say(L.trainerEmpty) else
        table.sort(rows)
        ns.Say(L.trainerSaved)
        for _,line in ipairs(rows) do ns.Say(line) end
    end
    ns.CompanionReport("training","")
end

function ns.QuestHint(level)
    local ok,_,race=pcall(UnitRace,"player")
    local undead=ok and str(race)=="Scourge"
    local id=level==12 and 7328 or level==40 and 13819 or level==60 and 23214
    if not id or learned(id)~=false then return end
    if level==12 then return undead and L.tarnished or L.divinity end
    if level==40 then return undead and L.forsaken or L.warhorse end
    return undead and L.forsakenCharger or L.charger
end
local symbols={{21177,20,"Symbol of Kings",25782,25916,25894,25918,25898,25899},{17033,1,"Symbol of Divinity",19752}}
function ns.BagCount(id)
    local n=num(get(C_Item and C_Item.GetItemCount,id,false,false))
    if n and n>=0 and n<1e8 then return n end
end
function ns.ItemLabel(id,fallback)
    return str(get(C_Item and C_Item.GetItemNameByID,id)) or fallback or "#"..id
end
local function sells(id)
    local n=num(get(GetMerchantNumItems))
    if not n then return end
    for i=1,math.min(n,500) do
        local item=num(get(GetMerchantItemID,i))
        local link=not item and str(get(GetMerchantItemLink,i))
        if item==id or link and tonumber(link:match("item:(%d+)"))==id then return true end
    end
end
function ns.ReagentCheck(event)
    if InCombatLockdown() or event and not (ns.db.reagents and ns.db.enabled) then return end
    for _,row in ipairs(symbols) do
        local need=false
        for i=4,#row do if learned(row[i])==true then need=true break end end
        if need or not event then
            local n=ns.BagCount(row[1])
            if not event or n and n<row[2] and (event~="MERCHANT_SHOW" or sells(row[1])) then
                ns.Say(L.reagentCount:format(ns.ItemLabel(row[1],row[3]),n or "?",row[2]))
            end
        end
    end
end
