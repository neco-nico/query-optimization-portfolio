-- Case 02 ベースラインクエリ
-- 特定ジャンルの平均評価ランキング

SELECT w.title, AVG(r.rating) AS avg_rating
FROM works w 
JOIN reviews r ON w.id = r.work_id
WHERE w.genre_id = 1
GROUP BY w.id
ORDER BY avg_rating DESC
LIMIT 10;
