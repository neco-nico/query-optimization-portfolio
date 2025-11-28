-- Case 03 改善後のクエリ
-- 直近3日間のコメント数ランキング

WITH work_stats AS (
    SELECT ch.work_id, COUNT(*) AS cnt
    FROM comments c
    JOIN episodes e ON c.episode_id = e.id
    JOIN chapters ch ON e.chapter_id = ch.id
    WHERE c.created_at >= NOW() - INTERVAL 3 DAY
    GROUP BY ch.work_id
)
SELECT w.title, ws.cnt AS total_comments
FROM work_stats ws
JOIN works w ON ws.work_id = w.id
ORDER BY total_comments DESC
LIMIT 10;
