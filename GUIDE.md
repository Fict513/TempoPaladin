# TempoPaladin 16.1.0 · Revision 2

**WoW Forever · Paladin leveling from 1 to 60 · Interface 16001**

[📦 Download 16.1.0 r2](https://github.com/Fict513/TempoPaladin/releases/download/v16.1.0-r2/TempoPaladin-16.1.0-r2-WoW-Forever.zip) · [Illustrated setup](README.md) · [First pull](#first-pull) · [Talent plans](#talent-plans-and-gear) · [Group tools](#group-tools) · [Leveling decisions](#leveling-decisions) · [Original 16.1.0](https://github.com/Fict513/TempoPaladin/releases/tag/v16.1.0)

TempoPaladin shows the next action to consider. You choose the target and press every ability yourself. The controls are in English. Your client supplies the spell names and icons.

## ⚡ Start Auto leveling

1. Close WoW. Move your previous TempoPaladin folder outside AddOns and keep it as a backup. Extract the ZIP into `_forever_\Interface\AddOns`. Check for a single `TempoPaladin\TempoPaladin.toc` inside AddOns.
2. Enable TempoPaladin at character selection and log in on a Paladin. Use `/tpal check` and look for **16.1.0 loaded · r2**. Existing 16.1.0 characters keep their Auto setting. New characters start with Auto enabled. Use `/tpal auto on` after upgrading from before 16.1 or loading an older profile if you want automatic fight detection.
3. Target a hostile NPC. Try `/tpal auto` to see the current plan or `/tpal why` to learn why a spell is showing. Click **Auto leveling** in `/tpal` to toggle it.

![Simulated Overview panel with Auto leveling selected](pictures/overview.png)

*Offline panel preview with example spell art. The game supplies your spell icons.*

| What happens | What Auto does |
| --- | --- |
| You pull a regular enemy | Starts with Balanced. An elite can still get a longer opener. A confirmed boss or world boss switches to Boss advice. |
| More enemies join | Looks for two confirmed attackers with a shield or three otherwise. For detection, show enemy nameplates and use `/tpal targets auto`. |
| Mana or health drops | Switches to Sustain at 35% mana or 55% projected health by default. During that pull, the corresponding recovery thresholds are 50% and 70%. Higher reserve and heal settings raise the thresholds. Turning self-care off disables the health trigger. |
| You change weapons | Rechecks the weapon when choosing or refreshing a damage seal. A confirmed slow two-hander favors Command. Your current damage seal stays in use until refresh. |
| You follow a Light or Wisdom prompt | After at least four seconds, Auto can suggest a return to a damage seal on the same pull once you recover. A utility seal you chose independently stays yours to manage. |
| You gain a level | Shows one short trainer reminder with up to three new spells or upgrades when available. It waits for combat to finish. Use `/tpal training` for the full checklist. |

**Take control.** Use `/tpal auto off` to return to your saved fight type and strategy. Picking a fight type or strategy yourself also turns Auto off. A numeric target count overrides detection until you use `/tpal targets auto`. Your seal preference, survival settings, Hold and mana floor still apply.

**Check the pull.** Auto skips detected pack advice if threat, range or crowd control is unclear on nearby tracked enemies. It cannot see every enemy or recognize every control effect. Check before using an area attack. A manually specified pack is your call.

## Talent plans and gear

Between fights, open **Overview → Guides** or type `/tpal guides`. The **Guides** tab sets your **combat role**. **Talents**, **Gear** and **Bags** share a separate **build goal**. For example, `/tpal plan tank` lets you plan a Protection build while you keep fighting as Retribution.

<img src="pictures/guides.png" alt="Guides with Auto role, spell keys, rank checks and trainer prices" width="720">

| Goal | Type in chat | Leveling path | Level 60 |
| --- | --- | --- | --- |
| Retribution | `/tpal plan ret` | Melee and seals | 15/5/31 |
| Shockadin | `/tpal plan shock` | Level as Retribution, then review a respec at 60 | 23/0/28 |
| Protection | `/tpal plan tank` | Shield and threat | 0/35/16 |

**Talents** starts at level 10. Read the highlighted row for your level. A rank such as **1 / 2** means the first of two points in that talent. Use **Previous** and **Next** to browse, **My level** to return and **Level 60** for the complete build in Holy / Protection / Retribution order. Check prerequisites in your own tree. The guide follows a suggested sequence even if you spent points differently.

<img src="pictures/plan.png" alt="Level 20 highlighted on the Retribution talent plan" width="720">

**Gear** lists suggested pre-raid items by slot. Try `/tpal gear ret`, `/tpal gear shock` or `/tpal gear tank`. Click a name for its source. Hover to inspect the item or Shift-click to insert a link in an open chat box when available. **Alternates** changes the rows with a second option. A green **Equipped** label means a matching item ID was found. Verify actual stats and availability in game.

<img src="pictures/gear.png" alt="Gear list with item names and sources, page controls and alternate choices" width="720">

**Bags** opens with `/tpal raidcheck` or `/tpal bags`. Green labels indicate a detected effect, numbers show quantities in your bags and **?** indicates missing data. Use **Refresh** after restocking. Type `/tpal reagents` to check Symbols of Kings and Divinity. Use `/tpal reagents off` to silence login and vendor reminders.

### At a trainer

1. Start with `/tpal training` for the upgrade checklist. Level-up reminders can include a suggested talent point and a class quest reminder. Turn these hints off with `/tpal levelTips off`.
2. Visit a Paladin trainer. Use `/tpal trainer` to review saved prices for relevant upgrades the trainer showed you. Prices can be incomplete or out of date. Check the purchase price in game.
3. After learning a rank, use `/tpal ranks` to check readable direct spell slots. Macros are skipped for this check. Replace any outdated ranks yourself and keep intentional downranks. Use `/tpal rankAlerts off` to silence alerts.
4. Leave `/tpal keyHints on` to see a key on the HUD when a standard action bar has a readable binding for the exact suggested rank. A macro must resolve to that spell. Custom bars or hidden information can leave the key blank.

### Combat role and spell settings

- `/tpal role auto` looks for Holy Shield with an equipped shield, then Holy Shock, then falls back to Retribution. Use `/tpal role ret`, `/tpal role shock` or `/tpal role tank` to set it yourself. Type `/tpal role` to see both role and build goal. The separate `/tpal auto on` switch adapts to each fight.
- Shockadin favors Righteousness with automatic seals and Echo swaps off. Protection can prompt Holy Shield and check Righteous Fury. Other situational cues include Holy Shock, Crusader Strike when Holy Strike is unknown and Holy Wrath against appropriate packs. See `/tpal why` for the current reason.
- `/tpal blessing auto` adapts your personal blessing to your role. You can choose `might`, `wisdom`, `kings` or `off` instead. `/tpal renew off` disables the two-minute refresh reminder. Additional aura choices include `/tpal aura sanctity`, `/tpal aura concentration` and `/tpal aura resistance` for fire resistance.
- `/tpal echo on` enables optional Echo swaps. Use `/tpal echoAt 3` to set the threshold from one to three stacks. After a matching swap and swing, a return cue requires readable confirmation that the previous stacks cleared.
- `/tpal ground on` allows a single-target Consecration suggestion in melee. The initial threshold is `/tpal groundMana 70` and your reserve still applies. It starts off. Check for nearby enemies and crowd control before casting.

## Group tools

Use `/tpal party` outside combat. **Group dispels** and **Taunt hints** start off. **Preview dispels** or `/tpal raidtest` shows sample indicators. Repeat the command to close the preview.

<img src="pictures/party.png" alt="Group page with dispels, threat, PallyPower, off-tank, taunt and blessing controls" width="720">

| Command | What to look for |
| --- | --- |
| `/tpal groupCues on` | **P** in green means poison, **D** in amber means disease, **M** in blue means magic with Cleanse learned. In a party, **\*** means you and 1–4 identify other members. In a raid, numbers follow roster positions 1–40. You target and cast. |
| `/tpal buffs` | Check party members or your raid subgroup for readable missing blessings. |
| `/tpal followPP on` | When grouped with PallyPower loaded, defer automatic aura and blessing choices to it. This local check does not exchange assignments. Use `/tpal followPP off` for personal reminders. |
| `/tpal threat auto` | Show readable target threat for Protection in a group, including your party or raid subgroup. Choose `on` for other roles or `off` to hide the threat line. |
| `/tpal taunt on` | Requires explicit `/tpal role tank`. Automatic seal choices can prepare Fury. A taunt hint requires a confirmed loss of aggro. Check who should tank before judging Fury or using Swift Judgement. |
| `/tpal offtank on` | Suppress taunt hints and avoid Judgement when you do not have confirmed aggro in a group. |

Hidden auras and unavailable threat data can leave indicators blank. Check your unit frames. The addon does not cast, select targets, buy spells, spend talent points, equip items or edit action bars.

## Cadence for solo leveling

Type `/tpal cadence shadow` to compare your manual choices while the normal icon stays in place. Use `/tpal cadence` between pulls to inspect the comparison. Select **Live advice** only if you want Cadence to change the recommended opener. Auto leveling leaves your Cadence setting alone. Pulls that change strategy or fight type are excluded from comparisons.

![Cadence controls in a simulated session](pictures/cadence.png)

| Command | What it does |
| --- | --- |
| `/tpal cadence off` | Keep the regular recommendation. Recording is a separate setting. |
| `/tpal playbook off` | Stop collecting personal comparisons and turn off personal advice. `/tpal playbook clear confirm` deletes saved comparisons only. |
| `/tpal goal adaptive` | Favor less health loss under pressure, otherwise use repeat-pull pace or single-kill time. |
| `/tpal goal velocity` | Compare XP per hour on equal rewards or use a labeled kill-and-return time estimate. XP near a kill can include other rewards. |
| `/tpal goal assassin` | Compare measured damage from your own unambiguous damage meter session, when available. |
| `/tpal goal survivor` | Compare net health lost, using return time to break close ties. The gap can include travel. |
| `/tpal pathfinder westfall` | Start a named route. Use `/tpal field quest` or `/tpal field grind`, then `/tpal pace`. |
| `/tpal cockpit` | Classic respects the previous preview settings. Minimal hides forecasts and warnings. Advanced shows up to four affordable, conditional actions if there is room. |
| `/tpal watch` | Review the most recent readable priority cast and the available stun window. Check stun immunity yourself. |
| `/tpal clocks` | Check swing, mana, seal and response timing. `/tpal clocks model 5 3 2 300` sets trial miss, dodge and parry percentages and a 300 ms response budget. `/tpal clocks reset` restores defaults. |
| `/tpal audit` | Compare estimated and actual kill time on solo pulls. Positive bias means an overly long estimate. |

The playbook is on by default. It saves up to 4,096 qualifying observations per character, with a 30-day age limit. Each comparison uses up to 96 recent observations with matching enemy, levels, gear context, prices, seal and combat conditions. No character name or GUID is saved. Live advice can suggest Holy Strike ahead of Judgement only with both actions usable, sufficient mana for both above the reserve, at least 12 matched outcomes per choice, a consistent lead and three completed shadow checks for the same metric. You may never meet these conditions on a short route. Neither the recording switch nor permission for live advice changes when you load a profile.

### Compare plans between fights

Try `/tpal rotations level` or `/tpal optimize dungeon`. The three scenarios use 30 seconds against one enemy, 45 seconds against three, or 90 seconds against a boss. The leveling model uses up to 12 comparable solo enemies if available. Otherwise it uses a practice target. `/tpal workshop hp 500` sets health per enemy and `/tpal workshop hp auto` restores automatic selection.

Use `/tpal weapon ID` to compare an item and retain up to three eligible weapons for the session. `/tpal workshop weapon 20 3.6 2h` adds a sample two-hander at 20 DPS and 3.6 seconds per swing. Use `/tpal monte 64` for paired trials or `/tpal monte 1000` for a larger set. Combat or `/tpal monte stop` cancels the run. `/tpal workshop clear` clears the worksheet.

The model uses learned attacks, base weapon and seal estimates, full starting mana and readable prices. Incoming damage, armor and gear effects are excluded. Survivor ranks remaining mana in simulations. A suggested Sacred Arbiter point is hypothetical. Check talent access and weapon proficiency before making a change. The addon never changes equipment or talents.

## Momentum for leveling

| Command | What it does |
| --- | --- |
| `/tpal start` | Switches off Auto and selects Balanced Leveling. Add `speed`, `sustain` or `aoe` to choose a manual strategy. |
| `/tpal dashboard` | Opens Insights with leveling, XP, trial, cue score and drink reports. |
| `/tpal momentum` | Separates confirmed solo outdoor kill time from time until the next comparable pull. |
| `/tpal trials` | Compares observed time, nominal mana and complete pull cycles on the last comparable enemy type. Each strategy needs three eligible kills to appear. |
| `/tpal xp` | Shows XP observed this session. Hourly pace appears after one minute and includes quests, travel and breaks. |
| `/tpal hud momentum` | Enables up to two dim, conditional follow-ups while the main cue remains bright. Use `/tpal hud single` to turn off Momentum and `/tpal nextAction off` to hide an enabled legacy preview. |
| `/tpal scores` | Reviews matched attack cues, how often a matched cue included a preview and how often the next observed cue agreed. |
| `/tpal danger SPELLID` | Lets a marked interruptible cast trigger Hammer of Justice when your stun setting is enabled. Add `off` after the ID to remove it. |
| `/tpal drink ITEMID` | Selects a drink to track. `/tpal supplies` checks the bag count and `/tpal supplies on` enables a reminder when the known count reaches zero. |

After three confirmed kills of a comparable enemy with quick returns, Balanced or Sustain can briefly advise saving mana near the end of the next fight. The cue requires near-term swing timing confirmed by consecutive swing events, a readable target health trend and a ready attack that would spend into the additional reserve. Check the main cue again after the swing. `/tpal levelMomentum off` disables this decision. The ordinary reserve and self-care settings still apply.

In packs, a readable Polymorph, Sap, Blind or Gouge on a nearby hostile can suppress offensive area suggestions. The check depends on visible nameplates and readable auras. Check your surroundings before using AoE.

Route windows and fight replays last for this session. The personal playbook described above is saved separately. Gear, ranks, group changes, restrictions and target swaps during a fight can interrupt the sample. Compare similar routes and gear when testing a strategy.

## First pull

1. Use `/tpal check` to compare learned ranks and icon IDs with the spellbook.
2. Open `/tpal` or left-click the gold hammer. Use `/tpal unlock` to drag the preview, then `/tpal lock`. Combat locks the HUD automatically. Right-click the hammer for quick settings or Shift-click to toggle the HUD.
3. Target a living hostile NPC. Prepare an aura, blessing and seal as prompted. Start auto-attacking. A dim seal means **keep swinging**. Refresh or swap only when the heading says so. Select yourself for a self-heal or dispel when needed.
4. Try `/tpal why` for the current decision and `/tpal timing` for target life, health loss, enemies, reserves and timers. A dash or question mark means a value is unavailable. Use `/tpal restrictions` if the HUD goes blank.

## Strategy and fight type

<img src="pictures/strategy.png" alt="Strategy page with Targets set to Auto and Auto leveling on" width="720">

In manual mode, strategy controls how freely to spend mana. Fight type controls which kind of pull to plan for. Changing one keeps the other.

| Strategy | Best starting point | What changes |
| --- | --- | --- |
| `/tpal balanced` | Solo questing | Protects about one learned heal and adapts to remaining target life. |
| `/tpal speed` | Easy enemies with little downtime | Spends closer to the end of the fight, keeps a smaller adaptive reserve and skips automatic Light and Wisdom suggestions. |
| `/tpal sustain` | Long sessions between drinks | Protects more healing mana, suggests Wisdom earlier and can pause damage spending near the end of the estimated regeneration window. |
| `/tpal aoe` | Shield pulls | Enables nearby enemy detection, considers packs at two confirmed enemies and favors Fury, Holy Shield and area damage when appropriate. |

- **Leveling** uses health trends and elite classification. **Boss** plans a long fight. **Pack** assumes three enemies. Select them with `/tpal level`, `/tpal boss` and `/tpal pack`.
- `/tpal targets 1` forces single-target decisions. Values 2–10 specify a pack. Use `/tpal targets auto` to return to your fight type. `/tpal autoPack on` enables detection during Leveling for other strategies.
- Detection counts only readable, engaged, hostile NPC nameplates in Holy Strike range with confirmed player threat. It can miss enemies. Verify the pull before using area damage. A shield must be confirmed before Holy Shield is suggested.
- `/tpal hold` toggles a temporary pause on area abilities, Exorcism, automatic support swaps, echo swaps and major defenses. It resets on reload. Optional shortcuts for Leveling, Boss, Pack and Hold are in WoW's keybinding menu.

## Reading the HUD

The gold bar tracks the current seal. The blue bar shows mana and the white line marks the spending floor. A thin cyan line across the icon counts down the nearest readable tracked combat cooldown. The corner counter shows readable echo stacks. A timer under the name can show a cast, Forbearance, mana recovery, Crusader or seal expiry.

| Command | Effect |
| --- | --- |
| `/tpal swingTimer on` | Adds a gold progress bar after a main-hand swing. |
| `/tpal nextAction on` | Adds a small conditional follow-up when both spells are currently ready and affordable together. Check the main icon again after acting. |
| `/tpal style minimal`, `/tpal style ornate`, `/tpal style high` | Chooses a plain, decorative or high-contrast frame. |
| `/tpal echoMeter off`, `/tpal reserveMarker off`, `/tpal cooldowns off` | Hides individual indicators. |
| `/tpal reset`, `/tpal minimap reset` | Restores HUD placement, size and scale or resets the hammer. |

## Leveling decisions

**Training and equipment.** Use `/tpal training` for missing spells, rank upgrades and the next trainer visit. Use `/tpal talents` for detected abilities and advice for your current level. Use `/tpal weapon` with a weapon link or item ID to compare base DPS and estimated damage per swing. A weapon's stats and effects still matter. For example, a 20 DPS weapon at 3.6 seconds averages 72 damage per swing. A 22 DPS weapon at 2 seconds averages 44. Compare both numbers, along with stats and any shield you would give up.

**Fight length.** The estimate needs two readable health drops over at least 0.75 seconds. Healing, a change of target, hidden data or four seconds without further damage clears it. On a short pull the addon may recommend finishing with auto-attacks. On a long pull it can prepare Crusader, suggest Judgement, then switch to a damage seal. A visible Crusader debuff suppresses another opener. Sacred Arbiter can prompt Holy Strike near expiry. Disable this plan with `/tpal opener off`.

**Seals.** The `/tpal seal auto` preference lets the addon recommend damage and recovery seals. With Auto leveling enabled, it favors learned Command for a confirmed two-hander at 3.4 seconds or slower. It leaves utility Judgements to you. Judging Fury can taunt. Use `/tpal seal manual` to manage changes, or specify `righteous`, `command`, `light`, `wisdom` or `fury`. With Unsealed Wrath, try `/tpal echo on` for swaps at the configured threshold, initially three stacks. The swap suggestion is off by default.

**Mana.** A 10% minimum applies to optional damage by default. A readable healing cost can raise the reserve. Use `/tpal adaptiveMana off` for a fixed minimum or `/tpal reserve 0` to turn it off. A missing cost leaves only the current mana percentage to compare. A positive reserve blocks optional spending when mana is hidden. Survival and seal upkeep can still take priority. The five-second window starts after a successful spell with a known positive cost. A low-mana reminder can appear for up to 12 seconds after combat. Use `/tpal rest off` to hide it.

**Survival.** At 35% health or when recent losses project that low, expect an appropriate heal while standing still. Flash is favored under pressure. A stable large deficit can favor Holy Light. Outside combat, a cheaper learned rank may be suggested when its base minimum covers the deficit. Check the rank label. Use `/tpal economy off` to disable lower ranks. Critical health can prompt an immunity when Forbearance is confirmed absent, or Lay on Hands as a last resort. Adjust `/tpal healAt 45` or turn off self-care with `/tpal survival off`.

**Dispel and stun.** Purify and Cleanse require a matching readable harmful effect on you. Use `/tpal dispel off` to hide those prompts. Hammer of Justice defaults to interruptible heals. `/tpal stun smart` adds other interruptible casts while you are losing health quickly. Choose `all` or `off` for all interruptible casts or none. Check whether the enemy can be stunned.

## Review a fight

- `/tpal insights` shows seal uptime and how much eligible time was readable, lowest mana, successful casts, estimated spending, confirmed kills and seconds per kill. Only a readable kill credited to your character counts. Time per kill divides encounter time by credited kills. A missing spell cost suppresses the spending estimate.
- Early refreshes count a same-seal recast more than a second before the configured refresh window. Missed Judgements count uninterrupted prompts lasting at least two seconds without a successful Judgement. Base healing per mana uses the listed minimum of recognized healing ranks. It cannot measure actual healing, overhealing or DPS.
- `/tpal session` lists the latest ten fights and summarizes credited kills across up to 100 fights. `/tpal coachme` looks for patterns after three comparable fights with at least five eligible seconds and 80% readable seal coverage. Changing strategies or fight types mid-pull excludes that fight from coaching.
- `/tpal panel replay` shows up to eight decisions per fight. Use **Older** and **Newer** or type `/tpal scrub 2 1` for the first retained cue of the previous fight. Try `/tpal why` and `/tpal replay off`. Combat ends replay. History clears on reload.
- `/tpal profile save solo` and `/tpal profile load solo` manage per-character preferences. Older profiles use defaults for new features. Enabled state, lock state, minimap and panel location stay with the character. `/tpal options` opens native Settings.

## Live checklist and rollback

The installable ZIP passed static checks and all 20 offline Lua suites, including 2,880 Auto leveling decisions across levels 1–60. Verify the highlighted talent, trainer prices, spell keys, dispel preview, learned ranks and item tooltips, an ordinary pull, an elite and a safe pack in the client. Check timers, movement, an interrupted heal, controller navigation and saved preferences after reload. Live performance and DPS remain unmeasured.

Disable TempoPaladin in the addon list to stop using it. To revert, close WoW and move the current TempoPaladin folder outside AddOns before extracting the [original 16.1.0 archive](https://github.com/Fict513/TempoPaladin/releases/download/v16.1.0/TempoPaladin-16.1.0-WoW-Forever.zip). Back up the character's `SavedVariables\TempoPaladin.lua` to preserve preferences.


## Credits

Talent, gear and consumable data adapted from **ForeverRet 1.2.0** by Sebastian under the [MIT license](TempoPaladin/ForeverRet-LICENSE.txt). The notice is included in the addon ZIP.
