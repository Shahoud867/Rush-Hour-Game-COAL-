# 🚖 Rush Hour Taxi Game (x86 Assembly)

![Rush Hour Taxi Game Banner](assets/game_banner.png)

A fully-featured, terminal-based **2D grid arcade game** written in **x86 Assembly Language** using the **MASM (Microsoft Macro Assembler)** compiler and the **Irvine32 library**. This project was developed as a term project for the **Computer Organization and Assembly Language (COAL) Lab** course.

The game challenges players to navigate a taxi through a randomized city grid to pick up passengers and deliver them to their designated destinations while avoiding obstacles, dodging dynamic NPC traffic, and beating game mode constraints.

---

## 🎮 Game Modes

1. **Career Mode**: Deliver a target of 5 passengers successfully. Each delivery increases game speed and traffic difficulty.
2. **Time Mode**: A high-pressure 60-second challenge to score as many points as possible.
3. **Endless Mode**: Play indefinitely to test your reflexes and build an unbeatable highscore.

---

## 🛠️ Game Controls & Keybinds

| Key | Action | Description |
| :--- | :--- | :--- |
| **`W`** | Move Up | Move the taxi one cell up on the grid. |
| **`S`** | Move Down | Move the taxi one cell down on the grid. |
| **`A`** | Move Left | Move the taxi one cell left on the grid. |
| **`D`** | Move Right | Move the taxi one cell right on the grid. |
| **`SPACE`** | Interact | Pick up a waiting passenger or drop them off at their destination. |
| **`P`** | Pause / Resume | Freeze the game loop and NPC movement. |
| **`J`** | Quick Save | Serialize the current game state to `savegame.dat`. |
| **`ESC`** | Quit | Exit back to the main console menu. |

---

## 🔣 Terminal Symbol Legend

| Character | Represents | Console Color | Description |
| :---: | :--- | :---: | :--- |
| **`@`** | Taxi Cab | Yellow / Red | The player-controlled taxi. Color matches the chosen configuration. |
| **`.`** | Road Path | White | Accessible pathways for movement. |
| **`#`** | Building | Gray | Obstruction tile. Inaccessible to taxi, passengers, and NPC cars. |
| **`P`** | Passenger | Green | Waiting passenger. Must stand adjacent to interact. |
| **`D`** | Destination | Cyan / Green | Target drop-off cell. Highlights in green when the corresponding passenger is inside the taxi. |
| **`C`** | NPC Car | Magenta | Dynamic moving vehicle. Hits result in score penalties. |
| **`X`** | Obstacle | Red | Static roadblocks. Hits result in score penalties. |
| **`B`** | Bonus | Yellow | Randomly spawns. Gives `+10` bonus points upon pickup. |

---

## 📐 System Architecture & Logic Flow

### 1. Board Generation & Connectivity Check (Flood Fill)
To ensure the randomized layout is fully playable, the generation engine executes a recursive **Flood-Fill Algorithm** (similar to Depth First Search) starting from the taxi spawn point `(0,0)`:
- Mark cells as visited dynamically.
- Check if at least 75% of total road cells are accessible.
- Explicitly verify that the corners `(19,0)`, `(0,19)`, and `(19,19)` are fully reachable.
- If connectivity fails, the engine automatically runs a fallback algorithm to generate a guaranteed open grid.

```mermaid
graph TD
    A[Start Generation] --> B[Fill Grid with Roads]
    B --> C[Place Buildings & Obstacles Randomly]
    C --> D[Run Recursive Flood Fill from 0,0]
    D --> E{Are Corners Reachable & Roads > 75%?}
    E -- Yes --> F[Initialize Taxi & Entities]
    E -- No --> G[Generate Fallback Open Grid]
    G --> F
    F --> H[Draw Board Matrix]
```

### 2. Main Game Loop Structure
The game loop runs at a fixed tick rate using the system timer (`GetMsecCount`):
- **Input Phase**: Read console input asynchronously (non-blocking).
- **Update Phase**: Update positions of NPC cars, verify collisions, decrement timers, and handle scoring.
- **Render Phase**: Redraw changed characters dynamically to prevent screen flickering.

### 3. Highscores & Save System (File Serialization)
The game interfaces directly with the Windows API via Irvine32 file handlers to read and write:
- **`highscores.txt`**: Stores the Top 10 scoreboard entries consisting of names, scores, and dates.
- **`savegame.dat`**: Serializes player position, current score, chosen taxi color, difficulty settings, and active passenger status.

---

## 🔧 Building and Running

### Prerequisites
- **Microsoft Visual Studio** (with C++ Desktop Development tools installed)
- **MASM (Microsoft Macro Assembler)**
- **Irvine32 Library** (set up in `C:\Irvine`)

### Compilation Steps
1. Clone this repository:
   ```bash
   git clone https://github.com/Shahoud867/Rush-Hour-Game-COAL-.git
   cd Rush-Hour-Game-COAL-
   ```
2. Open the project in Visual Studio.
3. Configure the Project Properties to link with `Irvine32.lib` and locate `Irvine32.inc`.
4. Build the solution (Shortcut: `Ctrl + Shift + B`).
5. Run the generated executable.

---

## 🎨 Visual Design Assets
The game is styled using high-contrast foreground colors in the Windows Console Host environment to simulate vintage arcade terminals. 

*Designed with 🕹️ retro gaming aesthetics in mind.*
