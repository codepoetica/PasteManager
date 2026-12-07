#!/bin/bash
# 生成 assets/screenshots/demo.gif：演示「热键唤起 → 键盘导航 → 字面搜索过滤」的完整 30 秒循环。
# 前置要求：brew install gifski；本机已安装并授权 PasteManager（自动粘贴需要授权，本演示不用）。
# 安全说明：录制期间临时替换为合成演示数据，全程文件级备份，录制结束自动恢复（与 assets/screenshots/README.md 同一流程）。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SUPPORT="$HOME/Library/Application Support/PasteManager"
BAK="/tmp/pm_gif_backup"
FRAMES="/tmp/pm-gif-frames"
OUT="$ROOT/assets/screenshots/demo.gif"
DEMO_PID=""

cleanup() {
    if [[ -n "$DEMO_PID" ]]; then kill "$DEMO_PID" 2>/dev/null || true; fi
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

keystroke() {
    osascript -e 'tell application "System Events" to keystroke '"$1" 2>/dev/null || true
}
keydown() { # $1=keycode $2=可选修饰符（如 "command down"）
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

sqlite3 "$SUPPORT/history.sqlite3" << 'EOF'
DELETE FROM entries;
INSERT INTO entries (kind, content_key, plain_text, search_text, created_at, last_used_at, use_count) VALUES
('text','demo-1','PasteManager：本地优先的剪贴板历史，自动粘贴一次到位。','pastemanager本地优先的剪贴板历史自动粘贴一次到位', strftime('%s','now')-120, strftime('%s','now')-120, 1),
('text','demo-2','SELECT * FROM users WHERE id = 42;  -- 示例 SQL 查询','selectfromuserswhereid42示例sql查询', strftime('%s','now')-600, strftime('%s','now')-600, 1),
('text','demo-3','https://github.com/codepoetica/PasteManager/releases/tag/v0.2.3','httpsgithubcomcodepoeticapastemanagerreleasestagv023', strftime('%s','now')-1800, strftime('%s','now')-1800, 1),
('text','demo-4','会议纪要：周四上午对齐 v0.2.3 发布清单（演示数据）','会议纪要周四上午对齐v023发布清单演示数据', strftime('%s','now')-3600, strftime('%s','now')-3600, 2);
EOF

rm -rf "$FRAMES"; mkdir -p "$FRAMES"
HOME="$BAK/demo-home" open -a /Applications/PasteManager.app 2>/dev/null || open -a /Applications/PasteManager.app
sleep 2.5
DEMO_PID=$(pgrep -x PasteManager | head -1)

# 连拍 30 帧（0.5s/帧 = 15s 窗口），同时驱动演示交互；失败帧留痕不静默
(
    ok=0; failed=0
    ERRLOG=/tmp/pm_capture_errors.log
    rm -f "$ERRLOG"
    for i in $(seq -w 1 30); do
        if shot "$FRAMES/f$i.png"; then
            ok=$((ok+1))
        else
            failed=$((failed+1))
            printf '帧 %s 截取失败\n' "$i" >> "$ERRLOG"
        fi
        sleep 0.5
    done
    printf '连拍完成 ok=%s failed=%s\n' "$ok" "$failed" >> "$ERRLOG"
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

printf '合成 GIF…（需要 pillow：python3 -m pip install pillow，建议在 venv 中）\n'
ROOT="$ROOT" GIF_OUT="$OUT" "${PYTHON:-python3}" - << 'PYEOF'
import glob, os
from PIL import Image

frames = sorted(glob.glob("/tmp/pm-gif-frames/f*.png"))
if not frames:
    err = "/tmp/pm_capture_errors.log"
    if os.path.exists(err):
        print(open(err).read())
    raise SystemExit("未捕获到任何帧，详见 /tmp/pm_capture_errors.log")
target_width = 620
images = []
for path in frames:
    im = Image.open(path).convert("RGB")
    ratio = target_width / im.width
    im = im.resize((target_width, int(im.height * ratio)), Image.LANCZOS)
    images.append(im)
out = os.environ.get("GIF_OUT", os.path.join(os.environ["ROOT"], "assets/screenshots/demo.gif"))
images[0].save(out, save_all=True, append_images=images[1:], duration=400, loop=0, optimize=True)
print("完成：%s（%d 帧）" % (out, len(images)))
PYEOF
