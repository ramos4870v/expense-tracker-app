#!/usr/bin/env bash
# Usage: smoke-test.sh app.apk
# On an emulator: installs the previous app and the new one side by side, opens the new one,
# restores a backup file through Android's file picker, and checks that the entries survive
# reinstalling the app over itself.
set -uo pipefail
APK=$1; APP=in.adi.dailyexpenses
mkdir -p smoke
fail() { echo "FAIL: $1" | tee -a smoke/result.txt; }
ok() { echo "ok: $1" | tee -a smoke/result.txt; }
shot() { adb exec-out screencap -p > "smoke/$1.png"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb exec-out cat /sdcard/ui.xml > smoke/ui.xml; }
find_node() {
  python3 - "$1" <<'P'
import re,sys
for n in re.findall(r"<node[^>]*>",open("smoke/ui.xml",encoding="utf8",errors="replace").read()):
    t=re.findall(r' (?:text|content-desc)="([^"]*)"',n)
    b=re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',n)
    if b and any(re.search(sys.argv[1],x) for x in t):
        a=list(map(int,b.groups()))
        if a[2]>a[0] and a[3]>a[1]: print((a[0]+a[2])//2,(a[1]+a[3])//2); break
P
}
wait_for() { local p i; for i in 1 2 3 4 5 6; do dump; p=$(find_node "$1"); [ -n "$p" ] && { echo "$p"; return 0; }; sleep 1; done; return 1; }
tap() { local p; if p=$(wait_for "$1"); then adb shell input tap $p; sleep 2; ok "tapped $1"; else fail "could not find $1"; return 1; fi; }
swipe_up() { adb shell input swipe 160 480 160 120 250; sleep 1; }

adb shell settings put global hide_error_dialogs 1
curl -fsSL -o /tmp/old.apk https://github.com/ramos4870v/expense-tracker-app/releases/download/v1.0.5/expenses.apk
adb install /tmp/old.apk && adb install "$APK" && ok "installs next to the old app" || fail install

today=$(adb shell date +%F | tr -d '\r')
cat > /tmp/expenses-backup-test.json <<J
{"app":"daily-expense-tracker","version":1,"count":2,"entries":[
{"id":"t1","date":"$today","item":"Test tea","cat":"Food","amt":21,"pay":"UPI"},
{"id":"t2","date":"$today","item":"Test rice","cat":"Food","amt":410}]}
J
adb push /tmp/expenses-backup-test.json /sdcard/Download/ >/dev/null
adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/expenses-backup-test.json >/dev/null
adb logcat -c
adb shell am start -W -n "$APP/in.adi.expenses.MainActivity"; sleep 8; shot home

tap '^Insights'
tap '^Month report$'
tap '^Backup and samples$'
for i in 1 2 3 4 5 6; do dump; [ -n "$(find_node '^Restore$')" ] && break; swipe_up; done
swipe_up; shot insights
tap '^Restore$'; sleep 3; shot picker
if ! tap 'expenses-backup-test'; then tap '^Show roots'; tap '^Downloads'; tap 'expenses-backup-test'; fi
sleep 2; shot restored
tap '^Home$'; shot home-restored
dump; [ -n "$(find_node 'total ₹431')" ] && ok "entries restored" || fail "entries not restored"

adb install -r "$APK" && ok "installs over itself" || fail "update install"
adb shell am start -W -n "$APP/in.adi.expenses.MainActivity"; sleep 6
wait_for 'total ₹431' >/dev/null && ok "entries still there after update" || fail "entries lost after update"
shot updated
tap '^Say what you spent'; shot mic-permission
tap '^(While using the app|Only this time)'; sleep 2; shot mic
adb logcat -d | grep -E 'FATAL|Capacitor|chromium.*(ERROR|CONSOLE)|SpeechRecog' | tail -60 > smoke/log.txt
adb shell pidof "$APP" >/dev/null && ok "still running" || fail "not running"
grep -q "FATAL EXCEPTION" smoke/log.txt && fail crash
! grep -q FAIL smoke/result.txt
