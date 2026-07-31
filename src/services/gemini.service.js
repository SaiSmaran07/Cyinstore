/**
 * Featherless AI service (OpenAI-compatible endpoint).
 * Drop-in replacement for the previous Groq/Gemini client.
 *
 * Endpoint: https://api.featherless.ai/v1/chat/completions
 * Auth:     Authorization: Bearer <FEATHERLESS_API_KEY>
 *
 * Two model tiers:
 *   REACT_APP_FEATHERLESS_MODEL        – fast / cheap  (Qwen3-8B)
 *   REACT_APP_FEATHERLESS_MODEL_STRONG – heavy reasoning (Qwen2.5-72B-Instruct)
 */

const API_KEY = process.env.REACT_APP_FEATHERLESS_API_KEY
  || process.env.FEATHERLESS_API_KEY
  || '';

const MODEL_FAST   = process.env.REACT_APP_FEATHERLESS_MODEL        || 'Qwen/Qwen3-8B';
const MODEL_STRONG = process.env.REACT_APP_FEATHERLESS_MODEL_STRONG || 'Qwen/Qwen2.5-72B-Instruct';
const BASE         = 'https://api.featherless.ai/v1/chat/completions';

if (!API_KEY) {
  console.warn('⚠️  FEATHERLESS_API_KEY is not set. Add it to your .env file.');
}

/**
 * Call the Featherless API.
 * @param {string} prompt
 * @param {{ strong?: boolean, retries?: number }} opts
 *   strong=true  → uses MODEL_STRONG for heavy reasoning tasks
 * @returns {Promise<string>} raw text response
 */
async function callFeatherless(prompt, { strong = false, retries = 0 } = {}) {
  const MAX_RETRIES = 3;
  const model = strong ? MODEL_STRONG : MODEL_FAST;

  let res;
  try {
    res = await fetch(BASE, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${API_KEY}`,
      },
      body: JSON.stringify({
        model,
        messages: [{ role: 'user', content: prompt }],
        temperature: 0.7,
        max_tokens: 1500,
      }),
    });
  } catch (networkErr) {
    if (retries < MAX_RETRIES) {
      await new Promise(r => setTimeout(r, 1000 * (retries + 1)));
      return callFeatherless(prompt, { strong, retries: retries + 1 });
    }
    throw new Error('Network error reaching Featherless AI. Check your connection.');
  }

  if (res.status === 429 || res.status === 503) {
    if (retries < MAX_RETRIES) {
      await new Promise(r => setTimeout(r, 1500 * (retries + 1)));
      return callFeatherless(prompt, { strong, retries: retries + 1 });
    }
    throw new Error('Featherless AI is rate-limited. Please try again shortly.');
  }

  if (!res.ok) {
    const err = await res.json().catch(() => ({}));
    throw new Error(err?.error?.message || `Featherless API error ${res.status}`);
  }

  const data = await res.json();
  const text = data?.choices?.[0]?.message?.content || '';
  return text.trim();
}

/**
 * Parse a JSON block from an LLM response.
 * Handles responses wrapped in ```json ... ``` fences as well as raw JSON.
 * @param {string} raw
 * @returns {any} parsed object
 */
function parseJSON(raw) {
  // Strip markdown fences if present
  const fenceMatch = raw.match(/```(?:json)?\s*([\s\S]*?)```/);
  const jsonStr = fenceMatch ? fenceMatch[1].trim() : raw.trim();

  // Some models emit a <think>...</think> block before JSON — strip it
  const clean = jsonStr.replace(/<think>[\s\S]*?<\/think>/gi, '').trim();

  try {
    return JSON.parse(clean);
  } catch (e) {
    // Last resort: find the first { ... } or [ ... ] block
    const objMatch = clean.match(/(\{[\s\S]*\}|\[[\s\S]*\])/);
    if (objMatch) {
      return JSON.parse(objMatch[1]);
    }
    throw new Error(`Failed to parse LLM response as JSON.\nRaw response:\n${raw}`);
  }
}

// ─── Public API ───────────────────────────────────────────────────────────────

/**
 * Generate custom team POV questions tailored to this specific film.
 * Returns: { questions: [{id, label, type, options?}] }
 */
export async function generateTeamFormQuestions(metadata) {
  const prompt = `
You are a South Indian film marketing strategist.

A producer has submitted the following basic details about their film:
- Title: ${metadata.title || 'Untitled'}
- Language: ${metadata.language || ''}
- Region: ${metadata.region_primary || ''}
- Genre: ${metadata.genre || ''} ${metadata.subgenre ? '/ ' + metadata.subgenre : ''}
- Tone: ${metadata.tone || ''}, Pace: ${metadata.pace || ''}
- Budget: ${metadata.budget_band || ''}, Star power: ${metadata.star_power_band || ''}
- Logline: ${metadata.logline || 'not provided'}
- Interesting hook: ${metadata.interesting_hook || 'not provided'}

Generate exactly 6 insightful questions to ask team members (director, writer, co-producer) to help understand the film's persona and target audience.

The questions must be:
- Specific to THIS film's genre, tone, and region (not generic)
- Varied: mix of short-answer, choice/select, and open-ended types
- Aimed at uncovering: audience perception, tone accuracy, competitive positioning, emotional hook

Respond ONLY with valid JSON in this exact format (no extra text, no markdown fences):
{
  "questions": [
    { "id": "q1", "label": "Question text here?", "type": "text", "placeholder": "Your answer..." },
    { "id": "q2", "label": "Question text here?", "type": "select", "options": ["Option A", "Option B", "Option C"] },
    { "id": "q3", "label": "Question text here?", "type": "textarea", "placeholder": "Elaborate here..." }
  ]
}
Types allowed: "text", "textarea", "select"
`;

  const raw = await callFeatherless(prompt);
  const parsed = parseJSON(raw);
  return parsed.questions || [];
}

/**
 * Generate persona + audience segments from project metadata + team responses.
 * Returns: { persona_summary, positioning_statement, core_segments[], secondary_segments[], tags[] }
 */
export async function generatePersona(metadata, teamResponses = []) {
  const responseSummary = teamResponses.length > 0
    ? teamResponses.map((r, i) =>
        `Respondent ${i + 1} (${r.respondent_role || 'team member'}):
         Tone: ${r.tone_description || '-'}
         Themes: ${r.themes_perceived || '-'}
         Strengths: ${r.perceived_strengths || '-'}
         Weaknesses: ${r.perceived_weaknesses || '-'}
         Likely audience: ${r.likely_audience || '-'}
         Reference films: ${r.reference_films || '-'}`
      ).join('\n\n')
    : 'No team responses yet.';

  const prompt = `
You are a South Indian film marketing and audience strategy expert.

A producer has filled in the following details about their film:
- Title: ${metadata.title || 'Untitled'}
- Language: ${metadata.language || ''}, Region: ${metadata.region_primary || ''}
- Genre: ${metadata.genre || ''} / ${metadata.subgenre || ''}
- Tone: ${metadata.tone || ''}, Pace: ${metadata.pace || ''}
- Budget: ${metadata.budget_band || ''}, Star power: ${metadata.star_power_band || ''}
- Rating: ${metadata.rating || ''}, Platform strategy: ${metadata.platform_strategy || ''}
- Hero: ${metadata.hero_name || ''}, Heroine: ${metadata.heroine_name || ''}
- Runtime: ${metadata.runtime_minutes || ''} min
- Logline: ${metadata.logline || 'not provided'}
- Hook: ${metadata.interesting_hook || 'not provided'}

Team responses:
${responseSummary}

Based on all this, generate a comprehensive film persona and target audience analysis.

Respond ONLY with valid JSON in this exact format (no extra text, no markdown fences):
{
  "persona_summary": "3-4 sentence description of the film's core identity, emotional tone, archetypal story, and cultural positioning. Be specific to South Indian context.",
  "positioning_statement": "One crisp sentence: '[Film title] is a [genre] for [primary audience] in [region/context] who want [emotional need].'",
  "core_audience_segments": ["URBAN_YOUTH_18_30", "COLLEGE_CROWD"],
  "secondary_audience_segments": ["OTT_VIEWER_25_40", "DIASPORA"],
  "tone_tags": ["raw", "emotional", "mass-appealing"],
  "theme_tags": ["revenge", "social justice", "brotherhood"]
}

Available segment codes (pick 1-3 each):
URBAN_YOUTH_18_30, URBAN_WOMEN_18_35, COLLEGE_CROWD, FAMILY_ALL_AGES, MASS_RURAL, OTT_VIEWER_25_40, DIASPORA, SENIOR_FAMILY
`;

  const raw = await callFeatherless(prompt, { strong: false });
  const parsed = parseJSON(raw);
  return parsed;
}

// ─── Aliases for backward compatibility ──────────────────────────────────────
// Other service files import { callGroq, parseJSON } from './gemini.service'
export { callFeatherless as callGroq, callFeatherless as callGemini, parseJSON };
