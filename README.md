# Speaker protection for Xiaomi Pad 6 (pipa) on Fedora

The mainline pipa port drives the four AW88261 speaker amps at full gain with no
speaker processing. Android normally adds that processing in the audio DSP.
Loud music, bass especially, makes the speakers crackle, and at high volume the
tablet can shut down. This setup protects the speakers at user level (no root).

## How it works

```
apps -> [equalizer app, optional] -> Speaker (Protected) -> amps (-10 dB) -> speakers
```

**Speaker (Protected)** is a WirePlumber filter attached to the speaker. The
raw speaker output is hidden from every app (`hide-parent`), so nothing can
skip the filter. The filter has fixed values and no EQ:

| Band | Processing | Ceiling |
|---|---|---|
| Bass (< 400 Hz) | 150 Hz high-pass, look-ahead limiter | −12 dBFS |
| Mids / treble (> 400 Hz) | look-ahead limiter | −12 dBFS |
| Both, after mixing | final look-ahead limiter | **−9 dBFS** |

The split is a Linkwitz-Riley crossover, so the response stays flat below the
ceilings. The amps are pinned at −10 dB by a user service.

Tone shaping (EQ) belongs in the equalizer app
(`pulseaudio-equalizer-ladspa`), which has its own output limiter.

### Why these values

- **The crackle came from the amp chip's input level, not the speaker or the amp
  gain.** Lowering the amp gain by 7 dB didn't move the crackle point (about 80 %
  volume in Spotify, on vocals). Lowering the signal into the chip by 6 dB (and
  raising amp gain to match) removed it. Vocals crackled once the input reached
  about −6 dBFS.
- So the final limiter keeps the amp input at or below −9 dBFS (3 dB margin), even
  when a bass hit and a vocal peak land together (measured: −9.0 dBFS worst case).
- Bass was then raised by ear from −24 to −12 dBFS until it sounded right.
- Amp scale, measured with the tablet's microphone: 8 steps = 1 dB, 0 = full gain.

## Install / uninstall

```bash
./install.sh     # copy configs, enable the amp service, restart WirePlumber
./uninstall.sh   # remove everything; raw speaker back at full gain
```

Files installed (2):

```
~/.config/wireplumber/wireplumber.conf.d/60-pipa-speaker-protect.conf   # filter graph + rule that hides the raw speaker
~/.config/systemd/user/pipa-amp-ceiling.service                         # amps at -10 dB at login
```

## Tuning

Try values live (no restart), then save the ones you like in `60-pipa-speaker-protect.conf`
(re-run `./install.sh` to apply it):

```bash
ID=$(pw-dump | python3 -c 'import json,sys;print(next(o["id"] for o in json.load(sys.stdin) if (o.get("info") or {}).get("props",{}).get("node.name")=="pipa_speaker_protected"))')
pw-cli set-param $ID Props '{ params = [ "limB:Limit (dB)" -12.0 ] }'   # bass ceiling
```

- Keep `limF` (final) at −9 or lower: that's what keeps the amp input clean.
- `limB` (bass) and `limM` (mids) set the balance under that cap.
- The plugin's limit range is −20..0 dB; for less, lower `mixL/mixR:Gain 1` (bass).

## Pitfalls

- The graph lives inline (`filter-graph = { ... }`) in the rule. A separate file via
  `filter-path` also works but must **start with `{`** (no comments before it),
  or WirePlumber only logs `Unable to load filter graph`.
- In GLAME `butterworth` plugins, `Resonance = 1.41` is a flat Butterworth.
  Lower values add a resonant peak; 0.707 gave +14 dB at the crossover.
- Don't restart PipeWire/WirePlumber many times in a row. On this kernel it can
  break the audio DSP (`q6asm ... audio client freed`), leaving the card with
  only Off/Pro Audio profiles until a reboot.
