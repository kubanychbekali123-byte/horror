# School Horror 3D

## Game Concept
**School Horror 3D** is a 3D first-person survival horror and parkour game. The player explores a dark school building to collect 5 randomly spawned keys and overcome parkour obstacles in order to escape, while avoiding two monsters patrolling different halves of the school.

## Current Progress
- [x] First-person player movement, camera look, and jumping controls (`WASD`, `Space`)
- [x] Sprint with stamina bar (`Shift`), toggleable flashlight (`F`), and door interaction (`E`)
- [x] 3D dark school hallway environment and elevated parkour obstacle course
- [x] Two monster enemies with patrolling and player-chasing behavior (each guarding one half of the school)
- [x] Game sound effects and audio
- [x] HUD displaying key counter (`0/5` to `5/5`), stamina bar, and control hints
- [x] Random key spawning system (keys spawn across the map and can be collected, though a rare bug allows a key to spawn inside an unreachable room)
- [ ] Escape door unlock condition and win/lose screens
- [ ] Main menu and pause menu

## Prototype Screenshots

<img width="584" height="329" alt="Screenshot 2026-12-18 at 08 03 38" src="https://github.com/user-attachments/assets/9bf485e8-5aa4-4982-aa2d-99f74b9e5e77" />
)
*Navigating the elevated dark parkour platforms after collecting all 5 keys.*

<img width="579" height="333" alt="Screenshot 2026-12-18 at 08 06 55" src="https://github.com/user-attachments/assets/c7b02823-0def-441a-b5f3-a01124353946" />
)
*Exploring the dimly lit school corridor while searching for the remaining keys.*

## How One Feature Works
- **Feature:** First-Person Movement and Jumping
- **File Path:** `scripts/player.gd`
- **Controlling Function:** `_physics_process(delta)`
- **Trigger:** Runs automatically every physics frame and listens for keyboard input (`W`, `A`, `S`, `D` for movement, `Space` for jumping) and mouse motion for camera rotation.
- **How It Works & What the Player Sees:** The function reads the directional input vector, aligns it with the camera's orientation, applies gravity while the player is airborne, and executes `move_and_slide()` on the `CharacterBody3D` node. On screen, the player experiences smooth first-person navigation through the dark school corridors and can jump across parkour platforms.
- **Predicted Change:** If the `SPEED` variable is increased from `5.0` to `10.0`, the player will move twice as fast, making it much easier to outrun the monsters, but significantly harder to control landings on narrow parkour platforms.

## Semester 2 Roadmap

| Feature | Description | Priority |
| :--- | :--- | :--- |
| Fix Key Spawn Bounds | Restrict random key spawn points to valid rooms inside the school so keys never appear in the unreachable room | High |
| Win/Lose Screens & Exit | Add a jump scare game-over screen, final escape door unlock logic, and a victory screen when all 5 keys are collected | High |
| Flashlight Battery Limit | Add a battery drain and recharge mechanic to the existing flashlight so the player must manage light in dark corridors | Medium |
| Monster AI & Audio Polish | Improve monster pathfinding around corners and add dynamic chase music and footstep sound cues | Medium |
| Main Menu & Settings | Create a start screen with play, mouse sensitivity settings, and quit buttons | Low |
