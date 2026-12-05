# ECHOES OF THE LAST — Godot 4.7 prototype

An early playable vertical slice for the survival / exploration concept. This is **not a finished commercial release**: it contains one short chapter, placeholder geometric art, and no multiplayer, full campaign, content pipeline, or release QA.

## Run
1. Install Godot 4.7 or newer.
2. Clone/download this branch and open `project.godot` in Godot Project Manager.
3. Press **F6** or **Run Project**.

## Controls
- **WASD / arrow keys** — move
- **E** — collect nearby items; repair the train when carrying the required parts
- **Q** — spend Echo energy to switch timeline
- **F5** — save
- **F9** — load

## Demo objective
Collect two metal parts in the present and two Echo shards in the Echo timeline. While Echo is active, the Repeater can hunt and damage the player. Return to the train and press **E** to repair its engine and finish the demo.

## Important status
The reported parser error came from an incorrectly indented `if/else` block in `scripts/main.gd`; that function has been rewritten with valid block indentation. The project configuration was also corrected for Godot 4.7. This repository change has not been run through the Godot editor or export pipeline in this environment, so please open it in Godot and check the Output panel before treating it as verified. It is a prototype, not a release-ready full game.
