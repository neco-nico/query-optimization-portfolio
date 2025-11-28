USE tuning_practice;

-- 再帰CTEの上限を緩和（デフォルトは1000）
-- 100万行生成に対応するため大きく設定
SET SESSION cte_max_recursion_depth = 2000000;
SET SESSION join_buffer_size = 256 * 1024 * 1024;
SET SESSION sort_buffer_size = 256 * 1024 * 1024;

START TRANSACTION;

-- ==========================================
-- 1. Generate Users (Target: 100k)
-- ==========================================
INSERT INTO users (username, created_at)
WITH RECURSIVE sequence AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM sequence WHERE n < 100000
)
SELECT 
    CONCAT('user_', n),
    NOW() - INTERVAL FLOOR(RAND() * 1000) DAY
FROM sequence;

-- ==========================================
-- 2. Generate Works (Target: 1M)
-- ==========================================
INSERT INTO works (title, genre_id, created_at)
WITH RECURSIVE sequence AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM sequence WHERE n < 1000000
)
SELECT 
    CONCAT('Awesome Work Title #', n),
    FLOOR(1 + RAND() * 50), -- genre_id (1-50)
    NOW() - INTERVAL FLOOR(RAND() * 1000) DAY
FROM sequence;

-- ==========================================
-- 3. Generate Follows (Target: 1M)
-- ==========================================
INSERT IGNORE INTO follows (follow_from, follow_to, created_at)
WITH RECURSIVE sequence AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM sequence WHERE n < 1000000
)
SELECT 
    f_from,
    f_to,
    c_at
FROM (
    SELECT 
        FLOOR(1 + RAND() * 100000) AS f_from,
        FLOOR(1 + RAND() * 100000) AS f_to,
        NOW() - INTERVAL FLOOR(RAND() * 100) DAY AS c_at
    FROM sequence
) AS temp
WHERE f_from != f_to; 

-- ==========================================
-- 4. Generate Reviews (Target: 1M)
-- ==========================================
INSERT INTO reviews (work_id, rating, comment, created_at)
WITH RECURSIVE sequence AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM sequence WHERE n < 1000000
)
SELECT 
    FLOOR(1 + RAND() * 1000000), -- work_id (1-1M)
    FLOOR(1 + RAND() * 5),     -- rating (1-5)
    CONCAT('Review #', n, ' This is generally placeholder text for review content.'),
    NOW() - INTERVAL FLOOR(RAND() * 365) DAY
FROM sequence;

-- ==========================================
-- 5. Generate Chapters (Target: 2M)
-- ==========================================
INSERT INTO chapters (work_id, sort_order)
SELECT 
    w.id,
    seq.n
FROM works w
CROSS JOIN (
    SELECT 1 AS n UNION SELECT 2
) seq;

-- ==========================================
-- 6. Generate Chapters (Target: 4M)
-- ==========================================
INSERT INTO episodes (chapter_id, body, sort_order)
SELECT 
    c.id,
    REPEAT(CONCAT('Episode content for chapter ', c.id, ' '), 5),
    seq.n
FROM chapters c
CROSS JOIN (
    SELECT 1 AS n UNION SELECT 2
) seq;

-- ==========================================
-- 7. Generate Comments (Target: 500k)
-- 直近3日間に約4,000件、残りを直近1年以内に配置
-- ==========================================
INSERT INTO comments (episode_id, user_id, body, created_at)
WITH RECURSIVE sequence AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM sequence WHERE n < 500000
)
SELECT 
    FLOOR(1 + RAND() * (SELECT MAX(id) FROM episodes)), 
    FLOOR(1 + RAND() * 100000),
    CONCAT('Comment body ', n),
    CASE 
        WHEN n <= 4000 THEN 
            -- 直近3日間（0〜3日前）
            NOW() - INTERVAL (RAND() * 3) DAY
        ELSE 
            -- それ以外は1年以内（3〜365日前）
            NOW() - INTERVAL (3 + RAND() * 362) DAY
    END AS created_at
FROM sequence;

COMMIT;

SELECT 'Large Scale Data generation completed.' AS status;
