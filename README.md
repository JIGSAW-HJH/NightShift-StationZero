<div align="center">

![NIGHT SHIFT: STATION ZERO — SCADA operator terminal](assets/station-zero-banner.svg)

# NIGHT SHIFT: STATION ZERO

**The station is operational. Your shift has begun.**

A **SCADA-inspired, sci-fi engineering management game** where every second counts — maintain critical systems, contain cascading faults, and survive the night shift.

[![Play on itch.io](https://img.shields.io/badge/PLAY%20ON-ITCH.IO-FA5C5C?style=for-the-badge&logo=itchdotio&logoColor=white)](https://j1gs4w.itch.io/nightshiftstationzero)
[![Windows](https://img.shields.io/badge/PLATFORM-WINDOWS%2064--BIT-2679AE?style=for-the-badge&logo=windows&logoColor=white)](https://j1gs4w.itch.io/nightshiftstationzero)
[![Godot](https://img.shields.io/badge/ENGINE-GODOT%204.7-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)](https://godotengine.org/)

![Game Off 2026](https://img.shields.io/badge/GAME%20OFF-2026-162A3B?style=flat-square)
![Theme SHIFT](https://img.shields.io/badge/THEME-SHIFT-27B7C8?style=flat-square)
![Genre](https://img.shields.io/badge/GENRE-ENGINEERING%20SIMULATION-162A3B?style=flat-square)
![Source licence](https://img.shields.io/badge/CODE%20LICENCE-MIT-58C6A2?style=flat-square)

**[DOWNLOAD THE GAME](https://j1gs4w.itch.io/nightshiftstationzero)** · **[PLAYER GUIDE](PLAYER-README.md)** · **[SOURCE CODE](https://github.com/JIGSAW-HJH/NightShift-StationZero)**

</div>

---

## `01` / YOUR SHIFT BEGINS

> **OS/07 — ORBITAL ENGINEERING NETWORK**  
> **SECURE OPERATOR TERMINAL / STATION ZERO**

You're the on-duty engineer aboard a remote orbital station. Your mission sounds simple: **keep life support, cooling and communications operational until shift handover.**

But power is limited. Circuit breakers trip. Equipment wears down. Reactor temperature climbs. The atmosphere becomes unstable. Before long, a routine shift turns into a chain of decisions where restoring one system may put another at risk.

**Read the instruments. Balance the loads. Investigate the alarms. Keep the station alive.**

## `02` / THE SYSTEMS UNDER YOUR CONTROL

| System | Engineering challenge |
|:--|:--|
| ⚡ **Power distribution** | Allocate a finite reactor supply between life support, cooling and communications; bring the emergency battery online when needed. |
| 🔌 **Electrical protection** | Track the live bus diagram, identify power deficits, and reset tripped breakers. |
| 🌡️ **Thermal management** | Monitor reactor temperature and manage cooling-pump operation. |
| 🫁 **Habitat atmosphere** | Maintain oxygen and cabin pressure, and respond to leaks. |
| 🔧 **Diagnostics & maintenance** | Inspect equipment, run diagnostic tests, perform preventative service and manage spare parts. |
| 🚨 **Incident response** | Acknowledge warnings, track simultaneous faults and contain compound emergencies. |

### Built for operators who enjoy a challenge

- **Progressive shifts:** new engineering responsibilities unlock as your campaign advances.
- **A live SCADA-style dashboard:** power, integrity, alarms, subsystem pages and a single-line electrical diagram.
- **Operator progression:** performance grades, engineering achievements and a campaign operations archive.
- **Three difficulty profiles:** Relaxed, Standard and Challenge.
- **Save and resume:** persistent campaign saves with backup and recovery support.
- **Procedural sound:** machinery ambience, relay feedback and warning alarms.

## `03` / THE CONTROL ROOM

```text
┌────────────────────── OS/07 • SECURE OPERATOR TERMINAL ──────────────────────┐
│ NIGHT SHIFT / STATION ZERO                   SHIFT STATUS: ON DUTY           │
├───────────────────────────────────────────────────────────────────────────────┤
│  REACTOR 6/6U             EMERGENCY BATTERY 100%            ALL SYSTEMS OK  │
│                                                                               │
│  LIFE SUPPORT  [2U]      REACTOR COOLING [2U]       COMMS [2U]            │
│                                                                               │
│  BUS + AUX  | THERMAL | ATMOSPHERE | INCIDENTS | ALARMS | DIAGNOSTICS | MAINT │
│                                                                               │
│  [REACTOR] ──────────────── [MAIN BUS] ────────┬───── LIFE SUPPORT          │
│                                               ├───── COOLING               │
│                                               └───── COMMUNICATIONS        │
└───────────────────────────────────────────────────────────────────────────────┘
```

*Stylised terminal overview. See the [itch.io page](https://j1gs4w.itch.io/nightshiftstationzero) for the playable Windows release.*

## `04` / DOWNLOAD & PLAY

<div align="center">

### **Ready to take the night shift?**

[![Get the Windows release](https://img.shields.io/badge/GET%20THE%20WINDOWS%20RELEASE-ITCH.IO-FA5C5C?style=for-the-badge&logo=itchdotio&logoColor=white)](https://j1gs4w.itch.io/nightshiftstationzero)

</div>

1. Download the Windows ZIP from **[itch.io](https://j1gs4w.itch.io/nightshiftstationzero)**.
2. Extract the ZIP to a folder.
3. Double-click **`NightShift_StationZero.exe`**.

**Platform:** Windows 64-bit. **No Godot installation is required** for the exported game.

For default controls, gameplay tips and installation help, read **[PLAYER-README.md](PLAYER-README.md)** or use the in-game **Operator Briefing** / **How to Play** screens.

<details>
<summary><strong>⌨️ Quick-reference keyboard controls</strong></summary>

| Keys | Operation |
|:--|:--|
| `Q` / `A` | Life support power up / down |
| `W` / `S` | Cooling power up / down |
| `E` / `D` | Communications power up / down |
| `B` | Emergency battery |
| `1` / `2` / `3` | Reset circuit breakers |
| `T` | Auxiliary stabiliser |
| `P` | Cooling pump mode |
| `G` | Oxygen generator mode |
| `H` | Cabin pressure seal |
| `J` | Incident containment |
| `F` | Jump to most urgent fault |
| `C` | Acknowledge alarms |
| `M` | Mute / unmute |
| `Esc` | Pause / menu |

Controls can be changed in the game settings.

</details>

## `05` / BUILD FROM SOURCE

The game is built in **Godot 4.7**, using **GDScript**.

```bash
git clone https://github.com/JIGSAW-HJH/NightShift-StationZero.git
```

Open the cloned repository's **`project.godot`** in the Godot 4.7 Project Manager, then press **F5** to run the game.

<details>
<summary><strong>📁 Repository layout</strong></summary>

```text
NightShift-StationZero/
├── assets/
│   └── station-zero-banner.svg   # GitHub README artwork
├── scenes/                     # Godot scenes
├── scripts/                    # Gameplay, UI and procedural audio
├── project.godot               # Godot project configuration
├── README.md                   # Project showcase (this file)
├── PLAYER-README.md            # Player installation and control guide
├── LICENSE                     # MIT source-code licence
└── ASSET-LICENSE.md            # Separate creative-asset terms
```

</details>

## `06` / GAME OFF 2026

Created for **GitHub Game Off 2026**, under the theme **SHIFT**.

The theme shapes both the structure of the game and the player's experience: every shift introduces new challenges, changing priorities, and greater responsibility for the station's survival.

**Developer:** [JIGSAW-HJH](https://github.com/JIGSAW-HJH)  
**Engine:** Godot 4.7  
**Genre:** Sci-fi / Engineering Management / Simulation  
**Playable build:** [j1gs4w.itch.io/nightshiftstationzero](https://j1gs4w.itch.io/nightshiftstationzero)

### AI assistance disclosure

Generative AI (OpenAI ChatGPT) was used as a development assistant for GDScript programming, the SCADA-inspired interface, procedural audio code, game text, debugging and documentation. The developer provided the concept, creative direction, engineering requirements, gameplay decisions, integration and testing.

### Licences and asset rights

- [**MIT License**](LICENSE) — applies to source code and associated code documentation.
- [**Asset Rights**](ASSET-LICENSE.md) — separate terms for game artwork, audio, branding and other creative content.

---

<div align="center">

### **KEEP THE LIGHTS ON. KEEP THE STATION ALIVE.**

[![Play Night Shift: Station Zero](https://img.shields.io/badge/PLAY%20NIGHT%20SHIFT%3A%20STATION%20ZERO-ITCH.IO-FA5C5C?style=for-the-badge&logo=itchdotio&logoColor=white)](https://j1gs4w.itch.io/nightshiftstationzero)

<sub>OS/07 • ORBITAL ENGINEERING NETWORK • SECURE OPERATOR TERMINAL</sub>

</div>
