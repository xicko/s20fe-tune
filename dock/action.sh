#!/system/bin/sh
# magisk action button: state, mode and the live charge limit
ID=s20fe-dock
B=/sys/class/power_supply/battery
MODE=always; . /data/adb/$ID.conf 2>/dev/null
[ -f /data/adb/modules/$ID/disable ] && echo "charger mode: OFF (charges to 100%)" || echo "charger mode: ON ($MODE)"
kill -0 "$(cat /dev/.s20fe-dock/pid 2>/dev/null)" 2>/dev/null && echo "watchdog: running" || echo "watchdog: NOT running (reboot to start it)"
[ "$MODE" = "night" ] && [ -f /dev/.$ID/touch ] && echo "last real touch: $(( ($(date +%s) - $(stat -c %Y /dev/.$ID/touch)) / 60 ))m ago"
tail -n 6 "${0%/*}/dock.log"
echo "--- now"
echo "charge limit: $(cat $B/batt_full_capacity)%, draining to it: $(cat $B/batt_slate_mode)"
echo "battery: $(cat $B/capacity)% $(cat $B/status), $(( $(cat $B/batt_current_ua_now) / 1000 )) mA"
