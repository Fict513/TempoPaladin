# Regression and performance report

**16.2.0-rc.1 · Tested offline on Windows · 28 December 2026**

The packaged addon passed **29 of 29 suites**. All results below come from archive checks, source inspection, Lua 5.1.5 with a simulated WoW API, or a local panel renderer. The offline test run did not launch the game, install the addon, contact other players or execute protected clicks. Keep the prerelease label until the live checks pass.

## Inputs and compatibility

| Input | Verification |
|---|---|
| TempoPaladin 16.1.0 Revision 2 | SHA-256 `7829a619aa4e5f9ba2339301c399f01d9e9a3915331f793ebb2cd84cd44e0e65`. The 41 project files matched the baseline package. |
| ForeverRet 1.2.0 | SHA-256 `a130f3678f16a56a8c53d0c482ff0d83b280ea60c61d43d31f6054455f63c699`. User-supplied archive. MIT notice preserved byte for byte. |
| Historical progression fixture | TempoPaladin 1.0.0-rc.1, hash checked by the packaging script. This is a separate legacy test dependency. |
| Candidate install ZIP | SHA-256 `cbbcd9c29dfb332f0ee08f88ce80fc1deae44e16b3a736d01149c95da2bfdeac`. Repeated builds gave the same digest. |
| Game | Local `_forever_\Wow.exe` file version 1.60.1.71619 agrees with the [pinned Forever version](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/version.txt). Interface 16001 matches the Forever target metadata, version convention, original installed TOC and both input TOCs. Live GetBuildInfo remains unchecked. |

The installed WoW addon development 3.0.3 target and API index includes earlier 1.60.1.71427 evidence. Current API declarations and loaded UI paths were checked separately against the [Forever branch snapshot](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns). These are client UI sources and generated declarations. Actual permissions can vary by context.

- [Generated documentation](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated) includes Spell, Unit, CreatureInfo, SwingTimer, UnitAura, SecretPredicateAPI, RestrictedActions, Item, ChatInfo and ChatConstants. The prefix results at ChatConstants lines 140–143 distinguish success and duplicate from failure. Item documentation and the BuffFrame example establish the enchant timer units.
- [Aura containers](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_AuraContainer) declare their templates in the global environment. Checked AddAuraSlot and frame creation in Blizzard_CustomAuraContainer, the frame provider and CustomAuraButton icon, counter, duration and dispel methods. Only static filters and drawing regions are supplied to the native widgets. The chooser never inspects their output.
- [Secure action dispatch](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua#L396-L405) accepts a numeric spell ID string and a unit token. Reviewed secure templates and [state drivers](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment). Only Blizzard's secure button handles the hardware action. No addon casting, programmatic click, macro text or targeting action is used.
- Reviewed [shared Settings](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_Settings_Shared), including Camelot load paths and proxy settings, and the [shared action button](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_ActionBar/Shared/ActionButton.lua). Third-party bindings and group assignments were exercised with fixtures, without connecting to live peers.

## Regression results

The package builder staged a clean extraction. It checked the ZIP CRC, file inventory and every extracted byte. Lua compiled all 36 addon modules and 33 Lua test, harness and rendering files. The Forever validator checked one TOC, 41 references and eight textures. All eight TGAs have valid headers, dimensions, byte counts and unchanged Revision 2 data. Bindings XML parsed successfully. The install archive has 47 files in one addon folder.

**Original 20 suites passed.** adaptive, automatic, cadence, companion, controls, events, field, hud2, insights2, leveling, meter, momentum, party, priority, progression, reports, roles, safety, studio and workshop. Expected version text was updated for the candidate. The priority cases ran in both orders. Progression compared 11,520 paired decisions against the historical 1.0 fixture, including 1,587 changed decisions, and exercised 2,880 Auto decisions. Those counts do not compare against Revision 2.

| New suite | Passing coverage |
|---|---|
| combat162 | Five seals, both modes, matched casts, swing and aura ordering, misses, natural expiry, timeouts, target changes, manual, Hold and reserve boundaries |
| combat162queue | Off-GCD and global timing, reuse, learned and omitted timers, hidden timer fields, cost accumulation, expiry, target life and movement |
| combat162roles | Three explicit role orders, shield, thresholds, instant casts, execute health, public creature data, crowd control and weapon speed |
| levels162 | 1,800 decisions, 2,672 populated follow-up positions. Three explicit roles × levels 1–60 × ten cases including elites, bosses, packs, low mana, emergencies, movement, lost targets and unavailable readings. Synthetic spell grants exercise knowledge checks. |
| hud162 | Simultaneous procs, charges, sound throttling, phases, latency, alerts, placement, drag, scaling, locking and profile restoration |
| hud162native | Managed slot configuration, opaque client-owned output, failed setup fallback, combat deferral and toggles |
| group162 | Party and a fully populated 40-slot raid with 80 secure button configurations, per-unit invalidation, message validation, class and individual assignments, reassignment, missing blessings, resistance, restore reminders, protected attributes, deferred setup and Purify to Cleanse |
| release162 | Migration, older profile defaults, key hints across bar families, Tuning navigation, custom supplies, paging, missing, expiring, hidden and out-of-combat reminders |
| strategy162 | Learned Workshop timings and reset, separate Fast and Mana saving comparisons, replay of previews and all three Echo phases |

## Reference replay

The comparison script verifies both original archive hashes, extracts inspected functions from ForeverRet Core.lua and runs them against the same controlled inputs as the packaged TempoPaladin harness. This compares selected decisions. It does not run the complete ForeverRet UI or Blizzard runtime.

| Scenario | Revision 2 | Candidate |
|---|---|---|
| Echo, both directions, Auto on/off, Judgement ready/cooling, control swaps, 0.5 and 1.7 seconds | 8 differences in 32 observations. Judgement appeared while ForeverRet offered Holy Strike. | 0 differences in 32. The swap guard also suppressed the premature preview. |
| Judgement has one second left | Holy Strike, no follow-up | Holy Strike → Judgement, matching the reference |
| Both attacks ready | Judgement → Holy Strike | Same order as the reference |
| Five states per explicit role | Additional cases introduced for this build | 15 of 15 primary choices matched. These include an execute, a shield refresh, Shockadin ground priority and low-mana Exorcism. |

The reference also matched five 51-point talent allocations, 48 gear dictionary entries, gear rows for all three roles and 33 distinct supply item IDs. Full coverage and intentional differences are in the [comparison](COMPARISON.md). Raw [Revision 2 replay](evidence/baseline.txt) and [candidate log](evidence/run.log) are included.

## Performance

Two extracted archives used the same harness, release-independent fixtures and Lua interpreter. Each mode ran five times per version, alternating which version ran first. Each process warmed up for 400 bursts and measured 6,000 more. One burst fired mana, spell usability and target health events, optionally adding a player aura event. Judgement availability alternated each time. The harness required one coalesced callback, the expected primary icon after that callback, unchanged spellbook scan and frame counts, and 15,000 usability calls per measured run.

| Mode | R2 CPU ms | RC CPU ms | R2 µs/burst | RC µs/burst | R2 warm KiB | RC warm KiB | RC retained Δ KiB |
|---|---:|---:|---:|---:|---:|---:|---:|
| Classic | 281.25 | 343.75 | 43.00 | 50.33 | 1195.05 | 1523.60 | 0.000 |
| Advanced | 312.50 | 437.50 | 45.00 | 66.33 | 1195.27 | 1524.40 | +0.141 |
| Advanced with aura event | 406.25 | 609.38 | 60.83 | 92.67 | 1195.31 | 1524.68 | +0.140 |

**Reading the results.** Each cell is a median. Windows GetProcessTimes measures whole-process kernel plus user CPU, including load and warm-up. The separate burst column uses the Windows Lua runtime’s elapsed clock for the measured loop, divided by 6,000. It is the average time to process an event burst in each run, excluding real frame scheduling. Lua heap readings include the harness and fake frames. Retained change compares two full collections before and after each measured loop. R2 had zero measured retained change in all three modes.

The candidate cost more in all three cases. The largest median difference was about 32 µs per aura-heavy burst. The warmed Lua heap was about 329 KiB larger. Every measured decision reached the expected icon on the first flush. Small post-collection deltas do not rule out long-session growth. These measurements do not establish FPS, in-game CPU, real reaction time, native rendering cost or DPS. See the [30 raw runs](evidence/bench.csv).

## Visual checks

The preview tool exercised the Lua panel layout, preserved gilded artwork and simulated data across 23 views with a substitute font. Its text bounds check reported no overflows. Reviewed the new settings and supply pages and the illustrated guide. Hardware actions, actual WoW font metrics, native aura counters and controller focus remain outside this simulation.

## Live acceptance

Before a live trial, make a separate backup of the addon and its saved variables.

- [ ] Confirm build, interface, loading and migrations via `/tpal check`, then relog. Confirm saved profiles, personal history, lock state and new panel offsets.
- [ ] Verify rank hints on the actual default and replacement action bars. Confirm native and fallback rows, counts, sounds, color contrast, UI scales, Escape, pointer and gamepad cursor access.
- [ ] Collect real Echo sequences in both directions and modes, including misses, expiry, target switches, movement and an actual latency spike. Check for premature Judgement.
- [ ] Test an ordinary pull, an elite, a safe pack, a boss, crowd control, low mana and emergency recovery with the three roles and relevant gear.
- [ ] With consenting peers, test sync, aura coverage, re-blessing and assignment changes. Verify passive party and raid indicators, off-tank suppression, protected manual clicks, roster changes and lockdown. Watch for taint or blocked action errors.
- [ ] Check actual food, weapon effects, raid consumables, custom mappings and renewal timing. Compare the same route, settings and addon set against Revision 2 during a longer session before making live performance claims.
