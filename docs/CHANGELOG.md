# Changelog · 17.0.0

Changes from [16.2.0-rc.1](https://github.com/Fict513/TempoPaladin/releases/tag/v16.2.0-rc.1) for the WoW Forever client. See the [validation report](VALIDATION.md) for the evidence and pending live checks.

## Rotation and scoring fixes

- Fixed the Advanced forecast losing a Judgement that becomes usable before the global cooldown expires. The forecast now tests each spell against its own clock. An off-GCD action leaves the next global action's deadline intact.
- Preserved the strict seal-refresh margin with a small floating-point tolerance, the existing Echo guard, the six-second lookahead limit and budget checks. In a shield fixture the preview now begins with Judgement, then Consecration.
- Changed rotation scoring to use one set of spell keys at recommendation and cast time. Included single-target Consecration and Holy Shock. Added a separate count for different eligible casts. Passive icons and unreadable, interrupted or duplicate success observations do not earn extra credit.
- Included both changes and their regression tests as a [standalone patch](evidence/maintenance.patch) for the unmodified 16.2 source.

## Post-fight review

- Added a **Fight review** button to Replay, plus `/tpal review [fight]`. The panel highlights a recent change and lets you inspect nearby moments without replaying them on the combat HUD.
- Kept each observed prompt, first forecast and successful player cast separate. Reasons cover emergency overrides, reserve pressure, movement, control effects, cooldowns, targets, Hold, Echo and unavailable observations. A different spell carries no assumption about player intent.
- Added a spending calculation for the prior option. If a forecast would fail only after the current spell, the calculation includes both costs. Previously known prices are marked as earlier observations.
- Added `/tpal echoes [fight]` with a requested pair, cast, new seal confirmation, eligible swing, old-stack clearance and return. An uncast request can be inspected. Release, avoidance, expiry, timeout, reset and unknown data remain distinct. A successful swap or later return is insufficient to prove a release.
- Retained 24 changes and 12 attempts per fight for the latest 20 fights. The earlier eight-icon replay and 100-fight session history remain intact.

## Matched leveling pulls

- Added `/tpal study` with Fast and Mana saving columns. It uses completed solo pulls that have an observed release and comparable conditions. It requires three complete cycles per mode for timing, spending and XP results.
- Included kills, cycle counts, median fight time, recovery including travel, net health loss, estimated mana spent and cycle XP/h. Ambiguous rewards and unmatched conditions cannot support a rate.
- Limited the comparison to 96 qualifying kills per session. A gear change, changed spellbook or cleared playbook invalidates relevant evidence. This comparison does not modify seal selection, Cadence or recommendations.

## Capture and settings

- Added optional local capture with `/tpal capture on`, `/tpal capture off` and `/tpal export [fight]`. A user selects and copies plain text. There is no transmission or automatic file output.
- Capped diagnostics at eight recent changed decisions per fight, up to four per second, across five completed fights. Disabling capture purges them. The offline reader rejects malformed data. No character identity or unrestricted text is in the format.
- Migrated the per-character schema to 170. The only new persisted review setting is the capture preference. Existing settings, profiles and valid learning records remain. New characters still start with Classic.
- The gilded artwork, original HUD, manual seal controls, Auto, Hold, Workshop, party tools, assignments and opt-in secure buttons remain available.

## Performance and verification

- Reused timeline slots and old icon rows, avoided a redundant solo roster pass on aura events and reused Echo lookup lists. Reduced duplicate validation of values already checked at the client boundary.
- Added six suites to the 29 existing suites. The test harness now measures the prior two builds and 17 with capture off and on, including long sessions and raid aura bursts. The optional recorder adds work, especially during long runs.
- Updated the offline renderer, illustrated guide, checksums and packaging checks. No new visual asset or sound dependency was added.
