# Screenshots

- `demo.gif` — 主面板演示动图（热键唤起 → 键盘导航 → 字面搜索过滤）。由仓库根目录的 `Scripts/make_demo_gif.sh` 生成：
  1. 该脚本自动完成：备份 `~/Library/Application Support/PasteManager/history.sqlite3` → 写入 `demo-data.sql` 合成数据（⚠️ 会清空 entries 表，仅限演示环境）→ 驱动演示交互并连拍 30 帧 → **合并式恢复**真实数据（按 content_key 补回备份行，绝不覆盖录制期间的新增行）
  2. 依赖：`python3 -m pip install pillow`（建议 venv）；系统须已授予终端屏幕录制权限
  3. 产出：`assets/screenshots/demo.gif`

- 截图与演示数据全部为合成内容，不含任何真实剪贴板信息。
- `panel-light.png` 已于 v0.3.0 移除（demo.gif 取代其展示职责）。
