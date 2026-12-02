#!/system/bin/sh
# qseecomd sets vendor.sys.listeners.registered once its TEE listeners are up.
# The QTI keymaster HAL polls that property and only then registers with
# hwservicemanager. If qseecomd never manages to set it, fall back after 30 s so
# keystore2 (and the rest of recovery) still get a keymaster instance; key
# operations then fail, but the failure stays diagnosable instead of recovery
# hanging or keystore2 reporting "HW type unavailable".
i=0
while [ "$i" -lt 30 ]; do
    if [ "$(/system/bin/getprop vendor.sys.listeners.registered)" = "true" ]; then
        exit 0
    fi
    /system/bin/sleep 1
    i=$((i + 1))
done
/system/bin/setprop vendor.sys.listeners.registered true
