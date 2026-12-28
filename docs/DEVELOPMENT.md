# Development Guide

## Scope

This project provides a Cubase MIDI Remote script for the Behringer FCB1010 (UnO2 setup).

Primary behavior documentation artifacts:

- `README.md`
- `UnO2_Cubase_OBS_Setup.txt`

## Requirements

- Cubase with MIDI Remote support
- Controller configured to send note events on MIDI channel 10
- Node.js 18 or newer for validation scripts
- GNU Make or a compatible Make implementation for the `make` targets

The automated checks use Node.js and are intended for Linux, macOS, and Windows
environments that provide Make. On systems without Make, run the documented
Node.js commands directly.

## Local Workflow

1. Edit `Behringer_BehringerFCB1010UnO2.js`.
2. Place/update the script in Cubase local MIDI Remote script path.
3. In Cubase, run `MIDI Remote -> Scripting Tools -> Reload Scripts`.
4. Validate transport behavior and lamps.

## MIDI Remote Release Package

Publishing a GitHub Release runs `.github/workflows/publish-midi-remote-script.yml`.
The workflow checks out the release tag, runs `make check`, and attaches
`midi-control-fcb1010.zip` to that release. The archive contains the driver's
Steinberg-compatible `Behringer/BehringerFCB1010UnO2/` folder hierarchy.

To retry packaging for an existing published release, open **Actions**,
select **Publish MIDI Remote Script**, choose **Run workflow**, and enter its
tag (for example `v1.0.0`). This uses the selected tag for validation and
packaging, then uploads or replaces the ZIP on that release.

Users manually extract the included `Behringer` folder into their Cubase
`MIDI Remote/Driver Scripts/Local` folder, then reload scripts and add the
device in MIDI Remote Manager. The workflow does not install scripts on user
machines. See [the README installation steps](../README.md#basic-setup).

## VS Code Extension Workflow

The repository includes the local `UnO2 Language Support` extension under
`vscode-uno2-language/`. The workspace recommends the local extension together
with ESLint and Markdownlint. Use the `Run UnO2 Language Extension`
configuration in `.vscode/launch.json`, or run:

```bash
make extension-dev
```

To package and install the extension permanently:

```bash
make install-extension
```

The available Make targets are:

- `make package` builds the VSIX.
- `make install-extension` builds and installs the VSIX in VS Code.
- `make check` runs all automated pre-PR checks.
- `make validate` checks the MIDI Remote script syntax.
- `make validate-json` checks the shared JSON and extension JSON files.
- `make validate-extension` checks the UnO2 extension manifest, grammar, theme, and setup fixture.
- `make markdown-links` checks relative Markdown links, including untracked documentation files.
- `make validate-current-js FILE=path/to/file.js` checks another JavaScript file.
- `make extension-dev` starts an Extension Development Host with the local extension loaded.
- `make clean` removes the generated VSIX.

The extension contributes the `UnO2 Syntax Colors` theme. Select it through
**Preferences: Color Theme** when using the VSIX in another workspace. The
repository keeps its workspace token colors as well, so the checked-in setup
file retains the same appearance without a theme switch.

The local `UnO2_Bedienungsanleitung.pdf` is optional reference material and is
ignored by Git. It is not part of the distributable project; syntax validation
uses the maintained setup fixture and the documented UnO2 syntax target.

Markdownlint uses `.markdownlint.json` to permit the repository's intentional
HTML branding and compact legacy list formatting. The configuration keeps
content checks enabled while suppressing presentation-only rules that would
otherwise report the established README layout and long release-note lines.

## Manual Test Checklist

- FS1: record press/release flow
- FS2: play press/release stop pulse
- FS3: stop + record-off behavior
- FS4: cycle toggle
- FS5: tap tempo
- FS6: rewind momentary behavior
- FS7: forward momentary behavior
- FS8: undo trigger and lamp feedback
- FS9: metronome click toggle
- Expression pedal A: verify CC 106 controls the intended Stereo Out/master output volume without an abrupt takeover
- UI row order matches hardware orientation
- Mapping consistency check: `FOOTSWITCH_NOTES_BY_ROW` (driver), `README.md` MIDI table, and `UnO2_Cubase_OBS_Setup.txt` are aligned after every mapping change

### GENOME Standalone bank validation

Open the setup in UnO2 Control Center and compile it without transferring it to the controller. For a separately authorized hardware test, monitor MIDI while switching from Bank 1 to 2. Bank entry, releases and pedal sweeps on Bank 2 should produce no scene messages. Press FS1 through FS10 and repeat FS10. Expect one channel-12 CC per press (20 through 29, then 29 again), each with value 127. After importing [Genome-MIDIMappings.tnm](../Genome-MIDIMappings.tnm) in a test instance, confirm Scenes A through J in GENOME Standalone. The XML uses opaque target IDs and omits the MIDI channel, so check scene identity in the app and channel 12 at the controller output. Return to Bank 1 and check the original footswitches, OBS record messages and pedal A volume. Pedal B should remain silent.

## Coding Guidelines

- Keep all source and documentation in English.
- Follow Steinberg MIDI Remote API conventions.
- Prefer focused changes and avoid unrelated refactors.
- Update docs in `docs/` for every behavior or architecture change.

## Documentation Consistency Checklist

- For the expression pedal, cross-check CC 106 and the master-output target across the driver, `README.md`, and `UnO2_Cubase_OBS_Setup.txt`.
- For each mapping or behavior change, cross-check FS role/note assignments across:
  - `Behringer_BehringerFCB1010UnO2.js`
  - `README.md`
  - `UnO2_Cubase_OBS_Setup.txt`
- Ensure transport-role names (for example Rewind/Forward, Tap/Click) are identical in code and docs.

## Documentation Link Sanity Check

Run this local check before PR creation when Markdown links were changed. It
checks inline relative links and file existence, including untracked Markdown
files; it does not validate reference-style links or heading anchors:

```bash
node scripts/check-markdown-links.js
```

## Automation Consistency

When workflow or label behavior changes, verify consistency across:

- `.github/workflows/label-sync.yml`
- `.github/workflows/pr-auto-label.yml`
- `.github/labels.yml`

Checklist:

- Every label referenced in workflow logic is defined in `.github/labels.yml`.
- Workflow trigger and permission updates are reflected in documentation entries under `docs/`.

## Security review update (2026-12-28)

Updated `.github/prompts/review.prompt.md` and `.github/prompts/review-lite.prompt.md` for issue #29. Both prompts cover MIDI event handling, configuration parsing, workflow permissions and private reporting. This guide records the change. Validation covered prompt structure, required checks and whitespace. Runtime behavior is unchanged.
