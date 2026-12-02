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

test("window starts small, widens with waiting, never shrinks", () => {
  assert.strictEqual(m.windowFor(0), m.MATCH_WINDOW_START);
  assert.strictEqual(m.windowFor(m.MATCH_WINDOW_TICK_MS), m.MATCH_WINDOW_START + m.MATCH_WINDOW_STEP);
  assert.strictEqual(m.windowFor(-5), m.MATCH_WINDOW_START);
  assert.ok(m.windowFor(60000) > m.windowFor(30000));
});

test("pickRival prefers the closest player, not a random one", () => {
  const queue = [q(1300, 0), q(1040, 0), q(1090, 0), q(1500, 0)];
  assert.strictEqual(m.pickRival(queue, 1000, 0), 1);
  assert.strictEqual(m.pickRival(queue, 1095, 0), 2);
});

test("pickRival: nobody near means no match yet, then a long wait reaches them", () => {
  const queue = [q(2000, 0)];
  assert.strictEqual(m.pickRival(queue, 1000, 0), -1);
  assert.strictEqual(m.pickRival(queue, 1000, 10 * m.MATCH_WINDOW_TICK_MS), 0);
});

test("pickRival: equal distance goes to whoever waited longest", () => {
  const queue = [q(1050, 500), q(950, 100)];
  assert.strictEqual(m.pickRival(queue, 1000, 1000), 1);
});

test("pickRival: a player without points counts as the default", () => {
  assert.strictEqual(m.pickRival([{ joinedAt: 0 }], m.DEFAULT_POINTS, 0), 0)
  assert.strictEqual(m.DEFAULT_POINTS, 0);
});

test("sweep pairs two far players once their windows widened (queue never hangs)", () => {
  const queue = [q(1000, 0), q(1800, 0)];
  assert.strictEqual(m.findSweepPair(queue, 0), null);
  const later = 8 * m.MATCH_WINDOW_TICK_MS;
  assert.deepStrictEqual(m.findSweepPair(queue, later), [0, 1]);
});

test("sweep picks the closest pair first", () => {
  const queue = [q(1000, 0), q(1500, 0), q(1520, 0), q(1005, 0)];
  assert.deepStrictEqual(m.findSweepPair(queue, 0), [0, 3]);
});

test("sweep with fewer than two players does nothing", () => {
  assert.strictEqual(m.findSweepPair([], 0), null);
  assert.strictEqual(m.findSweepPair([q(1000, 0)], 99999), null);
});
