# Cubase GENOME page and bank synchronization

Date: 2026-12-10

## Changes

- Behringer_BehringerFCB1010UnO2.js: Share the existing surface and its label
  fields between Recording and Genome. Keep transport bindings on Recording.
  Use non-consuming scene listeners for brief activity feedback on Genome.
- UnO2_Cubase_OBS_Setup.txt: Keep normal Up/Down banking. Advertise the
  actual bank on a dedicated MIDI channel, separate from the scene CCs;
  release held record/play notes before announcing Bank 2.
- README.md: Explain page selection, the retained Standalone mapping, and
  the separate Cubase MIDI routing into GENOME.
- Makefile and scripts/validate-genome-pages.js: Verify the MIDI contract and
  both layout variants in a mock Steinberg host.

## Validation

- Local JavaScript, repository, and mock-host checks cover the labels,
  channel isolation, the page transition in both directions, scene events
  and multiple presses with no MIDI release, and the unchanged transport
  page assignments.
- Owner test, 2026-12-10, Cubase Elements 15: the bank switch and two Cubase
  pages including the GUI worked. In the tested project, scene changes
  worked through per-insert MIDI routing with manual monitor selection;
  the Remote page alone did not change plug-in scenes.
- Updated README.md and this note to record the configuration, operation,
  and reason for choosing the target manually. The driver, firmware setup,
  and GENOME mapping file were unchanged by this documentation follow-up.
- No separate result was reported for changing banks while holding Record
  or Play, or for every item in the acceptance checklist.

### Cubase Elements 15 and pedalboard acceptance

1. Save a backup of the pedalboard setup. Compile the updated setup in
   UnO2 Control Center and load it only on a test or idle rig.
2. In an empty Cubase project, reload the updated driver. Connect the
   FCB1010 interface to that surface and follow the README's
   [GENOME routing instructions](../README.md#genome-mapping-page-in-cubase).
   Enable Monitor on just the MIDI control track for the target insert.
3. At power-up with Cubase ready, verify Bank 1 and Recording. Press Up and
   check that Genome appears without selecting a scene or starting transport.
   Press FS1 and confirm Scene A, then test A–J and repeat a switch without
   requiring an intervening release CC.
4. Press Down and verify the Recording labels, icons, lamps, tap tempo,
   expression A, and the existing record/play/stop behavior. Verify both
   layout widths and that no transport icons show on Genome.
5. In this disposable project only, hold Record or Play while pressing Up.
   Confirm that the release reaches Cubase before Genome activates, including
   the OBS Record release if OBS is connected. Release the old switch and
   verify that it does not select a scene or leave transport latched.
6. Reload Cubase while the FCB1010 is in Bank 2, then change banks once in
   each direction and verify that the displayed page follows the pedal.
