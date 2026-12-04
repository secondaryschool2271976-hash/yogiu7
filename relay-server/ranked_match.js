"use strict";

// Ranked matchmaking maths for the relay (التصنيف). Pure functions, no sockets, so they can be
// unit tested with `node --test`. The numbers mirror game/core/ranked_points.gd in the client
// (RankedPoints.*): keep both in step. Points are client-reported, like wins and losses.

// Points of a player with no record (and of old clients that send none). Keep equal to
// RankedPoints.START_POINTS in the client.
const DEFAULT_POINTS = 0;
const MIN_POINTS = 0;
const MAX_POINTS = 1000000;
// Two players may be paired when their points differ by at most the window. The window starts at
// MATCH_WINDOW_START (their matchmaking screen: 50) and grows by MATCH_WINDOW_STEP every
// MATCH_WINDOW_TICK_MS of waiting. After MATCH_ANY_RANK_AFTER_MS the window is gone and any rank
// pairs (their "Any rank"); how fast their window grows is not visible, so the step, the tick and
// the any-rank limit are our own choices. Keep equal to RankedPoints.* in the client.
const MATCH_WINDOW_START = 50;
const MATCH_WINDOW_STEP = 50;
const MATCH_WINDOW_TICK_MS = 10000;
const MATCH_ANY_RANK_AFTER_MS = 120000;
const ANY_RANK_WINDOW = 1 << 30;
// How often waiting players are re-checked, so a widened window pairs them without a new join.
const MATCH_SWEEP_MS = 2000;

/** Points from a client message or stored stats; anything invalid is DEFAULT_POINTS. */
function normalizePoints(raw) {
  const n = typeof raw === "string" && /^\d+$/.test(raw) ? Number.parseInt(raw, 10) : raw;
  if (typeof n !== "number" || !Number.isFinite(n) || n < MIN_POINTS || n > MAX_POINTS) return DEFAULT_POINTS;
  return Math.floor(n);
}

function windowFor(waitedMs) {
  if (waitedMs >= MATCH_ANY_RANK_AFTER_MS) return ANY_RANK_WINDOW;
  const ticks = Math.floor(Math.max(0, waitedMs) / MATCH_WINDOW_TICK_MS);
  return MATCH_WINDOW_START + ticks * MATCH_WINDOW_STEP;
}

// Tiers, thresholds as on their rank card. Keep equal to RankedPoints.TIERS in the client.
const TIERS = [
  { id: "bronze", min: 0 },
  { id: "silver", min: 100 },
  { id: "gold", min: 250 },
  { id: "platinum", min: 500 },
  { id: "diamond", min: 800 },
  { id: "legend", min: 1200 },
  { id: "king", min: 2000 }
];

/** Tier id for a points value ("bronze".."king"). */
function tierOf(points) {
  const p = normalizePoints(points);
  let id = TIERS[0].id;
  for (const t of TIERS) if (p >= t.min) id = t.id;
  return id;
}

/** A ranked counter (wins, losses, draws, streaks): whole number, never negative. */
function normalizeCount(raw) {
  const n = typeof raw === "string" && /^\d+$/.test(raw) ? Number.parseInt(raw, 10) : raw;
  if (typeof n !== "number" || !Number.isFinite(n) || n < 0) return 0;
  return Math.min(Math.floor(n), MAX_POINTS);
}

/** The ranked part of a player's stats, stored beside the general wins/losses/draws.
 *  Field names follow their leaderboard: r_wins, r_losses, r_draws, streak, best_streak. */
function sanitizeRankedStats(raw) {
  const s = raw && typeof raw === "object" ? raw : {};
  const out = {
    r_wins: normalizeCount(s.r_wins),
    r_losses: normalizeCount(s.r_losses),
    r_draws: normalizeCount(s.r_draws),
    streak: normalizeCount(s.streak),
    best_streak: normalizeCount(s.best_streak)
  };
  if (out.best_streak < out.streak) out.best_streak = out.streak;
  return out;
}

/** Share of ranked duels won, 0..1. A draw counts as a duel played (their exact denominator is
 *  not visible on the site; this one is our choice). */
function winRate(stats) {
  const s = stats && typeof stats === "object" ? stats : {};
  const wins = normalizeCount(s.r_wins);
  const played = wins + normalizeCount(s.r_losses) + normalizeCount(s.r_draws);
  return played > 0 ? wins / played : 0;
}

/** One leaderboard row for a stored player, in their leaderboard's shape. */
function leaderboardEntry(player, online = false) {
  const p = player || {};
  const stats = p.stats && typeof p.stats === "object" ? p.stats : {};
  const r = sanitizeRankedStats(stats);
  const points = normalizePoints(stats.points);
  return {
    playerId: String(p.playerId || ""),
    displayName: String(p.displayName || ""),
    points,
    tier: tierOf(points),
    r_wins: r.r_wins,
    r_losses: r.r_losses,
    r_draws: r.r_draws,
    streak: r.streak,
    best_streak: r.best_streak,
    winRate: winRate(stats),
    online: Boolean(online)
  };
}

/** The wider of the two windows counts: whoever waited longest decides how far a pairing reaches. */
function canPair(pointsA, waitedA, pointsB, waitedB) {
  const window = Math.max(windowFor(waitedA), windowFor(waitedB));
  return Math.abs(pointsA - pointsB) <= window;
}

/**
 * A player just joined (waited 0). Index of the queued entry to pair with: the closest by points
 * among those who can pair, ties to the one waiting longest. -1 when nobody fits yet.
 * Queue entries: { points, joinedAt }.
 */
function pickRival(queue, points, now) {
  let best = -1;
  let bestDiff = Infinity;
  for (let i = 0; i < queue.length; i += 1) {
    const e = queue[i];
    const ePoints = normalizePoints(e.points);
    if (!canPair(points, 0, ePoints, now - e.joinedAt)) continue;
    const diff = Math.abs(points - ePoints);
    if (diff < bestDiff || (diff === bestDiff && best !== -1 && e.joinedAt < queue[best].joinedAt)) {
      best = i;
      bestDiff = diff;
    }
  }
  return best;
}

/** Sweep of players already waiting: the closest pair [i, j] that can pair now, or null. */
function findSweepPair(queue, now) {
  let best = null;
  let bestDiff = Infinity;
  for (let i = 0; i < queue.length; i += 1) {
    for (let j = i + 1; j < queue.length; j += 1) {
      const a = queue[i];
      const b = queue[j];
      const pa = normalizePoints(a.points);
      const pb = normalizePoints(b.points);
      if (!canPair(pa, now - a.joinedAt, pb, now - b.joinedAt)) continue;
      const diff = Math.abs(pa - pb);
      if (diff < bestDiff) {
        best = [i, j];
        bestDiff = diff;
      }
    }
  }
  return best;
}

module.exports = {
  DEFAULT_POINTS,
  MIN_POINTS,
  MAX_POINTS,
  MATCH_WINDOW_START,
  MATCH_WINDOW_STEP,
  MATCH_WINDOW_TICK_MS,
  MATCH_ANY_RANK_AFTER_MS,
  ANY_RANK_WINDOW,
  MATCH_SWEEP_MS,
  TIERS,
  normalizePoints,
  normalizeCount,
  sanitizeRankedStats,
  winRate,
  leaderboardEntry,
  tierOf,
  windowFor,
  canPair,
  pickRival,
  findSweepPair
};
