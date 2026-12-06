-- 演示数据：用于复现 assets/screenshots/panel-light.png 的截图场景。
-- 警告：仅在演示环境执行！会先清空 entries 表再插入合成数据。
-- 步骤：完全退出应用 → 备份 history.sqlite3 → 执行本文件 → 启动应用 → ⌘, 截图 → 恢复备份。
DELETE FROM entries;
INSERT INTO entries (kind, content_key, plain_text, search_text, created_at, last_used_at, use_count) VALUES
('text','demo-1','PasteManager：本地优先的剪贴板历史，自动粘贴一次到位。','pastemanager本地优先的剪贴板历史自动粘贴一次到位', strftime('%s','now')-120, strftime('%s','now')-120, 1),
('text','demo-2','SELECT * FROM users WHERE id = 42;  -- 示例 SQL 查询','selectfromuserswhereid42示例sql查询', strftime('%s','now')-600, strftime('%s','now')-600, 1),
('text','demo-3','https://github.com/codepoetica/PasteManager/releases/tag/v0.2.3','httpsgithubcomcodepoeticapastemanagerreleasestagv023', strftime('%s','now')-1800, strftime('%s','now')-1800, 1),
('text','demo-4','会议纪要：周四上午对齐 v0.2.3 发布清单（演示数据）','会议纪要周四上午对齐v023发布清单演示数据', strftime('%s','now')-3600, strftime('%s','now')-3600, 2);
