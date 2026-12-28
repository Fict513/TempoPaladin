local addonName,ns=...
local events=CreateFrame("Frame")
local started,queued,refresh,outside=false,false,true,false
local judged,clock,wake
local buffers,index={{},{}},1
local pending={}
local bookEvents={
    PLAYER_ENTERING_WORLD=true,PLAYER_LEVEL_UP=true,SPELLS_CHANGED=true,
    PLAYER_TALENT_UPDATE=true,PLAYER_SPECIALIZATION_CHANGED=true,
    PLAYER_EQUIPMENT_CHANGED=true,TRAIT_CONFIG_UPDATED=true,
}
local common={
    "PLAYER_TARGET_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_LEAVING_WORLD",
    "PLAYER_MOUNT_DISPLAY_CHANGED","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST",
    "PLAYER_STARTED_MOVING","PLAYER_STOPPED_MOVING","PLAYER_SWING_RANGE_UPDATE",
    "SPELL_UPDATE_COOLDOWN","SPELL_UPDATE_USABLE","SPELL_RANGE_CHECK_UPDATE","SPELL_DATA_LOAD_RESULT",
    "ADDON_RESTRICTION_STATE_CHANGED","UI_SCALE_CHANGED",
    "PLAYER_SWING","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PARTY_KILL","ITEM_DATA_LOAD_RESULT",
    "PLAYER_XP_UPDATE","GROUP_ROSTER_UPDATE","BAG_UPDATE_DELAYED","UNIT_AURA","UNIT_THREAT_SITUATION_UPDATE",
    "TRAINER_SHOW","TRAINER_UPDATE","MERCHANT_SHOW","ACTIONBAR_SLOT_CHANGED","UPDATE_BINDINGS","UPDATE_MACROS",
    "ACTIONBAR_PAGE_CHANGED","UNIT_THREAT_LIST_UPDATE",
}
local player={"UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER",
    "UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED_QUIET","UNIT_ATTACK_SPEED"}
local both={
    "UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_FLAGS",
    "UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_INTERRUPTIBLE",
    "UNIT_SPELLCAST_NOT_INTERRUPTIBLE","UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_CHANNEL_UPDATE",
}
local update
local function queue()
    if queued or not started then return end
    queued=true
    C_Timer.After(0,update)
end

-- Only the nearest known transition is scheduled. Re-read all conditions
-- when it arrives. A timer never promotes an ability by itself.
local function schedule(at)
    if wake==at then return end
    if clock then clock:Cancel() clock=nil end
    wake=at
    if not at then return end
    clock=C_Timer.NewTimer(math.max(.01,at-GetTime()+.01),function()
        clock,wake=nil,nil
        queue()
    end)
end

local function hide()
    ns.PartyReset()
    ns.last,ns.key,ns.reason=nil,nil,"HIDDEN"
    ns.Hide()
    schedule(nil)
end

update=function()
    queued=false
    if outside then return hide() end
    if refresh then
        refresh=false
        ns.InvalidateBuffs()
        ns.RefreshBook()
        ns.MarkBars(true)
        ns.PartyReset()
        if not InCombatLockdown() then ns.CompanionRefresh() end
        ns.RefreshControls()
    end
    if ns.db.enabled and not InCombatLockdown() then ns.ScanBars() end
    ns.TrainingHint()
    if not ns.db.enabled then return hide() end
    if ns.db.unlocked and not InCombatLockdown() then return ns.Preview() end
    if ns.replayStep and not InCombatLockdown() then return end
    local now=GetTime()
    local s=ns.Snapshot(judged,ns.hold,buffers[index])
    index=3-index
    local nextAt
    local function consider(t)
        if t and t>now and (not nextAt or t<nextAt) then nextAt=t end
    end
    -- Allow a successful spell's aura and cooldown events to catch up.
    for k,at in pairs(pending) do
        if now<at then
            s.ready[k]=nil
            if k=="judge" then s.cool.judge=false end
            if k=="righteous" or k=="command" or k=="crusader" or k:match("Seal$") then
                if s.active~=k then s.ready.judge=nil end
            end
            consider(at)
        else pending[k]=nil end
    end
    s.retryMark=judged and now>=judged+8
    ns.SupplySnapshot(s,consider)
    ns.AssessCast(s)
    local key,reason=ns.Choose(s)
    key,reason=ns.LevelingChoice(s,key,reason)
    local base,baseReason=key,reason
    key,reason=ns.CadenceChoice(s,key,reason)
    if reason=="NEXT_PULL" then ns.CountRecoveryHold(s.swingEnd) end
    s.nextKey,s.laterKey,s.thirdKey,s.fourthKey=ns.ForecastQueue(s,key,reason)
    ns.last,ns.key,ns.reason=s,key,reason
    ns.Observe(s,key,reason,now)
    ns.ReviewObserve(s,key,reason,base,baseReason)
    ns.PartyDisplay(s)
    ns.Render(s,key,reason)
    if s.expires then consider(s.expires-ns.db.refresh) consider(s.expires) end
    consider(s.castEnd)
    consider(s.sealCheck)
    consider(s.packCheckAt)
    consider(s.threatEnd)
    consider(s.blessingRefresh) consider(s.restoreUntil)
    consider(s.procEnd)
    consider(s.echoReturnEnd) consider(s.echoEnd) consider(s.estimatedSealEnd)
    consider(s.responseAt) consider(s.quiet) consider(s.recheck)
    consider(s.personalEnd)
    consider(s.markEnd) consider(s.forbearanceEnd) consider(s.holyShieldEnd)
    if s.arbiter and s.markEnd then consider(s.markEnd-3) end
    consider(s.targetTrendEnd) consider(s.playerTrendEnd) consider(s.cdEnd)
    if reason=="NEXT_PULL" then consider(s.swingEnd) end
    if s.regenAt then consider(s.regenAt-1.5) consider(s.regenAt) end
    if s.restEnd then consider(s.restEnd) end
    if judged and s.mark==false then consider(judged+8) end
    schedule(nextAt)
end

function ns.SettingsChanged()
    if not started then return end
    ns.ResetAutomatic("settings")
    ns.replayStep,ns.replayFight=nil,nil
    ns.BreakPulls()
    if ns.GroupChanged then ns.GroupChanged() end
    ns.SupplyDirty()
    if not InCombatLockdown() then ns.MarkBars() end
    ns.EndTarget()
    hide()
    ns.InvalidateBuffs()
    if ns.book then ns.WatchRange(ns.db.enabled) end
    if not ns.db.enabled then
        ns.CancelFight() ns.ResetTracking("off")
        if ns.CancelWorkshop then ns.CancelWorkshop() end
        ns.MeterReset()
    end
    ns.SampleXP()
    ns.Layout()
    ns.RefreshControls()
    queue()
end

local function start()
    if started then return end
    if not ns.db then
        if not ns.IsPaladin() then events:UnregisterEvent("ADDON_LOADED") return end
        ns.InitSettings()
    end
    ns.CreateDisplay()
    ns.InitMinimap()
    started=true
    if ns.GroupStart then ns.GroupStart(queue) end
    for event in pairs(bookEvents) do events:RegisterEvent(event) end
    for _,e in ipairs(common) do events:RegisterEvent(e) end
    for _,e in ipairs(player) do events:RegisterUnitEvent(e,"player") end
    for _,e in ipairs(both) do events:RegisterUnitEvent(e,"player","target") end
    events:RegisterUnitEvent("UNIT_COMBAT","target")
    ns.RegisterOptions()
    if not ns.db.welcomed and not InCombatLockdown() then
        ns.Say(ns.L.welcome)
        ns.db.welcomed=true
    end
    queue()
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,unit,second,third)
    if event=="ADDON_LOADED" then
        if unit==addonName then
            local paladin=ns.IsPaladin()
            if paladin==false then self:UnregisterEvent("ADDON_LOADED") return end
            if paladin then ns.InitSettings() end
            if IsLoggedIn() then start() else self:RegisterEvent("PLAYER_LOGIN") end
        elseif started and (unit=="Bartender4" or unit=="Dominos" or unit=="ElvUI") then
            ns.MarkBars()
            queue()
        elseif started and (unit=="Blizzard_Settings_Shared" or unit=="Blizzard_Settings") then
            ns.RegisterOptions()
        end
        return
    end
    if event=="PLAYER_LOGIN" then self:UnregisterEvent(event) return start() end
    if event=="BAG_UPDATE_DELAYED" or event=="PLAYER_ENTERING_WORLD" or event=="GROUP_ROSTER_UPDATE"
        or event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_EQUIPMENT_CHANGED" or event=="ADDON_RESTRICTION_STATE_CHANGED"
        or event=="UNIT_AURA" and ns.Readable(unit) and unit=="player" then ns.SupplyDirty() end
    if event=="GROUP_ROSTER_UPDATE" then ns.PartyReset() ns.InvalidateBuffs() end
    if event=="TRAINER_SHOW" or event=="TRAINER_UPDATE" then return ns.ScanTrainer() end
    if event=="MERCHANT_SHOW" then return ns.ReagentCheck(event) end
    if event=="ACTIONBAR_SLOT_CHANGED" or event=="UPDATE_BINDINGS" or event=="UPDATE_MACROS" or event=="ACTIONBAR_PAGE_CHANGED" then
        ns.MarkBars()
        if ns.db.enabled then queue() end
        return
    end
    if event=="UNIT_COMBAT" then
        if ns.db.enabled and ns.Readable(unit) and unit=="target" and ns.Disruption(second) then queue() end
        return
    end
    if event=="PLAYER_XP_UPDATE" or event=="PLAYER_LEVEL_UP" or event=="PLAYER_ENTERING_WORLD" then
        if event=="PLAYER_LEVEL_UP" then ns.QueueTraining(unit) end
        if event~="PLAYER_XP_UPDATE" or ns.Readable(unit) and unit=="player" then ns.SampleXP() end
        if event=="PLAYER_XP_UPDATE" then return end
    end
    if event=="BAG_UPDATE_DELAYED" then
        if not InCombatLockdown() and ns.panel and (ns.panel.page=="bags" or ns.panel.page=="provision") and ns.panel:IsShown() then ns.RefreshPanel() end
        if ns.db.enabled and ns.db.supplyScope~="off" and not InCombatLockdown() then queue() end
        return ns.CheckSupplies()
    end
    if event=="PLAYER_TARGET_CHANGED" then ns.PullTargetChanged() ns.ReviewReset("target") end
    if event=="ADDON_RESTRICTION_STATE_CHANGED" then ns.ReviewReset("unknown") end
    if event=="PLAYER_DEAD" then ns.ReviewReset("reset") end
    if event=="ADDON_RESTRICTION_STATE_CHANGED" or event=="PLAYER_LEAVING_WORLD" then ns.MeterReset() end
    if event=="PLAYER_DEAD" or event=="PLAYER_ENTERING_WORLD"
        or event=="PLAYER_LEAVING_WORLD" or event=="ADDON_RESTRICTION_STATE_CHANGED"
        or event=="GROUP_ROSTER_UPDATE" then ns.BreakPulls() end
    if bookEvents[event] and event~="PLAYER_ENTERING_WORLD" then ns.ResetTrials() end
    if event=="ITEM_DATA_LOAD_RESULT" then
        if not ns.Number(unit) or InCombatLockdown() then return end
        if ns.db.supplyScope~="off" and ns.db.enabled then ns.SupplyDirty() queue() end
        if not ns.CompanionItemPending(unit) then return end
        refresh=true
    elseif event=="PLAYER_SWING" then
        if not ns.db.enabled then return end
        ns.TrackSwing(unit,second)
    elseif event=="NAME_PLATE_UNIT_ADDED" or event=="NAME_PLATE_UNIT_REMOVED" then
        if not ns.Plate(event,unit) or not (ns.db.automatic or ns.db.autoPack or ns.db.strategy=="aoe" or
            ns.db.mode=="pack" or ns.db.targets>1 or ns.db.ground) then return end
    elseif event=="UNIT_THREAT_SITUATION_UPDATE" or event=="UNIT_THREAT_LIST_UPDATE" then
        if not InCombatLockdown() or not ns.Readable(unit) or type(unit)~="string" then return end
        if unit~="player" and unit~="target" and not ns.TracksPlate(unit) and
            not unit:match("^party%d+$") and not unit:match("^raid%d+$") then return end
    elseif event=="PARTY_KILL" then
        ns.RecordKill(unit,second)
        return
    elseif event=="PLAYER_EQUIPMENT_CHANGED" then
        ns.ResetAutomatic()
        ns.loadout={}
    end
    if event=="UNIT_ATTACK_SPEED" or event=="PLAYER_EQUIPMENT_CHANGED"
        or event=="PLAYER_SWING_RANGE_UPDATE" then ns.ClearSwing() ns.ClockReset(event) end
    if event=="PLAYER_LEAVING_WORLD" then
        if ns.CancelWorkshop then ns.CancelWorkshop() end
        outside=true
        ns.ResetTracking(event)
        ns.CloseControls()
        ns.CancelFight()
        ns.WatchRange(false)
        return hide()
    end
    if event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_DEAD" or event=="PLAYER_ENTERING_WORLD"
        or event=="ADDON_RESTRICTION_STATE_CHANGED" or event=="PLAYER_REGEN_ENABLED" then
        judged=nil
        ns.EndTarget()
        if event~="PLAYER_TARGET_CHANGED" then pending={} end
        ns.ResetTracking(event)
        ns.replayStep,ns.replayFight=nil,nil
        ns.InvalidateBuffs()
        hide()
    end
    if event=="PLAYER_ENTERING_WORLD" then
        outside=false
        ns.ReagentCheck(event)
        ns.MeterReset()
        ns.CheckSupplies()
    elseif event=="PLAYER_REGEN_DISABLED" then
        if ns.CancelWorkshop then ns.CancelWorkshop() end
        ns.ResetTracking(event)
        ns.CloseControls()
        ns.InvalidateBuffs()
        ns.replayStep,ns.replayFight=nil,nil
        ns.db.unlocked=false
        ns.Layout()
        hide()
        if ns.db.enabled then ns.StartFight() ns.StartPull(GetTime()) end
    elseif event=="PLAYER_REGEN_ENABLED" then
        ns.FinishFight()
        ns.CheckSupplies()
        ns.CompanionRefresh()
        ns.RegisterOptions()
        ns.InvalidateBuffs()
    elseif event=="UI_SCALE_CHANGED" then
        ns.Layout()
        if not InCombatLockdown() then ns.InitMinimap() ns.RefreshControls() end
    elseif event=="UNIT_AURA" then
        if not ns.Readable(unit) then return end
        if unit=="player" and not InCombatLockdown() and ns.panel and ns.panel:IsShown()
            and (ns.panel.page=="bags" or ns.panel.page=="provision") then ns.RefreshPanel() end
        local group=ns.GroupDirty(unit)
        if unit=="player" or unit=="target" then ns.InvalidateBuffs(unit)
        elseif not group and (not ns.last or not (ns.last.pack or ns.last.areaBlocked or ns.db.ground) or not ns.TracksPlate(unit)) then return end
    elseif event=="SPELL_DATA_LOAD_RESULT" then
        if not ns.SpellLoaded(unit,second) then return end
        refresh=true
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
        if not ns.Readable(unit) or unit~="player" or not ns.book then return end
        if not ns.db.enabled then return end
        if not ns.Number(third) then ns.ReviewCast(nil) ns.AutoSealCast(nil) ns.PullCast(nil) ns.Success(nil,nil,nil) return end
        local key=ns.book.keys[third]
        ns.ReviewCast(key)
        ns.AutoSealCast(key)
        ns.PullCast(key)
        local amount=ns.SpellCost(third)
        ns.ManaSpent(amount)
        ns.Success(key,third,amount)
        if key then
            pending[key]=GetTime()+.35
            if key=="judge" and ns.last and ns.last.valid and ns.last.active=="crusader" then judged=GetTime() end
            ns.InvalidateBuffs()
        end
    end
    if bookEvents[event] then refresh=true end
    if refresh or ns.db.enabled then queue() end
end)
