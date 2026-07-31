// ─── API Keys ────────────────────────────────────────────────────────────────
export const YOUTUBE_API_KEY      = process.env.REACT_APP_YOUTUBE_API_KEY;
export const SPORTS_API_KEY       = process.env.REACT_APP_SPORTS_API_KEY;
export const GOOGLE_CALENDAR_API_KEY = process.env.REACT_APP_GOOGLE_CALENDAR_API_KEY;

// Featherless AI (replaces Groq)
export const FEATHERLESS_API_KEY     = process.env.REACT_APP_FEATHERLESS_API_KEY
                                    || process.env.FEATHERLESS_API_KEY
                                    || '';
export const FEATHERLESS_MODEL       = process.env.REACT_APP_FEATHERLESS_MODEL        || 'Qwen/Qwen3-8B';
export const FEATHERLESS_MODEL_STRONG = process.env.REACT_APP_FEATHERLESS_MODEL_STRONG || 'Qwen/Qwen2.5-72B-Instruct';

// ─── API Endpoints (Supabase auth / user) ────────────────────────────────────
export const API_ENDPOINTS = {
  AUTH: {
    SIGN_IN:     '/auth/sign-in',
    SIGN_OUT:    '/auth/sign-out',
    GET_SESSION: '/auth/session',
  },
  USERS: {
    GET_PROFILE:     (userId) => `/users/${userId}`,
    UPDATE_PROFILE:  (userId) => `/users/${userId}`,
    GET_PREFERENCES: (userId) => `/users/${userId}/preferences`,
  },
};

// ─── Supabase table names ────────────────────────────────────────────────────
export const TABLES = {
  USERS:                   'users',
  PROFILES:                'profiles',
  SETTINGS:                'user_settings',
  PROJECTS:                'projects',
  PROJECT_METADATA:        'project_metadata',
  TEAM_INVITES:            'team_invites',
  TEAM_RESPONSES:          'team_responses',
  PERSONAS:                'personas',
  AUDIENCE_SEGMENTS_MASTER:'audience_segments_master',
  COMPETITION_CALENDAR:    'competition_calendar',
  RELEASE_WINDOWS:         'release_windows',
  BUZZ_SNAPSHOTS:          'buzz_snapshots',
  CAMPAIGN_BLUEPRINTS:     'campaign_blueprints',
  FILM_SENTIMENT_ANALYSIS: 'film_sentiment_analysis',
};
