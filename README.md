# Mixed Station Builder (v0.4.8)

A Transport Fever 3 mod that places a configurable native station and its railway approaches together. The station uses the native modular construction menu. New approach tracks are emitted as ordinary editable track pieces, including when signals are disabled. Editing or removing a station may affect nearby approach tracks; game verification is pending.

## In game

Enable **Mixed Station Builder** in your mod list and select it under Railway > Buildings. Configure 0–4 terminals for each passenger/cargo category and the platform length. Set 1–4 physical cargo/shared tracks per end. Passengers can share those tracks or use 1–4 dedicated tracks per end. The station uses the game's native location-based naming.

The length menu contains every 40 m increment from 40 m to 480 m, including all the lengths offered by the installed Bigger Trainstations mod. At game load it also reads the active built-in modular station's length settings, merging additional valid choices up to 1,960 m when that resource is available. The native grid is extended to support those rows. Saved stations from earlier mod versions keep their original length indices.

### Fan styles

- **Speed efficient:** gentler curves and long fan segments.
- **Balanced:** the former compact mode, with shorter runs.
- **Compact:** a converging fan that combines lateral alignment with successive branch merges, and tighter quarter-turns for 90° approaches. If more external tracks than terminals require a reverse fan, compact uses shorter conventional switch geometry for that case.

Both shapes can be used with any fan style. The wide default station uses the converging layout to avoid the previous long staged fan. Longer track edges are divided into shorter pieces with continuous tangents.

The planner also tries a layout with one extra cargo terminal in each category.
When the real platform tracks align with that layout, it removes the unused
branch and uses the shorter connected fan. Other layouts retain their own fan.

### Signals

Select None, Approaches, Approaches + platform exits, or Platform exits only. Approach signals sit on a short 12 m lead before the fan. Outbound tracks end at the fan. Platform exit signals sit 2 m beyond the platform on the outgoing side. With multiple mainlines, one-way traffic is distributed across the tracks and two-way platform signals allow access from both ends. Two-way operation retains an approach lead at each end. No signals are added inside the fan. Signals are added as native edge objects after placement, and can be edited or removed normally. The signal script does not rerun for ordinary edits to a station built with independent approaches.

### Terrain

Check **Follow terrain** to build editable approach tracks after placing the station. The planner uses the selected track template's build, curve and shape slope limits to follow sampled ground elevations. Station ends remain fixed, and steep terrain may require earthworks. The placement preview shows the station only in this mode. With the checkbox off, the full native approach preview remains available. If the game rejects a post-placement proposal, the station remains in place and the failure is logged in the game's stdout log.

TF3 uses path-based reservations. [Official railway signals manual](https://wiki.transportfever3.com/doku.php?id=gamemanual:infrastructure:railwaysignals) and [Urban Games development blog](https://www.transportfever3.com/news/dev-blog-episode-5-highlights/).

### Installation and development

Build with PowerShell:

```powershell
./Build.ps1 -GamePath 'D:\SteamLibrary\steamapps\common\Transport Fever 3'
```

The builder produces `build/cabad_mixed_station/`, which can be copied into the game's userdata `mods` directory. It adapts the modular station script from the player's installed game and uses Urban Games' base modules and assets. The adapted file is generated locally and excluded from Git.

To run the standalone Lua tests after building:

```powershell
npm install
npm test
```

For the extended fan-size sweep, run `npm run test:fan-monotonicity`. It checks
whether adding one cargo terminal ever shortens the fan. This stricter check
currently reports violations and is separate from the normal test suite.

Tests cover module counts, native slot generation, separate free-track geometry, signal-independent footprints, terrain grade constraints and mocked native track and signal proposals. Actual game placement and routing must be verified in Transport Fever 3.

Existing stations retain their original construction resource. Revision 0.4.1 restores the native modular construction menu after the v0.4 composite menu caused a repeatable crash during hover preview. New stations emit editable approach rails through the native construction.

