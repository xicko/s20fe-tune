#!/system/bin/sh
# the watchdog restores stock when it sees the module marked for removal, this just cleans up
rm -f /data/adb/s20fe-tune.conf
rm -f /data/adb/service.d/s20fe-tune.sh
