-- Case 04 用 DDL & インデックス

-- 関数式に直接インデックスを貼る
CREATE INDEX idx_text_length_func ON episodes((CHAR_LENGTH(body)));

-- JOIN用インデックス
CREATE INDEX idx_episodes_chapter_id ON episodes(chapter_id);
CREATE INDEX idx_chapters_work_id ON chapters(work_id);
