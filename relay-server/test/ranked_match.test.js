"use strict";
// Run: cd relay-server && node --test test/ranked_match.test.js
const test = require("node:test");
const assert = require("node:assert");
const m = require("../ranked_match");

const q = (points, joinedAt) => ({ points, joinedAt });

test("normalizePoints: invalid becomes the default", () => {
  assert.strictEqual(m.normalizePoints(undefined), m.DEFAULT_POINTS);
  assert.strictEqual(m.normalizePoints(null), m.DEFAULT_POINTS);
  assert.strictEqual(m.normalizePoints(-3), m.DEFAULT_POINTS);
  assert.strictEqual(m.normalizePoints("abc"), m.DEFAULT_POINTS);
  assert.strictEqual(m.normalizePoints(NaN), m.DEFAULT_POINTS);
  assert.strictEqual(m.normalizePoints(1e12), m.DEFAULT_POINTS);
  assert.strictEqual(m.normalizePoints(0), 0);
  assert.strictEqual(m.normalizePoints("1234"), 1234);
  assert.strictEqual(m.normalizePoints(1500.9), 1500);
});

test("window starts at 50 and widens with waiting", () => {
  assert.strictEqual(m.MATCH_WINDOW_START, 50);
  assert.strictEqual(m.windowFor(0), 50);
  assert.strictEqual(m.windowFor(m.MATCH_WINDOW_TICK_MS), 50 + m.MATCH_WINDOW_STEP);
  assert.strictEqual(m.windowFor(-5), 50);
  assert.ok(m.windowFor(3 * m.MATCH_WINDOW_TICK_MS) > m.windowFor(2 * m.MATCH_WINDOW_TICK_MS));
});

test("window becomes any rank after the wait limit", () => {
  const justBefore = m.MATCH_ANY_RANK_AFTER_MS - 1;
  assert.ok(m.windowFor(justBefore) < m.ANY_RANK_WINDOW);
  assert.strictEqual(m.windowFor(m.MATCH_ANY_RANK_AFTER_MS), m.ANY_RANK_WINDOW);
  assert.ok(m.canPair(0, 0, 100000, m.MATCH_ANY_RANK_AFTER_MS));
});

test("tiers follow their rank card thresholds", () => {
  assert.deepStrictEqual(m.TIERS.map((t) => t.id), ["bronze", "silver", "gold", "platinum", "diamond", "legend", "king"]);
  assert.deepStrictEqual(m.TIERS.map((t) => t.min), [0, 100, 250, 500, 800, 1200, 2000]);
  assert.strictEqual(m.tierOf(0), "bronze");
  assert.strictEqual(m.tierOf(99), "bronze");
  assert.strictEqual(m.tierOf(100), "silver");
  assert.strictEqual(m.tierOf(1999), "legend");
  assert.strictEqual(m.tierOf(2000), "king");
  assert.strictEqual(m.tierOf(-4), "bronze");
  assert.strictEqual(m.tierOf(undefined), "bronze");
});

test("ranked counters are sanitized and best_streak never trails streak", () => {
  const r = m.sanitizeRankedStats({ r_wins: 7, r_losses: "3", r_draws: -2, streak: 4, best_streak: 1 });
  assert.deepStrictEqual(r, { r_wins: 7, r_losses: 3, r_draws: 0, streak: 4, best_streak: 4 });
  assert.deepStrictEqual(m.sanitizeRankedStats(undefined), { r_wins: 0, r_losses: 0, r_draws: 0, streak: 0, best_streak: 0 });
  assert.deepStrictEqual(m.sanitizeRankedStats("junk"), { r_wins: 0, r_losses: 0, r_draws: 0, streak: 0, best_streak: 0 });
});

test("win rate counts draws as duels played", () => {
  assert.strictEqual(m.winRate({ r_wins: 3, r_losses: 1, r_draws: 0 }), 0.75);
  assert.strictEqual(m.winRate({ r_wins: 2, r_losses: 1, r_draws: 1 }), 0.5);
  assert.strictEqual(m.winRate({}), 0);
  assert.strictEqual(m.winRate({ r_wins: 4, r_losses: 0, r_draws: 0 }), 1);
});

test("leaderboard entry has their row shape", () => {
  const e = m.leaderboardEntry({
    playerId: "123",
    displayName: "Ali",
    stats: { points: 110, r_wins: 3, r_losses: 1, r_draws: 0, streak: 2, best_streak: 4 }
  });
  assert.deepStrictEqual(e, {
    playerId: "123",
    displayName: "Ali",
    points: 110,
    tier: "silver",
    r_wins: 3,
    r_losses: 1,
    r_draws: 0,
    streak: 2,
    best_streak: 4,
    winRate: 0.75,
    online: false
  });
  const empty = m.leaderboardEntry(null);
  assert.strictEqual(empty.points, 0);
  assert.strictEqual(empty.tier, "bronze");
  assert.strictEqual(empty.winRate, 0);
});

test("pickRival prefers the closest player, not a random one", () => {
  const queue = [q(1300, 0), q(1040, 0), q(1090, 0), q(1500, 0)];
  assert.strictEqual(m.pickRival(queue, 1000, 0), 1);
  assert.strictEqual(m.pickRival(queue, 1095, 0), 2);
});

test("pickRival: nobody near means no match yet, then a long wait reaches them", () => {
  const queue = [q(2000, 0)];
  assert.strictEqual(m.pickRival(queue, 1000, 0), -1);
  assert.strictEqual(m.pickRival(queue, 1000, m.MATCH_ANY_RANK_AFTER_MS), 0);
});

test("pickRival: equal distance goes to whoever waited longest", () => {
  const queue = [q(1050, 500), q(950, 100)];
  assert.strictEqual(m.pickRival(queue, 1000, 1000), 1);
});

test("pickRival: a player without points counts as the default", () => {
  assert.strictEqual(m.pickRival([{ joinedAt: 0 }], m.DEFAULT_POINTS, 0), 0);
  assert.strictEqual(m.DEFAULT_POINTS, 0);
});

test("sweep pairs two far players once their windows widened (queue never hangs)", () => {
  const queue = [q(1000, 0), q(1300, 0)];
  assert.strictEqual(m.findSweepPair(queue, 0), null);
  // 50 at the start, then +50 every tick: 300 after five ticks.
  assert.deepStrictEqual(m.findSweepPair(queue, 5 * m.MATCH_WINDOW_TICK_MS), [0, 1]);
  assert.deepStrictEqual(m.findSweepPair([q(0, 0), q(5000, 0)], m.MATCH_ANY_RANK_AFTER_MS), [0, 1]);
});

test("sweep picks the closest pair first", () => {
  const queue = [q(1000, 0), q(1100, 0), q(1120, 0), q(1005, 0)];
  assert.deepStrictEqual(m.findSweepPair(queue, 0), [0, 3]);
});

test("sweep with fewer than two players does nothing", () => {
  assert.strictEqual(m.findSweepPair([], 0), null);
  assert.strictEqual(m.findSweepPair([q(1000, 0)], 99999), null);
});
