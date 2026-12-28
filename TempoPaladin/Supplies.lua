-- Bag and buff evidence is evaluated only outside combat. An unknown result
-- must never be treated as a missing effect. The HUD owns no use action.
local _,ns=...
local L,get,num,read=ns.L,ns.GetPublic,ns.Number,ns.Readable
local cache,nextDue
local function validID(n)
    return type(n)=="number" and n>0 and n<100000000 and n%1==0
end
function ns.SupplyInit()
    local old=ns.db.supplyItems
    local items={}
    if type(old)=="table" then
        for id,spell in pairs(old) do
            if validID(id) and (spell==true or validID(spell)) then items[id]=spell end
        end
    end
    ns.db.supplyItems=items
end
local function sorted()
    local ids={}
    for id in pairs(ns.db.supplyItems) do ids[#ids+1]=id end
    table.sort(ids)
    return ids
end
function ns.SupplyDirty() cache,nextDue=nil,nil end
function ns.SupplyCommand(arg)
    if InCombatLockdown() then return ns.Say(L.COMBAT) end
    if arg=="" or arg=="list" then
        local ids=sorted()
        if #ids==0 then return ns.Say(L.customEmpty) end
        for _,id in ipairs(ids) do
            local spell=ns.db.supplyItems[id]
            ns.Say(ns.ItemLabel(id).."  #"..id..(spell~=true and "  →  #"..spell or ""))
        end
        return
    end
    local cmd,value=arg:match("^(%a+)%s+(.+)$")
    if not cmd then cmd,value="add",arg end
    local item,effect=value:match("^(%d+)%s+(%d+)$")
    local id=ns.Id(value:match("item:(%d+)") or item or value)
    if not id or (cmd~="add" and cmd~="remove") or effect and not ns.Id(effect) then
        return ns.Say(L.supplyUsage)
    end
    local items=ns.db.supplyItems
    if cmd=="add" then
        if not items[id] and #sorted()>=24 then return ns.Say(L.customFull) end
        items[id]=ns.Id(effect) or true
        ns.Say(L.customAdded:format(id))
    else
        items[id]=nil
        ns.Say(L.customRemoved:format(id))
    end
    ns.SupplyDirty()
    ns.SettingsChanged()
end

local function publicTable(t)
    return read(t) and type(t)=="table" and canaccesstable and canaccesstable(t)
end
-- Return a public expiry, infinity for untimed effects, zero for confirmed
-- absence and nil for missing permission or incomplete evidence.
local function effectEnd(spell,now)
    if not spell or not C_Secrets or not C_UnitAuras or
        get(C_Secrets.ShouldSpellAuraBeSecret,spell)~=false then return end
    local ok,a=pcall(C_UnitAuras.GetPlayerAuraBySpellID,spell)
    if not ok or not read(a) then return end
    if a==nil then return 0 end
    if not publicTable(a) then return end
    local at=num(a.expirationTime)
    if at then return at==0 and math.huge or at>now and at or 0 end
end
local function weaponEnd(now)
    if C_Item and C_Item.GetWeaponEnchantInfo and Enum.WeaponSlot then
        local t=get(C_Item.GetWeaponEnchantInfo,Enum.WeaponSlot.MainHand)
        if not publicTable(t) then return end
        local best=0
        for _,a in ipairs(t) do
            if not publicTable(a) or not read(a.hasEnchant) then return end
            if a.hasEnchant then
                local ms=num(a.timeLeft)
                if not ms then return end
                best=math.max(best,now+ms/1000)
            end
        end
        return best
    end
    if GetWeaponEnchantInfo then
        local ok,on,ms=pcall(GetWeaponEnchantInfo)
        if not ok or not read(on) then return end
        if on==false then return 0 end
        if on==true and num(ms) then return now+ms/1000 end
    end
end
local function expires(row,now)
    if row.key=="weapon" then return weaponEnd(now) end
    if row.key=="food" then return effectEnd(19705,now) end
    if validID(row.effect) then return effectEnd(row.effect,now) end
    if not C_Item or not C_Item.GetItemSpell then return end
    local best,unknown=0,false
    for _,id in ipairs(row.items) do
        local ok,_,spell=pcall(C_Item.GetItemSpell,id)
        local at=ok and num(spell) and effectEnd(spell,now)
        if at then best=math.max(best,at) else unknown=true end
    end
    if best>0 or not unknown then return best end
end
function ns.PackingRows(role)
    local rows={}
    if InCombatLockdown() then return rows end
    local now=GetTime()
    local function add(row)
        local selected,count,allRead=nil,nil,true
        for _,id in ipairs(row.items) do
            local n=ns.BagCount(id)
            if n and n>0 then selected,count=id,n break end
            if not n then allRead=false end
        end
        local at=expires(row,now)
        local active=at and at>now
        local status=not at and "supplyUnknown" or active and
            (at-now<=ns.db.supplyLead*60 and "supplySoon" or "supplyOk") or "supplyMissing"
        rows[#rows+1]={label=row.name,id=selected or row.items[1],count=count or (allRead and 0 or nil),
            active=active,at=at,status=status}
    end
    for _,row in ipairs(ns.packingList[role=="tank" and "tank" or "ret"]) do add(row) end
    for _,id in ipairs(sorted()) do add({name=L.customItem,items={id},effect=ns.db.supplyItems[id]}) end
    return rows
end
function ns.SupplySnapshot(s,consider)
    local scope=s.cfg.supplyScope
    if scope=="off" or s.combat or InCombatLockdown() or s.pause then return end
    if scope=="group" and not s.grouped or scope=="raid" and get(IsInRaid)~=true then return end
    if cache==nil or nextDue and s.now>=nextDue then
        cache,nextDue=false,nil
        for _,row in ipairs(ns.PackingRows(ns.db.build)) do
            local soon=row.status=="supplySoon"
            if row.at and row.at>s.now and row.at<math.huge then
                local at=soon and row.at or row.at-s.cfg.supplyLead*60
                if not nextDue or at<nextDue then nextDue=at end
            end
            if not cache and row.count and row.count>0 and (soon or row.status=="supplyMissing") then
                cache=L.supplyAlert:format(L[row.status],ns.ItemLabel(row.id))
            end
        end
    end
    if cache then s.supplyReminder=cache end
    if nextDue then consider(nextDue) end
end
