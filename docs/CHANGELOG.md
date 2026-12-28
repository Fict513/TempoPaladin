# Changelog · 16.2.0-rc.1

**Baseline** — 16.1.0 Revision 2. All changes are for WoW Forever. This candidate awaits live testing.

## Recommendations and timing

- Closed the window that allowed Judgement immediately after switching to the other Echo seal. Both the primary recommendation and future queue respect the pending swap. A normal seal change still permits Judgement.
- Replaced the Advanced ready-only preview with a six-second projection using the same role priorities. Up to four smaller icons fit beside the main spell. The model tracks a 1.5-second global cooldown, off-GCD Judgement, remaining and reusable cooldowns, projected spending, the current reserve, seal expiry, target lifetime and response margin.
- Stored readable cooldown and seal durations per character. An observed cast can anchor an estimate when public timer fields are absent. Restricted fields and unconfirmed readiness cannot authorize recommendations. Added counts to `/tpal check` and a timing-only reset.
- Revised role order, explicit tank Fury and shield preparation, off-tank suppression, optional Ret Holy Shock, Shockadin ground priority and a 2.95-second Ret two-hander threshold with Unsealed Wrath. Kept conservative automatic leveling defaults, emergency care and low-mana behavior.
- Added independent Ret, tank and Shockadin mana thresholds for single-target Consecration. Nearby crowd control can block both the ground suggestion and an unsafe forecast. Relevant nameplate aura changes invalidate the reading.
- Added permitted target health percentage and localized creature-type fallbacks for Hammer of Wrath and Exorcism. Movement checks respect readable instant-cast information.

## Echo and combat HUD

- Added Fast and Mana saving modes for Command, Righteousness, Wisdom, Light and Justice. Added Justice as an explicit seal choice. Hold, manual seal control and the tank exclusion still apply.
- Added UNLEASH, HIT and RETURN cues. Tracks a qualifying main-hand swing and readable old-stack consumption. Early swings, avoidance, natural expiry, hidden stacks, timeouts and target changes have separate handling. Network samples feed a latency band and up to 250 ms of extra recovery time.
- Added client-managed Echo and proc slots plus a readable fallback. Show Crusader, Destiny, Vengeance, Holy Shield and Redoubt together, with counts and remaining time where reported. A missing initializer disables the affected native row.
- Added separate drag handles and 75–150% scales for swing, effects and reminders. Added defense, emergency and aggro warnings with optional sounds and independent settings. The defensive readiness indicator can operate when health is unavailable.
- Extended exact-rank key hints to readable Bartender4, Dominos and ElvUI buttons. Direct action slot keys still take precedence. No bar edits are performed.
- Integrated Tuning, five subpages and Supply check into the existing gilded interface and native settings. Reused all eight original textures unchanged.

## Groups and supplies

- Added optional assignment reception and a throttled PallyPower request when the local addon is absent. Handles class, individual, mass, aura and clear messages. An active ForeverPower API supplies class assignments. A changed assignment refreshes affected buttons even when the player’s own role stays the same.
- Normalized short and realm-qualified assignment names. The addon does not save roster identities or relay assignments.
- Added group aura coverage checks, Molten Core and Onyxia Fire Resistance prompts, and restoration advice after Freedom, Protection or Sacrifice.
- Extended blessing checks to raid slots and added assignment-aware options for Salvation, Light and Sanctuary. Added the multiple-effect dispel marker and optional click-only Purify or Cleanse and out-of-combat blessing grids. Binding, configuration and visibility changes for protected actions are deferred during lockdown.
- Added a paginated effect and inventory view, per-character custom items, optional explicit aura IDs, missing and renewal states, scoped out-of-combat reminders and a 0–30 minute renewal setting.

## Leveling data, analysis and maintenance

- Kept Auto’s separate entry and recovery thresholds and its existing preference migration. Kept adaptive reserve, enemy checks, leveling guides, trainer and rank hints, survival, personal comparisons and the original profiles.
- Separated Momentum and Cadence samples across different active twist modes, thresholds, enabled ground-spell plans and explicit role choices. Ongoing Echo sequences cannot become Cadence opener experiments.
- Workshop and its trials take a timing snapshot and report modeled cooldown and seal seconds. Fight replay retains each recorded decision’s Echo phase, count and forecast textures.
- Added schema 162, safe missing-key defaults and independent storage for learned timings and custom supplies. Profiles preserve explicit false values.
- Reused queue and decision scratch space, limited repeated fallback scans, deferred most blessing-family scans during combat, coalesced events and skipped redundant UI work. The [benchmark](VALIDATION.md#performance) measures higher CPU cost than Revision 2.
- Retained the ForeverRet MIT notice. Added nine regression suites, direct reference replay for three role builders, local panel rendering and archived benchmark measurements.
