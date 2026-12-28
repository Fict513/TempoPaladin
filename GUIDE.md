# TempoPaladin 17.0.0

**WoW Forever · Paladin levels 1–60 · Interface 16001**

[Download 17.0.0](https://github.com/Fict513/TempoPaladin/releases/download/v17.0.0/TempoPaladin-17.0.0-WoW-Forever.zip) · [Installation and rollback](docs/INSTALL.md) · [First pull](#first-pull) · [Fight review](#fight-review) · [Forecasts](#rotation-and-forecasts) · [Seal twisting](#seal-twisting) · [Group tools](#group-tools) · [Supply check](#supply-check) · [HUD](#reading-the-hud)

TempoPaladin shows the next action to consider. You choose the target and press every ability yourself. The controls are in English. Your client supplies the spell names and icons.

**About the illustrations.** These illustrations use the actual panel layout and gilded textures in a local simulator. Fonts, icons, names, inventory and timing are examples. In-game testing remains open. Before upgrading, back up the previous addon folder and each character’s saved variables with WoW closed.

## Fight review

After a pull, type `/tpal review` or select **Replay → Fight review**. Fight 1 is the most recent. Open `/tpal review 2` for the previous pull. Use the upper arrows to switch fights and the lower arrows to move between changes. Entering combat closes the panel. Classic remains the default HUD.

<img src="pictures/replay.png" alt="The existing Replay panel with its new Fight review button" width="720">

### Read the timeline

Start with the highlighted change. **Prompt** shows the large icon, **First forecast** shows its first conditional follow-up and **Manual cast** shows a successful player spell event. A different spell is recorded without judging the player's choice. The first forecast can be blank when preview is off, while a twist is pending or when no follow-up is safe to show.

<img src="pictures/timeline.png" alt="A simulated Judgement cue and the mana calculation for a lost Consecration forecast" width="720">

At **+3.8 seconds** in this Advanced example, Consecration disappeared from the forecast. The player had 170 mana. Spending 120 would leave 50, which is 40 short of the 90 reserved for healing. It would take **210 mana** to fit that spell by itself while preserving the reserve. If the forecast would fit by itself but fail after the prompt, the line subtracts both costs. A spell that fits the budget can still be unavailable because of range, control effects, cooldowns or movement.

The reason describes a condition the addon could observe at the time. If several things changed, the panel shows one. The arrows let you check the neighboring prompts. A target switch, unavailable value, Hold, an emergency or a missing cast is labeled separately. The timeline keeps the last 24 changes and 12 Echo attempts for each of 20 completed fights. Reloading clears these details. The older eight-icon replay stays available for up to 100 fights in the same session.

### Inspect a twist

Use `/tpal echoes` or `/tpal echoes 2`. Read down from the requested seal pair to the swap cast, aura confirmation, main-hand swing, cleared old stack and return cast. A dash means that step was unobserved. A manual return is listed even when the preceding wait ended without release evidence.

<img src="pictures/attempt.png" alt="Echo event times and a simulated observed release" width="720">

| Result | How to interpret it |
|---|---|
| Release observed | The new seal was visible. A qualifying swing and old-stack clearance were close together, before expiry and timeout. Either event may arrive first. This cannot establish damage. |
| Avoidance observed | The target reported an avoidance. The event may belong to another attacker. |
| Stacks expired | The old stack reached its observed expiry before release could be established. |
| Timeout | The wait ended. A return prompt by itself cannot confirm release. |
| Attempt reset | The observation ended, for example on a target change. |
| Reading unavailable | Hidden data, a short swing or ambiguous ordering prevented a conclusion. This counts as neither a release nor a miss. |
| No swap observed | A prompt appeared without an observed matching seal cast. |

### Compare Fast and Mana saving

Use `/tpal study` or **Compare**. Enable `/tpal playbook on` and `/tpal echo on` with the required ability, seals and suitable gear. Do a series of like solo leveling pulls with `/tpal twistMode fast`, then another with `/tpal twistMode mana`. Aim for at least **four kills in a row per mode**. The next comparable pull finishes the preceding cycle. Return within 30 seconds and keep the route, role, gear, level, target family, settings, reserve, seal pair and reward the same.

<img src="pictures/study.png" alt="Matched session results for two sets of simulated pulls" width="720">

The view needs three complete cycles in each mode. It uses the most recent eligible group, drawn from up to 96 qualifying kills this session. Each pull must have a confirmed release. A mode label records the setting during the pull. It cannot prove that the player followed every later return cue.

Compare time, recovery and resources together. Recovery includes travel. Health loss is the net drop in percentage points. Mana spent sums readable spell costs. XP per hour uses total comparable XP divided by the summed fight and recovery time in hours. An isolated reward of equal size must be observed near each kill. Multiple gains in a single XP update can still be indistinguishable. Mismatched or sparse groups show **Insufficient evidence**. These figures never switch modes. The numbers in this illustration are synthetic.

### Capture a reproducible decision

1. Before the pull, use `/tpal capture on` or press **Capture off** in the Export tab. This per-character preference starts off and stays separate from profiles.
2. Finish the pull. Use `/tpal export` or `/tpal export 3` to pick a fight. Choose **Select for copy**, then **Ctrl+C**. Save the one-line text in a plain text file if you need it. Nothing is sent automatically.
3. Use `/tpal capture off` to discard every local sample. Reloading clears samples too. Copies you saved outside WoW remain yours to manage.

<img src="pictures/capture.png" alt="Local capture controls showing the beginning of a simulated fixture" width="720">

Only changed, eligible combat decisions are sampled, at most four per second. The last eight samples per fight survive for up to five completed fights. The 16 KiB format excludes names, GUIDs, chat, guild, realm, account, exact locations, absolute clock times and free-form text. Treat any file you copy as your own data.

From the extracted **source** root, run `lua5.1 tools/replay17.lua docs/evidence/fixture.txt` or substitute your own file. The tool runs the rotation and leveling chooser offline and checks the recorded result. It preserves a Cadence override as a separate flag. It cannot retrain the playbook or reconstruct a complete fight from sampled decisions.

## Start Auto leveling

1. Close WoW. Move your previous TempoPaladin folder outside AddOns and keep it as a backup. Extract the ZIP into `_forever_\Interface\AddOns`. Check for a single `TempoPaladin\TempoPaladin.toc` inside AddOns.
2. Enable TempoPaladin at character selection and log in on a Paladin. Use `/tpal check` and look for **TempoPaladin 17.0.0 loaded**. Existing characters keep their Auto setting. New characters start with Auto enabled. Use `/tpal auto on` after upgrading from before 16.1 or loading an older profile if you want automatic fight detection.
3. Target a hostile NPC. Try `/tpal auto` to see the current plan or `/tpal why` to learn why a spell is showing. Click **Auto leveling** in `/tpal` to toggle it.

<img src="pictures/overview.png" alt="Simulated Overview panel with Auto leveling selected" width="720">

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
4. Leave `/tpal keyHints on` to see a key on the HUD when a standard action bar has a readable binding for the exact suggested rank. A macro must resolve to that spell. Enable **Extra action bars** in Tuning to check readable Bartender4, Dominos and ElvUI buttons outside combat. Custom layouts, intentional downranks and hidden information can leave the key blank.

### Combat role and spell settings

- `/tpal role auto` looks for Holy Shield with an equipped shield, then Holy Shock, then falls back to Retribution. Use `/tpal role ret`, `/tpal role shock` or `/tpal role tank` to set it yourself. Type `/tpal role` to see both role and build goal. The separate `/tpal auto on` switch adapts to each fight.
- Shockadin favors Righteousness with automatic seals and Echo swaps off. Protection can prompt Holy Shield and check Righteous Fury. Other situational cues include Holy Shock, Crusader Strike when Holy Strike is unknown and Holy Wrath against appropriate packs. See `/tpal why` for the current reason.
- `/tpal blessing auto` adapts your personal blessing to your role. You can choose `might`, `wisdom`, `kings` or `off` instead. `/tpal renew off` disables the two-minute refresh reminder. Additional aura choices include `/tpal aura sanctity`, `/tpal aura concentration` and `/tpal aura resistance` for fire resistance.
## Rotation and forecasts

Open **Guides → Tuning → Rotation** or type `/tpal tuning rotation`. Select **Advanced** on the HUD layout control, or use `/tpal cockpit advanced`. Classic keeps its optional preview. Minimal hides the extended forecast.

<img src="pictures/rotation.png" alt="Rotation page with separate role thresholds and the Advanced cockpit" width="720">

Read the large icon first. The smaller icons describe up to four possible follow-ups over the next six seconds. For example, if Judgement has one second left and Holy Strike is ready, you can see Holy Strike followed by Judgement. Recheck the large icon after each action. Cooldowns, movement, target changes, a shorter expected fight or a healing reserve can shorten or clear the line.

| Role | What to expect on a single enemy |
|---|---|
| Retribution | With an active damage seal, Judgement and eligible Hammer of Wrath take priority over filler. Disable **Holy Shock in Ret** to exclude it. |
| Protection | A shield enables Holy Shield checks. An explicit tank can prepare Fury. In a group, check the target and tank assignment before taunting. |
| Shockadin | With the seal up, Judgement comes first. An affordable, enabled Consecration can precede Hammer of Wrath and Holy Strike. |

**Solo Consecration** starts off. Use `/tpal ground on` to allow it in melee. The initial minimums are 70% for Ret, 20% for Tank and 20% for Shock. Adjust them with `/tpal groundMana 70`, `/tpal tankMana 20` or `/tpal shockMana 20`. Auto role during ordinary Auto leveling keeps the higher leveling minimum. Your reserve still applies. Confirm the area is safe before casting.

**Judgement timing.** Judgement can fit before the global cooldown ends. The next global action still waits for the original clock. A forecast must clear both your response allowance and the seal refresh window. Use `/tpal scores` to compare eligible casts, including Holy Shock and single-target Consecration. Passive icons, interrupted casts and unreadable events provide no score.

**Learning.** The addon remembers readable cooldown and seal durations per character. A forecast can use past durations when a timer is missing. A hidden value stays unknown. Use `/tpal check` to see the counts and `/tpal forget confirm` outside combat to clear these timings. New observations can immediately teach them again.

## Seal twisting

Open `/tpal tuning twist`. With Unsealed Wrath learned, enable **Echo swaps**, **Echo cues** and the swing bar. Set one to three stacks, initially three. Leave swaps off to keep the usual seal behavior.

<img src="pictures/twist.png" alt="Echo settings with mode, stack threshold, native meter and alerts" width="720">

| Cue | Your next step |
|---|---|
| **UNLEASH** | Check the suggested second seal and available mana. Swap manually when ready. |
| **HIT** | Keep swinging. The previous stacks have yet to show a confirmed release. Judgement waits even if its cooldown is over. |
| **RETURN** | In Fast mode, return to the original seal after the release or the bounded wait. A timeout cannot prove a hit. |

**Fast** returns after one release. **Mana saving** stays on the second seal to build a fresh set before reversing the pair. Switch with `/tpal twistMode fast` or `/tpal twistMode mana`.

Choose a primary seal with `/tpal seal command`, `righteous`, `wisdom`, `light` or `justice`. Command and Righteousness pair with each other. The three utility seals use learned Righteousness or Command as the partner. Fury and Protection rotations stay out of this sequence. Use `/tpal seal manual` to manage your seals or `/tpal hold` to temporarily suspend swap cues. Swapping targets resets the pending sequence.

A main-hand swing and readable consumption of the old stacks confirm the release. A miss, dodge or parry can extend the wait within a fixed limit. The red section of the swing bar marks observed latency. The wait allows up to another 250 ms for delayed data. Use the bar as an estimate.

## Group tools

Use `/tpal party` outside combat. **Group dispels** and **Taunt hints** start off. **Preview dispels** or `/tpal raidtest` shows sample indicators. Repeat the command to close the preview.

<img src="pictures/party.png" alt="Group page with dispels, threat, PallyPower, off-tank, taunt and blessing controls" width="720">

| Command | What to look for |
| --- | --- |
| `/tpal groupCues on` | **P** in green means poison, **D** in amber means disease, **M** in blue means magic with Cleanse learned. In a party, **\*** means you and 1–4 identify other members. In a raid, numbers follow roster positions 1–40. A **+** means more than one readable effect. Use your usual controls or enable the optional dispel grid. |
| `/tpal buffs` | Check available assignments and readable missing blessings across your party or raid. |
| `/tpal followPP on` | When grouped with PallyPower loaded, defer automatic aura and blessing choices to it. The separate **Sync assignments** switch controls requests when local PallyPower is absent. Use `/tpal followPP off` for personal reminders. |
| `/tpal threat auto` | Show readable target threat for Protection in a group, including your party or raid subgroup. Choose `on` for other roles or `off` to hide the threat line. |
| `/tpal taunt on` | Requires explicit `/tpal role tank`. Automatic seal choices can prepare Fury. A taunt hint requires a confirmed loss of aggro. Check who should tank before judging Fury or using Swift Judgement. |
| `/tpal offtank on` | Suppress taunt hints and avoid Judgement when you do not have confirmed aggro in a group. |

Hidden auras and unavailable threat data can leave indicators blank. Check your unit frames. Every spell requires your input. The addon leaves targets, purchases, talents, equipment, movement and action bars under your control.

### Assignments and clicks

<img src="pictures/group.png" alt="Group tools, including optional sync and two separate secure button switches" width="720">

1. Open `/tpal tuning group` between pulls. With **PallyPower** enabled, the addon defers automatic choices to local PallyPower. An active ForeverPower API can supply class blessings. Use `/tpal blessing auto` and `/tpal aura auto` for assignment-aware personal cues.
2. **Sync assignments** starts off. Without local PallyPower, opting in lets TempoPaladin request assignments from the current group using the PallyPower addon channel. It sends a short request outside combat and listens for group assignments. Use `/tpal buffs` to review them. Verify unusual assignments with your group.
3. In Molten Core and Onyxia’s Lair, **Raid auras** checks for Fire Resistance when you know it. It respects readable coverage and explicit assignments. Shadow and Frost assignments appear as text. After Freedom, Protection or Sacrifice ends, **Re-bless cue** reminds you if your regular blessing is confirmed missing.
4. **Dispel buttons** and **Blessing buttons** are separate and start off. Choose either outside combat. Hover to verify the name, roster slot and spell. Left-click once to request that spell on the indicated unit. A roster number can refer to a different player after a group change. Check the tooltip each time.
5. Dispels keep their preconfigured unit slots in combat. Blessing buttons hide in combat. If a client restriction prevents setup, use the passive indicators and your regular spell keys. Never rely on an empty grid to rule out an effect.

## Supply check

Open **Bags → Check buffs** or `/tpal provision`. The build selection controls the default list. Shockadin shares the damage list. A number is the quantity of the selected item in your bags. **Active**, **Renew** and **Missing** describe the effect. **Unknown** or **?** means that a reading was unavailable.

<img src="pictures/provision.png" alt="Supply check with item names, stock, renewal window and reminder scope" width="720">

- Cycle **Remind me** through Off, In a raid, In a group or Always. The reminder is outside combat only and shows the first known missing or expiring effect for an item in stock. The initial renewal window is five minutes. Choose 0–30 with **Renew at**.
- To track an extra item, type `/tpal item add ` and paste its item link or numeric ID. If the use spell differs from the aura, enter `/tpal item add ITEM_ID AURA_SPELL_ID` with both numbers. Verify that the effect in game matches your selection.
- Use `/tpal item list` to see up to 24 custom items and `/tpal item remove ITEM_ID` to remove one. The list stays with this character across profile changes. Click a row for its ID. You use the item yourself.
- The generic food and weapon checks can only confirm the tracked food effect or a main-hand enchant. Verify the specific meal or oil in game.

## Cadence for solo leveling

Type `/tpal cadence shadow` to compare your manual choices while the normal icon stays in place. Use `/tpal cadence` between pulls to inspect the comparison. Select **Live advice** only if you want Cadence to change the recommended opener. Auto leveling leaves your Cadence setting alone. Pulls that change strategy or fight type are excluded from comparisons. Fast and Mana saving pulls use separate histories when Echo is learned and enabled. Changing an enabled twist threshold or Consecration plan can also start a new comparison.

<img src="pictures/cadence.png" alt="Cadence controls in a simulated session" width="720">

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

The model uses learned attacks, base weapon and seal estimates, full starting mana and readable prices. The worksheet takes a snapshot of your learned Judgement, Holy Strike, Consecration, Hammer of Wrath and damage seal timings. Use the model seconds line in chat to check the main assumptions. Incoming damage, armor and gear effects are excluded. Survivor ranks remaining mana in simulations. A suggested Sacred Arbiter point is hypothetical. Check talent access and weapon proficiency before making a change. The addon never changes equipment or talents.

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

The gold bar tracks the current seal. The blue bar shows mana and the white line marks the spending floor. A thin cyan line across the icon counts down the nearest readable tracked combat cooldown. The Echo row shows stacks. Minimal mode and replay use a corner count. A timer under the name can show a cast, Forbearance, mana recovery, Crusader or seal expiry.

| Command | Effect |
| --- | --- |
| `/tpal swingTimer on` | Adds a gold progress bar after a main-hand swing. |
| `/tpal nextAction on` | In Classic, adds a small conditional preview using current readiness. Select Advanced for timed projections. Check the main icon again after acting. |
| `/tpal style minimal`, `/tpal style ornate`, `/tpal style high` | Chooses a plain, decorative or high-contrast frame. |
| `/tpal echoMeter off`, `/tpal reserveMarker off`, `/tpal cooldowns off` | Hides individual indicators. |
| `/tpal reset`, `/tpal minimap reset` | Restores HUD placement, size and scale or resets the hammer. |

### Move displays and set warnings

<img src="pictures/layout.png" alt="HUD layout with independent scales and the unlock button" width="720">

Open `/tpal tuning layout` outside combat and click **Unlock HUD**. Drag the main icon, swing and Echo display, reminders and effects using their own handles. Click **Lock HUD** when finished. The three small displays keep offsets from the main icon and have separate 75–150% scales. Use `/tpal center` to recenter the group and clear offsets. Select **All settings** for the standard client controls.

Crusader, Destiny, Vengeance, Holy Shield and Redoubt can appear together. Look for seconds remaining and count or charges where the client supplies them. **Native Echo** requests client-rendered slots for both rows. If setup is unavailable, the fallback uses readable effects only. `/tpal check` reports which rows are using native display. Missing icons can reflect restrictions.

<img src="pictures/alerts.png" alt="Warnings page with independent visual, sound and health options" width="720">

Use `/tpal tuning alerts` to adjust the warning and emergency thresholds, initially 35% and 15%. These cues are separate from the primary healing threshold. **Ready alert** can show an available defense when health is hidden. It does not estimate your health. A tank who loses confirmed aggro can see a short warning. Sounds for Echo, defenses and aggro loss each start off. Set Echo sound on the Echo & seals page.

## Leveling decisions

**Training and equipment.** Use `/tpal training` for missing spells, rank upgrades and the next trainer visit. Use `/tpal talents` for detected abilities and advice for your current level. Use `/tpal weapon` with a weapon link or item ID to compare base DPS and estimated damage per swing. A weapon's stats and effects still matter. For example, a 20 DPS weapon at 3.6 seconds averages 72 damage per swing. A 22 DPS weapon at 2 seconds averages 44. Compare both numbers, along with stats and any shield you would give up.

**Fight length.** The estimate needs two readable health drops over at least 0.75 seconds. Healing, a change of target, hidden data or four seconds without further damage clears it. On a short pull the addon may recommend finishing with auto-attacks. On a long pull it can prepare Crusader, suggest Judgement, then switch to a damage seal. A visible Crusader debuff suppresses another opener. Sacred Arbiter can prompt Holy Strike near expiry. Disable this plan with `/tpal opener off`.

**Seals.** The `/tpal seal auto` preference lets the addon recommend damage and recovery seals. With Auto leveling enabled, a confirmed two-hander favors learned Command at 3.4 seconds or slower. Retribution with Unsealed Wrath lowers this threshold to 2.95 seconds. It leaves utility Judgements to you. Judging Fury can taunt. Use `/tpal seal manual` to manage changes, or specify `righteous`, `command`, `light`, `wisdom`, `justice` or `fury`. With Unsealed Wrath, try `/tpal echo on` for swaps at the configured threshold, initially three stacks. The swap suggestion is off by default.

**Mana.** A 10% minimum applies to optional damage by default. A readable healing cost can raise the reserve. Use `/tpal adaptiveMana off` for a fixed minimum or `/tpal reserve 0` to turn it off. A missing cost leaves only the current mana percentage to compare. A positive reserve blocks optional spending when mana is hidden. Survival and seal upkeep can still take priority. The five-second window starts after a successful spell with a known positive cost. A low-mana reminder can appear for up to 12 seconds after combat. Use `/tpal rest off` to hide it.

**Survival.** At 35% health or when recent losses project that low, expect an appropriate heal while standing still. Flash is favored under pressure. A stable large deficit can favor Holy Light. Outside combat, a cheaper learned rank may be suggested when its base minimum covers the deficit. Check the rank label. Use `/tpal economy off` to disable lower ranks. Critical health can prompt an immunity when Forbearance is confirmed absent, or Lay on Hands as a last resort. Adjust `/tpal healAt 45` or turn off self-care with `/tpal survival off`.

**Dispel and stun.** Purify and Cleanse require a matching readable harmful effect on you. Use `/tpal dispel off` to hide those prompts. Hammer of Justice defaults to interruptible heals. `/tpal stun smart` adds other interruptible casts while you are losing health quickly. Choose `all` or `off` for all interruptible casts or none. Check whether the enemy can be stunned.

## Session reports and HUD replay

- `/tpal insights` shows seal uptime and how much eligible time was readable, lowest mana, successful casts, estimated spending, confirmed kills and seconds per kill. Only a readable kill credited to your character counts. Time per kill divides encounter time by credited kills. A missing spell cost suppresses the spending estimate.
- Early refreshes count a same-seal recast more than a second before the configured refresh window. Missed Judgements count uninterrupted prompts lasting at least two seconds without a successful Judgement. Base healing per mana uses the listed minimum of recognized healing ranks. It cannot measure actual healing, overhealing or DPS.
- `/tpal session` lists the latest ten fights and summarizes credited kills across up to 100 fights. `/tpal coachme` looks for patterns after three comparable fights with at least five eligible seconds and 80% readable seal coverage. Changing strategies or fight types mid-pull excludes that fight from coaching.
- `/tpal panel replay` shows up to eight decisions per fight. A recorded decision keeps its conditional follow-up icons and Echo phase. Use **Older** and **Newer** or type `/tpal scrub 2 1` for the first retained cue of the previous fight. Try `/tpal why` and `/tpal replay off`. Combat ends replay. History clears on reload.
- `/tpal profile save solo` and `/tpal profile load solo` manage per-character preferences. Older profiles use defaults for new features. Enabled state, lock state, minimap and panel location stay with the character. `/tpal options` opens native Settings.

## Live checklist and rollback

Start with `/tpal check`, `/tpal restrictions` and `/tpal raidtest`. Test an ordinary pull before attempting a pack. Verify trainer ranks, cooldowns, Echo release, the HUD layout, sound levels, native counters and saved preferences after a reload. Ask a party member before testing assignments and manual clicks. The offline tests cannot establish real combat performance or damage gains.

To stop using TempoPaladin, disable it at character selection. For a full rollback, exit the client, move the 17.0.0 folder outside AddOns, restore the complete previous addon folder and restore that character’s saved variables from the matching backup. Keep your current saves separately before restoring older ones.

## Credits

Talent, gear, consumable, assignment and timing work draws on **ForeverRet 1.2.0** by Sebastian under the [MIT license](TempoPaladin/ForeverRet-LICENSE.txt). The notice is included in the addon ZIP.
