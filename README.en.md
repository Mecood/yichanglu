# Yiyu Investigation (异域调查录)

English · [简体中文](README.md)

Yiyu Investigation is a top-down 2D mystery exploration sandbox for PC, built with Godot. The current source is the **v0.60.0 mountain-pass playtest candidate**. It covers the inventory-room prologue, phase locking with beacons at the monitoring point, the workshop's light-dependent crate puzzle, shadow and rift suppression in the old courtyard, the first anomalous artifact, Lin Lan's three stages, and the three-tab handbook. See [Development Status](docs/DEV_STATUS.md) for the test results and candidate build details. Packaged builds under `exports/` and QA evidence under `artifacts/` are referenced in the release history as local paths.

## Release history and acceptance

### v0.54.2 — Document reading patch

The v0.54.2 macOS build passed technical and visual acceptance. Ordinary documents use a light ivory parchment panel with a fixed title, 18 px of text clearance, a 6 px scrollbar, and a 44 px Back control outside the parchment. The HUD is hidden during reading. The investigation journal and organizational files retain their existing interfaces.

The manual ZIP is `exports/opening-v0.54.2-candidate/manual/YiyuInvestigation-Opening-macOS.zip`. Its SHA-256 is `4953c8c4c70fa7f761566cd9a21d2fba9b0c8befbbc242b340388ea4c71f8920`. Extract it and open `异域调查录 · 主线开篇候选.app`. App name, bundle identifier, and save identity carry over.

The parent run (1795023330168620000) exported two packages and verified signing, ZIP/PCK boundaries, and standalone startup. The full-chapter replay passed 1,250 checks with zero failures, and an independent cold resume of the resulting save passed 49. The original combined run exited 1 when the release template ignored the external `--script` and entered the chapter replay instead of the document checks. A follow-up QA package compiled the document entry point into the build and reused the original manual and chapter exports.

The follow-up run (1795024230565259000) exited 0, with 168 document checks and seven captures. It verified the QA export, package contents, signatures, ZIP members and modes, the parchment texture and provenance, and 31 matching production bytecode files across all three packages. The release captures were reviewed against the source candidate. Existing player files matched on hash, mode, and modification time. The original failure evidence was retained. See `artifacts/parchment-documents-2026-11-18/release-0.54.2/parchment-entry-fix-01/REPORT.md`. Seven historical differences remain unattributed. Human reading comprehension, native OS input, audio perception, cross-device compatibility, and Apple notarization still await validation.

### v0.54.0 and v0.54.1

v0.54.0 redesigned exploration, dialogue and menus, the investigation journal and ordinary papers, and acquired organizational files. It also introduced a low-contrast paper texture. The release passed 1,250 full-chapter checks and 49 independent cold-resume checks. Review covered 31 matching production bytecode files, signing, ZIP/PCK bounds, imported texture assets, and startup outside the project. The manual ZIP SHA-256 is `73dec1ceb04f4bbf53acae2b4ab70dd511edec9bf50edbdc93fabe16b62d49ef`. The chapter replay ZIP SHA-256 is `58d1c62b9a7f9ff9fb542537f93d114288999bf92ac5af081ef30c4ee65d052f`. Both are under `exports/opening-v0.54.0-candidate/`.

v0.54.1 applied parchment with transparent edges to ordinary notes and messages. Targeted review verified long-text scrolling, focus and return behavior, and rereading from older saves. The manual ZIP SHA-256 is `bffde0ed12c42cd76cdcf141d7adf8d096340817c2b6f8a2d719d5c675b08517`, under `exports/opening-v0.54.1-candidate/manual/`. Run 1794967258940299000 passed 1,250 full-chapter checks and 49 independent cold-resume checks. It verified 31 production bytecode files, signing, ZIP/PCK boundaries, texture imports and provenance, and headless and graphical startup outside the project. Seventeen older ZIPs and two new ZIPs were checked, with zero changes to player files. The original verification exit 1 remains recorded. A separate read-only check confirmed that Godot's stripped-down import configuration caused the raw hash comparison mismatch. See `artifacts/parchment-documents-2026-11-18/release-0.54.1/REPORT.md`.

### Stable builds and the chapter-one source

v0.52.1 covers the inventory room, mountain pass, reservoir, and calibration station through the first perception verification. It includes the signed transfer of authority, the request for help and reply, Xu Cheng's arrival, inspection and disclosure in person, two rounds of identifying observations, and separation after contact with the paper disc. The release passed 754 checks and 68 independent resume checks. Signing, ZIP layout, package boundaries, and 30 production bytecode files were verified. Nine release and resume captures were reviewed. The manual app is under `exports/opening-v0.52.1-candidate/manual/macOS/`. The accepted replay is under `attempts/fixture-exclusion-01/replay/experience_polish/` within that candidate directory.

v0.53.0 adds the rest of chapter one. Xu Cheng keeps an independent record. The group checks the original splitter tags and pump-house release receipt. Shen Yan verifies the original tag in person, Zhou Mi refuses the local dismantling, and Xu Cheng acknowledges the missed review. Dismantling stops, the group withdraws with assistance, two sites acknowledge custody, and the parties agree to limited cooperation with the right to stop. The source replay passed 1,248 checks. The release replay passed 1,249 checks, plus 49 cold-resume checks from the completed save. The manual ZIP is under `exports/opening-v0.53.0-candidate/manual/`. Existing apps, source images, failed-run evidence, and player data were retained.

### v0.51.1 — Workbench area

The accepted stable build ends with the reservoir handover. The lead reviewer checked 358 frozen files, 210 source checks, 226 release checks, the manual and standalone startup runs, signing and ZIP structure, and 29 matching production bytecode files. Review included the workbench area, a small window, resume from a v0.51 position, and Zhou Mi's receipt. The manual app is under `exports/opening-v0.51.1-candidate/manual/macOS/`. v0.52.0 later passed acceptance in its own directory. The v0.51 identity and progress were retained. Seven historical save, log, and Finder differences remained unresolved, and the original preservation gate retained exit 1.

### v0.50 — Mountain-pass service gate

The old courtyard (O) is initially reachable through the anomaly. Once inside, press **E** by the east end of the north wall to unlatch and secure the double gate. The forest path east of monitoring point M then becomes an ordinary route in both directions. Opening the gate takes no tools, keys, or materials. It can happen before or after collecting the paper record, or after the ending. Returning on foot with the record updates the base handover board. Closing M leaves the opened walking route available.

Opening the gate persists in saves. Older saves without the action and new investigations start with it closed. Lin Lan walks to the courtyard if you have shown her your firsthand record and opened the gate. The map reveals the courtyard and the gate after you visit. The gate has an 80 px opening. One tree was moved to the eastern forest edge to clear the character silhouette.

Source graphical testing passed 310 checks, alongside targeted slice (123), campaign (220), props (212), and residents (125) checks. The service-gate release replay passed 311 checks with eight captures. The representative replay passed 147 with 22 captures. The three packages were exported in sequence and verified for signing, ZIP contents, startup, and 28 matching production bytecode files. The manual app and ZIP are under `exports/slice/`. Review evidence is under `artifacts/courtyard-access-2026-11-15/`.

### v0.46–v0.49.1 — Earlier mountain-pass builds

- **v0.46–v0.46.1.** The representative slice introduced rounded 2.5D environments and characters, cool twilight, warm base lighting, varied fog, and a flashlight blocked by solid objects. Camera zoom increased to 1.5×, making the player about 99 screen pixels tall. The standalone slice under `exports/slice/` uses its own app identity and save directory. The early v0.43 app and saves remain associated with `exports/macOS/`. Seven generated visual assets and their prompts are under `assets/art/*25d*`.
- **v0.47.0.** Lin Lan, Zhou Mi, and Shen Yan use a bottom dialogue panel with original portraits. Press **E**, **Enter**, or click Continue to advance, use arrows to select a reply, and press **Esc** to end the conversation. Both characters face each other and stop moving while talking. Papers and the handover board retain their reading interface. The log keeps the return handover and experiment snapshots introduced in v0.46.1.
- **v0.48.0.** The courtyard, bend around the boulder, equipment shed, and workshop were rearranged. The workshop connects the low load bed, scale and counterweight slots, wall electrical equipment, and service hoist into a shared work area. Existing puzzle rules and tool-free routes carry over. Old player and marker positions recover near new solid objects. See `artifacts/scene-layout-2026-11-14/`.
- **v0.49.0.** The workshop gained full-room artwork, wall-side work and storage areas, local warm lights, and camera limits based on the window. The game still renders active machinery, people, documents, pits, and cables. The new layout moves the platforms, gate, counterweight, and interaction points while retaining a foot-pressure radius of 30 px, a 72×40 low bed, a 32×24 crate, and the save format. Old saves move overlapping players and markers to safe positions and retain all three marker IDs. The November 15 follow-up checked continuous investigation across all three regions and old-save recovery without exporting an identical build. See `artifacts/workshop-room-2026-11-14/` and `artifacts/continuation-2026-11-15/REPORT.md`.
- **v0.49.1.** Six mountain-pass locations gained improved grass-to-dirt transitions using the existing textures and continuous world UVs. The approved pass uses a 14-world-pixel edge band, 15 fill layers, and about 2.5 px of deterministic variation. The rejected 24 px version and its logs were retained. The independent walk-through and geometry checks passed 32 and 398 checks. A short sample measured 77 FPS, 4.478 ms process time, 240 draw calls, and 205.93 MiB. It confirmed 60 fewer draw calls than the first draft. The timing method and short sample limit broader performance conclusions. Source and release slice checks passed 123 and 147, respectively. Signing, ZIP CRC, seven app files per package, and 28 production bytecode files were checked. The manual ZIP is `exports/slice/YiyuInvestigation-Slice-macOS.zip`. See `artifacts/ground-integration-2026-11-15/REPORT.md`.

## Game vision

Explore anomalous areas, run experiments, learn and exploit their rules, and develop an investigation base with limited resources. The story provides a long-running mystery while leaving room for independent exploration. Base improvements expand the actions you can take.

**Discover an anomaly → observe and form a hypothesis → design an experiment → verify the rule → use it to gain an option → change places or character behavior → discover a new question.**

## Design constraints

- PC keyboard and mouse come first. Mobile support depends on the eventual scope.
- Use the Godot 4.x 2D project and check the repository's engine version before making changes.
- The development team works from [AGENTS.md](AGENTS.md). The project owner sets direction and reviews playable milestones.
- Establish the core experience in a playable slice before expanding the full game.
- The [redesign master plan](docs/26_REDESIGN_MASTER_PLAN.md) covers awakened perception, deeper anomaly puzzles, light early combat counters, skills and equipment, interfaces for team-based puzzles, and lightweight base management. Procedural maps, complex construction, autonomous NPC AI, remote LLMs, and ads are outside the scope.
- The world combines a staged main story, optional courses of action, conditional events, and a finite set of world states. Key story beats should support multiple entry clues so a missed ordinary clue does not permanently block progress.

## Documentation

- Project roles and engineering instructions — [AGENTS.md](AGENTS.md)
- Redesign master plan and current design baseline — [docs/26_REDESIGN_MASTER_PLAN.md](docs/26_REDESIGN_MASTER_PLAN.md)
- Writing and terminology guide (v0.2) — [docs/25_STYLE_GUIDE.md](docs/25_STYLE_GUIDE.md)
- Game vision and design pillars — [docs/01_GAME_VISION.md](docs/01_GAME_VISION.md)
- Core gameplay and player freedom — [docs/02_CORE_GAMEPLAY.md](docs/02_CORE_GAMEPLAY.md)
- World, characters, story, and event states — [docs/03_STORY_WORLD.md](docs/03_STORY_WORLD.md)
- Opening-hours outline — [docs/04_FIRST_3_HOURS.md](docs/04_FIRST_3_HOURS.md)
- Godot technical plan — [docs/05_TECHNICAL_PLAN.md](docs/05_TECHNICAL_PLAN.md)
- Vertical slice scope and acceptance criteria — [docs/06_VERTICAL_SLICE.md](docs/06_VERTICAL_SLICE.md)
- Content templates — [docs/07_CONTENT_TEMPLATES.md](docs/07_CONTENT_TEMPLATES.md)
- Codex project handoff — [docs/08_CODEX_HANDOFF.md](docs/08_CODEX_HANDOFF.md)
- Decisions and open questions — [docs/09_DECISIONS_AND_OPEN_QUESTIONS.md](docs/09_DECISIONS_AND_OPEN_QUESTIONS.md)
- Road anomaly specification — [docs/10_ROAD_ANOMALY_SPEC.md](docs/10_ROAD_ANOMALY_SPEC.md)
- Development and completion plan — [docs/11_COMPLETION_PLAN.md](docs/11_COMPLETION_PLAN.md)
- Echo Reservoir specification — [docs/12_RESERVOIR_SPEC.md](docs/12_RESERVOIR_SPEC.md)
- Calibration Station specification — [docs/13_STATION_SPEC.md](docs/13_STATION_SPEC.md)
- Art direction and asset provenance — [docs/14_ART_DIRECTION.md](docs/14_ART_DIRECTION.md), [assets/art/PROVENANCE.md](assets/art/PROVENANCE.md)
- Residents, district events, and upgrades — [docs/15_RESIDENTS_AND_DISTRICT_EVENTS.md](docs/15_RESIDENTS_AND_DISTRICT_EVENTS.md)
- Outcome and handover presentation — [docs/16_OUTCOME_AFTERMATH.md](docs/16_OUTCOME_AFTERMATH.md)
- Release completion audit — [docs/17_RELEASE_COMPLETION_AUDIT.md](docs/17_RELEASE_COMPLETION_AUDIT.md)
- Locked-screen automated playtests — [docs/18_LOCKED_AUTOMATED_PLAYTEST.md](docs/18_LOCKED_AUTOMATED_PLAYTEST.md)
- Gameplay acceptance — [docs/19_GAMEPLAY_ACCEPTANCE.md](docs/19_GAMEPLAY_ACCEPTANCE.md)
- Scene composition — [docs/20_SCENE_COMPOSITION.md](docs/20_SCENE_COMPOSITION.md)
- Experience review — [docs/21_EXPERIENCE_REVIEW.md](docs/21_EXPERIENCE_REVIEW.md)
- Representative slice and layout — [docs/22_REPRESENTATIVE_SLICE.md](docs/22_REPRESENTATIVE_SLICE.md), [docs/22_SLICE_LAYOUT.svg](docs/22_SLICE_LAYOUT.svg)
- World foundation proposal — [docs/23_WORLD_FOUNDATION_PROPOSAL.md](docs/23_WORLD_FOUNDATION_PROPOSAL.md)
- Main story flow — [docs/24_MAIN_STORY_FLOW.md](docs/24_MAIN_STORY_FLOW.md)
- Second narrative draft and review history — [docs/narrative-draft-2026-11-15/](docs/narrative-draft-2026-11-15/)
- Development status and test report — [docs/DEV_STATUS.md](docs/DEV_STATUS.md), [docs/TEST_REPORT.md](docs/TEST_REPORT.md)

## Launch the playtest

Use **Godot 4.7.2**. Import [project.godot](project.godot), open the project, and press **F5**. On macOS, you can also double-click [启动小样.command](启动小样.command). For existing local exports, unzip the macOS package and open the bundled app. Local export checks were run on an Apple M4 Mac. Apple notarization and cross-device compatibility still await validation.

| Input | Action |
| --- | --- |
| WASD | Move |
| F | Toggle your flashlight |
| E | Read, talk, pick up, recover a marker, or operate the selected nearby device |
| 1 | Select a marker. Left-click to place it, or press **E** nearby to recover it. You have three. |
| 2 | Select the rangefinder after crafting it. Left-click a target within range. |
| 3 | Select the portable transmitter if you chose to keep researching. Left-click to transmit. |
| Right-click | Cancel the selected tool |
| Tab | Open or close the investigation log |
| M / H | Open the region map or the handbook |
| Esc | Return from a document or open the pause menu |
| F11 | Toggle fullscreen |

The current interaction target shows an **E** prompt. You can walk around workbenches, cases, switches, and tables or step onto load platforms and floor receivers. When facilities overlap, the nearest facility gets the prompt. Nearby markers take priority. Prompts disappear during menus, pauses, and locked transit.

The basic rangefinder reaches 95 world pixels, or 230 after the upgrade. The cursor shows valid and invalid placements or targets, and invalid measurements create no reading. The latest readings are tracked separately for bells, receivers, gates, and splitters. Muting a receiver preserves echoes already traveling or received. A latched gate does not trigger a receiver. Older unlabelled readings remain available as written.

The journal has views for all records, field observations, experiment comparisons, and road crossings. Reading pauses play. The map reveals named destinations as you discover them. During a road crossing, you can see the entry flashlight setting, entrance state, and progress. Toggling the flashlight in transit leaves the destination for that crossing intact.

The pause menu includes volume, text size, and reduced motion. Text size updates immediately while retaining the current page and focus. Preferences persist separately from investigation saves. If saving preferences fails, you can return without saving them.

## What you can investigate

### Mountain pass and workshop

The base handover board updates with people, evidence, and choices you have encountered while keeping its original record. Read it at the starting point with **E**, or head straight out. Study the anomalous road firsthand, or collect parts from equipment shed F and build a rangefinder at base B. Either route can advance the investigation.

In the northwest workshop, use **E** to carry the iron counterweight, stand on a load platform, or switch the wall light to observe how the other platform and the physical gate respond. The handheld flashlight and workshop light are separate. The east service entrance is available on foot. You can get the archive without solving the mechanism or speaking to Lin Lan. Gates retract into the wall ends when open. Carried objects follow the player's facing direction and remain on the surface when set down.

The east-room winch is powered by load on platform B. Open its handle and use the counterweight or stand on B to raise the recorder. Removing the load early lowers it slowly. A safety catch holds it at the top. Bring the recorder to the base workbench and install the field monitoring station north of the departure sign to review maintenance and save snapshots in places you have visited. After the hoist is used, Lin Lan can inspect the east room, subject to her existing travel commitments.

Bring the predecessor's record back from the old building to complete the local investigation. If you take the treatment component to the control box at M, you can:

- **Leave the entrance unchanged.** Use the flashlight to choose between destinations.
- **Stabilize it.** M always leads to the old building, removing the quick M → B return.
- **Seal it.** A physical barrier blocks M, and the ordinary mountain path remains usable.

Both installations are reversible and return the same component. You can finish the local investigation without treating the entrance.

### Echo Reservoir

Either the workshop archive or the predecessor's record reveals the route. Use the southern departure sign at base to travel there and back. Ring a bell, observe delayed echoes and the bridge gate's response window, or take the north embankment. The east-bank gate hook and muffler act independently and can both be undone. Floor receivers show their actual response through their cores and timing arcs.

The southeast splitter can route echoes to the service cage. Retrieve the long-range receiver head and use the inside prop to keep the gate open. Zhou Mi comes to inspect it. You can keep the part until you build a rangefinder, then extend its reach from 95 to 230 world pixels. The upgrade also reads workshop platforms and calibration-station receivers. The cage is optional. The pump-house record reveals the route to the summit.

### Summit Calibration Station

Run the two-condition pulse experiment or take the northern service walkway to meet Shen Yan. You can speak with him and read the original record in either order, then save and continue between the two. The map identifies him after you confirm his identity in person. When both steps are complete, the terminal offers three plans for preview and confirmation:

- **Publish the records.** Residents cooperate and offer rides. Companions are marked by name.
- **Keep researching.** Gain access to the portable transmitter.
- **Seal the central calibrator.** Stop new transmissions from the station. A seal tag and matching prompt show the state.

After confirming a plan, the terminal and all three regional departure points show a local handover sheet reflecting the actual modifications. You can keep exploring and return to the terminal to change plans. A portable pulse travels from your position at launch. Moving or switching the flashlight afterward leaves the pulse and its receiver on the original route.

### Residents and clues

The three residents have foot-level collision. You can walk around them and speak from nearby within line of sight. They face you without repeatedly turning during small diagonal movements. Dialogue pauses and reduced-motion settings stop idle breathing. Lin Lan's location responds to how you treat the road after you show her the firsthand record. Zhou Mi responds to the bridge, muffler, and cage outcomes. If a new post would overlap the player or a marker, the overlapping object is moved to nearby clear ground. Marker IDs are retained, including when recovering old saves.

Compare the report in the disused receiver box by the old building's water tower with the station transmission log. The comparison appears once both have been read. You can discover the clue early or revisit it after the ending. It does not restrict the outcome choice.

## Saving and continuing

The game autosaves after important actions and records your walking position on normal exit. If you quit during transit, it resumes from the previous safe position. Choose **Continue Previous Investigation** at startup. Starting a new investigation requires confirmation and replaces the current save.

The main save is `user://investigation.json`, with the previous valid copy at `investigation.json.bak`. The legacy macOS user-data directory for the rules prototype is `~/Library/Application Support/Godot/app_userdata/异域调查录 · 规则小样/`. The opening candidate retains its own established app and save identity.

If the primary save is damaged, the game offers to recover the backup. If both files are damaged, it keeps them and alerts you. Save errors also let you decide whether to stay in the game before quitting.

Saves track inventory, components, entrance states, records, markers, flashlight state, regional changes, resident positions, workshop equipment, reservoir modifications, tool upgrades, the winch catch and recorder, monitoring equipment, and the chosen outcome. Old v0.3–v0.6 saves gain new fields while retaining discoveries. v0.40 continues to use the v0.7 version-three format and restores handovers and companions from existing choices. Earlier apps cannot read all newer state.

Echoes in transit, gate timers, and partial lifts without the safety catch are temporary. On reload, unsafe positions inside shut gates, new pits, or road barriers move to safe ground. Valid positions in held-open gates and the cage are restored after collision is rebuilt. Positions or markers overlapping residents, trees, or new equipment move to nearby clear ground with marker IDs intact. The three markers are shared across regions and stay on the maps where you placed them. Narrow edges and blocked ground reject new marker placements.

The release app includes the engine's Chinese line-breaking data for papers, dialogue, and journal entries. The original journal-style app icon, prompts, and export references are under `assets/art/app-icon*`.

## Current development priorities

Forest-edge trees now have trunk collision and front/back occlusion. Canopies fade when they obscure the player. Existing overlapping positions recover nearby while keeping IDs and avoiding other markers.

Current work prioritizes interaction readability. Facilities select the closest valid target. Empty crates and workbench prompts reflect what you have made, collected, or installed. Field hints follow the investigation's actual progress and reflect stabilized or muted conditions. The map and art for the current slice are development assets. Scene density, transitions, and narrative pacing are still being refined.

Experiment comparisons collect firsthand send/receive results, load observations, and range readings. Fixed and portable sends, different wiring targets, and lit/unlit station conditions are recorded separately. The record uses the conditions at launch and reports success after arrival. Muting failures are recorded separately. Older observations are preserved without adding experiments the player did not perform.

The source contains a provisional short story, three regions and their residents, tools and reversible interventions, conclusions, persistence, and updated art, map, UI, and settings. Human comprehension, enjoyment, native desktop input, listening experience, and cross-platform compatibility remain separate validation work. The opening-hours outline describes planned structure and does not give a measured playtime.

## Verification

Automated playtests can run while the screen is locked if the computer stays awake. The tests drive input through the game and capture engine-rendered frames. See the [locked-screen playtest guide](docs/18_LOCKED_AUTOMATED_PLAYTEST.md) for release templates and commands. Run QA and normal macOS exports in sequence because exports with the same app name share a system temporary directory.

Run the following from the project directory:

```sh
python3 tests/run_checks.py
# Build a QA package and verify the macOS launcher and isolated startup
python3 tests/launcher.py
python3 tools/export_qa.py
python3 tests/package_startup.py
# Verify the service cage, rangefinder upgrade, and cross-region range feedback
python3 tools/export_qa.py --replay service_event
python3 tests/run_release_checks.py service_event --graphical
# Verify interaction targets, marker priority, resident positions, and small windows
python3 tools/export_qa.py --replay interaction_focus
python3 tests/run_release_checks.py interaction_focus --graphical
# Verify texture tiling, asset scale, and bundled resources
python3 tools/export_qa.py --replay art_preview
python3 tests/run_release_checks.py art_preview --graphical
# Verify exit, restart, and resume in an independent release process
python3 tools/export_qa.py --replay read_snapshot
python3 tests/run_release_resume.py --graphical
# Run graphical regional and campaign checks with screenshots
python3 tests/run_checks.py district reservoir service_event factory_event --graphical
python3 tests/run_checks.py district_scene trees --graphical
python3 tests/run_checks.py campaign --graphical
python3 tests/run_checks.py marker_edges camera_frame road_restore --graphical
python3 tests/run_checks.py aftermath journal preferences ui lighting audio map --graphical
# Use real-time mode for performance measurements
python3 tests/run_checks.py performance --graphical
# Run individual Godot tests
godot --headless --path . --import
godot --headless --path . --script res://tests/smoke.gd --fixed-fps 60
godot --headless --path . --script res://tests/playthrough.gd --fixed-fps 60
godot --headless --path . --script res://tests/slice.gd --fixed-fps 60
# Run graphical input and screenshot checks
godot --path . --script res://tests/playthrough.gd --fixed-fps 60
godot --path . --script res://tests/slice.gd --fixed-fps 60
```

Automated checks cover Chinese text, UI, and art assets in graphical mode. Player feedback is assessed separately. See [LICENSES.txt](LICENSES.txt) for licenses and [assets/art/](assets/art/) for asset sources and prompts. The [redesign master plan](docs/26_REDESIGN_MASTER_PLAN.md) and [style guide](docs/25_STYLE_GUIDE.md) are the current design baselines. Earlier documents are retained for reference.
