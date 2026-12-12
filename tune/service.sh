#!/system/bin/sh
# s20 fe tune: battery-leaning cpu/gpu caps and a few low-overhead kernel settings.
# a watchdog keeps the caps in place without fighting a lower limit from samsung's thermal.
ID=s20fe-tune
STATE=/data/adb/modules/$ID
MODDIR=${0%/*}
CONF=/data/adb/$ID.conf
LOG=$MODDIR/tune.log

# launcher in service.d, which magisk runs every boot even while the module is off
install_launcher() {
  f=/data/adb/service.d/$ID.sh
  mkdir -p /data/adb/service.d
  cat > $f <<EOS
#!/system/bin/sh
# started every boot for $ID, so it can be switched on live
[ -f $STATE/service.sh ] || { rm -f \$0; exit 0; }
exec sh $STATE/service.sh
EOS
  chmod 755 $f
}

# defaults, the config overrides them
PRIME_MAX=2457600
GOLD_MAX=2150400
GPU_MAX=525000000
WATCH_SECS=60

if [ ! -f "$CONF" ]; then
  cat > "$CONF" <<'CFG'
# s20 fe tune. reboot after editing, turn the module off in magisk for stock.
# prime core (cpu7) max (khz), stock 2841600
# steps: 2841600 2745600 2649600 2553600 2457600 2361600 2265600
PRIME_MAX=2457600
# gold cores (cpu4-6) max (khz), stock 2419200
# steps: 2419200 2342400 2246400 2150400 2054400 1958400
GOLD_MAX=2150400
# adreno 650 max (hz), stock 587000000. steps: 587000000 525000000 490000000 441600000
GPU_MAX=525000000
# watchdog interval (seconds)
WATCH_SECS=60
CFG
fi
. "$CONF"

PRIME=/sys/devices/system/cpu/cpufreq/policy7
GOLD=/sys/devices/system/cpu/cpufreq/policy4
GPU=/sys/class/kgsl/kgsl-3d0/devfreq

# one watchdog per boot, whether magisk or the launcher started us
L=/dev/.$ID
if ! mkdir $L 2>/dev/null; then sleep 2; kill -0 "$(cat $L/pid 2>/dev/null)" 2>/dev/null && exit 0; fi
echo $$ > $L/pid
install_launcher

until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
sleep 30

: > "$LOG"
log() { echo "$(date '+%m-%d %H:%M:%S') $*" >> "$LOG"; }
# only write when the value differs, and log it so system overrides show up. tabs read back as
# spaces, since printk reports its four values tab-separated
put() { [ -w "$1" ] || { log "FAIL $1 not writable"; return; }; cur=$(tr '\t' ' ' < "$1" 2>/dev/null); [ "$cur" = "$2" ] && return; echo "$2" > "$1" 2>/dev/null && log "set  $1 = $2 (was $cur)" || log "FAIL $1 = $2"; }
# caps only pull a limit down, a lower thermal or ssrm limit is left alone
cap() { cur=$(cat "$1" 2>/dev/null); [ -n "$cur" ] && [ "$cur" -gt "$2" ] && put "$1" "$2"; }
# back to stock, but only if the limit is still ours
uncap() { [ "$(cat "$1" 2>/dev/null)" = "$2" ] && put "$1" "$3"; }
gpu_stock() { tr ' ' '\n' < $GPU/available_frequencies | sort -n | tail -1; }

apply_once() {
  put /proc/sys/kernel/printk "3 4 1 3"
  for q in /sys/block/sd*/queue; do put "$q/iostats" 0; done
}
restore() {
  uncap $PRIME/scaling_max_freq "$PRIME_MAX" "$(cat $PRIME/cpuinfo_max_freq)"
  uncap $GOLD/scaling_max_freq "$GOLD_MAX" "$(cat $GOLD/cpuinfo_max_freq)"
  uncap $GPU/max_freq "$GPU_MAX" "$(gpu_stock)"
  put /proc/sys/kernel/printk "4 4 1 4"
  for q in /sys/block/sd*/queue; do put "$q/iostats" 1; done
}

log "started"
on=0
while true; do
  if [ -f "$STATE/remove" ]; then
    [ $on = 1 ] && restore
    log "module removed: back to stock, watchdog stopped"
    exit 0
  fi
  if [ -f "$STATE/disable" ]; then
    [ $on = 1 ] && { restore; log "turned off in Magisk: back to stock"; on=0; }
  else
    [ $on = 0 ] && { apply_once; log "on"; on=1; }
    cap $PRIME/scaling_max_freq "$PRIME_MAX"
    cap $GOLD/scaling_max_freq "$GOLD_MAX"
    cap $GPU/max_freq "$GPU_MAX"
  fi
  sleep "$WATCH_SECS"
done
