#!/system/bin/sh
rm -f /data/adb/s20fe-dock.conf
# hand charging back to stock
echo 0 > /sys/class/power_supply/battery/batt_slate_mode
echo 100 > /sys/class/power_supply/battery/batt_full_capacity
rm -f /data/adb/service.d/s20fe-dock.sh
