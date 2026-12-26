<div align="center">

<img src="pictures/icon.png" alt="TempoPaladin gold hammer" width="82">

# TempoPaladin 16.0.0 · Cadence

**A leveling guide for Paladins in WoW Forever**

[**⬇ Download the addon ZIP**](https://github.com/Fict513/TempoPaladin/releases/download/v16.0.0/TempoPaladin-16.0.0-WoW-Forever.zip)  ·  [Release notes](https://github.com/Fict513/TempoPaladin/releases/tag/v16.0.0)  ·  [All commands](GUIDE.md)

</div>

TempoPaladin shows one main spell icon to help you decide **what to press next**. It checks the spells you know, your seal, your mana and your health. You choose the target and press every key yourself.

## 📦 Install in three steps

1. **Close WoW** and [download TempoPaladin-16.0.0-WoW-Forever.zip](https://github.com/Fict513/TempoPaladin/releases/download/v16.0.0/TempoPaladin-16.0.0-WoW-Forever.zip). Skip the two automatic **Source code** downloads.
2. **Extract the ZIP** and copy the **TempoPaladin** folder into `World of Warcraft\_forever_\Interface\AddOns\`. If updating, move the previous addon folder outside AddOns first. Keep your **WTF** folder for your settings.
3. **Start WoW Forever**. At character selection, click **AddOns**, enable **TempoPaladin** and log in on your Paladin. Type `/tpal check` in chat. Look for **TempoPaladin 16.0.0 loaded**.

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

## 🛡️ Start your first fight

1. Open the gold hammer on the minimap or type **`/tpal`** outside combat.
2. Choose **Leveling**. Leave **Balanced** selected under **Strategy**. You can set both at once with `/tpal start balanced`.
3. Click **Unlock HUD**, drag the spell icon where you want it, then click **Lock HUD**.
4. Target a hostile creature. Follow any aura, blessing or seal reminders and start attacking. A **dim seal** means keep swinging. A **bright spell** is the next action to consider.

<img src="pictures/overview.png" alt="Overview with Leveling selected, a 10 percent mana floor and Unlock HUD at the bottom left of the settings area" width="720">

*The pictures use the addon's panel layout, sample values and a substitute font. The hammer stands in for a spell icon. Your learned spells and numbers will vary.*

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

**WoW Forever · Interface 16001 · Prerelease.** The ZIP passed offline checks. Live gameplay is still unverified. Simulation results are estimates. A missing or restricted reading can leave the icon blank.

[Full guide and commands](GUIDE.md) · [Report a problem](https://github.com/Fict513/TempoPaladin/issues/new) · [Previous public release](https://github.com/Fict513/TempoPaladin/releases/tag/v2.0.0)

When reporting a problem, include the version shown by `/tpal check`, what happened and any Lua error. Remove character and account details first.
