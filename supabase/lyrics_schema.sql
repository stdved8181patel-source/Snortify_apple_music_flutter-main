-- Snortify Advanced Lyrics & Synchronization Schema
-- Supports LRCLIB, WhisperX word-level timings, sources, and alignment statuses.

CREATE TABLE IF NOT EXISTS song_lyrics (
  song_id UUID PRIMARY KEY REFERENCES songs(id) ON DELETE CASCADE,
  lyrics_text TEXT NOT NULL,
  lyrics_type TEXT DEFAULT 'plain', -- 'plain', 'synchronized', 'whisperx'
  word_timings JSONB, -- Word-level timing array: [{"word": "...", "start": 0.0, "end": 0.5}, ...]
  lyrics_source TEXT DEFAULT 'manual', -- 'lrclib', 'whisperx', 'manual', 'lrc_file'
  sync_status TEXT DEFAULT 'synchronized', -- 'synchronized', 'needs_review', 'pending_alignment', 'failed', 'plain'
  alignment_confidence FLOAT, -- Confidence score from 0.0 to 1.0
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE song_lyrics ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if any to ensure idempotency when re-running in Supabase SQL Editor
DROP POLICY IF EXISTS "Anyone can read song_lyrics" ON song_lyrics;
DROP POLICY IF EXISTS "Admins can manage song_lyrics" ON song_lyrics;

-- Allow anyone to read song lyrics
CREATE POLICY "Anyone can read song_lyrics"
  ON song_lyrics FOR SELECT
  USING (true);

-- Allow admins or service role to manage lyrics
CREATE POLICY "Admins can manage song_lyrics"
  ON song_lyrics FOR ALL
  USING (public.is_admin() OR auth.role() = 'service_role');
