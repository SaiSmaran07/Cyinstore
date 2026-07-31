-- ============================================================
-- CinYstore — FULL DATABASE SETUP (run this once, all in one go)
-- Supabase Dashboard → SQL Editor → New Query → paste → Run
-- ============================================================

-- ── 1. user_profiles ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.user_profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL DEFAULT '',
    role TEXT NOT NULL DEFAULT '',
    avatar_url TEXT,
    phone TEXT,
    experience_years INTEGER,
    bio TEXT,
    company_name TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can view their own profile"   ON public.user_profiles;
DROP POLICY IF EXISTS "Users can insert their own profile" ON public.user_profiles;
DROP POLICY IF EXISTS "Users can update their own profile" ON public.user_profiles;
DROP POLICY IF EXISTS "Users can view all profiles"        ON public.user_profiles;
CREATE POLICY "Users can view their own profile"   ON public.user_profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users can insert their own profile" ON public.user_profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "Users can update their own profile" ON public.user_profiles FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);
CREATE POLICY "Users can view all profiles"        ON public.user_profiles FOR SELECT USING (true);
CREATE INDEX IF NOT EXISTS idx_user_profiles_email ON public.user_profiles(email);
CREATE INDEX IF NOT EXISTS idx_user_profiles_role  ON public.user_profiles(role);

-- ── 2. projects ───────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.projects (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL DEFAULT 'Untitled',
    status TEXT NOT NULL DEFAULT 'draft',
    confirmed_release_date DATE DEFAULT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can view their own projects"   ON public.projects;
DROP POLICY IF EXISTS "Users can insert their own projects" ON public.projects;
DROP POLICY IF EXISTS "Users can update their own projects" ON public.projects;
DROP POLICY IF EXISTS "Users can delete their own projects" ON public.projects;
CREATE POLICY "Users can view their own projects"   ON public.projects FOR SELECT USING (owner_id = auth.uid());
CREATE POLICY "Users can insert their own projects" ON public.projects FOR INSERT WITH CHECK (owner_id = auth.uid());
CREATE POLICY "Users can update their own projects" ON public.projects FOR UPDATE USING (owner_id = auth.uid());
CREATE POLICY "Users can delete their own projects" ON public.projects FOR DELETE USING (owner_id = auth.uid());
CREATE INDEX IF NOT EXISTS idx_projects_owner_id ON public.projects(owner_id);

-- ── 3. project_metadata ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.project_metadata (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL UNIQUE REFERENCES public.projects(id) ON DELETE CASCADE,
    language TEXT,
    region_primary TEXT,
    genre TEXT,
    subgenre TEXT,
    tone TEXT,
    pace TEXT,
    budget_band TEXT,
    star_power_band TEXT,
    rating TEXT,
    platform_strategy TEXT,
    runtime_minutes INTEGER,
    hero_name TEXT,
    heroine_name TEXT,
    known_faces TEXT,
    themes TEXT[],
    logline TEXT,
    interesting_hook TEXT,
    initial_media_links JSONB DEFAULT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.project_metadata ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can manage their project metadata" ON public.project_metadata;
CREATE POLICY "Users can manage their project metadata" ON public.project_metadata FOR ALL
    USING (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()))
    WITH CHECK (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()));
CREATE INDEX IF NOT EXISTS idx_project_metadata_project_id ON public.project_metadata(project_id);

-- ── 4. personas ───────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.personas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL UNIQUE REFERENCES public.projects(id) ON DELETE CASCADE,
    persona_summary TEXT,
    positioning_statement TEXT,
    core_audience_segments JSONB DEFAULT '[]',
    secondary_audience_segments JSONB DEFAULT '[]',
    tone_tags JSONB DEFAULT '[]',
    theme_tags JSONB DEFAULT '[]',
    target_core_clusters JSONB DEFAULT NULL,
    target_secondary_clusters JSONB DEFAULT NULL,
    locked BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.personas ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can manage their personas" ON public.personas;
CREATE POLICY "Users can manage their personas" ON public.personas FOR ALL
    USING (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()))
    WITH CHECK (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()));
CREATE INDEX IF NOT EXISTS idx_personas_project_id ON public.personas(project_id);

-- ── 5. team_invites ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.team_invites (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    token TEXT NOT NULL UNIQUE,
    role_hint TEXT,
    used BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.team_invites ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can manage their team invites" ON public.team_invites;
DROP POLICY IF EXISTS "Anyone can read invite by token"    ON public.team_invites;
CREATE POLICY "Users can manage their team invites" ON public.team_invites FOR ALL
    USING (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()))
    WITH CHECK (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()));
CREATE POLICY "Anyone can read invite by token" ON public.team_invites FOR SELECT USING (true);
CREATE INDEX IF NOT EXISTS idx_team_invites_token      ON public.team_invites(token);
CREATE INDEX IF NOT EXISTS idx_team_invites_project_id ON public.team_invites(project_id);
CREATE INDEX IF NOT EXISTS idx_team_invites_role_hint  ON public.team_invites(role_hint);

-- ── 6. team_responses ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.team_responses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    invite_id UUID REFERENCES public.team_invites(id) ON DELETE SET NULL,
    respondent_role TEXT,
    tone_description TEXT,
    themes_perceived TEXT,
    perceived_strengths TEXT,
    perceived_weaknesses TEXT,
    likely_audience TEXT,
    reference_films TEXT,
    raw_answers JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.team_responses ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can view responses for their projects" ON public.team_responses;
DROP POLICY IF EXISTS "Anyone can insert team responses"           ON public.team_responses;
CREATE POLICY "Users can view responses for their projects" ON public.team_responses FOR SELECT
    USING (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()));
CREATE POLICY "Anyone can insert team responses" ON public.team_responses FOR INSERT WITH CHECK (true);
CREATE INDEX IF NOT EXISTS idx_team_responses_project_id ON public.team_responses(project_id);

-- ── 7. competition_calendar ───────────────────────────────────
CREATE TABLE IF NOT EXISTS public.competition_calendar (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    release_date DATE NOT NULL,
    title TEXT NOT NULL,
    language TEXT NOT NULL,
    region_primary TEXT,
    scale TEXT,
    genre TEXT,
    notes TEXT,
    target_clusters JSONB DEFAULT NULL,
    external_buzz_score FLOAT DEFAULT NULL,
    is_confirmed BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.competition_calendar ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "All users can view competition calendar"           ON public.competition_calendar;
DROP POLICY IF EXISTS "Authenticated users can manage competition calendar" ON public.competition_calendar;
CREATE POLICY "All users can view competition calendar" ON public.competition_calendar FOR SELECT USING (true);
CREATE POLICY "Authenticated users can manage competition calendar" ON public.competition_calendar FOR ALL
    USING (auth.uid() IS NOT NULL) WITH CHECK (auth.uid() IS NOT NULL);
CREATE INDEX IF NOT EXISTS idx_competition_calendar_release_date ON public.competition_calendar(release_date);
CREATE INDEX IF NOT EXISTS idx_competition_calendar_language     ON public.competition_calendar(language);

-- ── 8. release_windows ────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.release_windows (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    primary_date DATE DEFAULT NULL,
    label TEXT,
    risk_level TEXT,
    score_numeric FLOAT DEFAULT NULL,
    pros TEXT[],
    cons TEXT[],
    explanation TEXT,
    expected_buzz_delta FLOAT DEFAULT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.release_windows ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can manage release windows for their projects" ON public.release_windows;
CREATE POLICY "Users can manage release windows for their projects" ON public.release_windows FOR ALL
    USING (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()))
    WITH CHECK (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()));
CREATE INDEX IF NOT EXISTS idx_release_windows_project_id ON public.release_windows(project_id);
CREATE INDEX IF NOT EXISTS idx_release_windows_start_date ON public.release_windows(start_date);

-- ── 9. campaign_blueprints ────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.campaign_blueprints (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL UNIQUE REFERENCES public.projects(id) ON DELETE CASCADE,
    summary TEXT,
    next_14_days_actions JSONB DEFAULT '[]',
    channels_focus JSONB DEFAULT '[]',
    action_progress JSONB DEFAULT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.campaign_blueprints ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can manage campaign blueprints for their projects" ON public.campaign_blueprints;
CREATE POLICY "Users can manage campaign blueprints for their projects" ON public.campaign_blueprints FOR ALL
    USING (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()))
    WITH CHECK (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()));
CREATE INDEX IF NOT EXISTS idx_campaign_blueprints_project_id ON public.campaign_blueprints(project_id);

-- ── 10. film_sentiment_analysis ───────────────────────────────
CREATE TABLE IF NOT EXISTS public.film_sentiment_analysis (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
    positive_sentiment INTEGER NOT NULL DEFAULT 0,
    neutral_sentiment  INTEGER NOT NULL DEFAULT 0,
    negative_sentiment INTEGER NOT NULL DEFAULT 0,
    summary_opinion    TEXT NOT NULL DEFAULT '',
    key_positive_1     TEXT NOT NULL DEFAULT '',
    key_positive_2     TEXT NOT NULL DEFAULT '',
    key_positive_3     TEXT NOT NULL DEFAULT '',
    concern_factor_1   TEXT NOT NULL DEFAULT '',
    concern_problem_1  TEXT NOT NULL DEFAULT '',
    action_strategy_1  TEXT NOT NULL DEFAULT '',
    concern_factor_2   TEXT NOT NULL DEFAULT '',
    concern_problem_2  TEXT NOT NULL DEFAULT '',
    action_strategy_2  TEXT NOT NULL DEFAULT '',
    concern_factor_3   TEXT NOT NULL DEFAULT '',
    concern_problem_3  TEXT NOT NULL DEFAULT '',
    action_strategy_3  TEXT NOT NULL DEFAULT '',
    video_sources TEXT[] NOT NULL DEFAULT '{}',
    total_comments_analyzed INTEGER NOT NULL DEFAULT 0,
    analyzed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at  TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at  TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.film_sentiment_analysis ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can manage sentiment analysis for their projects" ON public.film_sentiment_analysis;
CREATE POLICY "Users can manage sentiment analysis for their projects" ON public.film_sentiment_analysis FOR ALL
    USING (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()))
    WITH CHECK (project_id IN (SELECT id FROM public.projects WHERE owner_id = auth.uid()));
CREATE INDEX IF NOT EXISTS idx_film_sentiment_project_id  ON public.film_sentiment_analysis(project_id);
CREATE INDEX IF NOT EXISTS idx_film_sentiment_analyzed_at ON public.film_sentiment_analysis(analyzed_at DESC);

-- ── 11. buzz_config ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.buzz_config (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    project_id UUID NOT NULL UNIQUE,
    user_id UUID NOT NULL,
    youtube_urls TEXT[] DEFAULT '{}',
    instagram_handle TEXT,
    film_name TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.buzz_config ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can view their own buzz config"   ON public.buzz_config;
DROP POLICY IF EXISTS "Users can insert their own buzz config" ON public.buzz_config;
DROP POLICY IF EXISTS "Users can update their own buzz config" ON public.buzz_config;
DROP POLICY IF EXISTS "Users can delete their own buzz config" ON public.buzz_config;
CREATE POLICY "Users can view their own buzz config"   ON public.buzz_config FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own buzz config" ON public.buzz_config FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own buzz config" ON public.buzz_config FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete their own buzz config" ON public.buzz_config FOR DELETE USING (auth.uid() = user_id);
CREATE INDEX IF NOT EXISTS idx_buzz_config_project_id ON public.buzz_config(project_id);
CREATE INDEX IF NOT EXISTS idx_buzz_config_user_id    ON public.buzz_config(user_id);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.buzz_config TO authenticated;

-- ── 12. buzz_snapshots ────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.buzz_snapshots (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    project_id UUID NOT NULL,
    user_id UUID NOT NULL,
    buzz_score DECIMAL(5,2) NOT NULL DEFAULT 0,
    watch_time_norm DECIMAL(5,2) NOT NULL DEFAULT 0,
    share_rate_norm DECIMAL(5,2) NOT NULL DEFAULT 0,
    sentiment_score_norm DECIMAL(5,2) NOT NULL DEFAULT 0,
    search_growth_norm DECIMAL(5,2) NOT NULL DEFAULT 0,
    engagement_rate_norm DECIMAL(5,2) NOT NULL DEFAULT 0,
    metadata JSONB DEFAULT '{}',
    ai_insights TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.buzz_snapshots ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can view their own buzz snapshots"   ON public.buzz_snapshots;
DROP POLICY IF EXISTS "Users can insert their own buzz snapshots" ON public.buzz_snapshots;
DROP POLICY IF EXISTS "Users can delete their own buzz snapshots" ON public.buzz_snapshots;
CREATE POLICY "Users can view their own buzz snapshots"   ON public.buzz_snapshots FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert their own buzz snapshots" ON public.buzz_snapshots FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete their own buzz snapshots" ON public.buzz_snapshots FOR DELETE USING (auth.uid() = user_id);
CREATE INDEX IF NOT EXISTS idx_buzz_snapshots_project_id ON public.buzz_snapshots(project_id);
CREATE INDEX IF NOT EXISTS idx_buzz_snapshots_user_id    ON public.buzz_snapshots(user_id);
CREATE INDEX IF NOT EXISTS idx_buzz_snapshots_created_at ON public.buzz_snapshots(created_at DESC);
GRANT SELECT, INSERT, DELETE ON public.buzz_snapshots TO authenticated;

-- ── 13. audience_segments_master (reference table) ────────────
CREATE TABLE IF NOT EXISTS public.audience_segments_master (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT NOT NULL UNIQUE,
    label TEXT NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.audience_segments_master ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "All users can view audience segments" ON public.audience_segments_master;
CREATE POLICY "All users can view audience segments" ON public.audience_segments_master FOR SELECT USING (true);
INSERT INTO public.audience_segments_master (code, label) VALUES
    ('URBAN_YOUTH_18_30',   'Urban Youth 18-30'),
    ('URBAN_WOMEN_18_35',   'Urban Women 18-35'),
    ('COLLEGE_CROWD',       'College Crowd'),
    ('FAMILY_ALL_AGES',     'Family All Ages'),
    ('MASS_RURAL',          'Mass Rural'),
    ('OTT_VIEWER_25_40',    'OTT Viewer 25-40'),
    ('DIASPORA',            'Diaspora'),
    ('SENIOR_FAMILY',       'Senior Family')
ON CONFLICT (code) DO NOTHING;

-- ── 14. Shared updated_at trigger function ────────────────────
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

-- Attach trigger to every table that has updated_at
DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'user_profiles','projects','project_metadata','personas',
    'competition_calendar','release_windows','campaign_blueprints',
    'film_sentiment_analysis','buzz_config'
  ] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_%s_updated_at ON public.%s', t, t);
    EXECUTE format(
      'CREATE TRIGGER trg_%s_updated_at BEFORE UPDATE ON public.%s FOR EACH ROW EXECUTE FUNCTION public.set_updated_at()',
      t, t
    );
  END LOOP;
END $$;

-- ── 15. Sample exam / festival data ──────────────────────────
CREATE TABLE IF NOT EXISTS public.exam_calendar (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    region TEXT NOT NULL,
    exam_type TEXT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.exam_calendar ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "All users can view exam calendar" ON public.exam_calendar;
CREATE POLICY "All users can view exam calendar" ON public.exam_calendar FOR SELECT USING (true);
INSERT INTO public.exam_calendar (region, exam_type, start_date, end_date, description) VALUES
    ('AP/TG', 'school_board',  '2026-03-15', '2026-03-30', 'SSC/Intermediate Board Exams'),
    ('TN',    'school_board',  '2026-03-10', '2026-03-25', 'HSC Board Exams'),
    ('KA',    'college_sem',   '2026-04-01', '2026-04-15', 'University Semester Exams')
ON CONFLICT DO NOTHING;

CREATE TABLE IF NOT EXISTS public.festival_calendar (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    festival_name TEXT NOT NULL,
    region TEXT,
    date DATE NOT NULL,
    favorable_for_clusters JSONB DEFAULT '[]',
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.festival_calendar ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "All users can view festival calendar" ON public.festival_calendar;
CREATE POLICY "All users can view festival calendar" ON public.festival_calendar FOR SELECT USING (true);
INSERT INTO public.festival_calendar (festival_name, region, date, favorable_for_clusters, notes) VALUES
    ('Ugadi',        'AP/TG/KA',  '2026-03-22', '["FAMILY_FESTIVAL"]',                          'Telugu/Kannada New Year'),
    ('Tamil New Year','TN',       '2026-04-14', '["FAMILY_FESTIVAL"]',                          'Favorable for family films'),
    ('Sankranti',    'Pan South', '2026-01-14', '["FAMILY_FESTIVAL","MASS_SINGLE_SCREEN"]',     'Peak mass + family window')
ON CONFLICT DO NOTHING;

-- ============================================================
-- DONE — all tables created, RLS enabled, sample data inserted.
-- ============================================================
