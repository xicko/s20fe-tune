# install the boot launcher now too, so a module turned off before its first reboot still starts
mkdir -p /data/adb/service.d
cat > /data/adb/service.d/s20fe-dock.sh <<'EOS'
#!/system/bin/sh
# started every boot for s20fe-dock, so it can be switched on live
[ -f /data/adb/modules/s20fe-dock/service.sh ] || { rm -f $0; exit 0; }
exec sh /data/adb/modules/s20fe-dock/service.sh
EOS
chmod 755 /data/adb/service.d/s20fe-dock.sh
