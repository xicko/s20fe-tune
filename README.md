# s20fe-tune

a magisk module for a rooted galaxy s20 fe (sm-g780g), tested on one ui 5.1 (android 13) with magisk 30.6. battery-leaning cpu/gpu caps and a few low-overhead kernel tweaks, fine on or off the charger. sibling of [pixel6-tune](https://github.com/xicko/pixel6-tune).

it switches live: turn it off or on in magisk and its watchdog applies or undoes it within a minute, no reboot. it leaves a small launcher in `/data/adb/service.d` so this works even if it was off at boot.

## tune

a config is generated at `/data/adb/s20fe-tune.conf`

```
PRIME_MAX=2457600
GOLD_MAX=2150400
GPU_MAX=525000000
WATCH_SECS=60
```

- PRIME_MAX: prime core (cpu7) max in khz, stock 2841600
- GOLD_MAX: gold cores (cpu4-6) max in khz, stock 2419200
- GPU_MAX: adreno 650 max in hz, stock 587000000
- WATCH_SECS: how often the watchdog checks, in seconds

the caps only ever pull a limit down, so samsung's thermal and ssrm limits still win. it also turns off block iostats and quiets kernel logging. swappiness and zram are left alone, samsung already runs 160.

reboot after editing the config. the module's action button in magisk shows its state and live values.

## build

```
./zip.sh
```

builds the module zip. flash it in magisk, or run `magisk --install-module <zip>` as root.
