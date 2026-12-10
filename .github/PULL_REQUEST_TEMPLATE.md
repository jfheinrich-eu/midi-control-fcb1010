## Summary

Describe what changed and why.

## Type of Change

- [ ] Bug fix
- [ ] New feature
- [ ] Documentation update
- [ ] Refactor

## Driver release

Leave `skip-release` in place for normal PRs, including extension-only changes.
To publish a driver release on merge to `main`, remove `skip-release`, choose
exactly one of `major release`, `minor release`, or `patch release`, and set the
PR title to the desired GitHub release name. Leave the title and labels unchanged
until the release workflow has read them after merge. Marketplace publishing is separate.

## Testing

- [ ] Reloaded scripts in Cubase
- [ ] Verified core transport behavior (FS1/FS2/FS3)
- [ ] Verified FS4 cycle toggle behavior
- [ ] Verified FS5 tap tempo behavior
- [ ] Verified FS6 rewind and FS7 forward momentary behavior
- [ ] Verified FS8 undo trigger and lamp feedback
- [ ] Verified FS9 click toggle behavior
- [ ] Verified Expression A controls the intended Stereo Out/master output volume without an abrupt takeover
- [ ] Checked no regressions in lamp feedback
- [ ] Verified mapping consistency across `FOOTSWITCH_NOTES_BY_ROW`, `README.md` MIDI table, and `UnO2_Cubase_OBS_Setup.txt`

## Documentation

- [ ] Updated `README.md` if user-facing behavior changed
- [ ] Added/updated markdown documentation in `docs/`
- [ ] Ran the local markdown link sanity check from `docs/DEVELOPMENT.md` for changed markdown files

## Checklist

- [ ] Code and docs are in English
- [ ] Changes follow Steinberg MIDI Remote API conventions
- [ ] No unrelated changes included
