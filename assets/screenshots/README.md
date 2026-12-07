# Screenshots

- `demo-zh-Hans.gif` / `demo-zh-Hant.gif` / `demo-en.gif` — 主面板三语演示动图（热键唤起 → 键盘导航 → 字面搜索过滤，各对应语言的界面）。由仓库根目录的 `Scripts/make_demo_gif.sh` 生成（缺省一次录制三语，可用参数指定单语）：
  1. 每种语言自动完成：完全退出应用 → 写入该语言覆盖（`AppleLanguages`）→ 备份 `~/Library/Application Support/PasteManager/history.sqlite3` → 执行 `demo-data.sql` 合成数据（⚠️ 会清空 entries 表，仅限演示环境）→ 驱动演示交互并连拍 30 帧 → **合并式恢复**真实数据（按 content_key 补回备份行，绝不覆盖录制期间的新增行）→ 清除语言覆盖
  2. 依赖：`python3 -m pip install pillow`（建议 venv，脚本经 `PYTHON` 环境变量指定解释器）；系统须已授予终端屏幕录制权限
  3. 产出：`assets/screenshots/demo-<lang>.gif` × 3

- 截图与演示数据全部为合成内容，不含任何真实剪贴板信息。
- `panel-light.png` 已于 v0.3.0 移除（三语 demo GIF 取代其展示职责）。
