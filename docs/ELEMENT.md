# Kushview Element MIDI setup

Dream Setup · 2026-12-31 · [Signal path and source review](ARCHITECTURE.md#element-midi-routing)

The operator verified the five functions below with a Behringer FCB1010
running UnO2 v1.4, UnO2 Control Center v1.5.0 and Kushview Element
1.1.1-c31b92b7 (build 27). The Native Instruments Komplete Audio 6 MK1
provides the MIDI input.

## Bank 5

Assignments follow [the UnO2 setup](../UnO2_Cubase_OBS_Setup.txt).

| Control | Function | Channel | CC | Target parameter | Result |
|---|---|---:|---:|---|---|
| FS3 | TempoFlow mute/unmute | 15 | 22 | Node Mute | PASS |
| FS4 | Audio File Player play/stop | 15 | 23 | `playing` | PASS |
| FS8 | Audio File Player loop | 15 | 27 | `loop` | PASS |
| FS9 | Audio File Player host | 15 | 28 | `slave` | PASS |
| EXP A | Audio File Player volume | 15 | 30 | `volume` | PASS |

The exact internal ID for TempoFlow Node Mute remains unverified.

The four switches are stateful UnO2 **EFFECTS**. Each press toggles the
FCB1010 effect state. `EFFECT_ON` sends CC value 127 and `EFFECT_OFF`
sends 0. Releasing the switch leaves the state unchanged. Momentary
**TRIGGERS** respond to individual presses and optional release actions.
For example, Mobius sends 127 on press and 0 on release.

EXP A sends absolute values from 0 to 127 with the `SlowRising` curve.
In Bank 3 it controls Element master volume on channel 15, CC 99.
Banks 2 through 5 select the Genome page in Cubase on channel 13.

## Learn a mapping

1. Enable **Legacy Controllers** under **Preferences → General**.
2. Create the controller **FCB1010 UnO2** with the input ID for **Komplete Audio 6 MIDI**.
3. Create a control with the CC from the table and MIDI channel 15.
4. Enable **map**.
5. Change the desired parameter on the target node first.
6. In Bank 5, press the corresponding footswitch or move EXP A.
7. Check that Element has created the controller mapping.
8. Disable **map** and test the function. Repeat steps 3–8 for each remaining control.
9. Save the Element session.

## Operator test record

| Test | Result |
|---|---|
| E3.1 Enable Legacy Controllers | PASS |
| E3.2 Configure controller | PASS |
| E3.3 Receive MIDI | PASS |
| E3.4 Learn parameter mappings | PASS |
| E3.5 Control Audio File Player volume | PASS |
| E3.6 Restart Element, reopen the saved session and retest without learning again | Awaiting practical confirmation |
| E3.7 Full regression test | Open |
| E4 Toggle FS3, FS4, FS8 and FS9 on and off | PASS |

## Open assignments

All seven functions remain open and outside the verified mapping.

| Control | Planned function |
|---|---|
| FS1 | Element play/stop |
| FS2 | Element rewind |
| FS5 | Audio File Player rewind |
| FS6 | Previous audio file |
| FS7 | Next audio file |
| FS10 | Element tap tempo |
| EXP B | Element BPM |
