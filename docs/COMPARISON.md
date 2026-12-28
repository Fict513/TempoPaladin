# Feature comparison

This comparison uses the packaged TempoPaladin 16.1.0 Revision 2 and the attached ForeverRet 1.2.0. The additional baseline is the [published 16.2.0-rc.1](https://github.com/Fict513/TempoPaladin/releases/tag/v16.2.0-rc.1). The final column describes the 17.0.0 release. The [test report](VALIDATION.md) separates direct Lua comparisons from source review and simulated client behavior.

**What matched.** The primary pick agreed in 32 Echo observations and 15 additional role cases. Both cooldown scenarios matched the first and next picks. The reference talent allocations, gear dictionary and default supply lists also matched. This sample cannot establish universal parity, damage gains or identical rendering.

**Why differences remain.** Explicit player choices, health and mana reserves, Hold, safe taunt conditions and accessible information govern TempoPaladin. The release retains the optional manual group buttons. It leaves ranks, gear, talents, consumable use and targeting to the player.

## Changes since the 16.2 candidate

| Area | 16.2.0-rc.1 | 17.0.0 |
|---|---|---|
| Judgement after Holy Strike | Omitted a +1.0s Judgement at 3.6s of seal life. | Allows it at 3.6s and 3.9s. Keeps the strict cutoff at 3.3s and the original clock for the next global spell. |
| Eligible score | In isolated fixtures, matching Holy Shock and single-target Consecration each gave 0/0. | Both give 1/1. A different eligible spell increments a separate count. |
| Replay | Up to eight prompts per fight with stored icons, health and phase. | Retains the old replay. Adds 24 changes and 12 Echo attempts for each of 20 recent fights. Shows a previous option, original costs and observed casts. |
| Echo | Live cues and a guard. No post-fight attempt sequence. | Separates request, swap, aura confirmation, swing, clearance and return. Tracks timeouts, avoidance, reset, expiry and unavailable readings. |
| Leveling | Cadence and Momentum compare related choices and pull recovery. | Adds paired mode summaries, net health loss, known mana costs, median times and comparable cycle XP/h. No automatic switching. |
| Diagnostics | Status, learned timing counts and current cues. | Optional plain data for an offline decision replay. No automatic transmission. Capture starts off and does not enter profiles. |
| Costs | See the original and repeated tests in the test report. | More retained history. The [benchmark](VALIDATION.md#performance) separates solo, aura-heavy, raid and long-session costs. |

The reference comparison checks the original spells and representative choices. Its diagnostic marker and rotation logs serve a different purpose from the new post-fight comparison. The new review labels, matched cycles and anonymous replay are covered by dedicated TempoPaladin tests.

## Rotation and timing

| Area | Revision 2 | ForeverRet 1.2.0 | TempoPaladin 17.0.0 |
|---|---|---|---|
| **Echo timing** | Offers Judgement during the wait for a hit if it is ready. Tracks the return after a swing and confirmed stack consumption. | Retribution excludes Judgement from its current pick while a twist is pending on the secondary seal. | Blocks current and projected Judgement throughout a matched swap, with a bounded wait and a separate return phase. The eight previously divergent samples agree. |
| **Spell queue** | Advanced mode can display up to four follow-ups. They must already be ready, affordable and plausible within the seal and target lifetime. | Projects two to four icons in total. Advances the clock, handles Judgement separately from the global cooldown and permits spells to recur after cooldown. | Advanced projects up to four follow-ups over six seconds, with a global clock, off-GCD Judgement, cooldown reuse, reserves and expiry checks. Classic keeps its opt-in preview. |
| **Cooldown history** | Uses readable spell readiness, an earliest cooldown timer and live seal expiry. | Learns spell cooldowns and seal durations, saves them and can fall back to cast times. Has a reset for learned values. | Per-character public cooldown and seal lengths, cast-based estimates for omitted timers and a timing-only reset. Estimates never assert live readiness. |
| **Seal choices** | Echo is opt-in for Command and Righteousness, with a one-to-three stack threshold. Light and Wisdom have recovery uses. Justice appears in the spell data but has no main-seal setting. | Adds a mana-saving mode that builds stacks in both directions. Can prompt swaps involving Wisdom, Light and Justice. Auto twisting follows Unsealed Wrath in Ret. | Opt-in Fast and Mana saving, Command, Righteousness, Wisdom, Light and Justice. Manual selection, Hold and tank exclusions take precedence. |
| **Echo display** | Reads available stacks, shows a count and recommends the swap and return. The swing bar displays remaining time. | Uses game-rendered aura slots, swap icons, UNLEASH and HIT cues, arcs and sound. Also has a swing estimate with missed-hit correction and a latency band. | Native slots when available, readable fallback, UNLEASH, HIT, RETURN, phase sounds, latency band and bounded recovery. Retains the gilded bar. |
| **Consecration** | Single-target use defaults off and shares one 70% mana threshold. Requires readable mana, safety and spending checks. Pack decisions are separate. | Defaults to 70% for Ret and 20% each for tank and Shockadin. Estimates mana after casts and can show a separate tracker if mana is unknown. | Single-target toggle stays off initially. Thresholds are 70/20/20 for Ret/Tank/Shock. Auto leveling preserves the higher minimum. Unreadable mana prevents this optional spend. |
| **Role and weapon rules** | Auto tank requires Holy Shield and an equipped shield. Auto leveling favors Command on a confirmed two-hander at 3.4 seconds or slower when choosing a fresh seal. | Holy Shield alone selects tank. Ret with Unsealed Wrath favors Righteousness below 2.95 seconds when known. There is a separate Holy Shock toggle for Ret. | Uses a 2.95 s Ret threshold with Unsealed Wrath, explicit role orders, Holy Shock switch and equipment-aware Auto role checks. |
| **Tank recovery** | Has off-tank suppression, Holy Shield and Swift Judgement. Taunt advice requires explicit tank role, opt-in and confirmed aggro loss. Shield pack strategy can independently choose Fury. | Tank mode prefers Fury automatically and includes ordinary Judgement with an active seal. With taunt help enabled, a confirmed non-tanking state in a group can trigger advice. | Explicit tank can prepare Fury. Group taunt advice still needs opt-in and a confirmed loss. Off-tank restrictions also apply to the preview. |
| **Unavailable readings** | Requires a readable creature type for Exorcism and readable target health at or below 20% for Hammer of Wrath. Includes movement and spending checks. | Can use a cached creature type, tooltip or tentative Exorcism cue. Checks spell usability when target health is unavailable. These fallbacks can change the recommendation. | Checks an accessible health percentage and public creature ID or localized creature name. Keeps movement and reserve checks. No tentative execute or hidden-value inference. |

## Groups and raid preparation

| Area | Revision 2 | ForeverRet 1.2.0 | TempoPaladin 17.0.0 |
|---|---|---|---|
| **PallyPower** | When enabled and grouped, detects a locally loaded PallyPower and defers automatic buffs. No assignment exchange. | Can request, receive and display assignments when local PallyPower is absent. Reads ForeverPower self-blessing assignments too. | Local deferral, optional PLPWR requests and assignment reception, live ForeverPower class API reads. Outbound sync is limited to a request and starts off. |
| **Raid dispels** | Has a 40-slot preview and passive numbered poison, disease and magic indicators. The player selects a target and casts. | Adds named, class-colored unit buttons with game-rendered debuff indicators and user-clicked Cleanse or Purify. Party and raid layouts can move separately. | Passive grid, multiple-effect marker, optional named unit buttons and native overlay. Fixed roster layout and user click. Full 40-slot test. |
| **Blessings and Fury** | Reports group members with no recognized blessing. Offers renewal 120 seconds before expiry and visual Righteous Fury reminders. | Adds assignment-aware group buttons, personal re-blessing after Freedom, Protection or Sacrifice, and an out-of-combat Righteous Fury button. | Assignment-aware advice and optional out-of-combat blessing clicks, restore cue after three temporary blessing families. Righteous Fury remains advisory. |
| **Raid auras** | Supports manually choosing Fire Resistance and automatic role-based auras. Recognizes existing auras. | Can avoid duplicate group auras and recommend Fire Resistance for Molten Core and Onyxia’s Lair. Can also follow a PallyPower aura assignment. | Checks group coverage, class and aura assignments, Molten Core and Onyxia. Shadow and Frost assignments remain text-only. |
| **Threat** | Shows readable percentages by party or raid subgroup slot and a visual aggro-loss warning. | Provides named party bars, sorting when values are readable, and an optional warning sound. Its list covers the player and four party slots. | Retains party and raid subgroup percentages. Adds adjustable warning visibility and optional loss sound. No party sorting. |
| **Raid consumables** | The raid check opens a build-based bag list with quantities, active effects and a refresh button. | Finds the next missing or expiring item, including the five-minute renewal window. Offers one-click use out of combat, skipping and group or raid visibility settings. | Adds scoped missing and renewal alerts, lead time and 24 custom items. Consumption remains manual. |

## HUD, controls and diagnostics

| Area | Revision 2 | ForeverRet 1.2.0 | TempoPaladin 17.0.0 |
|---|---|---|---|
| **Procs and block charges** | Displays the first readable tracked proc and its timer. Checks Holy Shield separately for rotation advice. | Has separate Crusader, Destiny and Vengeance indicators. Tank mode adds Holy Shield and Redoubt charge displays. | Five simultaneous slots, durations and readable counts or charges. Uses canonical IDs only. |
| **Defensive alerts** | Has survival recommendations, including Bulwark, immunities, heals and Lay on Hands. | Adds independent defensive thresholds, alert sounds and a separate defensive-ready icon when health is unavailable. | Separate defense and emergency thresholds with visual and optional sound cues. Readiness-only fallback can be disabled. |
| **Action bars** | Checks standard action slots and resolvable macros for exact-rank key hints. Reports old direct spell ranks and leaves replacement to the player. | Also scans Bartender4, Dominos and ElvUI buttons. Offers a user-requested out-of-combat rank replacement action. | Adds three bar adapters, still requires a matched spell rank. No slot replacement. |
| **Panel layout** | One main HUD with selectable styles, scale, idle opacity, previews, countdowns and swing timing. | Adds independent positioning for the reminder row and swing/Echo bar, adjustable bar dimensions and a reminders-only mode. | Independent scales and drag offsets for swing, procs and reminders. Tuning and Supply check join the gilded panel. No separate reminders-only profile. |
| **Russian interface** | Uses English interface text and localized spell or item names from WoW. Gear and talent controls already support tooltips and Shift-click links. | Includes a Russian interface catalog and spell links within settings. | English controls with localized client names. A Russian translation was outside the requested release scope. |
| **Echo diagnostics** | Includes decision explanations, fight reports, checks and replay. No dedicated Echo mistake marker or matching diagnostic export. | Offers a keybound Echo error marker, decision logging, a glow test and a copyable bug report with Echo details. | Post-fight attempt history, explicit unavailable results and a bounded anonymous decision export. No dedicated marker binding or glow test. |
| **Version notices** | No peer-based version exchange or bundled community prompt. | Can announce an available update based on versions seen in group or guild messages. Also includes a Discord prompt. | Retains local version reporting. No guild or peer version traffic, social prompts or publication. |

## Verification index

The coordinates below refer to the original two packages. Each item was checked against the source paths from the previous comparison. The direct comparison script loads selected functions from the pinned reference. The remaining items are source-level differences with separate offline tests where implemented.

| Area | Revision 2 files and lines | ForeverRet files and lines |
|---|---|---|
| Echo timing | Priority.lua 199–209, 261–285 · Automatic.lua 14–39 | Core.lua 453–475, 981–985, 1163–1177 |
| Spell queue | Precision.lua 108–144 · Display.lua 287, 434–444 | Core.lua 1213–1243, 2837–2868 |
| Cooldown history | Paladin.lua 179–199, 281–297 · Settings.lua 232–235 | Core.lua 360–375, 487–545, 585–606, 3195–3198 |
| Seal choices | Settings.lua 4–32 · Priority.lua 114–177, 199–209 · Spells.lua 10 | Core.lua 318–353, 843–883 · NativeEcho.lua 225–303 |
| Echo display | Paladin.lua 334–336 · Display.lua 422–433, 453–461 | NativeEcho.lua 315–464 · Core.lua 886–1045, 1542–1578, 2902–2909 |
| Consecration | Settings.lua 5–7 · Priority.lua 212–223, 287–304 | Data.lua 210–216 · Core.lua 641–670, 1127–1151, 1190–1199, 2421–2443 |
| Role and weapon rules | Field.lua 12–16 · Priority.lua 114–134, 297–299 | Core.lua 299–334, 1185–1188 · Options.lua 483 |
| Tank recovery | Priority.lua 118–142, 254–260, 283–285 · Party.lua 161–174 · Paladin.lua 521–528 | Core.lua 323–326, 1098–1134, 2801–2810 |
| Unavailable readings | Paladin.lua 535–542 · Priority.lua 247–249, 300–302 | Core.lua 618–623, 752–782 |
| PallyPower | Party.lua 158–163 · Priority.lua 99–111 | PallyPowerSync.lua 80–108, 150–188, 207–310 · Core.lua 2049–2063 |
| Raid dispels | Party.lua 11–82 · Guides.lua 140–165 | DispelFrame.lua 42–75, 111–174, 224–292, 315–382 |
| Blessings and Fury | Party.lua 115–142 · Paladin.lua 298–314, 340–343 · Display.lua 445–450 | Helpers.lua 223–354 · Core.lua 2301–2352, 2629–2712 |
| Raid auras | Settings.lua 27–28 · Priority.lua 99–108 · Paladin.lua 298–302 | Data.lua 113–118 · Core.lua 2126–2192 |
| Threat | Party.lua 84–113, 143–181 · Display.lua 445–450 | Core.lua 1600, 1643–1718 |
| Raid consumables | Field.lua 196–224 · Guides.lua 125–139, 160–165 | Consumables.lua 155–196, 206–280 |
| Procs and block charges | Paladin.lua 280, 315–333 · Display.lua 427–432 | NativeEcho.lua 438–453, 501–599 |
| Defensive alerts | Priority.lua 48–73 · Settings.lua 16–20, 31 | Core.lua 2397–2408, 2618–2627, 2715–2745 |
| Action bars | Field.lua 36–99 · Guides.lua 160–165 | Core.lua 1840–1880, 2228–2295 |
| Panel layout | Settings.lua 15–39 · Display.lua 251–288 | Options.lua 520–538, 583–615 · Data.lua 259–267 |
| Russian interface | Locale.lua 1–3 · Widgets.lua 37–62 · Guides.lua 50–123 | Locale_ruRU.lua 1–15 · Options.lua 44–81 |
| Echo diagnostics | Reports.lua 186–234 · Settings.lua 215–219 · Bindings.xml | Debug.lua 46–147, 202–206 · Core.lua 228–240, 3138–3163 |
| Version notices | TempoPaladin.toc · Main.lua | Version.lua 20–35, 87–116, 135–159 |

## TempoPaladin-specific tools

Auto leveling, adaptive healing reserves, pack checks, Momentum, Cadence, Workshop, replay and personal comparisons remain available. Their assumptions differ from the reference rotation, especially for unknown readings, emergency decisions, short-lived targets, utility seals and low mana. The role comparisons use matched spellbooks and explicit role choices. They do not enable personal strategy advice.
