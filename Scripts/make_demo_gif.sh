#!/bin/bash
# 生成三语演示动图：assets/screenshots/demo-{zh-Hans,zh-Hant,en}.gif
# 每种语言完整走一遍「备份 → 演示数据 → 指定语言启动 → 驱动交互连拍 → 恢复 → 合成」。
# 依赖：python3 + pillow（建议 venv）；系统已授予终端屏幕录制权限。
# 用法：PYTHON=/path/to/python bash Scripts/make_demo_gif.sh [lang1 lang2 ...]（缺省录三语）
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SUPPORT="$HOME/Library/Application Support/PasteManager"
BAK="/tmp/pm_gif_backup"
FRAMES="/tmp/pm-gif-frames"
PYTHON="${PYTHON:-python3}"
LANGS="${*:-zh-Hans zh-Hant en}"
DEMO_PID=""

cleanup() {
    if [[ -n "$DEMO_PID" ]]; then kill "$DEMO_PID" 2>/dev/null || true; fi
    defaults delete com.local.PasteManager AppleLanguages 2>/dev/null || true
    sleep 1
    if [[ -d "$BAK" ]]; then
        # 合并式恢复：清掉演示行，按 content_key 补回备份行；录制期间新增的行保留不覆盖。
        sqlite3 "$SUPPORT/history.sqlite3" << SQLEOF
ATTACH DATABASE '$BAK/history.sqlite3' AS bak;
DELETE FROM entries WHERE content_key LIKE 'demo%';
INSERT OR IGNORE INTO entries SELECT * FROM bak.entries WHERE content_key NOT IN (SELECT content_key FROM entries);
DETACH DATABASE bak;
SQLEOF
        RESTORED=$(sqlite3 "$SUPPORT/history.sqlite3" "SELECT COUNT(*) FROM entries;" 2>/dev/null || echo "?")
        printf '合并恢复后共 %s 条\n' "$RESTORED"
        open -a /Applications/PasteManager.app 2>/dev/null || true
    fi
    rm -rf "$FRAMES"
}
trap cleanup EXIT

keystroke() { # $1=字符串
    osascript -e 'tell application "System Events" to keystroke "'"$1"'"' 2>/dev/null || true
}
keydown() { # $1=keycode $2=可选修饰符
    if [[ -n "${2:-}" ]]; then
        osascript -e 'tell application "System Events" to key code '"$1"' using {'"$2"'}' 2>/dev/null || true
    else
        osascript -e 'tell application "System Events" to key code '"$1" 2>/dev/null || true
    fi
}
shot() {
    screencapture -x -R "950,380,660,700" "$1" 2>/dev/null || true
}

printf '备份真实数据…\n'
osascript -e 'tell application id "com.local.PasteManager" to quit' 2>/dev/null || true
sleep 1
rm -rf "$BAK"; mkdir -p "$BAK/Images"
cp "$SUPPORT/history.sqlite3" "$BAK/"
BEFORE=$(sqlite3 "$SUPPORT/history.sqlite3" "SELECT COUNT(*) FROM entries;")
printf '真实数据 %s 条已封存\n' "$BEFORE"

ERRLOG=/tmp/pm_capture_errors.log
rm -f "$ERRLOG"

for lang in $LANGS; do
    printf '\n=== 录制 %s ===\n' "$lang"
    # 语言切换必须重启进程才生效：完全退出 → 写语言覆盖 → 全新启动
    osascript -e 'tell application id "com.local.PasteManager" to quit' 2>/dev/null || true
    sleep 1.5
    sqlite3 "$SUPPORT/history.sqlite3" < "$ROOT/assets/screenshots/demo-data.sql"
    defaults write com.local.PasteManager AppleLanguages -array "$lang"
    open -a /Applications/PasteManager.app
    sleep 2.5
    DEMO_PID=$(pgrep -x PasteManager | head -1)
    rm -rf "$FRAMES"; mkdir -p "$FRAMES"

    # 连拍 30 帧（0.5s/帧 = 15s 窗口），同时驱动演示交互；失败帧留痕不静默
    (
        ok=0; failed=0
        for i in $(seq -w 1 30); do
            if shot "$FRAMES/f$i.png"; then
                ok=$((ok+1))
            else
                failed=$((failed+1))
                printf '%s 帧 %s 截取失败\n' "$lang" "$i" >> "$ERRLOG"
            fi
            sleep 0.5
        done
        printf '%s 连拍完成 ok=%s failed=%s\n' "$lang" "$ok" "$failed" >> "$ERRLOG"
    ) &
    CAPTURE=$!

    sleep 1.5
    keydown 43 "command down"; sleep 1.5      # ⌘, 唤起面板
    keydown 125; sleep 0.6     # ↓
    keydown 125; sleep 0.6     # ↓
    keydown 125; sleep 0.9     # ↓
    keystroke "sql"; sleep 1.2  # 字面搜索过滤
    for i in 1 2 3; do keydown 51; sleep 0.25; done  # 退格清除
    sleep 0.9
    keydown 123; sleep 0.6     # ↑
    keydown 123; sleep 0.9     # ↑
    keydown 53                  # Esc 关闭面板
    wait "$CAPTURE" || true

    printf '合成 %s GIF…（需要 pillow）\n' "$lang"
    ROOT="$ROOT" GIF_LANG="$lang" "$PYTHON" - << 'PYEOF'
import glob, os
from PIL import Image

lang = os.environ["GIF_LANG"]
frames = sorted(glob.glob("/tmp/pm-gif-frames/f*.png"))
if not frames:
    err = "/tmp/pm_capture_errors.log"
    if os.path.exists(err):
        print(open(err).read())
    raise SystemExit("未捕获到任何帧，详见 /tmp/pm_capture_errors.log")
target_width = 480
images = []
for path in frames:
    im = Image.open(path).convert("RGB")
    ratio = target_width / im.width
    im = im.resize((target_width, int(im.height * ratio)), Image.LANCZOS)
    images.append(im.quantize(colors=96, method=Image.MEDIANCUT))
out = os.path.join(os.environ["ROOT"], "assets/screenshots", f"demo-{lang}.gif")
images[0].save(out, save_all=True, append_images=images[1:], duration=400, loop=0, optimize=True)
print("完成：%s（%d 帧）" % (out, len(images)))
PYEOF
done

printf '\n三语 GIF 全部完成\n'
ls -la "$ROOT/assets/screenshots/"demo-*.gif
