-- TP17/1 is a fixed-position, scalar-only format. No Lua serialization,
-- event payloads, absolute times, rank IDs, identity or free-form text.
local _,ns=...
local function fields(list)
    local a={}
    for k in list:gmatch("%S+") do a[#a+1]=k end
    return a
end
local flags=fields("arbiter areaBlocked bubble cast combat danger echoKnown elite forbearance grouped healing heldByPlayer hold holyShieldUp instantExorcism instantWrath judged lostAggro low mark melee moving nearbyControl pack priorityCast recoveryUsed resumeDamage retryMark shieldEquipped swingConfirmed twistGuard twoHand undeadOrDemon valid personal")
local numbers=fields("commandStacks enemies flashBase floor health left lossRate mana markLeft maximum missing projected righteousStacks speed swingDuration targetHP ttk")
local options=fields("adaptiveMana automatic dispel echo echoAt exorcism ground groundMana healAt levelMomentum mode offtank opener refresh reserve rest retShock role seal shockMana strategy stun survival swings tankMana taunt twistMode")
local labels=fields("active echoBuild echoOther echoReturn role dispel")
local symbols={active=ns.ranks,echoBuild=ns.ranks,echoOther=ns.ranks,echoReturn=ns.ranks,
    role={tank=true,shock=true,ret=true},dispel={Magic=true,Disease=true,Poison=true}}
local actions={}
for _,k in ipairs(fields("BULWARK DEFEND RESCUE HEAL DISPEL PRIORITY_CAST STOPHEAL STUN FINISH TAUNT BLOCK REFRESH MARK REGEN EXTEND JUDGE GROUND STRIKE CRUSADER SHOCK EXORCISE CLOSE SAVE SWING NEXT_PULL ECHO_BACK LIGHT WISDOM GUARD OPEN ECHO SEAL AREA WRATH")) do actions[k]=true end
local maps={"known","ready","cool","cost","echoStacks"}
local function finite(n)
    return type(n)=="number" and n==n and math.abs(n)<1e10 and n or nil
end
local function flag(v)
    if v~=nil then return not not v end
end
local function label(k,v)
    if k=="active" and v==false then return false end
    if symbols[k][v] then return v end
end
-- Called only for opt-in, changed decisions. Reuse a flat slot after eight.
function ns.FreezeDecision(r,s,base,why,key,reason)
    if not ns.db.captureReview or not ns.ranks[base] or not ns.ranks[key] or not actions[why] or not actions[reason] then return end
    local slots=r.samples or {}
    r.samples=slots
    local a=#slots>=8 and table.remove(slots,1) or {}
    slots[#slots+1]=a
    a[1],a[2],a[3],a[4]=base,why,key,reason
    local i=4
    for _,k in ipairs(flags) do i=i+1 a[i]=flag(s[k]) end
    for _,k in ipairs(numbers) do i=i+1 a[i]=finite(s[k]) end
    for _,k in ipairs(labels) do i=i+1 a[i]=label(k,s[k]) end
    for _,k in ipairs(options) do
        local v=s.cfg[k]
        i=i+1
        if not ns.ValidOption(k,v) then slots[#slots]=nil return end
        a[i]=v
    end
    a[i+1]=finite(s.regenAt) and s.regenAt-s.now or nil
    a[i+2]=finite(s.swingEnd) and s.swingEnd-s.now or nil
    a[i+3]=s.recovery and finite(s.recovery.life) or nil
    a[i+4]=s.recovery and finite(s.recovery.spend) or nil
    a[i+5]=not not s.echoStacks
    i=i+5
    for j,m in ipairs(maps) do
        local map=s[m]
        for _,k in ipairs(j==5 and ns.seals or ns.spells) do
            local v=map and map[k]
            i=i+1
            if j<4 then a[i]=flag(v) else a[i]=finite(v) end
        end
    end
    a.n=i
end
local function encode(v)
    if v==nil then return "" end
    if v==false then return "-" end
    if v==true then return "+" end
    if type(v)=="number" then return ("%.17g"):format(v) end
    return v
end
function ns.ExportReview(index)
    if InCombatLockdown() or not ns.db.captureReview then return end
    local f=ns.history[index]
    local slots=f and f.review and f.review.samples
    if not slots or #slots==0 then return end
    local parts={"TP17/1"}
    for _,a in ipairs(slots) do
        local record={}
        for i=1,a.n do record[i]=encode(a[i]) end
        parts[#parts+1]=table.concat(record,",")
    end
    local data=table.concat(parts,"/")
    if #data<=16384 then return data,#slots end
end

-- Offline replay uses the very same field order and validation rules.
-- Invalid records are rejected as a whole and never evaluated as code.
local function decode(record)
    local src=(record..","):gmatch("([^,]*),")
    local function nextValue()
        local t=assert(src())
        if t=="" then return nil end
        if t=="-" then return false end
        if t=="+" then return true end
        if t:match("^%a[%a_]*$") then return t end
        return assert(finite(tonumber(t)))
    end
    local function scalar(kind)
        local v=nextValue()
        assert(v==nil or type(v)==kind)
        return v
    end
    local base,why,key,reason=nextValue(),nextValue(),nextValue(),nextValue()
    assert(ns.ranks[base] and actions[why] and ns.ranks[key] and actions[reason])
    local s={now=0,cfg={}}
    for _,k in ipairs(flags) do s[k]=scalar("boolean") end
    for _,k in ipairs(numbers) do s[k]=scalar("number") end
    for _,k in ipairs(labels) do
        local v=nextValue()
        assert(v==label(k,v))
        s[k]=v
    end
    for _,k in ipairs(options) do
        local v=nextValue()
        assert(ns.ValidOption(k,v))
        s.cfg[k]=v
    end
    s.regenAt,s.swingEnd=scalar("number"),scalar("number")
    local life,spend=scalar("number"),scalar("number")
    if life and spend then s.recovery={life=life,spend=spend} end
    local stacks=scalar("boolean")
    for j,m in ipairs(maps) do
        local map={}
        for _,k in ipairs(j==5 and ns.seals or ns.spells) do map[k]=scalar(j<4 and "boolean" or "number") end
        if stacks or j~=5 then s[m]=map end
    end
    assert(src()==nil and s.combat and s.valid and s.role)
    local k,v=ns.Choose(s)
    k,v=ns.LevelingChoice(s,k,v)
    local expected=s.personal and "strike" or k
    local final=s.personal and "STRIKE" or v
    return {key=key,reason=reason,base=base,why=why,personal=s.personal,
        matched=k==base and v==why and key==expected and reason==final}
end
function ns.DecodeReview(data)
    if type(data)~="string" or #data>16384 or data:sub(1,7)~="TP17/1/" then return end
    local records={}
    for line in (data:sub(8).."/"):gmatch("([^/]*)/") do
        if #records==8 or not line:match("^[%a%d%,%._%+%-]+$") then return end
        local ok,result=pcall(decode,line)
        if not ok then return end
        records[#records+1]=result
    end
    if #records>0 then return records end
end
