-- English fallback for 16.2 controls. Use stable setting IDs in the save data.
local _,ns=...
local L=ns.L
local labels={
    unlock="Unlock HUD",options="All settings",shortReagents="Reagents",tuning="Tuning",tuningTitle="Combat settings",twisting="Echo & seals",alerts="Warnings",crew="Group tools",
    txLayout="HUD layout",provisions="Supplies",provision="Supply check",timingSetup="Timing",
    justiceSeal="Justice",fast="Fast",mana="Mana saving",raid="In a raid",group="In a group",always="Always",
    twistMode="Twist mode",tankMana="Tank mana",shockMana="Shock mana",retShock="Holy Shock in Ret",
    nativeEcho="Native Echo",echoVisual="Echo cues",echoSound="Echo sound",aggroSound="Aggro sound",
    defensiveSound="Defense sound",defensiveAlert="Defense alerts",aggroAlert="Aggro alerts",
    defensiveReady="Ready alert",defensiveAt="Defense",handsAt="Emergency",swingScale="Swing",procScale="Procs",
    reminderScale="Reminders",swingX="Swing X",swingY="Swing Y",procX="Procs X",procY="Procs Y",
    reminderX="Reminders X",reminderY="Reminders Y",syncPP="Sync assignments",secureDispel="Dispel buttons",
    secureBless="Blessing buttons",rebless="Re-bless cue",raidAura="Raid auras",
    supplyScope="Remind me",supplyLead="Renew at",barAddons="Extra action bars",
    supplyMissing="Missing",supplySoon="Renew",supplyOk="Active",supplyNone="No stock",supplyUnknown="Unknown",
    supplyAlert="%s  ·  %s",supplyPage="Check buffs",customItem="Custom",supplyUsage="Use /tpal item add ID, /tpal item remove ID or /tpal item list. You can also paste an item link.",
    customAdded="Tracking item #%d.",customRemoved="Removed item #%d.",customFull="Up to 24 extra items per character.",
    customEmpty="No extra items.",supplyNote="Use /tpal item add ID or /tpal item remove ID. Check unknown effects yourself.",
    suppliesHint="Outside combat. Green means active, gold means due and ? means unknown.",
    resetLearning="Clear learned times",resetLearned="Cleared learned cooldowns and seal times.",
    tuningHelp="Use Unlock HUD to move each bar. Lock HUD when finished.",
    warningHelp="Sounds start off. Use the visual alerts to check the thresholds.",
    crewHelp="Opt in to sync or click buttons. Each spell requires your click.",
    twistHelp="Fast returns after a release. Mana saving builds stacks on each side.",
    provisionHelp="Check your build under Bags. Use /tpal item add ID for extras.",
    timeHelp="Auto leveling keeps its mana floor. Your reserve still applies.",
    clearHint="Use /tpal forget confirm to clear learned timing only.",
}
local tips={
    twistMode="Fast returns after the release swing. Mana saving builds stacks on both seals.",
    justiceSeal="Use Seal of Justice when you know it.",fast="Return after releasing stacks.",mana="Build up again before swapping back.",
    tankMana="Minimum mana for single-target Consecration as Protection.",shockMana="Minimum mana for Shockadin Consecration.",
    retShock="Include learned Holy Shock when playing Retribution.",nativeEcho="Use the client’s own aura widgets when available.",
    echoVisual="Show release, hit and return cues.",echoSound="Play a sound when a release is due.",
    aggroSound="Play a warning sound after losing aggro.",defensiveSound="Play a warning sound for defensive cues.",
    defensiveAlert="Show defensive warnings independently of the primary recommendation.",aggroAlert="Show a warning when you lose aggro.",
    defensiveReady="Show defensive readiness when health is unavailable.",defensiveAt="Health percentage for a defensive warning.",
    handsAt="Health percentage for an emergency warning.",swingScale="Scale the swing bar.",procScale="Scale the proc display.",
    reminderScale="Scale reminders.",syncPP="Request and receive PallyPower assignments from your group. Local PallyPower takes priority.",
    secureDispel="Enable unit buttons for manual Purify or Cleanse. Configure out of combat.",
    secureBless="Enable group blessing buttons. Configure out of combat.",rebless="Remind me to restore a blessing after temporary protection.",
    raidAura="Consider group auras and Fire Resistance in Molten Core and Onyxia’s Lair.",
    supplyScope="Show the next confirmed missing or expiring supply outside combat.",
    supplyLead="Minutes before an effect expires to suggest renewal.",barAddons="Check readable Bartender4, Dominos and ElvUI bindings outside combat.",
    raid="In a raid group.",group="In a party or raid group.",always="Outside combat, including solo.",
}
for k,v in pairs(labels) do L[k]=L[k] or v end
for k,v in pairs(tips) do L[k.."Tip"]=L[k.."Tip"] or v end
L.keyHintsTip="Show the key for the exact spell rank, including readable macro bindings."
L.echoTip="Use Echo swaps at the selected threshold. Hold and manual seals suspend swaps."
L.help[#L.help+1]="/tpal tuning   ·   /tpal provision   ·   /tpal item list   ·   /tpal forget confirm"

