# TempoPaladin 16.0.0 · Cadence

**WoW Forever · Paladin leveling from 1 to 60 · Interface 16001**

[Illustrated setup](README.md) · [Download the ZIP](https://github.com/Fict513/TempoPaladin/releases/download/v16.0.0/TempoPaladin-16.0.0-WoW-Forever.zip)

TempoPaladin shows the next action to consider. You choose the target and press every ability yourself. The controls are in English. Your client supplies the spell names and icons.

## Cadence for solo leveling

Start with `/tpal start balanced`, then type `/tpal cadence shadow` to compare your manual choices while the normal icon stays in place. Use `/tpal cadence` between pulls to inspect the comparison. Select **Live advice** only if you want Cadence to change the recommended opener. You can keep using the ordinary rotation at every level.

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
| `/tpal start` | Selects Balanced Leveling. Add `speed`, `sustain` or `aoe` to choose a strategy. |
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

1. Close WoW. If upgrading, keep a backup of your existing TempoPaladin folder outside AddOns. Extract the new ZIP into `_forever_\Interface\AddOns`. Check that the file is at `AddOns\TempoPaladin\TempoPaladin.toc`. TempoRogue can stay in place.
2. Enable the addon and log in on a Paladin. Use `/tpal check` to compare learned ranks and icon IDs with the spellbook. Then try `/tpal training`.
3. Open `/tpal` or left-click the gold hammer. Start with **Balanced** and **Leveling**. Use `/tpal unlock` to drag the preview, then `/tpal lock`. Combat locks the HUD automatically. Right-click the hammer for quick settings or Shift-click to toggle the HUD.
4. Target a living hostile NPC. Prepare an aura, blessing and seal as prompted. Start auto-attacking. A dim seal means **keep swinging**. Refresh or swap only when the heading says so. Select yourself for a self-heal or dispel when needed.
5. Try `/tpal why` for the current decision and `/tpal timing` for target life, health loss, enemies, reserves and timers. A dash or question mark means a value is unavailable. Use `/tpal restrictions` if the HUD goes blank.

## Strategy and fight type

Strategy controls how freely to spend mana. Fight type controls which kind of pull to plan for. Changing one keeps the other.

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

**Training and equipment.** Use `/tpal training` for missing spells, rank upgrades and the next trainer visit. Use `/tpal talents` for detected abilities and advice for your current level. Use `/tpal weapon` with a weapon link or item ID to compare base DPS and estimated damage per swing. A weapon's stats and effects still matter. A slow two-hander can hit harder per swing even when its DPS is lower. Check proficiency, shield loss, procs and enchants before equipping a weapon.

**Fight length.** The estimate needs two readable health drops over at least 0.75 seconds. Healing, a change of target, hidden data or four seconds without further damage clears it. On a short pull the addon may recommend finishing with auto-attacks. On a long pull it can prepare Crusader, suggest Judgement, then switch to a damage seal. A visible Crusader debuff suppresses another opener. Sacred Arbiter can prompt Holy Strike near expiry. Disable this plan with `/tpal opener off`.

**Seals.** Auto keeps your current damage seal. On a fresh choice it favors learned Command with a slow weapon around 3.4 seconds or more unless a one-hander is confirmed. It can suggest Light or Wisdom for recovery. Auto respects active utility seals and leaves their Judgements to you. Judging Fury can taunt. Use `/tpal seal manual` to manage changes, or specify `righteous`, `command`, `light`, `wisdom` or `fury`. With Unsealed Wrath, try `/tpal echo on` for swaps at three readable stacks. The swap suggestion is off by default.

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

The ZIP passed offline simulations and static checks. Verify learned ranks and item tooltips, an ordinary pull, an elite and a safe pack in the client. Check timers, movement, an interrupted heal, controller navigation and saved preferences after reload. Live performance and DPS remain unmeasured.

Disable TempoPaladin in the addon list to stop using it. To revert, close WoW and move the current TempoPaladin folder outside AddOns before extracting the [previous public release](https://github.com/Fict513/TempoPaladin/releases/tag/v2.0.0). Back up the character's `SavedVariables\TempoPaladin.lua` to preserve preferences.
