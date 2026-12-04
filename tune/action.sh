#!/system/bin/sh
# magisk action button: state, recent watchdog log and live values
ID=s20fe-tune
[ -f /data/adb/modules/$ID/disable ] && echo "S20 FE Tune: OFF (stock clocks)" || echo "S20 FE Tune: ON"
kill -0 "$(cat /dev/.s20fe-tune/pid 2>/dev/null)" 2>/dev/null && echo "watchdog: running" || echo "watchdog: NOT running (reboot to start it)"
tail -n 12 "${0%/*}/tune.log"
echo "--- now"
echo "prime max: $(cat /sys/devices/system/cpu/cpufreq/policy7/scaling_max_freq)"
echo "gold max:  $(cat /sys/devices/system/cpu/cpufreq/policy4/scaling_max_freq)"
echo "gpu max:   $(cat /sys/class/kgsl/kgsl-3d0/devfreq/max_freq)"
