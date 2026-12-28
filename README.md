<div align="center">

<img src="pictures/icon.png" alt="TempoPaladin gold hammer" width="82">

# TempoPaladin 17.0.0

**Combat and leveling guidance for Paladins in WoW Forever**

[**⬇ Download 17.0.0**](https://github.com/Fict513/TempoPaladin/releases/download/v17.0.0/TempoPaladin-17.0.0-WoW-Forever.zip)  ·  [Illustrated guide](GUIDE.md)  ·  [Release notes](https://github.com/Fict513/TempoPaladin/releases/tag/v17.0.0)

</div>

TempoPaladin shows one main spell icon to help you decide **what to press next**. Auto leveling adjusts the advice as enemies join a fight, your mana drops or your gear changes. You choose your target, move and cast every spell yourself.

## New in 17.0 · Fight review

Open **Replay → Fight review** or type `/tpal review` after combat. The timeline shows your prompt, its first forecast, what you cast and a condition that changed the advice. Here, Consecration would have left 50 mana against a reserve of 90.

<img src="pictures/timeline.png" alt="Simulated timeline showing why Consecration would leave 40 less mana than the healing reserve" width="720">

- [Review an Echo swap](GUIDE.md#inspect-a-twist) with `/tpal echoes`. Check the new seal, swing, old stack and return separately.
- [Compare Fast and Mana saving](GUIDE.md#compare-fast-and-mana-saving) with `/tpal study` after comparable leveling pulls.
- [Copy an anonymous decision sample](GUIDE.md#capture-a-reproducible-decision) for offline replay. Capture starts off. Nothing is shared automatically.

Advanced forecasts now account for Judgement becoming ready between global actions. Holy Shock and single-target Consecration now count toward eligible cue scores.

## Combat settings

Open **`/tpal tuning`** between pulls. Choose **Echo & seals** for Fast or Mana saving twists, **Rotation** for separate role thresholds, or **HUD layout** to move and scale the swing, proc and reminder displays.

<img src="pictures/twist.png" alt="Echo settings with twist mode, threshold, phase cues and sound" width="720">

- [Seal twisting](GUIDE.md#seal-twisting) explains UNLEASH, HIT and RETURN.
- [Rotation and forecasts](GUIDE.md#rotation-and-forecasts) explains when an expected next spell changes.
- [Group tools](GUIDE.md#group-tools) covers optional PallyPower requests, ForeverPower assignments and manual blessing and dispel buttons. Sync and secure buttons start off.
- [Supply check](GUIDE.md#supply-check) covers missing and expiring effects and custom items.

[Changelog](docs/CHANGELOG.md) · [Installation and rollback](docs/INSTALL.md) · [Test results](docs/VALIDATION.md) · [Feature comparison](docs/COMPARISON.md)

## 📦 Install in three steps

1. **Close WoW** and [back up your existing addon and character saves](docs/INSTALL.md). Download [the installable ZIP](https://github.com/Fict513/TempoPaladin/releases/download/v17.0.0/TempoPaladin-17.0.0-WoW-Forever.zip). The source archives are for development.
2. **Extract the ZIP** and copy the **TempoPaladin** folder into `World of Warcraft\_forever_\Interface\AddOns\`. If updating, move your previous TempoPaladin folder outside AddOns first. Keep your **WTF** folder for your settings.
3. **Start WoW Forever.** At character selection, click **AddOns**, enable **TempoPaladin** and log in on your Paladin. Type `/tpal check` in chat. Look for **TempoPaladin 17.0.0 loaded**.

> **Already using 16.1.0?** Your Auto setting carries over. New characters start with Auto enabled. When upgrading from an older version or loading a profile saved before 16.1, use `/tpal auto on` to enable it for that Paladin.

<details>
<summary>📂 Check the folder if the addon is missing</summary>

Open **TempoPaladin** once. You should see **TempoPaladin.toc** right there.

```text
World of Warcraft
└── _forever_
    └── Interface
        └── AddOns
            └── TempoPaladin
                ├── TempoPaladin.toc
                ├── Main.lua
                ├── Guides.lua
                └── Media
```

If you see a second **TempoPaladin** folder inside the first one, move the inner folder directly into **AddOns**. Restart the game after fixing the folder.

</details>

## 🛡️ Try your first pull

1. Type **`/tpal`** outside combat or click the gold hammer on your minimap. Look for **Auto leveling** highlighted on **Overview**.
2. Click **Unlock HUD**, drag the spell icon to a comfortable spot, then click **Lock HUD**.
3. Target a hostile creature. Follow the aura, blessing and seal reminders, then start attacking. A **dim seal** means keep swinging. A **bright spell** is the next ability to consider.
4. Type `/tpal auto` to see the current plan and `/tpal why` to see what prompted the icon.

<img src="pictures/overview.png" alt="Overview with Auto leveling selected and the Unlock HUD button below the current setup" width="720">

*The pictures show the addon’s panel layout with simulated data and a substitute font. The hammer stands in for your spell icon.*

## Leveling guides

Open **`/tpal guides`** between fights. Leave **Combat role** on **Auto** to follow your learned spells and equipped shield. You can browse a different talent plan without switching your combat role.

<img src="pictures/guides.png" alt="Leveling guides with combat role, spell key, rank and trainer controls" width="720">

**At level 10**, open **Talents** and choose a path. For solo melee leveling, try **Retribution**. The highlighted row shows the point suggested for your level. Check your own talent tree before spending it. **My level** returns to that row and **Level 60** shows the finished build.

<img src="pictures/plan.png" alt="An example Retribution plan highlights Seal of Command at level 20" width="720">

**At the trainer**, check `/tpal training` for upgrades. Visit the trainer to record visible prices, then use `/tpal trainer` to review them. After training, type `/tpal ranks` to find old ranks on your bars. Keep any lower ranks you still use. TempoPaladin leaves your buttons in place.

<details>
<summary>🎒 Find gear and check your bags</summary>

Open **Gear** or type `/tpal gear ret`. Click an item for its source. **Alternates** shows other options where available. The green **Equipped** label marks matches.

<img src="pictures/gear.png" alt="Pre-raid gear suggestions by slot with sources and an Alternates button" width="720">

Open **Bags** with `/tpal raidcheck` for consumables. Type `/tpal reagents` to check your Symbols.

</details>

<details>
<summary>🛡️ Set up group dispels and threat</summary>

Open **Group** with `/tpal party`. Choose **Preview dispels** to see example slots. Use `/tpal raidtest` to close the preview. Enable **Group dispels** for live cues. **P** means poison, **D** means disease and **M** means magic. Use your regular spell keys or enable the optional click buttons outside combat. Each spell requires your input.

<img src="pictures/party.png" alt="Group controls with dispel preview, threat settings, off-tank mode and blessing check" width="720">

See [group settings and limits](GUIDE.md#group-tools) before turning on taunt hints.

</details>

## ⚡ What changes automatically?

| During play | What you’ll see |
| --- | --- |
| An ordinary pull or a boss | Balanced advice for regular enemies and a longer opener for a recognized boss. |
| Extra attackers join | Pack advice for two confirmed nearby attackers with a shield, or three otherwise. Check for nearby enemies before using area damage. |
| Health or mana drops | Sustain advice to protect recovery. Auto returns to Balanced when you recover. |
| You swap weapons | Auto rechecks the weapon when choosing or refreshing a damage seal. |
| You level up | After combat, look for trainer upgrades, a suggested talent point and relevant class quest reminders. |

**For automatic pack detection**, show enemy nameplates and leave **Targets** on **Auto**. Use `/tpal targets auto` to clear a previous count. Hidden or incomplete readings can prevent pack advice.

<img src="pictures/strategy.png" alt="Strategy panel showing Targets set to Auto and Auto leveling switched on" width="720">

**Prefer manual control?** Type `/tpal auto off` to return to your saved fight type and strategy. Choosing a preset such as **Pack** or **Speed Leveling** also turns Auto off. Your seal preference and Hold still apply while Auto is on.

## ✨ Try Cadence when you’re ready

The normal leveling guide works immediately. **Personalized advice starts off.** To try the comparison, type `/tpal cadence shadow`, then play as usual. Open `/tpal cadence` between fights.

<img src="pictures/cadence.png" alt="Cadence panel with Shadow selected between Off and Live advice, and Adaptive as the current goal" width="720">

| Choose | What happens |
| --- | --- |
| **Off** | You see the regular Paladin recommendation. |
| **Shadow** | You keep the regular icon while Cadence compares fights where you opened with Judgement or Holy Strike. |
| **Live advice** | Cadence can suggest Holy Strike first if repeated results support it and both spells are safe to spend mana on. |

**Leave the goal on Adaptive for solo leveling.** The panel can stay in learning mode for a while. It needs at least 12 similar kills per choice and three completed shadow checks. There is no need to force a spell to fill a counter.

**Your data stays on your character.** The separate **Record pulls** switch starts on. It keeps up to 4,096 comparisons locally for up to 30 days. Use `/tpal playbook off` to stop recording and disable personal advice. Use `/tpal playbook clear confirm` to erase those comparisons.

## 🧭 Find the tool you need

| I want to… | Type in chat |
| --- | --- |
| See the current fight type and strategy | `/tpal auto` |
| Understand the current icon | `/tpal why` |
| Check my talent plan | `/tpal plan` |
| Show a key for the suggested spell rank | `/tpal keyHints on` |
| Find my next trainer upgrade | `/tpal training` |
| Get a quieter display | `/tpal cockpit minimal` |
| See my XP per hour | `/tpal pace` after at least one minute |
| Review the latest pull | `/tpal review` |
| Inspect an Echo attempt | `/tpal echoes` |
| Compare twisting modes | `/tpal study` |
| See an earlier fight | `/tpal panel replay`, then **Older** |
| Compare weapons or rotations | `/tpal workshop help` |
| Make the icon visible again | `/tpal on`, then `/tpal center` and `/tpal lock` |

<details>
<summary>🖼️ See the Pace and Cockpit panels</summary>

Start a named route with `/tpal pathfinder westfall`. Choose **Quest** or **Grind**, play for a few minutes, then open **Pace**. Rest and travel count toward your time.

<img src="pictures/pace.png" alt="Pace showing an example Westfall route, XP per hour and time to level" width="720">

Open **Cockpit** for the layout and warning switches. In **Advanced**, smaller icons show possible follow-ups. Always check the main icon after each action.

<img src="pictures/cockpit.png" alt="Cockpit with Classic, Minimal and Advanced layouts and switches for warnings and timers" width="720">

</details>

## 🔧 Help and compatibility

**WoW Forever · Interface 16001**. The installable ZIP passed static checks and 35 offline Lua test suites, including 2,880 Auto leveling decisions across levels 1–60. Live gameplay and leveling speed remain unverified. A missing or restricted reading can leave the icon blank.

[Full guide and commands](GUIDE.md) · [Report a problem](https://github.com/Fict513/TempoPaladin/issues/new) · [Revision 2](https://github.com/Fict513/TempoPaladin/releases/tag/v16.1.0-r2) · [Offline handbook](https://github.com/Fict513/TempoPaladin/releases/download/v17.0.0/TempoPaladin-17.0.0-Guide.html) · [Source and tests](https://github.com/Fict513/TempoPaladin/releases/download/v17.0.0/TempoPaladin-17.0.0-Source.zip)

When reporting a problem, include the version shown by `/tpal check`, what happened and any Lua error. Remove character and account details first.


Includes data and behavior adapted from **ForeverRet 1.2.0** by Sebastian. [MIT license](TempoPaladin/ForeverRet-LICENSE.txt).
