# s20fe-tune

two magisk modules for a rooted galaxy s20 fe (sm-g780g), tested on one ui 5.1 (android 13) with magisk 30.6. sibling of [pixel6-tune](https://github.com/xicko/pixel6-tune).

- `tune` - battery-leaning cpu/gpu caps and a few low-overhead kernel tweaks, fine on or off the charger
- `dock` - 24/7 charger mode, holds the battery at a level and runs the phone off the charger

both switch live: turn a module off or on in magisk and its watchdog applies or undoes it within a minute, no reboot. each one leaves a small launcher in `/data/adb/service.d` so this works even if it was off at boot. turn dock off before you take the phone out, so it charges to 100% again.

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

## dock

turn protect battery off in settings first, or it writes 85% over the limit.

a config is generated at `/data/adb/s20fe-dock.conf`

```
CHARGE_STOP=60
CHARGE_DRAIN=1
WATCH_SECS=60
```

- CHARGE_STOP: level the battery is held at, stock 100
- CHARGE_DRAIN: 1 runs the phone on battery until it gets down to CHARGE_STOP, 0 just holds wherever it is
- WATCH_SECS: how often the watchdog checks, in seconds

samsung's driver holds wherever the battery is instead of draining to the limit, so drain uses slate mode to get there. while draining and holding, android reports it as not plugged in, so stay awake while charging doesn't apply. turning the module off puts it back to 100.

reboot after editing a config. each module's action button in magisk shows its state and live values.

## build

```
./zip.sh
```

builds one zip per module. flash it in magisk, or run `magisk --install-module <zip>` as root.
