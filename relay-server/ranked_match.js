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
// MATCH_WINDOW_START and grows by MATCH_WINDOW_STEP every MATCH_WINDOW_TICK_MS of waiting.
const MATCH_WINDOW_START = 100;
const MATCH_WINDOW_STEP = 100;
const MATCH_WINDOW_TICK_MS = 10000;
// How often waiting players are re-checked, so a widened window pairs them without a new join.
const MATCH_SWEEP_MS = 2000;

/** Points from a client message or stored stats; anything invalid is DEFAULT_POINTS. */
function normalizePoints(raw) {
  const n = typeof raw === "string" && /^\d+$/.test(raw) ? Number.parseInt(raw, 10) : raw;
  if (typeof n !== "number" || !Number.isFinite(n) || n < MIN_POINTS || n > MAX_POINTS) return DEFAULT_POINTS;
  return Math.floor(n);
}

function windowFor(waitedMs) {
  const ticks = Math.floor(Math.max(0, waitedMs) / MATCH_WINDOW_TICK_MS);
  return MATCH_WINDOW_START + ticks * MATCH_WINDOW_STEP;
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
  MATCH_SWEEP_MS,
  normalizePoints,
  windowFor,
  canPair,
  pickRival,
  findSweepPair
};
