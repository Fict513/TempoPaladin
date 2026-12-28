# Regression and performance report

**17.0.0 · Tested offline on Windows · 28 December 2026**

The packaged addon passed **35 of 35 suites**. All results below come from archive checks, source inspection, Lua 5.1.5 with a simulated WoW API, or a local panel renderer. The installation was verified on disk. The in-game checks below remain open.

## Inputs and compatibility

| Input | Verification |
|---|---|
| TempoPaladin 16.1.0 Revision 2 | SHA-256 `7829a619aa4e5f9ba2339301c399f01d9e9a3915331f793ebb2cd84cd44e0e65`. The 41 project files matched the baseline package. |
| ForeverRet 1.2.0 | SHA-256 `a130f3678f16a56a8c53d0c482ff0d83b280ea60c61d43d31f6054455f63c699`. User-supplied archive. MIT notice preserved byte for byte. |
| Historical progression fixture | TempoPaladin 1.0.0-rc.1, hash checked by the packaging script. This is a separate legacy test dependency. |
| 16.2.0-rc.1 source | [Published tag](https://github.com/Fict513/TempoPaladin/releases/tag/v16.2.0-rc.1), commit `36d7d751e008221bc8ee26c3d8fe65d097aafac2`. [Source ZIP](https://github.com/Fict513/TempoPaladin/releases/download/v16.2.0-rc.1/TempoPaladin-16.2.0-rc.1-Source.zip) SHA-256 `40378da1fc5d1c76b1ba646d7302975fa2080ac0e7010d99036e3a54ec5832fa`. |
| 16.2.0-rc.1 install ZIP | Rebuilt from the original source. Matched the published SHA-256 `cbbcd9c29dfb332f0ee08f88ce80fc1deae44e16b3a736d01149c95da2bfdeac`. |
| 17.0.0 install ZIP | SHA-256 `df91f27989767d5edfb6967b37dfc5966a7166c7126836c7a139d31668dd97ac`. Repeated builds gave the same digest. |
| Game | Local `_forever_\Wow.exe` file version 1.60.1.71619 agrees with the [pinned Forever version](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/version.txt). Interface 16001 matches the Forever target metadata, version convention, original installed TOC and both input TOCs. Live GetBuildInfo remains unchecked. |

The installed WoW addon development 3.0.3 target and API index includes earlier 1.60.1.71427 evidence. Current API declarations and loaded UI paths were checked separately against the [Forever branch snapshot](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns). These are client UI sources and generated declarations. Actual permissions can vary by context.

- [Generated documentation](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated) includes Spell, Unit, CreatureInfo, SwingTimer, UnitAura, SecretPredicateAPI, RestrictedActions, Item, ChatInfo and ChatConstants. The prefix results at ChatConstants lines 140–143 distinguish success and duplicate from failure. Item documentation and the BuffFrame example establish the enchant timer units.
- [Aura containers](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_AuraContainer) declare their templates in the global environment. Checked AddAuraSlot and frame creation in Blizzard_CustomAuraContainer, the frame provider and CustomAuraButton icon, counter, duration and dispel methods. Only static filters and drawing regions are supplied to the native widgets. The chooser never inspects their output.
- [Secure action dispatch](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua#L396-L405) accepts a numeric spell ID string and a unit token. Reviewed secure templates and [state drivers](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_RestrictedAddOnEnvironment). Only Blizzard's secure button handles the hardware action. No addon casting, programmatic click, macro text or targeting action is used.
- Reviewed [shared Settings](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_Settings_Shared), including Camelot load paths and proxy settings, and the [shared action button](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_ActionBar/Shared/ActionButton.lua). Third-party bindings and group assignments were exercised with fixtures, without connecting to live peers.

- The [Forever EditBox declarations](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleEditBoxAPIDocumentation.lua) cover text, focus, selection and limits. [Unit declarations](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitDocumentation.lua) include the tap check used to exclude contested pulls. The new page has no protected attributes. No new combat log, targeting or casting API is used.

## Maintenance reproduction

Ran the [29 original suites](evidence/baseline.log) and the supplied probe against the original extracted source. The new regression suite then [failed as expected](evidence/red.txt). See the [original observations](evidence/before.txt) and [corrected observations](evidence/after.txt). To repeat, run the bundled `tests/probe162.lua` from the root of either source tree using Lua 5.1.

| Fixture | 16.2 RC1 | 17.0.0 |
|---|---|---|
| Judgement due at +1.0s after Holy Strike | Shown with 3.9s of seal life only | Shown at 3.6 and 3.9s. Omitted at 3.2 and 3.3s. |
| Next global action | One shared wait could conceal the off-GCD option | Next global action still requires +1.5s. At 3.6s the follow-up ends after Judgement. At 3.9s Exorcism also fits. |
| Matching Judgement / Consecration / Holy Shock | 1/1, 0/0, 0/0 | 1/1 for each, tested separately |
| Different eligible spell | Missing coverage for Holy Shock | 0/1 with one different cast. Consecutive duplicate success and unreadable, interrupted or passive cases do not inflate the denominator. |

The strict seal budget is 1.0s until Judgement + 2.0s refresh + 0.3s response. A 3.3s remaining seal has no margin. The one microsecond tolerance avoids a floating-point tie. The later primary icon is still decided from a fresh observation.

The [standalone maintenance patch](evidence/maintenance.patch) applies to the original source. It changes Precision and Reports, adds the failing-first suite and updates the shield fixture. After a Holy Shield cue, Judgement now precedes Consecration while Holy Strike and Exorcism retain their positions. An isolated extraction passed [all 30 backport suites](evidence/maintenance.log). The backport keeps the original version for testing and is not a distributed install build.

## Regression results

The package builder staged a clean extraction. It checked the ZIP CRC, file inventory and every extracted byte. Lua compiled all 40 addon modules, 41 Lua test, harness and rendering files and the offline replay tool. The Forever validator checked one TOC, 45 references and eight textures. All eight TGAs have valid headers, dimensions, byte counts and unchanged Revision 2 data. Bindings XML parsed successfully. The install archive has 51 files in one addon folder.

**Original 20 suites passed.** adaptive, automatic, cadence, companion, controls, events, field, hud2, insights2, leveling, meter, momentum, party, priority, progression, reports, roles, safety, studio and workshop. Expected version text was updated for 17.0.0. The priority cases ran in both orders. Progression compared 11,520 paired decisions against the historical 1.0 fixture, including 1,587 changed decisions, and exercised 2,880 Auto decisions. Those counts do not compare against Revision 2.

| Nine retained 16.2 suites | Passing coverage |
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

| Added suite | Passing coverage |
|---|---|
| maintenance162 | Strict boundary and on-GCD clock, score eligibility and duplicates using ten simulated characters |
| review17 | Eleven characters covering the listed transition causes, two-spell spending, manual choices, frozen history and combat closure |
| echo17 | 33 characters, all five starting seals, both modes, normal and reversed order, request only, expiry, avoidance, unavailable stacks and times, ambiguous and off-hand swings, target reset, timeout and bounded history |
| study17 | 22 characters. Separate medians, XP windows, insufficient samples, route, role, equipment, reserve, target and level isolation, exclusions and 96-kill cap |
| export17 | Consent, schema migration and second load, safe profile changes, disabled capture, bounds, rollover order, clearing, malformed input, copied text and mismatch detection |
| decisions17 | 68 anonymous decision checks over 60 pulls covering all three roles with Auto enabled and disabled, Echo, protection, healing and executes |

The version expectations in field and progression and the schema assertion in release162 now expect 17 and schema 170. The shield ordering above is the only changed combat expectation in the inherited suites. The separate eight-record [sample](evidence/fixture.txt) passed the offline parser and chooser. The replay compares the base and leveling decisions. A recorded Cadence override can be applied without reconstructing personal training history. The parser reads positional scalars and rejects unknown tokens, oversized input and malformed fields. It never executes the pasted data.

## Reference replay

The comparison script verifies both original archive hashes, extracts inspected functions from ForeverRet Core.lua and runs them against the same controlled inputs as the packaged TempoPaladin harness. This compares selected decisions. It does not run the complete ForeverRet UI or Blizzard runtime.

| Scenario | Revision 2 | 17.0.0 |
|---|---|---|
| Echo, both directions, Auto on/off, Judgement ready/cooling, control swaps, 0.5 and 1.7 seconds | 8 differences in 32 observations. Judgement appeared while ForeverRet offered Holy Strike. | 0 differences in 32. The swap guard also suppressed the premature preview. |
| Judgement has one second left | Holy Strike, no follow-up | Holy Strike → Judgement, matching the reference |
| Both attacks ready | Judgement → Holy Strike | Same order as the reference |
| Five states per explicit role | Cases added for 16.2 and repeated here | 15 of 15 primary choices matched. These include an execute, a shield refresh, Shockadin ground priority and low-mana Exorcism. |

The reference also matched five 51-point talent allocations, 48 gear dictionary entries, gear rows for all three roles and 33 distinct supply item IDs. Full coverage and intentional differences are in the [comparison](COMPARISON.md). Raw [Revision 2 replay](evidence/baseline.txt) and [17.0.0 log](evidence/run.log) are included.

## Performance

**No stale primary icons in 756,000 measured bursts.** Each burst alternated the expected primary spell and required a single queued update. The simulator checked the icon immediately after that callback. The benchmark does not measure screen presentation, player reaction time, live FPS or damage.

Each configuration ran in a fresh Windows Lua 5.1.5 process. The same harness was copied alongside each extracted package. Five interleaved repetitions per workload and configuration gave [100 raw runs](evidence/bench.csv) and [a digest and median log](evidence/benchmark.log). R2 is 16.1.0 Revision 2. Both 17 columns use the same ZIP. “Off” and “on” refer to optional diagnostic capture. Normal post-fight review is present in both.

- Classic and Advanced each ran 6,000 bursts of power, usability and target health events. The aura-heavy case adds a player aura event to Advanced. All three recorded 15,000 spell usability calls per trial.
- Raid used 1,800 Advanced bursts, each including a player aura event and all 40 populated raid units with a dispellable effect. Every slot was queried. Each trial recorded 4,500 spell usability calls.
- Long session used 18,000 Advanced bursts and 240 completed synthetic fights after warmup. The simulated clock advances by 0.12s per burst here, compared with 0.003s elsewhere. This exercises diagnostic writes and fight rotation more heavily. Every trial recorded 46,800 usability calls. The harness discards cancelled simulated timers between fights in all versions.
- Each trial warms up for 400 bursts. CPU is process kernel plus user time from Windows GetProcessTimes, including startup, warmup and collection. Burst time uses elapsed Windows Lua os.clock over the measured loop. These are different measurements. The last two timing columns show signed differences in microseconds from each baseline. All cells are medians. The CSV retains each pre-collection reading.

| Workload | Build | CPU ms | µs per burst | vs 16.2 | vs R2 | Warm KiB | Final KiB | Change KiB |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Classic | R2 | 281.2 | 42.00 |   |   | 1202.1 | 1202.2 | +0.14 |
| Classic | 16.2 RC1 | 343.8 | 49.17 |   |   | 1530.5 | 1530.6 | +0.14 |
| Classic | 17 off | 343.8 | 51.33 | +2.17 | +9.33 | 1631.6 | 1631.9 | +0.28 |
| Classic | 17 on | 359.4 | 52.67 | +3.50 | +10.67 | 1645.3 | 1653.4 | +8.05 |
| Advanced | R2 | 296.9 | 44.00 |   |   | 1202.3 | 1202.5 | +0.14 |
| Advanced | 16.2 RC1 | 437.5 | 64.67 |   |   | 1531.3 | 1531.4 | +0.14 |
| Advanced | 17 off | 468.8 | 68.83 | +4.17 | +24.83 | 1633.7 | 1633.8 | +0.14 |
| Advanced | 17 on | 453.1 | 68.67 | +4.00 | +24.67 | 1647.4 | 1655.6 | +8.20 |
| With auras | R2 | 390.6 | 59.83 |   |   | 1202.3 | 1202.5 | +0.14 |
| With auras | 16.2 RC1 | 593.8 | 91.00 |   |   | 1531.6 | 1531.7 | +0.14 |
| With auras | 17 off | 593.8 | 89.83 | -1.17 | +30.00 | 1634.0 | 1633.9 | -0.02 |
| With auras | 17 on | 593.8 | 88.17 | -2.83 | +28.33 | 1647.7 | 1655.9 | +8.20 |
| Raid | R2 | 390.6 | 171.67 |   |   | 1242.9 | 1243.0 | +0.14 |
| Raid | 16.2 RC1 | 531.2 | 235.00 |   |   | 1573.2 | 1573.3 | +0.14 |
| Raid | 17 off | 546.9 | 238.89 | +3.89 | +67.22 | 1675.6 | 1675.7 | +0.14 |
| Raid | 17 on | 546.9 | 243.33 | +8.33 | +71.67 | 1689.3 | 1697.5 | +8.20 |
| Long session | R2 | 906.2 | 47.83 |   |   | 1237.6 | 1900.3 | +662.76 |
| Long session | 16.2 RC1 | 1328.1 | 70.83 |   |   | 1591.5 | 2725.6 | +1134.01 |
| Long session | 17 off | 1390.6 | 75.00 | +4.17 | +27.17 | 1787.7 | 3287.3 | +1499.66 |
| Long session | 17 on | 1703.1 | 91.61 | +20.78 | +43.78 | 1917.9 | 3398.6 | +1480.74 |

| Session | After 120 fights, KiB | After 240 fights, KiB |
|---|---:|---:|
| R2 | 1901.9 | 1900.3 |
| 16.2 RC1 | 2727.1 | 2725.6 |
| 17 off | 3288.9 | 3287.3 |
| 17 on | 3400.2 | 3398.6 |

**Cost of history.** Compared with 16.2 RC1, capture off added 2.17 µs to the median Classic burst, 4.17 µs to Advanced and 3.89 µs to the raid workload. The aura-heavy median was 1.17 µs lower, still 30.00 µs above R2. The earlier [published test](https://github.com/Fict513/TempoPaladin/blob/v16.2.0-rc.1/docs/VALIDATION.md#performance) measured 60.83 µs for R2 and 92.67 µs for 16.2. The new interleaved measurements are used for the differences above. Small differences between trials can reflect machine load or timer granularity.

**Capture overhead.** In the long workload, capture on added 16.61 µs per burst over 17 off and finished about 111 KiB higher. The long-session median with capture off ended about 562 KiB above 16.2 RC1. Retained Lua memory includes the harness and bounded histories. Warm heaps differ, so compare final sizes as well as changes. After collection, the 240-fight median was slightly below the 120-fight reading for each build. This check cannot exclude leaks in other workloads.

**Investigation.** [Separate instruction samples](evidence/profile.log) taken every 997 Lua VM instructions showed guarded public reads, aura lookup and raid event handling among the most active paths. Sampling changes timings and is excluded from the table. The [first benchmark](evidence/initial-cost.csv) and its [intermediate build record](evidence/initial-cost.log) measured 54.17 µs Classic and 72.33 µs Advanced with capture off on an intermediate build. The final build uses circular timeline storage, reuses icon records, skips repeat solo grid scans, reuses fixed Echo ID lists and avoids checking already guarded scalar API results twice. It retains the first-update icon, restricted-value checks and full roster invalidation on transitions. No individual optimization was isolated experimentally.

## Visual checks

Rendered 28 panel states and the badge with the real Lua page geometry, the original gilded artwork and simulated inputs. Inspected Replay, Timeline, Echo, Compare and Export. Sample labels, glyphs, fonts and dates are illustrative. The local HTML guide was checked at 1280 × 820 and 390 × 830, including internal navigation, image loading and page width. The game client, native widget textures, real sound, taint and clicks cannot be verified by this renderer.

## Live acceptance

Back up the addon and character saves before testing.

- [ ] Confirm build, interface, loading and migrations via `/tpal check`, then relog. Confirm saved profiles, personal history, lock state and new panel offsets.
- [ ] Verify rank hints on the actual default and replacement action bars. Confirm native and fallback rows, counts, sounds, color contrast, UI scales, Escape, pointer and gamepad cursor access.
- [ ] Collect real Echo sequences in both directions and modes, including misses, expiry, target switches, movement and an actual latency spike. Check for premature Judgement.
- [ ] Test an ordinary pull, an elite, a safe pack, a boss, crowd control, low mana and emergency recovery with the three roles and relevant gear.
- [ ] With consenting peers, test sync, aura coverage, re-blessing and assignment changes. Verify passive party and raid indicators, off-tank suppression, protected manual clicks, roster changes and lockdown. Watch for taint or blocked action errors.
- [ ] Check timeline accuracy, return casts, sparse and complete mode comparisons, consent on second login, selection and clipboard copying. Verify that turning capture off discards the stored samples.
- [ ] Check actual food, weapon effects, raid consumables, custom mappings and renewal timing. Compare the same route, settings and addon set against Revision 2 during a longer session before making live performance claims.
