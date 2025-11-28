-- Case 03 Indexes Setup

-- 絞り込みとJOINを考慮した複合インデックス
CREATE INDEX idx_comments_created_at_episode_id ON comments(created_at, episode_id);

-- 結合用インデックス（既存）
CREATE INDEX idx_chapters_work_id ON chapters(work_id);
CREATE INDEX idx_episodes_chapter_id ON episodes(chapter_id);
CREATE INDEX idx_comments_episode_id ON comments(episode_id);
