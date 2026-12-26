<div align="center">

<img src="pictures/icon.png" alt="TempoPaladin gold hammer" width="82">

# TempoPaladin 16.1.0 · Auto leveling

**A leveling guide for Paladins in WoW Forever**

[**⬇ Download the addon ZIP**](https://github.com/Fict513/TempoPaladin/releases/download/v16.1.0/TempoPaladin-16.1.0-WoW-Forever.zip)  ·  [Release notes](https://github.com/Fict513/TempoPaladin/releases/tag/v16.1.0)  ·  [Full guide and commands](GUIDE.md)

</div>

TempoPaladin shows one main spell icon to help you decide **what to press next**. Auto leveling adjusts the advice as enemies join a fight, your mana drops or your gear changes. You choose your target, move and cast every spell yourself.

## 📦 Install in three steps

1. **Close WoW** and [download TempoPaladin-16.1.0-WoW-Forever.zip](https://github.com/Fict513/TempoPaladin/releases/download/v16.1.0/TempoPaladin-16.1.0-WoW-Forever.zip). Skip GitHub’s two **Source code** archives.
2. **Extract the ZIP** and copy the **TempoPaladin** folder into `World of Warcraft\_forever_\Interface\AddOns\`. If updating, move your previous TempoPaladin folder outside AddOns first. Keep your **WTF** folder for your settings.
3. **Start WoW Forever.** At character selection, click **AddOns**, enable **TempoPaladin** and log in on your Paladin. Type `/tpal check` in chat. Look for **TempoPaladin 16.1.0 loaded**.

> **Upgrading from an earlier version?** Type `/tpal auto on` once on each Paladin that should use Auto. New characters with no saved settings start with it enabled. Loading a profile saved before 16.1 turns Auto off, so use the command again after loading one.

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

## ⚡ What changes automatically?

| During play | What you’ll see |
| --- | --- |
| An ordinary pull or a boss | Balanced advice for regular enemies and a longer opener for a recognized boss. |
| Extra attackers join | Pack advice for two confirmed nearby attackers with a shield, or three otherwise. Check for nearby enemies before using area damage. |
| Health or mana drops | Sustain advice to protect recovery. Auto returns to Balanced when you recover. |
| You swap weapons | Auto rechecks the weapon when choosing or refreshing a damage seal. |
| You level up | A brief reminder after combat lists up to three trainer upgrades when available. |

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
| Find my next trainer upgrade | `/tpal training` |
| Get a quieter display | `/tpal cockpit minimal` |
| See my XP per hour | `/tpal pace` after at least one minute |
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

**WoW Forever · Interface 16001**. The installable ZIP passed static checks and 17 offline Lua test suites, including 2,880 Auto leveling decisions across levels 1–60. Live gameplay and leveling speed remain unverified. A missing or restricted reading can leave the icon blank.

[Full guide and commands](GUIDE.md) · [Report a problem](https://github.com/Fict513/TempoPaladin/issues/new) · [Previous version](https://github.com/Fict513/TempoPaladin/releases/tag/v16.0.0)

When reporting a problem, include the version shown by `/tpal check`, what happened and any Lua error. Remove character and account details first.
