#!/system/bin/sh
# magisk action button: state and the live charge limit
ID=s20fe-dock
B=/sys/class/power_supply/battery
[ -f /data/adb/modules/$ID/disable ] && echo "24/7 charger mode: OFF (charges to 100%)" || echo "24/7 charger mode: ON"
kill -0 "$(cat /dev/.s20fe-dock/pid 2>/dev/null)" 2>/dev/null && echo "watchdog: running" || echo "watchdog: NOT running (reboot to start it)"
tail -n 6 "${0%/*}/dock.log"
echo "--- now"
echo "charge limit: $(cat $B/batt_full_capacity)%, draining to it: $(cat $B/batt_slate_mode)"
echo "battery: $(cat $B/capacity)% $(cat $B/status), $(( $(cat $B/batt_current_ua_now) / 1000 )) mA"
