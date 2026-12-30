# Mixed Station Builder (v0.4.1)

A Transport Fever 3 mod that places a configurable native station and its railway approaches together. The station uses the native modular construction menu. New approach tracks are emitted as ordinary editable track pieces, including when signals are disabled. Editing or removing a station may affect nearby approach tracks; game verification is pending.

## In game

Enable **Mixed Station Builder** in your mod list and select it under Railway > Buildings. Configure 0–4 terminals for each passenger/cargo category, the platform length, and 1–4 mainline tracks per end. Passenger trains can have shared or dedicated mainline tracks. The station uses the game's native location-based naming.

The length menu contains every 40 m increment from 40 m to 480 m, including all the lengths offered by the installed Bigger Trainstations mod. At game load it also reads the active built-in modular station's length settings, merging additional valid choices up to 1,960 m when that resource is available. The native grid is extended to support those rows. Saved stations from earlier mod versions keep their original length indices.

### Fan styles

- **Speed efficient:** gentler curves and long fan segments.
- **Balanced:** the former compact mode, with shorter runs.
- **Compact:** a converging fan that combines lateral alignment with successive branch merges, and tighter quarter-turns for 90° approaches. If more external tracks than terminals require a reverse fan, compact uses shorter conventional switch geometry for that case.

Both shapes can be used with any fan style. The wide default station uses the converging layout to avoid the previous long staged fan. Longer track edges are divided into shorter pieces with continuous tangents.

### Signals

Select None, Approaches, Approaches + platform exits, or Platform exits only. Approaches are signaled before the fan; platform exit signals face departing trains and are two-way so alternative platforms remain reachable. One-way mainline signals enforce traffic direction; outgoing signals have a platform-length runout after the last switch. Signals are added as native edge objects after placement, and can be edited or removed normally. The signal script does not rerun for ordinary edits to a station built with independent approaches.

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

Tests cover module counts, native slot generation, separate free-track geometry, signal placement calculations and a mocked native game signal command. Actual game placement and routing must be verified in Transport Fever 3.

Existing stations retain their original construction resource. Revision 0.4.1 restores the native modular construction menu after the v0.4 composite menu caused a repeatable crash during hover preview. New stations emit editable approach rails through the native construction.

