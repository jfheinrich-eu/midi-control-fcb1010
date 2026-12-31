
<h1 align="center">Behringer FCB1010 UnO2 - Cubase MIDI Remote Script</h1>

<p align="center">
	<img src="docs/assets/project-logo-with-background.png" alt="Project logo" height="200">
</p>

<p align="center"><strong>Focused foot control for Cubase transport, tap tempo, and live-friendly workflow.</strong></p>

<p align="center"><strong>Repository:</strong> jfheinrich-eu/midi-control-fcb1010</p>

## Project Links

- [Footswitch quick reference (PNG)](assets/FCB1010_UnO2_Quick_Reference.png)
- Project home: [MIDI Control FCB1010](https://jfheinrich-eu.github.io/midi-control-fcb1010/)
- VS Code extension: [FCB1010 UnO2 Setup Syntax](https://marketplace.visualstudio.com/items?itemName=jfheinrich-eu.uno2-language-support)
- License: [MIT](LICENSE)
- Changelog: [CHANGELOG.md](CHANGELOG.md)
- Contributing: [CONTRIBUTING.md](CONTRIBUTING.md)
- Code of Conduct: [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)
- Security: [SECURITY.md](SECURITY.md)
- Support: [SUPPORT.md](SUPPORT.md)
- Development Guide: [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md)
- Architecture: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

## Idea
This script implements a focused, reliable musician-friendly Cubase transport workflow for a Behringer FCB1010 (UnO2 setup). Footswitches 1 to 9 are active, with deterministic recording stop behavior.

The on-screen surface is intentionally laid out like the real FCB1010 pedalboard: two expression pedal areas at the top and two rows of five footswitches below, so non-technical players can immediately recognize the device.

## Purpose
The main purpose is to make hands-free recording control robust and predictable for instrument players (especially guitarists) who cannot use mouse/keyboard while performing.

Implemented behavior:
- Footswitch 1 press (Note On, value 127): Start Recording
- Footswitch 1 release (Note Off, value 0): Stop Recording
- Immediately after footswitch 1 stops recording: send one Stop Play pulse
- Footswitch 2 press: Start Play
- Footswitch 2 release: additionally trigger one Stop pulse
- Footswitch 3 press: Stop Play + force Record Off + auto-release button state
  - FS3 intentionally uses a reinforced stop path (direct stop binding plus a debounced stop pulse) for live-safety host behavior.
- Footswitch 4 toggle: Cycle On/Off
- Footswitch 5 press: Tap Tempo
- Footswitch 6 press: Rewind (momentary)
- Footswitch 7 press: Forward (momentary)
- Footswitch 8 press: Undo
- Footswitch 9 toggle: Metronome (Click) On/Off

Implemented surface design:
- The Cubase surface is visually arranged like a real FCB1010.
- Expression pedal A is mapped to the Stereo Out/master output volume.
- Expression pedal B remains unassigned.
- Two rows of five footswitches are shown at the bottom.
- Footswitches 1 to 9 are now active and placed like the real pedalboard.

Design goals:
- Deterministic transport behavior
- No MIDI feedback loop
- No uncontrolled repeated stop bursts (debounced stop pulse path)

## Meaningful Script Extensions
Possible next steps to evolve this script into a complete FCB1010 profile:

1. Full functional FCB1010 mapping
- Keep the current pedalboard-like visual layout
- Turn all 10 footswitches into active Cubase controls
- Add a Cubase mapping for expression pedal B
- Add readable labels that still stay musician-friendly

2. Multi-page mapping setup
- Page A: Recording / Transport
- Page B: Marker navigation (prev/next/insert)
- Page C: Track focus/navigation and monitor toggles
- Page D: QuickControls or plugin parameter banks

3. Multiple controller setups
- UnO2-specific profile (current)
- Stock FCB1010 profile
- Optional profile variants by MIDI channel or note map

4. Workflow safety features
- Configurable debounce timings
- Optional long-press actions
- Optional fail-safe stop command duplication (if host setup needs it)

5. Extended DAW control
- Punch In / Punch Out
- Cycle On/Off
- Metronome toggle
- Marker and locator control

## Usage
### Basic setup
1. Download `midi-control-fcb1010.zip` from the [latest GitHub release](https://github.com/jfheinrich-eu/midi-control-fcb1010/releases/latest).
2. Extract its `Behringer` folder into Cubase's MIDI Remote `Driver Scripts/Local` folder:
   - Windows: `%USERPROFILE%\Documents\Steinberg\<Cubase>\MIDI Remote\Driver Scripts\Local`
   - macOS: `~/Documents/Steinberg/<Cubase>/MIDI Remote/Driver Scripts/Local`
   - The resulting script path must be `Local/Behringer/BehringerFCB1010UnO2/Behringer_BehringerFCB1010UnO2.js`.
   - These folders follow the [official Steinberg MIDI Remote user-script structure](https://github.com/steinbergmedia/midiremote-userscripts#getting-started).
3. Reload scripts in Cubase (MIDI Remote -> Scripting Tools -> Reload Scripts).
4. Add the device in MIDI Remote Manager.
5. Optional: set `LAYOUT` at the top of `Behringer_BehringerFCB1010UnO2.js` (`wide` or `compact`) before reloading scripts.
6. Ensure your FCB1010 sends the configured notes on MIDI channel 10:
   - Footswitch 1 -> Note 36
   - Footswitch 2 -> Note 38
   - Footswitch 3 -> Note 40

The release ZIP contains only the MIDI Remote driver script. It does not install
the script automatically; Cubase loads it from the user `Local` driver-scripts
folder.

### Layout selection
The script currently uses a single device registration and layout selection is controlled in code:

- `LAYOUT = 'wide'` for larger spacing and maximum label readability.
- `LAYOUT = 'compact'` for denser horizontal spacing.

Future enhancement path:

- Registration helper functions for multiple variants are already present in the script.
- If needed, this can be extended to expose separate Cubase device entries.

## GENOME mapping page in Cubase

Use the updated UnO2 setup and Cubase MIDI Remote script together. **Up** selects
Bank 2 and the **Genome** mapping page. **Down** restores Bank 1 and **Recording**.
The Genome page labels FS1–FS10 as scenes A–J. Its lamps indicate a received
request, not confirmation that the plug-in changed scenes.

### Why use a MIDI track

The Genome page observes the messages for display. It does not bind the
footswitches directly to a GENOME scene function in Cubase, forward their
messages, or choose a plug-in instance. A MIDI track provides that route:
its **Output Routing** identifies one specific GENOME insert. If several
MIDI control tracks monitor the same input and route to different inserts,
each can forward the same scene request. The MIDI channel alone does not
choose an instance.

### Configure one MIDI control track per GENOME insert

1. Load GENOME as a VST3 audio insert on the target audio track. In that
   GENOME instance, use the MIDI Mapping Center to map scenes A–J to
   CC 20–29, you can use [Genome-MIDIMappings.tnm](./Genome-MIDIMappings.tnm) to import the mappings. Repeat for each instance you want to control. See the
   [GENOME MIDI guide](https://wiki.two-notes.com/doku.php?id=genome%3Agenome_user_s_manual).
2. Add a dedicated MIDI track for that insert. In its Inspector, set
   **Input Routing** to the interface receiving the FCB1010. Set the input
   channel filter to **12** if Cubase shows that setting.
3. Set **Output Routing** to the GENOME MIDI input on the intended audio
   track, not a generic MIDI port. For example, route **R Guitar L MIDI** to
   the GENOME insert on **Rythm Guitar L**. Set the MIDI output channel to
   **12**. See [Steinberg's MIDI channel and output guide](https://www.steinberg.help/r/cubase-elements/15.0/en/cubase_nuendo/topics/recording/recording_setting_the_midi_channel_and_output_t.html).
4. Repeat for other target inserts, with a different output for each MIDI
   track. Save the Cubase project to retain the routing.

### Choose and use a target

1. Turn **Monitor** off on the other dedicated MIDI control tracks, then
   turn it on for the one that points to the desired GENOME insert. Selecting
   a track by clicking its name is not enough. Leave audio-track monitoring
   unchanged.
2. Press **Up** on the FCB1010. Press **FS1–FS10** to select **A–J** on that
   instance. Start with FS1 and check that the other instances stay unchanged.
3. To address a different instance, switch **Monitor** from the old MIDI
   control track to the new one. You can stay in Bank 2. Press **Down** when
   you want to return to the Recording controls.

Channel **12** carries scene requests (CC 20–29, value 127). Channel **13**
carries page selection only (CC 80 / 127 for Recording, CC 81 / 127 for Genome;
the other selector is reset to zero). The script's zero-based index 11 is
MIDI channel 12 in Cubase. If Cubase is reloaded while the pedal is running,
change banks and back to re-announce the bank. Release Record or Play before
changing banks until the held-switch behavior has been verified on your device.

## Kushview Element (Bank 5)

See [Element MIDI setup](docs/ELEMENT.md) for Legacy Controllers, the Bank 5 mapping and test results. Bank 3 uses pedal A for Element master volume.

## GENOME Standalone scenes (Bank 2)

The controller starts on Bank 1. Use Bank Up to reach Bank 2. Both expression pedals are inactive there. Bank Down returns to Bank 1 and restores pedal A to output volume (CC106 on channel 10). Pedal B stays unassigned.

1. In GENOME Standalone, enable the FCB1010 interface under **MIDI Devices**.
2. Open **MIDI Mapping Center > Instance Mapping Management**. Choose **Export Mapping** and save the current instance map to a separate backup file.
3. Choose **Import Mapping** and select [Genome-MIDIMappings.tnm](Genome-MIDIMappings.tnm) from the repository root.
4. On Bank 2, press FS1 through FS10 and check the scene shown for each switch against the table.

The export includes ten CC triggers and one Program Change mapping. Import applies to the current instance. Keep the backup because merge behavior and target portability across RIGs have not been tested.

The controller sends project-specific CC numbers. Each press sends value 127 on MIDI channel 12, including repeated presses of the same switch. Release and bank entry send no scene command. Bank entry sends separate page-selection messages on channel 13, which do not change Standalone scenes. Program Change is reserved for RIG selection.

| Switch | FS1 | FS2 | FS3 | FS4 | FS5 | FS6 | FS7 | FS8 | FS9 | FS10 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Scene | A | B | C | D | E | F | G | H | I | J |
| CC | 20 | 21 | 22 | 23 | 24 | 25 | 26 | 27 | 28 | 29 |

[GENOME manual, MIDI mapping](https://wiki.two-notes.com/doku.php?id=genome%3Agenome_user_s_manual)

[Standalone MIDI input setup](https://helpdesk.two-notes.com/portal/en/kb/articles/setting-up-your-midi-hardware-with-genome-standalone) · [GENOME manual, scene mapping](https://wiki.two-notes.com/doku.php?do=export_pdf&id=fr%3Agenome%3Agenome_user_s_manual#page=33)

## MIDI Configuration
This script currently uses footswitches 1 to 9.

Required triggers for the current script:

| Footswitch | Function | MIDI Type | MIDI Channel | Note | Press | Release | Behavior |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Record | Note | 10 | 36 | 127 | 0 | Momentary |
| 2 | Play | Note | 10 | 38 | 127 | 0 | Momentary |
| 3 | Stop | Note | 10 | 40 | 127 | 0 | Momentary |
| 4 | Cycle | Note | 10 | 41 | 127 | 0 | Toggle |
| 5 | Tap Tempo | Note | 10 | 50 | 127 | 0 | Momentary |
| 6 | Rewind | Note | 10 | 45 | 127 | 0 | Momentary |
| 7 | Forward | Note | 10 | 47 | 127 | 0 | Momentary |
| 8 | Undo | Note | 10 | 48 | 127 | 0 | Momentary |
| 9 | Click | Note | 10 | 43 | 127 | 0 | Toggle |

### What to configure in UnO2 Control Center
In the UnO2 Control Center editor, create or edit the footswitch assignments so that the first three switches send these note events:

1. Select the preset or mode you want to use for Cubase control.
2. Configure FS1..FS9 to notes 36, 38, 40, 41, 50, 45, 47, 48, 43 on MIDI channel 10.
3. Set FS1, FS2, FS3, FS5, FS6, FS7, FS8 to momentary.
4. Set FS4 and FS9 to toggle (or momentary if you prefer host-side toggling).
5. Make sure press sends Note On with velocity/value 127.
6. Make sure release sends Note Off, or an equivalent zero-value release event.

### Important behavior note
This script is designed for press-and-release logic.

That means:
- Footswitch 1 press starts recording.
- Footswitch 1 release stops recording.
- After stop recording, Cubase also receives Stop Play once.
- Footswitch 2 press starts playback.
- Footswitch 2 release sends an additional stop pulse.
- Footswitch 3 press stops playback, also forces record off, and auto-releases.

If the UnO2 switch is configured as toggle/latching instead of momentary, the workflow will not behave correctly.

### Recommended Cubase-dedicated UnO2 setup
If you want one bank dedicated to Cubase, the simplest and most robust approach is:
- Reserve one preset/bank for Cubase transport control.
- Assign footswitches 1 to 9 exactly as described above.
- Footswitch 10 can remain reserved/user-defined for now.

### Suggested note map for a future full 10-switch setup
The workspace already contains a related UnO2 mapping using this note layout on MIDI channel 10:

| Footswitch | MIDI Channel | Note |
| --- | --- | --- |
| 1 | 10 | 36 |
| 2 | 10 | 38 |
| 3 | 10 | 40 |
| 4 | 10 | 41 |
| 5 | 10 | 50 |
| 6 | 10 | 45 |
| 7 | 10 | 47 |
| 8 | 10 | 48 |
| 9 | 10 | 43 |
| 10 | 10 | 52 |

This is not required for the current transport script, but it is a sensible base if you want to keep your UnO2 configuration aligned with a future complete FCB1010 Cubase profile.

## Suggested Footswitch Layout
The following layout is meant to stay easy to understand for a regular guitarist. It avoids abstract technical naming and follows typical live or recording priorities.

| Footswitch | Suggested Function | MIDI Channel | Note | Suggested UI Label |
| --- | --- | --- | --- | --- |
| 1 | Record Start / Stop | 10 | 36 | Record |
| 2 | Play | 10 | 38 | Play |
| 3 | Stop | 10 | 40 | Stop |
| 4 | Cycle On / Off | 10 | 41 | Cycle |
| 5 | Tap Tempo | 10 | 50 | Tap |
| 6 | Rewind (momentary) | 10 | 45 | Rewind |
| 7 | Forward (momentary) | 10 | 47 | Forward |
| 8 | Undo | 10 | 48 | Undo |
| 9 | Metronome On / Off | 10 | 43 | Click |
| 10 | Talkback / User Function | 10 | 52 | User |

Notes:
- Footswitches 1 to 9 are implemented in the current script.
- Footswitch 10 is still a reserved extension point.
- The labels are intentionally simple and musician-friendly.

### Expression pedals

- Expression pedal A controls the volume of the first Cubase output channel, normally `Stereo Out` (the master output).
- Configure expression pedal A in UnO2 Control Center to send absolute MIDI Control Change 106 (CC 106), values 0-127, on MIDI channel 10.
- The Cubase binding uses scaled value takeover to reduce abrupt changes when the pedal position differs from the current host volume.
- Expression pedal B is currently unassigned.

If the project has multiple output channels, make sure the intended master output is the first channel in the MixConsole output-channel bank. Verify the target channel in Cubase before using the pedal during a live session.

### Example workflow (your scenario)
Guitar tube amp setup -> line out -> Cubase Elements 14 with this MIDI Remote script -> OBS (streaming/recording).

Control architecture:
- Behringer FCB1010 is the physical foot controller.
- MIDIKey2Key is used to control OBS.
- This MIDI Remote script controls Cubase transport/record logic.

Result:
- Recording start and stop can be performed in sync from the foot controller.
- Cubase recording and OBS capture can be started/stopped as one practical workflow chain.

## Credits
- Script author: JFHeinrich
- Script engineering and iterative refinement were created with help from GitHub Copilot.
