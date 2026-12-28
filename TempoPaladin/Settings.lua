local addonName,ns=...
local L=ns.L
-- These keys receive defaults when loaded from older profiles.
local additions={
    twistMode="fast",retShock=true,tankMana=20,shockMana=20,
    nativeEcho=true,echoVisual=true,echoSound=false,aggroSound=false,defensiveSound=false,
    defensiveAlert=true,aggroAlert=true,defensiveReady=true,defensiveAt=35,handsAt=15,
    swingScale=100,reminderScale=100,procScale=100,swingX=0,swingY=0,reminderX=0,reminderY=0,procX=0,procY=0,
    syncPP=false,secureDispel=false,secureBless=false,rebless=true,raidAura=true,
    supplyScope="off",supplyLead=5,barAddons=true,
    role="auto",build="ret",keyHints=true,rankAlerts=true,levelTips=true,reagents=true,
    groupCues=false,threat="auto",offtank=false,taunt=false,ground=false,groundMana=70,
    echoAt=3,procs=true,furyAlert=true,followPP=true,renew=true,
    automatic=false,strategy="balanced",targets=0,autoPack=false,adaptiveMana=true,economy=true,
    dispel=true,swingTimer=false,reserveMarker=true,echoMeter=true,nextAction=false,
    cooldowns=true,rest=true,
    levelMomentum=true,momentumHUD=false,supplies=false,
    cockpit="classic",warnings=false,response=300,goal="adaptive",
}
ns.newOptions=additions
local defaults={
    enabled=true,mode="level",seal="auto",aura="auto",blessing="might",
    reserve=10,refresh=2,healAt=35,survival=true,stun="heals",opener=true,echo=false,
    exorcism=true,swings=true,resources=true,timers=true,style="ornate",motion=true,
    contrast=false,highlights=true,opacity=100,idleopacity=100,size=64,scale=100,
    x=0,y=-90,unlocked=false,summary=false,coach=false,
}
for key,value in pairs(additions) do defaults[key]=value end
local choices={
    twistMode={"fast","mana"},supplyScope={"off","raid","group","always"},
    role={"auto","ret","shock","tank"},build={"ret","shock","tank"},threat={"auto","on","off"},
    strategy={"balanced","speed","sustain","aoe"},
    cockpit={"classic","minimal","advanced"},goal={"adaptive","velocity","assassin","survivor"},
    mode={"level","pack","boss"},seal={"auto","righteous","command","manual","lightSeal","wisdomSeal","furySeal","justiceSeal"},
    aura={"auto","devotion","retribution","sanctity","concentration","resistance","off"},blessing={"might","wisdom","kings","auto","off"},
    stun={"off","heals","smart","all"},style={"ornate","clean","high"},
}
ns.ranges={groundMana={20,100,5},echoAt={1,3,1},response={100,1000,50},targets={0,10,1},reserve={0,60,1},healAt={20,75,1},refresh={0,6,1},x={-8192,8192,1},y={-8192,8192,1},
    opacity={30,100,1},idleopacity={30,100,1},scale={75,150,1},size={32,100,1}}
for _,key in ipairs({"swing","proc","reminder"}) do
    ns.ranges[key.."Scale"]={75,150,5}
    ns.ranges[key.."X"],ns.ranges[key.."Y"]=ns.ranges.x,ns.ranges.y
end
ns.ranges.tankMana,ns.ranges.shockMana={0,100,5},{0,100,5}
ns.ranges.defensiveAt,ns.ranges.handsAt,ns.ranges.supplyLead={10,90,5},{5,50,5},{0,30,1}
ns.defaults,ns.choices=defaults,choices
local sections={
    {"rotation","enabled","automatic","strategy","mode","targets","autoPack","seal","aura","blessing","opener","refresh","reserve","adaptiveMana","economy","rest","echo","exorcism","swings","levelMomentum"},
    {"safety","survival","healAt","stun","dispel"},
    {"appearance","style","size","scale","resources","timers","swingTimer","reserveMarker","echoMeter","nextAction","momentumHUD","cooldowns","motion","contrast","highlights","opacity","idleopacity","unlocked"},
    {"insights","summary","coach","supplies","goal","cockpit","warnings","response"},
    {"guides","role","build","levelTips","keyHints","rankAlerts","reagents","renew","furyAlert","procs","echoAt","ground","groundMana","groupCues","threat","taunt","offtank","followPP"},
    {"twisting","twistMode","nativeEcho","echoVisual","echoSound","retShock","tankMana","shockMana","barAddons"},
    {"alerts","aggroAlert","aggroSound","defensiveAlert","defensiveReady","defensiveSound","defensiveAt","handsAt","swingScale","procScale","reminderScale"},
    {"crew","syncPP","secureDispel","secureBless","rebless","raidAura","supplyScope","supplyLead"},
}
local category,settings=nil,{}
function ns.ValidOption(key,v)
    if defaults[key]==nil or type(v)~=type(defaults[key]) then return false end
    if choices[key] then
        for _,value in ipairs(choices[key]) do if value==v then return true end end
        return false
    end
    local range=ns.ranges[key]
    return not range or (v>=range[1] and v<=range[2] and v==math.floor(v))
end
function ns.Say(message)
    print("|cffffce52TempoPaladin|r  "..message)
end

local function commit(values)
    for key,v in pairs(values) do ns.db[key]=v end
    for key in pairs(values) do
        local setting=settings[key]
        if setting and setting.NotifyUpdate and not InCombatLockdown() then setting:NotifyUpdate() end
    end
    ns.SettingsChanged()
end
function ns.SetOption(key,value)
    if not ns.ValidOption(key,value) then return ns.Say(L.invalid) end
    if InCombatLockdown() and key~="mode" and key~="enabled" and key~="stun" and key~="survival"
        and key~="strategy" and key~="targets" and key~="automatic" then
        return ns.Say(L.COMBAT)
    end
    if key=="enabled" and not value then return commit({enabled=false,unlocked=false}) end
    if key=="unlocked" and value then return commit({enabled=true,unlocked=true}) end
    if key=="mode" or key=="strategy" then return commit({[key]=value,automatic=false}) end
    commit({[key]=value})
end
function ns.ApplyProfile(values)
    if InCombatLockdown() or not ns.ProfileSnapshot(values) then return false end
    commit(values)
    return true
end
local function offset(n)
    return math.min(8192,math.max(-8192,math.floor(n+0.5)))
end
function ns.SetPosition(x,y)
    ns.db.x,ns.db.y=offset(x),offset(y)
end

local function optionsFor(key)
    return function()
        local menu = Settings.CreateControlTextContainer()
        for _, option in ipairs(choices[key]) do
            local label = option
            menu:Add(option, L[label], L[label .. "Tip"])
        end
        return menu:GetData()
    end
end

local function register(owner,key)
    local default = defaults[key]
    settings[key] = Settings.RegisterProxySetting(owner, addonName .. "_" .. key,
        type(default), L[key], default,
        function() return ns.db[key] end,
        function(value) ns.SetOption(key,value) end)
    return settings[key]
end

local function control(owner,key)
    if ns.ranges[key] then
        if not (Settings.CreateSlider and Settings.CreateSliderOptions) then return end
        local labels = MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label
        local opts = Settings.CreateSliderOptions(unpack(ns.ranges[key]))
        if labels and labels.Right and opts.SetLabelFormatter then
            opts:SetLabelFormatter(labels.Right, function(n)
                return tostring(math.floor(n+0.5))
            end)
        end
        Settings.CreateSlider(owner, register(owner,key), opts, L[key .. "Tip"])
    elseif choices[key] then
        if Settings.CreateDropdown and Settings.CreateControlTextContainer then
            Settings.CreateDropdown(owner, register(owner,key), optionsFor(key), L[key .. "Tip"])
        end
    else
        Settings.CreateCheckbox(owner, register(owner,key), L[key .. "Tip"])
    end
end

function ns.RegisterOptions()
    if category or not ns.db or InCombatLockdown() then return end
    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterProxySetting
            and Settings.CreateCheckbox and Settings.RegisterAddOnCategory) then return end
    category = Settings.RegisterVerticalLayoutCategory(addonName)
    for index, section in ipairs(sections) do
        local owner = category
        if index > 1 and Settings.RegisterVerticalLayoutSubcategory then
            owner = Settings.RegisterVerticalLayoutSubcategory(category,L[section[1]]) or category
        end
        for i=2,#section do control(owner,section[i]) end
    end
    Settings.RegisterAddOnCategory(category)
end


function ns.Command(input)
    local cmd,arg=input:lower():match("^%s*(%S*)%s*(.-)%s*$")
    if ns.ReviewCommand(cmd,arg) then return end
    if cmd=="item" or cmd=="consumable" then return ns.SupplyCommand(arg) end
    if cmd=="forget" then
        if InCombatLockdown() then return ns.Say(L.COMBAT) end
        if arg~="confirm" then return ns.Say(L.clearHint) end
        ns.db.learnedCD,ns.db.learnedSeal={},{}
        ns.SettingsChanged()
        return ns.Say(L.resetLearned)
    end
    if ns.GuideCommand(cmd,arg) then return end
    if cmd=="auto" or cmd=="automatic" then
        if arg=="" or arg=="status" then return ns.Say(ns.AutoStatus()) end
        if arg~="on" and arg~="off" then return ns.Say(L.autoHelp) end
        ns.SetOption("automatic",arg=="on")
        return ns.Say(ns.db.automatic and L.autoOn or L.autoOff)
    end
    if cmd=="cadence" or cmd=="playbook" then return ns.CadenceCommand(cmd,arg) end
    if cmd=="clocks" or cmd=="watch" or cmd=="pace" or cmd=="pathfinder" or cmd=="field" or
        cmd=="audit" or cmd=="studio" or cmd=="cockpit" and arg=="" then return ns.StudioCommand(cmd,arg) end
    if cmd=="workshop" or cmd=="optimize" or cmd=="rotations" or cmd=="monte" then
        if InCombatLockdown() then return ns.Say(L.COMBAT) end
        if ns.WorkshopCommand then ns.WorkshopCommand(arg=="" and cmd or cmd.." "..arg) end
        return ns.RefreshPanel()
    end
    if cmd=="danger" then return ns.DangerCommand(arg) end
    if cmd=="trials" then return ns.Trials() end
    if cmd=="xp" then ns.SampleXP() return ns.Say(ns.XPText()) end
    if cmd=="momentum" then return ns.Say(ns.MomentumText()) end
    if cmd=="scores" then return ns.Say(ns.ScoreText()) end
    if cmd=="dashboard" then return ns.OpenPanel("insights") end
    if cmd=="start" then
        if InCombatLockdown() then return ns.Say(L.COMBAT) end
        if arg~="" and arg~="balanced" and arg~="speed" and arg~="sustain" and arg~="aoe" then
            return ns.Say(L.startHelp)
        end
        commit({mode="level",strategy=arg~="" and arg or "balanced",automatic=false})
        return ns.Say(ns.Status())
    end
    if cmd=="hud" and (arg=="momentum" or arg=="single") then
        return ns.SetOption("momentumHUD",arg=="momentum")
    end
    if cmd=="supplies" and arg=="" then
        local message=ns.SuppliesText()
        return ns.Say(message)
    end
    if cmd=="drink" then
        if arg=="" then return ns.Say(L.drinkHelp) end
        if InCombatLockdown() then return ns.Say(L.COMBAT) end
        local id=arg=="off" and 0 or ns.Id(arg)
        if not id then return ns.Say(L.drinkHelp) end
        ns.db.drinkItem,ns.warnedDrink=id,nil
        local message=ns.SuppliesText()
        return ns.Say(message)
    end
    if cmd=="weapon" or cmd=="training" or cmd=="talents" then
        if InCombatLockdown() then return ns.Say(L.COMBAT) end
        return ns.CompanionReport(cmd,input:match("^%s*%S+%s*(.-)%s*$"))
    end
    if cmd=="strategy" and arg=="" then return ns.Say(ns.db.automatic and ns.AutoStatus() or L[ns.db.strategy]) end
    if cmd=="balanced" or cmd=="speed" or cmd=="sustain" or cmd=="aoe" then
        return ns.SetOption("strategy",cmd)
    end
    if cmd=="style" and arg=="minimal" then arg="clean" end
    if cmd=="style" and arg=="contrast" then arg="high" end
    if cmd=="targets" and arg=="auto" then arg="0" end
    if cmd=="seal" then
        arg=({wisdom="wisdomSeal",light="lightSeal",fury="furySeal",justice="justiceSeal"})[arg] or arg
    end
    if cmd=="" or cmd=="panel" or cmd=="ui" then return ns.OpenPanel(arg) end
    if cmd=="on" or cmd=="off" then return ns.SetOption("enabled",cmd=="on") end
    if cmd=="level" or cmd=="boss" or cmd=="pack" or cmd=="resume" then
        return ns.SetOption("mode",cmd=="resume" and "level" or cmd)
    end
    if cmd=="hold" then
        if arg=="" then ns.hold=not ns.hold
        elseif arg=="on" or arg=="off" then ns.hold=arg=="on"
        else return ns.Say(L.invalid) end
        ns.Say(ns.hold and L.holding or L.released)
        return ns.SettingsChanged()
    end
    if cmd=="why" or cmd=="explain" or cmd=="status" or cmd=="restrictions" or cmd=="check"
        or cmd=="insights" or cmd=="recap" or cmd=="session" or cmd=="coachme" or cmd=="timing" then
        return ns.Report(cmd)
    end
    if cmd=="profile" then
        ns.ProfileCommand(arg)
        if not InCombatLockdown() then ns.RefreshPanel() end
        return
    end
    if cmd=="minimap" and InCombatLockdown() then return ns.Say(L.COMBAT) end
    if cmd=="minimap" then return ns.MinimapCommand(arg) end
    if cmd=="options" then
        if InCombatLockdown() then return ns.Say(L.COMBAT) end
        ns.RegisterOptions()
        if category and Settings.OpenToCategory then return Settings.OpenToCategory(category:GetID()) end
        return ns.OpenPanel()
    end
    if cmd=="reset" or cmd=="center" then
        if InCombatLockdown() then return ns.Say(L.COMBAT) end
        local values={x=defaults.x,y=defaults.y,swingX=0,swingY=0,reminderX=0,reminderY=0,procX=0,procY=0}
        if cmd=="reset" then values.size,values.scale=defaults.size,defaults.scale end
        return commit(values)
    end
    if cmd=="replay" then return ns.ReplayCommand(arg) end
    if cmd=="scrub" then return ns.Scrub(arg) end
    if cmd=="unlock" or cmd=="lock" or cmd=="preview" then
        if InCombatLockdown() then return ns.Say(L.COMBAT) end
        if cmd=="preview" then ns.PreviewNext() end
        return ns.SetOption("unlocked",cmd~="lock")
    end
    for key in pairs(defaults) do if cmd==key:lower() then cmd=key break end end
    if defaults[cmd]~=nil then
        if arg=="" then return ns.Say(cmd.."   "..tostring(ns.db[cmd])) end
        if ns.ranges[cmd] then return ns.SetOption(cmd,tonumber(arg)) end
        if choices[cmd] then return ns.SetOption(cmd,arg) end
        if arg=="on" or arg=="off" then return ns.SetOption(cmd,arg=="on") end
    end
    for _,line in ipairs(L.help) do ns.Say(line) end
    ns.Say("After combat   /tpal review [fight]  ·  echoes  ·  study  ·  capture on/off  ·  export [fight]")
end

BINDING_NAME_TEMPOPALADIN_BOSS=L.boss
BINDING_NAME_TEMPOPALADIN_PACK=L.pack
BINDING_NAME_TEMPOPALADIN_LEVEL=L.level
BINDING_NAME_TEMPOPALADIN_HOLD=L.hold
function TempoPaladin_ToggleHold()
    if ns.db then ns.Command("hold") end
end
function TempoPaladin_SelectPreset(mode)
    if ns.db then ns.SetOption("mode",mode) end
end

function ns.InitSettings()
    -- Existing characters and profiles keep their manual choices until opted in.
    local db=type(TempoPaladinDB)=="table" and TempoPaladinDB or {automatic=true,blessing="auto"}
    for k,v in pairs(defaults) do if not ns.ValidOption(k,db[k]) then db[k]=v end end
    -- Revision 2 kept character data and profiles flat. Add missing keys only.
    -- Persist new fields on old snapshots without changing explicitly saved false values.
    if type(db.tempoSchema)~="number" or db.tempoSchema<162 then
        if type(db.profiles)=="table" and db.profiles~=db then
            for _,profile in pairs(db.profiles) do
                if type(profile)=="table" and profile~=db then
                    for k,v in pairs(additions) do if profile[k]==nil then profile[k]=v end end
                end
            end
        end
        db.tempoSchema=162
    end
    -- Diagnostic consent belongs to this character, outside profiles.
    if db.tempoSchema<170 then
        db.captureReview=false
        db.tempoSchema=170
    elseif type(db.captureReview)~="boolean" then db.captureReview=false
    end
    for _,k in ipairs({"learnedCD","learnedSeal"}) do
        local safe={}
        if type(db[k])=="table" then
            for id,v in pairs(db[k]) do
                if type(id)=="string" and type(v)=="number" and v>0 and v<=7200 then safe[id]=v end
            end
        end
        db[k]=safe
    end
    db.unlocked=false
    if type(db.profiles)~="table" or db.profiles==db then db.profiles={} end
    ns.db,TempoPaladinDB=db,db
    local drink=type(db.drinkItem)=="number" and ns.Id(tostring(db.drinkItem))
    db.drinkItem=drink or 0
    ns.SupplyInit()
    ns.NormalizeDanger()
    ns.InitCadence()
    SLASH_TEMPOPALADIN1="/tpal"
    SLASH_TEMPOPALADIN2="/tempopaladin"
    SlashCmdList.TEMPOPALADIN=ns.Command
end
