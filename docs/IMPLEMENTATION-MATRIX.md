# Implementation matrix · 17.0.0

| Check | Implementation | Evidence and limits |
|---|---|---|
| 01 | Original source and install archive digests checked. Baseline extracted separately. | Baseline log, original probe, red regression log and corrected probe in [validation](VALIDATION.md) |
| 02 | Precision tracks global and off-GCD earliest times. Reports uses the same eligible spell keys on both sides. | maintenance162, combat162queue, combat162, combat162roles and studio. Backport patch contains only the two 16.2 fixes and regression. |
| 03 | Main and Reports feed a bounded Review history. ReviewPanel shows a highlighted transition and arithmetic. | review17 covers reserve, control, movement, cooldown, emergency, Hold, unavailable data, cast, target and second pull. Causes describe observed conditions. |
| 04 | Automatic and Precision supply swap, swing and avoidance evidence to Review. | echo17, combat162 and study17. Real ordering and latency remain open. |
| 05 | Momentum, Cadence, Routes and TwistStudy compare comparable completed pulls by context, reward and pair. | study17 exercises 22 simulated characters. These observations cannot establish causality. |
| 06 | Diagnostics whitelists decision inputs. ReviewPanel provides a local text field. tools/replay17.lua decodes plain data. | export17, decisions17 and the sample fixture. Personal history never leaves the addon. Verify real clipboard behavior. |
| 07 | Settings adds character consent in schema 170. Profiles remain separate. The new page shares the gilded widgets. | release162, export17, controls, studio, review17, progression, automatic, cadence, momentum and workshop |
| 08 | Party avoids repeated solo roster redraws. Paladin reuses Echo ID lists and avoids repeated checks of already validated numbers. Review uses circular storage. Reports reuses icon rows. Benchmarks use the same harness in separate extracted archives. | See [measurements](VALIDATION.md). Live CPU, memory and responsiveness remain open. |
| 09 | validate.py and deliver.py build deterministic independent ZIPs and an offline guide. | Integrity checks include every file, image, XML, TOC reference, texture, notice and link. |
| 10 | The 17.0.0 runtime differs from the tested candidate only in its TOC version. No new game automation. | See [installation and rollback](INSTALL.md). The in-game checks remain open. |

## Development sequence

1. Checked source provenance, ran the original suite and reproduced both discrepancies. Added a failing test, then separated the maintenance changes.
2. Added review, diagnostics and matched-pull comparison. A reversed or interrupted Echo sequence exposed stale avoidance state. The corrected tests distinguish a short clock, a target avoidance and a new confirmed swing.
3. Profiled the isolated Lua harness. Kept the guarded API reads and immediate primary update, then measured all four configurations. See the validation chapter for exact costs.
