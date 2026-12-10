'use strict';
// Card id 0 is a real card (Blue-Eyes White Dragon) and every write path in this server dropped it.
// Three sanitisers, three different symptoms:
//   sanitizeCollection  : the account's copy count for card 0 is dropped, so a second device syncs a
//                         collection without it and the deck loses the card again on that side.
//   sanitizeDeckList    : an account-saved deck is stored without its id-0 cards - 40 cards in,
//                         37 out, no error (this one is silent, which is the worst of the three).
//   sanitizeDeckPayload : the deck-code publish route answers 400 invalid_deck for the whole payload.
//
// RED BEFORE: run this file against the server.js that shipped with the bug and the three cases below
// fail. GREEN AFTER: same file, server.js with `id >= 0` / `n >= 0` in those three tests.
//
//   node --test test/deck_card_id_zero.test.js                        # green
//   SERVER_JS=/path/to/old/server.js node --test test/deck_card_id_zero.test.js   # red
//
// The functions are not exported, so the bodies are taken from server.js by name. That is deliberate:
// the assertion then runs the text that ships, not a copy of it. If a function is renamed, this test
// fails loudly at extraction instead of passing on a stale copy.

const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const target = process.env.SERVER_JS || path.join(__dirname, '..', 'server.js');
const src = fs.readFileSync(target, 'utf8');

function body(name) {
  const start = src.indexOf('function ' + name + '(');
  assert.ok(start >= 0, `server.js no longer defines ${name}(): update this test rather than deleting it`);
  const end = src.indexOf('\n}\n', start);
  assert.ok(end > start, `could not find the end of ${name}()`);
  return src.slice(start, end + 3);
}

function build(names, extra = '') {
  const code = extra + names.map(body).join('\n') + `\nreturn { ${names.join(', ')} };`;
  return new Function(code)();
}

test('sanitizeCollection keeps card id 0', () => {
  const { sanitizeCollection } = build(['sanitizeCollection']);
  const out = sanitizeCollection({ 0: 2, 2517: 3, 2525: 1 });
  assert.deepStrictEqual(out, { 0: 2, 2517: 3, 2525: 1 });
});

test('sanitizeDeckList keeps card id 0 inside an account deck', () => {
  const { sanitizeDeck } = build(['sanitizeDeckList', 'sanitizeDeck'], 'const DECK_LIMITS = { main: 80, fusion: 20, side: 20 };\n');
  const out = sanitizeDeck({ main: [0, 0, 0, 2000, 2500], fusion: [], side: [], updated: 1 });
  assert.ok(out, 'the deck itself must still be accepted');
  assert.deepStrictEqual(out.main, [0, 0, 0, 2000, 2500]);
});

test('sanitizeDeckPayload accepts a deck naming card id 0', () => {
  const { sanitizeDeckPayload } = build(['sanitizeDeckPayload']);
  const out = sanitizeDeckPayload({ main: [0, 0, 0, 2000, 2500], fusion: [], side: [] });
  assert.ok(out, 'the payload must not be refused');
  assert.deepStrictEqual(out.main, [0, 0, 0, 2000, 2500]);
});

test('controls: a non-numeric or out-of-range id is still refused', () => {
  const { sanitizeCollection, sanitizeDeckList, sanitizeDeckPayload } = build(
    ['sanitizeCollection', 'sanitizeDeckList', 'sanitizeDeckPayload']);
  assert.deepStrictEqual(sanitizeCollection({ x: 1 }), {}, 'a non-numeric key is still dropped');
  assert.deepStrictEqual(sanitizeCollection({ 10000: 1 }), {}, 'past the id ceiling is still dropped');
  assert.deepStrictEqual(sanitizeDeckList([0, 10000, 5], 10), [0, 5], 'the ceiling still bites, id 0 still survives');
  assert.strictEqual(sanitizeDeckPayload({ main: ['x'], fusion: [], side: [] }), null, 'a non-numeric id still refuses the payload');
});
