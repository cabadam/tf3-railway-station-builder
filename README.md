# Mixed Station Builder (v0.3)

A local Transport Fever 3 mod that places a configurable station and both approach fans as one construction. It uses the game's own station modules and native town-based naming.

## Using the mod

1. In Transport Fever 3, enable **Mixed Station Builder** in the mod list for a new sandbox or an existing save.
2. Open Railway > Buildings and select **Mixed Station Builder**.
3. Select 0–4 terminals for each cargo category and for passengers. Choose a platform length (80–480 m).
4. Select Straight or 90 degree turn. The turn is placed before the fan, with both approaches curving away from the buildings.
5. Select 1–4 shared/cargo tracks per end and optionally 1–4 independent passenger tracks per end. If dedicated passenger is enabled, the two networks are physically separate within the station.
6. Choose Speed efficient (gentler and longer) or Compact (shorter fans and tighter bends). Select signal placement and mainline direction if wanted.
7. Select the available track type and electrification, place the station, and connect the exposed approach endpoints plus the station access road to your network.

Default configuration: one passenger terminal, two terminals of each of Universal, Goods, Bulk, Liquid and Flatbed, 240 m platforms, one shared/cargo track and one dedicated passenger track per end, straight approaches.

## Signal options

- None: no automatic signals (default).
- Approaches: guard the outer entrance to each fan. Two-way permits approach travel in either direction; one-way assigns inbound and outbound tracks based on the selected traffic direction.
- Approaches + platform exits: also place outbound-facing two-way path signals just outside each platform before any curve or switch.
- Platform exits only: place only the bidirectional platform exit signals.

Signals face the travel direction. The fan itself has no signals. In one-way mode, outgoing mainline signals are at least one platform length beyond the last switch; the station has a longer approach to provide that clearance. Use a station long enough for your actual trains. Single mainline tracks use one end to enter and the opposite end to leave; Right-hand / forward and Left-hand / reverse choose opposite directions.

TF3 uses path-based reservations. Sources: [Official railway signals manual](https://wiki.transportfever3.com/doku.php?id=gamemanual:infrastructure:railwaysignals) and [Urban Games development blog](https://www.transportfever3.com/news/dev-blog-episode-5-highlights/).

When automatic signals are enabled, the approach track becomes editable free track to allow adding genuine native one-way signals after placement. It may remain if the station is demolished. Signal-less approaches remain part of the station. Native signal placement runs shortly after the station is constructed.

The stock track options follow the game timeline (simple, standard, high-speed and overhead wires). Additional track types introduced by other mods are not included in this initial version. Track fans are part of the station construction.

## Installation and source

The ready-to-install archive contains `cabad_mixed_station/`. Unzip that directory into the TF3 userdata `mods` directory. The local mod can also be regenerated from the separate source package by running `Build.ps1` in PowerShell, specifying `-GamePath` if needed. The build reads the installed game's own modular station script and patches it for the wider grid and approach generation. Base script and module assets are from Urban Games' Transport Fever 3. This avoids shipping a hardcoded copy of the adapter in the source package. The builder checks its patch anchors and stops if the game's source layout changes.

## Validation and status

Revision 2 was tested by the player successfully for straight and curved approaches, multiple platform lengths, one dedicated passenger track, and two of each specialized cargo terminal. Multi-track variants were rejected in the game. Revision 3 separates consecutive switch nodes, aligns mainlines before adding crossovers, adds both fan styles and automatic signaling.

All eight Lua files parse. Automated checks verify 15,625 terminal count combinations, 128 geometry variants with external snap counts, service separation and no four-edge switch nodes, 512 signal geometry cases, and signal event/command payloads including one-way flags with a mocked game API. Revision 3 placement and signal creation still need direct in-game verification.
