#!/system/bin/sh
# s20 fe dock: 24/7 charger mode. holds the battery at a level so the phone runs off the charger
# with the battery idle. samsung's driver holds wherever the battery is instead of draining, so
# while above the level it runs on battery (slate mode) until it gets there. turn it off in magisk
# to charge to 100% again.
ID=s20fe-dock
STATE=/data/adb/modules/$ID
MODDIR=${0%/*}
CONF=/data/adb/$ID.conf
LOG=$MODDIR/dock.log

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
CHARGE_STOP=60
CHARGE_DRAIN=1
WATCH_SECS=60

if [ ! -f "$CONF" ]; then
  cat > "$CONF" <<'CFG'
# s20 fe dock. reboot after editing, turn the module off in magisk to charge normally.
# level (%) the battery is held at (batt_full_capacity), stock 100. turn protect battery off in
# settings so it doesn't write 85 over this
CHARGE_STOP=60
# 1: when above CHARGE_STOP, run on battery until it gets there. 0: just hold wherever it is
CHARGE_DRAIN=1
# watchdog interval (seconds)
WATCH_SECS=60
CFG
fi
. "$CONF"

B=/sys/class/power_supply/battery

# one watchdog per boot, whether magisk or the launcher started us
L=/dev/.$ID
if ! mkdir $L 2>/dev/null; then sleep 2; kill -0 "$(cat $L/pid 2>/dev/null)" 2>/dev/null && exit 0; fi
echo $$ > $L/pid
install_launcher

until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
sleep 30

: > "$LOG"
log() { echo "$(date '+%m-%d %H:%M:%S') $*" >> "$LOG"; }
put() { [ -w "$1" ] || { log "FAIL $1 not writable"; return; }; cur=$(cat "$1" 2>/dev/null); [ "$cur" = "$2" ] && return; echo "$2" > "$1" 2>/dev/null && log "set  $1 = $2 (was $cur)" || log "FAIL $1 = $2"; }

stock() { put $B/batt_slate_mode 0; put $B/batt_full_capacity 100; }

log "started"
on=0
while true; do
  if [ -f "$STATE/remove" ]; then
    stock
    log "module removed: charging back to stock, watchdog stopped"
    exit 0
  fi
  if [ -f "$STATE/disable" ]; then
    [ $on = 1 ] && { stock; log "turned off in Magisk: charging back to stock (100%)"; on=0; }
  else
    [ $on = 0 ] && { log "on: holding at ${CHARGE_STOP}%"; on=1; }
    put $B/batt_full_capacity "$CHARGE_STOP"
    if [ "$CHARGE_DRAIN" = "1" ] && [ "$(cat $B/capacity)" -gt "$CHARGE_STOP" ]; then
      put $B/batt_slate_mode 1
    else
      put $B/batt_slate_mode 0
    fi
  fi
  sleep "$WATCH_SECS"
done
