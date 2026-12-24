#!/usr/bin/env bash
# Installs the previous app and the new one side by side, opens the new one, and checks it stays up.
set -euo pipefail
APP=in.adi.dailyexpenses
mkdir -p smoke
curl -fsSL -o /tmp/old.apk https://github.com/ramos4870v/expense-tracker-app/releases/download/v1.0.5/expenses.apk
adb install /tmp/old.apk
adb install daily-expenses-unreleased.apk
adb shell pm list packages | grep in.adi | tee smoke/packages.txt
adb logcat -c
adb shell am start -W -n "$APP/in.adi.expenses.MainActivity"
sleep 12
adb exec-out screencap -p > smoke/home.png
size=$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | tail -1); w=${size%x*}; h=${size#*x}
# Mic button, then the system's permission question.
adb shell uiautomator dump /sdcard/ui.xml >/dev/null && adb pull /sdcard/ui.xml smoke/home.xml >/dev/null
tap() { # tap the first element whose text or description matches
  python3 - "$1" "$2" <<'P'
import re,sys
x=open(sys.argv[1],encoding="utf8").read()
for n in re.findall(r"<node[^>]*>",x):
    t=" ".join(re.findall(r'(?:text|content-desc)="([^"]*)"',n))
    b=re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',n)
    if b and re.search(sys.argv[2],t):
        a=list(map(int,b.groups())); print((a[0]+a[2])//2,(a[1]+a[3])//2); break
P
}
p=$(tap smoke/home.xml '^Insights'); echo "insights at: $p"
[ -n "$p" ] && adb shell input tap $p && sleep 3 && adb exec-out screencap -p > smoke/insights.png
adb shell input swipe $((w/2)) $((h*3/4)) $((w/2)) $((h/8)) 200; sleep 1
adb shell input swipe $((w/2)) $((h*3/4)) $((w/2)) $((h/8)) 200; sleep 2
adb exec-out screencap -p > smoke/insights-end.png
adb shell uiautomator dump /sdcard/ui.xml >/dev/null && adb pull /sdcard/ui.xml smoke/insights.xml >/dev/null
p=$(tap smoke/insights.xml '^Restore'); echo "restore at: $p"
[ -n "$p" ] && adb shell input tap $p && sleep 4 && adb exec-out screencap -p > smoke/restore.png
adb shell input keyevent BACK; sleep 1
p=$(tap smoke/home.xml '^Say what you spent'); echo "mic at: $p"
[ -n "$p" ] && adb shell input tap $p && sleep 4 && adb exec-out screencap -p > smoke/mic.png
adb logcat -d | grep -E 'FATAL|AndroidRuntime|Capacitor|chromium.*(ERROR|CONSOLE)' > smoke/log.txt || true
adb shell pidof "$APP" || { echo "App is not running"; exit 1; }
! grep -q "FATAL EXCEPTION" smoke/log.txt
