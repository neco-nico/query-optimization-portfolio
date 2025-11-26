-- Case 01 改善後のクエリ
-- フォロワー数を集計し、上位10名を表示する

WITH top_followers AS (
    SELECT 
        follow_to, 
        COUNT(*) AS follower_count
    FROM follows
    GROUP BY follow_to
    ORDER BY follower_count DESC
    LIMIT 10
)
SELECT 
    u.username, 
    tf.follower_count
FROM top_followers tf
JOIN users u ON tf.follow_to = u.id
ORDER BY tf.follower_count DESC;
