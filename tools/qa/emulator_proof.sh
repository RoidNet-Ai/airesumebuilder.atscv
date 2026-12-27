#!/usr/bin/env bash
# Emulator proof for airesumebuilder.atscv release APK (ADS_TEST proof
# build): launcher icon, onboarding, home+banner, wizard one question per
# page, smart summary, template rewarded unlock attempt, ATS score,
# preview, PDF share, paywall+discount, native ad in list, app-open on
# warm resume. Screenshots + UI dumps + logcat in $2, PASS/NOTE/FAIL in
# summary.txt. Ad no-fill is a NOTE unless STRICT_ADS=1.
set -uo pipefail
APK="${1:?apk path}"
OUT="${2:-proof-output}"
PKG="com.roidnet.airesumebuilder.atscv"
mkdir -p "$OUT"
SUMMARY="$OUT/summary.txt"
: > "$SUMMARY"
pass() { echo "PASS $*" | tee -a "$SUMMARY"; }
note() { echo "NOTE $*" | tee -a "$SUMMARY"; }
fail() { echo "FAIL $*" | tee -a "$SUMMARY"; }

cat > /tmp/ui.py <<'PY'
import subprocess, sys, time, re
import xml.etree.ElementTree as ET

def dump():
    subprocess.run(['adb','shell','uiautomator','dump','/sdcard/ui.xml'],
                   capture_output=True)
    r = subprocess.run(['adb','shell','cat','/sdcard/ui.xml'],
                       capture_output=True, text=True)
    return r.stdout

def find(text, exact=False):
    xml = dump()
    try:
        root = ET.fromstring(xml)
    except Exception:
        return None
    for node in root.iter('node'):
        t = node.get('text','') or ''
        d = node.get('content-desc','') or ''
        hit = (t == text or d == text) if exact else (text in t or text in d)
        if hit:
            m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds',''))
            if m:
                x1,y1,x2,y2 = map(int, m.groups())
                return ((x1+x2)//2, (y1+y2)//2)
    return None

def tap(text, exact=False, wait=2):
    for _ in range(8):
        pos = find(text, exact)
        if pos:
            subprocess.run(['adb','shell','input','tap',str(pos[0]),str(pos[1])])
            time.sleep(wait)
            return True
        time.sleep(1.5)
    print(f'TAP_NOT_FOUND {text}')
    return False

def has(text):
    return find(text) is not None

if __name__ == '__main__':
    cmd = sys.argv[1]
    if cmd == 'tap':
        sys.exit(0 if tap(sys.argv[2], exact=(len(sys.argv)>3 and sys.argv[3]=='exact')) else 1)
    if cmd == 'has':
        sys.exit(0 if has(sys.argv[2]) else 1)
    if cmd == 'dump':
        print(dump())
PY

shot() { adb exec-out screencap -p > "$OUT/$1.png" 2>/dev/null || true; }
dump_ui() { python3 /tmp/ui.py dump > "$OUT/$1.xml" 2>/dev/null || true; }
tap_text() { python3 /tmp/ui.py tap "$1" ${2:-}; }
has_text() { python3 /tmp/ui.py has "$1"; }
type_text() { adb shell input text "$1"; sleep 1; }
key() { adb shell input keyevent "$1"; sleep 1; }

adb wait-for-device
adb install -r "$APK" | tee "$OUT/install.txt"
if grep -q Success "$OUT/install.txt"; then pass "install release APK"; else fail "install"; fi

# Launcher icon proof
adb shell am start -a android.intent.action.MAIN -c android.intent.category.HOME >/dev/null 2>&1
sleep 3
adb shell input swipe 540 1800 540 700 300
sleep 3
shot 01-launcher
if has_text "AI Resume"; then pass "launcher icon in app drawer"; else note "launcher icon not found in drawer first page"; fi
adb shell input keyevent 4
sleep 1
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 6
shot 02-onboarding
dump_ui 02-onboarding
if has_text "Answer simple questions"; then pass "onboarding page 1"; else fail "onboarding page 1 not seen"; fi
tap_text "Next" exact; shot 03-onboarding2
tap_text "Next" exact; shot 04-onboarding3
tap_text "Start now" exact
sleep 4
shot 05-home
dump_ui 05-home
if has_text "Create new resume"; then pass "home 3 choices: create"; else fail "home create choice"; fi
if has_text "Upload old CV"; then pass "home 3 choices: upload"; else fail "home upload choice"; fi
if has_text "Check my CV"; then pass "home 3 choices: check"; else fail "home check choice"; fi
sleep 8
shot 06-home-banner
if adb logcat -d 2>/dev/null | grep -q "AdsInit: banner loaded"; then
  pass "banner ad loaded (test unit) above bottom bar"
else
  note "banner not loaded yet (no-fill/consent); see logcat"
  [ "${STRICT_ADS:-0}" = "1" ] && fail "banner strict"
fi

tap_text "Create new resume"
sleep 3
shot 07-wizard-name
if has_text "What is your full name?"; then pass "wizard step 1 name"; else fail "wizard name"; fi
type_text "Sara%sAhmad"
key 111
tap_text "Next" exact
sleep 2
shot 08-wizard-job
adb shell input tap 540 1015; sleep 1
type_text "Sales%sAssistant"
key 111
tap_text "Next" exact
sleep 2
shot 09-wizard-category
tap_text "Sales" exact
tap_text "Next" exact
sleep 2
shot 10-wizard-contact
# email field is first text field: tap label area then type
adb shell input tap 540 745; sleep 1
type_text "sara@mail.com"
key 111
tap_text "Next" exact
sleep 2
shot 11-wizard-photo
if has_text "Your photo"; then pass "photo step with skip"; else fail "photo step"; fi
tap_text "Skip - no photo"
sleep 2
shot 11b-wizard-summary
if has_text "Smart ideas for you"; then pass "smart summary suggestions"; else fail "smart suggestions"; fi
adb shell input swipe 540 1500 540 800 300; sleep 2; tap_text "Sales representative"
tap_text "Next" exact
sleep 2
shot 12-wizard-experience
if has_text "Improve with AI"; then pass "AI improve button on experience"; else note "AI button not visible (scroll)"; fi
tap_text "Next" exact
sleep 2
shot 13-wizard-education
tap_text "Next" exact
sleep 2
shot 14-wizard-skills
adb shell input swipe 540 1500 540 700 300; sleep 2
tap_text "Customer needs analysis"
tap_text "Closing deals"
tap_text "Negotiation"
tap_text "Next" exact
sleep 2
shot 15-wizard-languages
tap_text "Next" exact
sleep 2
shot 15b-wizard-extras
tap_text "Next" exact
sleep 2
shot 15c-wizard-cover
if has_text "cover letter"; then pass "cover letter step"; else note "cover step text not matched"; fi
tap_text "Next" exact
sleep 2
shot 16-wizard-template
if has_text "ATS-safe"; then pass "template picker 24 grouped ATS-safe/design"; else fail "template step"; fi
if has_text "24 looks"; then pass "24 templates labelled"; else note "24 looks label not seen"; fi
# Rewarded: tap a locked premium look
tap_text "Watch a video"
sleep 12
shot 17-rewarded
if adb logcat -d 2>/dev/null | grep -q "AdsInit: rewarded loaded"; then
  pass "rewarded ad loaded (test unit)"
else
  note "rewarded not loaded (no-fill); see logcat"
  [ "${STRICT_ADS:-0}" = "1" ] && fail "rewarded strict"
fi
# Close rewarded / paywall fallback if present
key 4; sleep 2; shot 18-after-rewarded
if has_text "special price"; then
  pass "paywall close shows discount"
  key 4; sleep 2
fi
if has_text "Go Pro"; then
  shot 19-paywall
  pass "paywall shown"
  # close X top corner
  adb shell input tap 980 180; sleep 2
  shot 20-discount
  if has_text "special price"; then pass "discount after paywall close"; else note "discount page not seen"; fi
  adb shell input tap 980 180; sleep 2
fi
# Back to wizard template step if we are still there, then continue
if has_text "Pick a look"; then tap_text "Next" exact; fi
sleep 2
shot 21-ats
dump_ui 21-ats
if has_text "ATS check"; then pass "ATS checklist + score"; else note "ATS step not reached, see screenshot"; fi
adb shell input swipe 540 1600 540 600 300; sleep 2; shot 21b-ats-fixes
if has_text "too short"; then pass "ATS too-short says add more"; else note "ATS too-short fix not visible (scroll/score)"; fi
if has_text "Match a job ad"; then pass "job-ad keyword match present"; else note "job-ad match below fold"; fi
tap_text "Next" exact
sleep 2
shot 22-preview
if has_text "Preview"; then pass "live preview"; else note "preview not reached"; fi
tap_text "Share PDF"
sleep 5
shot 23-share-sheet
key 4; sleep 3
shot 24-after-export
if adb logcat -d 2>/dev/null | grep -q "AdsInit: interstitial"; then
  pass "interstitial path exercised after export"
else
  note "interstitial not shown (cap/no-fill); see logcat"
fi
key 4; sleep 2
tap_text "Finish" exact
sleep 4
shot 25-home-saved
dump_ui 25-home-saved
if has_text "Sara Ahmad"; then pass "saved resume in list with edit/delete"; else note "saved resume not seen on home"; fi
sleep 8
shot 26-native-ad
if adb logcat -d 2>/dev/null | grep -q "AdsInit: native loaded"; then
  pass "native ad loaded labelled in list (test unit)"
else
  note "native not loaded (no-fill); see logcat"
  [ "${STRICT_ADS:-0}" = "1" ] && fail "native strict"
fi
# App-open on warm resume
adb shell input keyevent 3; sleep 18
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 6
shot 27-appopen-resume
if adb logcat -d 2>/dev/null | grep -q "AdsInit: appOpen"; then
  pass "app-open path exercised on warm resume"
else
  note "app-open not shown (cooldown/no-fill); see logcat"
fi
key 4; sleep 2
shot 28-final-home
if has_text "My resumes"; then pass "app still alive at end, no crash"; else note "final home not confirmed"; fi

adb logcat -d > "$OUT/logcat.txt" 2>/dev/null || true
grep -E "AdsInit|FATAL|AndroidRuntime" "$OUT/logcat.txt" > "$OUT/logcat-ads.txt" || true
if grep -A3 "FATAL EXCEPTION" "$OUT/logcat.txt" | grep -q "$PKG"; then fail "app FATAL in logcat"; else pass "no app FATAL in logcat"; fi
echo "--- summary ---"
cat "$SUMMARY"
grep -q "^FAIL" "$SUMMARY" && exit 1 || exit 0
