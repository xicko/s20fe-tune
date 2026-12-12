#!/system/bin/sh
# s20 fe dock: holds the battery at a level so the phone runs off the charger with the battery
# idle. samsung's driver holds wherever the battery is instead of draining, so while above the
# level it runs on battery (slate mode) until it gets there. MODE=always does this 24/7,
# MODE=night only overnight, once it's plugged in and nobody has touched it for a while.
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
MODE=always
CHARGE_STOP=60
CHARGE_DRAIN=1
NIGHT_START=0000
MORNING_AFTER=0500
TOPUP_AT=0615
IDLE_MINS=20
WATCH_SECS=60

if [ ! -f "$CONF" ]; then
  cat > "$CONF" <<'CFG'
# s20 fe dock. reboot after editing, turn the module off in magisk to charge normally.
# always: hold 24/7. night: only hold overnight while it's plugged in and not being touched
MODE=always
# level (%) the battery is held at (batt_full_capacity), stock 100. turn protect battery off in
# settings so it doesn't write 85 over this
CHARGE_STOP=60
# 1: when above CHARGE_STOP, run on battery until it gets there. 0: just hold wherever it is
CHARGE_DRAIN=1
# night mode times (HHMM). it starts holding after NIGHT_START once it's been untouched for
# IDLE_MINS, a touch after MORNING_AFTER hands back to normal charging, TOPUP_AT does it anyway
NIGHT_START=0000
MORNING_AFTER=0500
TOPUP_AT=0615
IDLE_MINS=20
# watchdog interval (seconds)
WATCH_SECS=60
CFG
fi
. "$CONF"

B=/sys/class/power_supply/battery
P=/sys/class/power_supply

# one watchdog per boot, whether magisk or the launcher started us
L=/dev/.$ID
if ! mkdir $L 2>/dev/null; then sleep 2; kill -0 "$(cat $L/pid 2>/dev/null)" 2>/dev/null && exit 0; fi
echo $$ > $L/pid
install_launcher
TOUCH=$L/touch

until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
sleep 30

: > "$LOG"
log() { echo "$(date '+%m-%d %H:%M:%S') $*" >> "$LOG"; }
put() { [ -w "$1" ] || { log "FAIL $1 not writable"; return; }; cur=$(cat "$1" 2>/dev/null); [ "$cur" = "$2" ] && return; echo "$2" > "$1" 2>/dev/null && log "set  $1 = $2 (was $cur)" || log "FAIL $1 = $2"; }

stock() { put $B/batt_slate_mode 0; put $B/batt_full_capacity 100; }
hold() {
  put $B/batt_full_capacity "$CHARGE_STOP"
  if [ "$CHARGE_DRAIN" = "1" ] && [ "$(cat $B/capacity)" -gt "$CHARGE_STOP" ]; then
    put $B/batt_slate_mode 1
  else
    put $B/batt_slate_mode 0
  fi
}

# minutes since midnight for a HHMM value
mins() { h=${1%??}; m=${1#??}; echo $(( ${h#0} * 60 + ${m#0} )); }
# is minute $1 inside [$2, $3), wrapping past midnight
between() {
  if [ "$2" -le "$3" ]; then [ "$1" -ge "$2" ] && [ "$1" -lt "$3" ]
  else [ "$1" -ge "$2" ] || [ "$1" -lt "$3" ]; fi
}
plugged() { for s in usb ac wireless; do [ "$(cat $P/$s/online 2>/dev/null)" = "1" ] && return 0; done; return 1; }
idle_secs() { echo $(( $(date +%s) - $(stat -c %Y "$TOUCH" 2>/dev/null || echo 0) )); }

if [ "$MODE" = "night" ]; then
  # real touches and button presses, read straight off the hardware. adb or scrcpy input is
  # injected above the driver and never shows up here
  nodes=$(getevent -pl 2>/dev/null | awk '/^add device/{d=$NF} /ABS_MT_POSITION_X|KEY_POWER|KEY_VOLUMEUP/{print d}' | sort -u | tr '\n' ' ')
  : > "$TOUCH"
  rm -f $L/ev; mkfifo $L/ev
  getevent > $L/ev 2>/dev/null & GE=$!
  while read -r dev rest; do case " $nodes " in *" ${dev%:} "*) : > "$TOUCH" ;; esac; done < $L/ev & RD=$!
  trap 'kill $GE $RD 2>/dev/null' EXIT
  trap 'exit 0' TERM INT
  NS=$(mins $NIGHT_START); MA=$(mins $MORNING_AFTER); TU=$(mins $TOPUP_AT)
fi

log "started (mode $MODE)"
[ -n "$nodes" ] && log "watching input: $nodes"
on=0; night=0
while true; do
  if [ -f "$STATE/remove" ]; then
    stock
    log "module removed: charging back to stock, watchdog stopped"
    exit 0
  fi
  if [ -f "$STATE/disable" ]; then
    [ $on = 1 ] && { stock; log "turned off in Magisk: charging back to stock (100%)"; on=0; night=0; }
  elif [ "$MODE" != "night" ]; then
    [ $on = 0 ] && { log "on: holding at ${CHARGE_STOP}%"; on=1; }
    hold
  else
    [ $on = 0 ] && { stock; log "on: night mode, holds ${CHARGE_STOP}% after $NIGHT_START once plugged in and untouched ${IDLE_MINS}m"; on=1; }
    now=$(mins $(date +%H%M))
    if [ $night = 0 ]; then
      if between $now $NS $MA && plugged && [ "$(idle_secs)" -ge $((IDLE_MINS * 60)) ]; then
        night=1; log "night: plugged in and untouched ${IDLE_MINS}m at $(cat $B/capacity)%, holding at ${CHARGE_STOP}%"
      fi
    elif ! between $now $NS $MA; then
      if ! between $now $MA $TU; then
        night=0; stock; log "morning: top-up time at $(cat $B/capacity)%, charging normally"
      elif [ "$(idle_secs)" -lt $((WATCH_SECS + 5)) ]; then
        night=0; stock; log "morning: touched after $MORNING_AFTER at $(cat $B/capacity)%, charging normally"
      fi
    fi
    [ $night = 1 ] && hold
  fi
  sleep "$WATCH_SECS"
done
