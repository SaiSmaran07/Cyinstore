/**
 * Sentiment Analysis service using Featherless AI (OpenAI-compatible).
 * Analyzes YouTube comments and generates comprehensive film sentiment reports.
 */

import { supabase } from '../supabaseClient';
import { callGroq as callAI, parseJSON } from './gemini.service';

/**
 * Analyze sentiment from YouTube comments
 * @param {Array} comments - Array of comment objects with text, author, likes
 * @param {Object} projectMetadata - Film project metadata
 * @returns {Promise<Object>} Sentiment analysis report
 */
export async function analyzeSentimentFromComments(comments, projectMetadata = {}) {
  if (!comments || comments.length === 0) {
    throw new Error('No comments provided for analysis');
  }

  // Take only top 20 comments by likes to reduce token usage
  const topComments = comments
    .sort((a, b) => b.likes - a.likes)
    .slice(0, 20);

  // Format comments for analysis
  const commentTexts = topComments.map((c, i) =>
    `${i + 1}. (${c.likes} likes): ${c.text.slice(0, 200)}`
  ).join('\n');

  const prompt = `
Analyze sentiment of YouTube comments for South Indian film: ${projectMetadata.title || 'Film'}

COMMENTS (${topComments.length}):
${commentTexts}

Return ONLY valid JSON (no markdown fences, no extra text):
{
  "positive_sentiment": 55,
  "neutral_sentiment": 25,
  "negative_sentiment": 20,
  "summary_opinion": "Brief overall sentiment summary",
  "key_positive_1": "Most liked aspect",
  "key_positive_2": "Second positive",
  "key_positive_3": "Third positive",
  "concern_factor_1": "First Concern",
  "concern_problem_1": "Problem description",
  "action_strategy_1": "Action to fix",
  "concern_factor_2": "Second Concern",
  "concern_problem_2": "Problem description",
  "action_strategy_2": "Action to fix",
  "concern_factor_3": "Third Concern",
  "concern_problem_3": "Problem description",
  "action_strategy_3": "Action to fix"
}

Note: positive_sentiment + neutral_sentiment + negative_sentiment must total exactly 100.
`;

  const raw = await callAI(prompt);
  let parsed;

  try {
    parsed = parseJSON(raw);
  } catch (error) {
    console.error('Failed to parse sentiment response:', raw);
    throw new Error('Failed to parse sentiment analysis response');
  }

  // Normalise percentages to ensure they sum to 100
  const total = (parsed.positive_sentiment || 0) + (parsed.neutral_sentiment || 0) + (parsed.negative_sentiment || 0);
  if (Math.abs(total - 100) > 5) {
    const factor = 100 / total;
    parsed.positive_sentiment = Math.round(parsed.positive_sentiment * factor);
    parsed.neutral_sentiment  = Math.round(parsed.neutral_sentiment  * factor);
    parsed.negative_sentiment = 100 - parsed.positive_sentiment - parsed.neutral_sentiment;
  }

  return parsed;
}

/**
 * Save sentiment analysis to Supabase
 */
export async function saveSentimentAnalysis(projectId, analysisData, videoSources, totalComments) {
  const { data, error } = await supabase
    .from('film_sentiment_analysis')
    .insert({
      project_id: projectId,
      positive_sentiment: analysisData.positive_sentiment,
      neutral_sentiment:  analysisData.neutral_sentiment,
      negative_sentiment: analysisData.negative_sentiment,
      summary_opinion:    analysisData.summary_opinion,
      key_positive_1:     analysisData.key_positive_1,
      key_positive_2:     analysisData.key_positive_2,
      key_positive_3:     analysisData.key_positive_3,
      concern_factor_1:   analysisData.concern_factor_1,
      concern_problem_1:  analysisData.concern_problem_1,
      action_strategy_1:  analysisData.action_strategy_1,
      concern_factor_2:   analysisData.concern_factor_2,
      concern_problem_2:  analysisData.concern_problem_2,
      action_strategy_2:  analysisData.action_strategy_2,
      concern_factor_3:   analysisData.concern_factor_3,
      concern_problem_3:  analysisData.concern_problem_3,
      action_strategy_3:  analysisData.action_strategy_3,
      video_sources:            videoSources,
      total_comments_analyzed:  totalComments,
      analyzed_at: new Date().toISOString(),
    })
    .select()
    .single();

  if (error) throw error;
  return data;
}

/**
 * Get latest sentiment analysis for a project
 */
export async function getLatestSentimentAnalysis(projectId) {
  const { data, error } = await supabase
    .from('film_sentiment_analysis')
    .select('*')
    .eq('project_id', projectId)
    .order('analyzed_at', { ascending: false })
    .limit(1)
    .maybeSingle();

  if (error) throw error;
  return data;
}

/**
 * Get all sentiment analyses for a project
 */
export async function getAllSentimentAnalyses(projectId) {
  const { data, error } = await supabase
    .from('film_sentiment_analysis')
    .select('*')
    .eq('project_id', projectId)
    .order('analyzed_at', { ascending: false });

  if (error) throw error;
  return data || [];
}

/**
 * Get simplified sentiment summary for Campaign/Release pages
 */
export async function getSentimentSummary(projectId) {
  try {
    const analysis = await getLatestSentimentAnalysis(projectId);
    if (!analysis) return null;

    return {
      positivePercent: analysis.positive_sentiment,
      neutralPercent:  analysis.neutral_sentiment,
      negativePercent: analysis.negative_sentiment,
      keyPositives: [
        analysis.key_positive_1,
        analysis.key_positive_2,
        analysis.key_positive_3,
      ].filter(Boolean),
      keyConcerns: [
        {
          factor:             analysis.concern_factor_1,
          problem:            analysis.concern_problem_1,
          recommendedAction:  analysis.action_strategy_1,
        },
        {
          factor:             analysis.concern_factor_2,
          problem:            analysis.concern_problem_2,
          recommendedAction:  analysis.action_strategy_2,
        },
        {
          factor:             analysis.concern_factor_3,
          problem:            analysis.concern_problem_3,
          recommendedAction:  analysis.action_strategy_3,
        },
      ].filter(c => c.factor),
      summaryOpinion: analysis.summary_opinion,
      analyzedAt:     analysis.analyzed_at,
    };
  } catch (error) {
    console.warn('Error fetching sentiment summary:', error);
    return null;
  }
}
