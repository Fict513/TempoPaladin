# Installation, migration and rollback

**17.0.0 · WoW Forever · Interface 16001**

The larger source archive contains tests, tools and documentation. Install only the smaller **WoW-Forever.zip**.

## Before changing anything

1. Exit WoW completely. Verify the installation folder ends in `_forever_`.
2. Copy the complete `Interface\AddOns\TempoPaladin` folder to a dated backup outside AddOns. Record the version and X-Revision from its TOC. Your current copy may be Revision 2 or a 16.2 test build.
3. Back up each affected character’s `WTF\Account\<account>\<realm>\<character>\SavedVariables\TempoPaladin.lua` and its `.bak` when present. Preserve the account, realm and character directory names. A fresh character might have neither file.
4. Keep this backup through live acceptance. Avoid moving, renaming or replacing the entire WTF folder.

## Install 17.0.0

1. Move the old addon folder out of AddOns. Extract `TempoPaladin-17.0.0-WoW-Forever.zip` into `_forever_\Interface\AddOns`. The path should be `_forever_\Interface\AddOns\TempoPaladin\TempoPaladin.toc` with a single TempoPaladin directory.
2. Start WoW, enable the addon for your Paladin and log in. Run `/tpal check`. Look for **TempoPaladin 17.0.0 loaded**, the live build and interface 16001. If the interface differs, defer the test and check compatibility.
3. Inspect `/tpal auto`, `/tpal role`, `/tpal profile list`, `/tpal tuning` and `/tpal restrictions`. Leave assignment sync and both secure grids off until ready for a group test. Try `/tpal raidtest` twice for a passive preview.
4. Try an ordinary solo pull, then log out normally, restart and confirm the intended profile and placements persisted. Follow the [live checks](VALIDATION.md#live-acceptance).

## What changes on first login

The per-character table stays `TempoPaladinDB`. Migration through schema 162 records `tempoSchema = 170`, fills absent controls in older profiles, keeps explicit false values and validates recognized ranges. Valid profiles retain their current settings. The lock is restored on login. Existing characters keep their Auto choice. New characters start with Auto leveling and automatic blessings. Older profiles without an Auto choice remain manual.

Diagnostic capture starts off on upgrade. Only its yes/no preference is saved per character. The new timeline, Echo attempts, matched comparison and diagnostic samples stay in session memory. Open `/tpal review` after the first pull. If testing export, check `/tpal capture on`, complete another pull and try `/tpal export`. Then use `/tpal capture off` and verify the empty export after reloading.

Classic remains the default cockpit. Fast is the initial twist mode, and switching to Fast does not enable Echo. Sounds, assignment requests, secure buttons, single-target Consecration and automatic supply reminders begin off for new characters. Older profiles receive safe defaults for new options. Review an older profile before loading it, as it can enable opt-in settings.

Learned cooldown and seal durations, extra supplies and the playbook are character data. Loading a profile keeps those records and the Cadence permission. Playbook age, size and validation limits still apply. New tactic combinations can require new evidence. Replay and current observations are session-only. `/tpal forget confirm` clears only learned timing history. It is unnecessary during installation.

## Roll back

1. If an error prevents play, disable TempoPaladin at character selection and close WoW. Save a separate copy of the 17.0.0 folder and current character files for troubleshooting.
2. Move the entire 17.0.0 folder out of AddOns. Restore the complete original folder from backup. Do not merge files from the two builds.
3. Restore only the corresponding TempoPaladin character saves and backups. For a character with no prior saves, move any newly created TempoPaladin saves aside. Restoring the older snapshot discards changes made since the upgrade unless separately saved.
4. Restart WoW and verify `/tpal check`, the old profiles and Auto choice. No action-bar cleanup, talent reset or equipment change is required by the addon.
