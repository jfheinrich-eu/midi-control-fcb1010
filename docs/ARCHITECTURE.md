# Architecture Overview

## Main Script

- `Behringer_BehringerFCB1010UnO2.js`

The script is organized around three key layers:

1. Configuration
- Driver metadata
- Surface geometry and layout presets
- MIDI note mapping
- Footswitch role labels
- Runtime state keys

2. Surface Construction
- `createSurface()` creates buttons, lamps, and labels
- `makeFootswitchPositions()` controls visual row/column placement
- `resolveSurfaceConfig()` merges the selected layout preset

3. Host Bindings and Runtime Logic
- `createBindings()` connects surface values to Cubase transport and commands
- Debounced stop pulse handling
- FS3 stop behavior intentionally combines direct host stop binding with a debounced stop pulse for reinforced live-stop reliability
- Tap tempo handler on FS5
- Metronome toggle on FS9
- Expression pedal A maps absolute CC 106 to the first MixConsole output channel's volume with scaled value takeover

## Layout System

Layout is currently selected through the top-level `LAYOUT` variable:

- `wide`
- `compact`

Preset geometry values are defined in `config.surface.layouts` and resolved at runtime.

## State and Safety

The script uses per-device state storage for robust behavior:

- Recording state tracking
- Stop pulse debounce timing
- Tap tempo interval and smoothing state

FS3 stop handling intentionally uses a reinforced path:

- Direct stop binding on the FS3 control
- Additional debounced stop pulse emitted in the FS3 process callback

This redundancy is deliberate to keep stop behavior predictable in live transport scenarios.

Defensive checks are used before processing runtime values to avoid invalid input propagation.

## Element MIDI routing

```mermaid
flowchart LR
    FCB["FCB1010 UnO2"]
    KA6["Komplete Audio 6 MIDI"]
    LC["Element Legacy Controllers"]
    CM["ControllerMap"]
    TF["TempoFlow"]
    AFP["Audio File Player"]

    FCB -->|"MIDI CH 15"| KA6
    KA6 --> LC
    LC --> CM
    CM -->|"CC 22"| TF
    CM -->|"CC 23, 27, 28, 30"| AFP
```

The [five verified Bank 5 functions](ELEMENT.md) require no additional MIDI
bridge or Element source changes.

### Static source review

Verified against the local Kushview Element commit `c31b92b7`. Line numbers
refer to the Element repository.

- `src/services/mappingservice.cpp:321-332` adds a handler after capture.
  On success it appends a `ControllerMap` to the session with the map version,
  controller UUID, control UUID, node UUID and parameter index.
- `src/services/deviceservice.cpp:149-179` implements `DeviceService::refresh()`.
  It clears the mapping engine, registers session inputs, resolves the node,
  controller and control by UUID for each map, then calls `addHandler` with
  the control, node and parameter index before starting mapping again.

This explains how Element rebuilds handlers. Persistence across a restart
still needs a practical test (E3.6).
