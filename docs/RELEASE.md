# TempoPaladin 17.0.0 · Fight review

**WoW Forever · Interface 16001**

After a pull, open **Replay → Fight review** or type `/tpal review`. See which spell was recommended, what was expected next, what you cast and which condition changed the advice. If Consecration would have spent mana reserved for a heal, the panel shows the arithmetic. The Classic combat HUD stays familiar.

### Try these after combat

- `/tpal echoes` shows a seal swap, swing and stack timeline. A timeout, missing reading or observed avoidance is never credited as damage.
- `/tpal study` compares Fast and Mana saving after enough similar leveling pulls. It keeps your choice of mode.
- `/tpal capture on` before a pull enables local diagnostic samples. After combat, use `/tpal export` to copy a fixture for the offline replay tool. `/tpal capture off` clears samples. This feature starts off and sends nothing.

### Also fixed

Judgement can appear between global actions in the Advanced forecast. The Echo wait still applies. Eligible Holy Shock and single-target Consecration casts now count in cue scores. The score shows different choices separately.

### Upgrade and testing

Download **TempoPaladin-17.0.0-WoW-Forever.zip** for the addon. With WoW closed, back up the existing folder and character saves. Extract a single TempoPaladin folder under the Forever AddOns directory. Run `/tpal check` after a full restart. The new schema preserves profiles and valid saved learning. To roll back, close WoW and restore both the prior folder and matching character saves.

The source bundle includes the offline harness, anonymous replay tool, guide, comparison and raw results. **35 offline suites passed.** The sampled reference checks covered 32 Echo observations, two cooldown cases and 15 role decisions. Long-session CPU and retained memory were higher than in 16.2 RC1. Capture is optional.

Live loading, protected clicks, native displays, real swing timing, sound and assignment sync still need testing. The offline tests cannot establish live DPS or frame rate. Players control every action.

Thanks to Sebastian for ForeverRet 1.2.0. The MIT notice is included.
