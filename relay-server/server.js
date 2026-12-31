"use strict";

const crypto = require("node:crypto");
const fs = require("node:fs");
const http = require("node:http");
const path = require("node:path");
const { WebSocketServer, WebSocket } = require("ws");
const { createStore } = require("./db");
const { adminPanelHtml } = require("./admin_ui");
const ranked = require("./ranked_match");

/** @type {Array<{ code: string, ar: string, en: string, arNorm: string, enNorm: string }>} */
let cardIndex = [];
function normalizeCardSearchText(value) {
  if (typeof value !== "string") return "";
  return value
    .replace(/[\u064B-\u065F\u0670\u0640]/g, "")
    .replace(/[أإآٱ]/g, "ا")
    .replace(/ة/g, "ه")
    .replace(/ى/g, "ي")
    .replace(/^بطاقه\s+|^بطاقة\s+|^كارت\s+/i, "")
    .replace(/\s+/g, " ")
    .trim()
    .toLowerCase();
}

try {
  const idxPath = path.join(__dirname, "card_index.json");
  if (fs.existsSync(idxPath)) {
    const raw = JSON.parse(fs.readFileSync(idxPath, "utf8"));
    if (Array.isArray(raw)) {
      cardIndex = raw.map((row) => ({
        code: String(row[0] || ""),
        ar: String(row[1] || ""),
        en: String(row[2] || ""),
        arNorm: normalizeCardSearchText(String(row[1] || "")),
        enNorm: normalizeCardSearchText(String(row[2] || ""))
      }));
    }
  }
} catch {
  cardIndex = [];
}

function resolveCardInput(rawValue) {
  const raw = typeof rawValue === "number" ? String(rawValue) : (typeof rawValue === "string" ? rawValue.trim() : "");
  if (!raw) return null;
  const asciiDigits = raw
    .replace(/[\u0660-\u0669]/g, (ch) => String(ch.charCodeAt(0) - 0x0660))
    .replace(/[\u06F0-\u06F9]/g, (ch) => String(ch.charCodeAt(0) - 0x06F0))
    .trim();
  const stripped = asciiDigits.replace(/^(CARD-|POC-|#)/i, "").trim();
  if (/^[0-9]{1,12}$/.test(stripped)) {
    const padded = stripped.length <= 8 ? stripped.padStart(8, "0") : stripped;
    const hit = cardIndex.find((c) => c.code === stripped || c.code === padded);
    return {
      cardCode: hit ? hit.code : stripped,
      cardLabel: hit ? (hit.ar || hit.en) : ""
    };
  }
  const needle = normalizeCardSearchText(raw);
  if (!needle) return null;
  let exact = cardIndex.find((c) => c.arNorm === needle || c.enNorm === needle);
  if (exact) return { cardCode: exact.code, cardLabel: exact.ar || exact.en };
  const matches = cardIndex.filter((c) => c.arNorm.includes(needle) || c.enNorm.includes(needle));
  if (matches.length > 0) {
    matches.sort((a, b) => {
      const aStarts = a.arNorm.startsWith(needle) || a.enNorm.startsWith(needle) ? 0 : 1;
      const bStarts = b.arNorm.startsWith(needle) || b.enNorm.startsWith(needle) ? 0 : 1;
      if (aStarts !== bStarts) return aStarts - bStarts;
      return (a.arNorm.length || 999) - (b.arNorm.length || 999);
    });
    return { cardCode: matches[0].code, cardLabel: matches[0].ar || matches[0].en };
  }
  if (/^[0-9A-Za-z]{1,24}$/.test(stripped)) {
    return { cardCode: stripped, cardLabel: "" };
  }
  return null;
}

function searchCards(query, limit = 12) {
  const raw = String(query || "").trim();
  if (!raw) return [];
  const asciiDigits = raw
    .replace(/[\u0660-\u0669]/g, (ch) => String(ch.charCodeAt(0) - 0x0660))
    .replace(/[\u06F0-\u06F9]/g, (ch) => String(ch.charCodeAt(0) - 0x06F0))
    .trim();
  const needle = normalizeCardSearchText(raw);
  const out = [];
  for (const c of cardIndex) {
    if (
      c.code.includes(asciiDigits) ||
      (needle && (c.arNorm.includes(needle) || c.enNorm.includes(needle)))
    ) {
      out.push({ code: c.code, ar: c.ar, en: c.en });
    }
  }
  out.sort((a, b) => {
    const aNorm = normalizeCardSearchText(a.ar);
    const bNorm = normalizeCardSearchText(b.ar);
    const aExact = a.code === asciiDigits || aNorm === needle || normalizeCardSearchText(a.en) === needle ? 0 : 1;
    const bExact = b.code === asciiDigits || bNorm === needle || normalizeCardSearchText(b.en) === needle ? 0 : 1;
    if (aExact !== bExact) return aExact - bExact;
    const aStarts = aNorm.startsWith(needle) || normalizeCardSearchText(a.en).startsWith(needle) ? 0 : 1;
    const bStarts = bNorm.startsWith(needle) || normalizeCardSearchText(b.en).startsWith(needle) ? 0 : 1;
    if (aStarts !== bStarts) return aStarts - bStarts;
    return a.ar.length - b.ar.length;
  });
  return out.slice(0, limit);
}

const PORT = Number.parseInt(process.env.PORT || "10000", 10);
const MAX_ROOMS = Number.parseInt(process.env.MAX_ROOMS || "2000", 10);
const MAX_PACKET_BYTES = 64 * 1024;
// Spectators. The host's public snapshot is the only binary frame the relay inspects, and it has to
// match the bytes the client actually writes: Godot's encode_u16 is little-endian, so type 0xfe10
// arrives as 0x10 0xfe (measured against the client, not assumed). Getting this backwards would
// forward the snapshot to the guest, and an unknown packet type ends a duel client's session.
const PUBLIC_VIEW_TYPE = 0xfe10;
const PUBLIC_VIEW_HEAD = Buffer.from([PUBLIC_VIEW_TYPE & 0xff, (PUBLIC_VIEW_TYPE >> 8) & 0xff]);
// The host's heartbeat: two bytes meaning "I am here and nothing changed". A quiet board and a dead
// emitter look identical from the outside, so without this the viewer cannot tell a duel that is
// thinking from one that stopped, and it would either cry stale on every pause or never at all.
const PUBLIC_VIEW_BEAT_TYPE = 0xfe11;
const PUBLIC_VIEW_BEAT_HEAD = Buffer.from([PUBLIC_VIEW_BEAT_TYPE & 0xff, (PUBLIC_VIEW_BEAT_TYPE >> 8) & 0xff]);
// A room's spectator list is capped so a popular match cannot turn into a fan-out amplifier.
const MAX_OBSERVERS_PER_ROOM = 20;
// How many live matches a watch_list answer carries.
const MAX_WATCH_LIST = 50;
// The watch key. A room code is not a credential: watch_list used to hand every live code to any
// socket and watch attached on the code alone (measured: 2,000 watch attempts answered in 38 ms,
// and the live code delivered to a socket with no account). The key is 12 characters over A-Z2-9,
// 32 symbols, 60 bits, and it is deliberately not base64url: both ends' room-field normalizers
// strip - and _ and lower case, so a key carrying them would be silently corrupted the moment a
// player typed it. Displayed in groups of four: K7QM 3XPD ZR9A.
//
// The key alone would have made the live board a browse of strangers' matches, so the key is only
// half of it: a room also carries an explicit public flag, off unless its owner sets it. A public
// room is listed and watched by anyone; every other room is private, and for a private room the
// list says nothing at all and the watch path says nothing that a dead label would not say.
const WATCH_KEY_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ23456789";
const WATCH_KEY_LENGTH = 12;
// Same shape as the chat limiter (a sliding window on the socket), with a second axis on the
// address because a fresh socket is free and the measured probe made 2,000 attempts from one.
const WATCH_SOCKET_WINDOW_MS = 10000;
const WATCH_SOCKET_MAX = 12;
const WATCH_ADDRESS_WINDOW_MS = 60000;
const WATCH_ADDRESS_MAX = 60;
const watchAddressHits = new Map();
// The single answer every failed watch gets. Defined once so the three failures cannot drift into
// three different strings, which is how a refusal becomes an oracle.
const WATCH_UNAVAILABLE = {
  type: "error",
  code: "watch_unavailable",
  message: "This match is not open to spectators"
};
const MAX_JSON_BODY_BYTES = 128 * 1024;
// Drop reports. A duel whose socket dies never reaches the result screen, so the client posts one row
// when the link ends with no result, and the relay counts it. Counters only: a reason is one short
// token (the client's own peer_left_reason, a local_* code, or opponent_silent), never free text, so
// this surface cannot be used to store anything. Without it the only record of a drop is the player's
// memory, which is why "the connection cuts" could not be counted for a month.
const DROP_REASON_MAX = 40;
const DROP_RATE_WINDOW_MS = 60 * 1000;
const DROP_RATE_MAX = 60;
const dropCounts = new Map();
const dropRoleCounts = new Map();
const dropHits = new Map();
let dropTotal = 0;
let relayCloseTotal = 0;
const relayCloseCounts = new Map();
const WAITING_ROOM_TTL_MS = 15 * 60 * 1000;
const HEARTBEAT_MS = 15 * 1000;
const CLEANUP_INTERVAL_MS = 60 * 1000;
const TOKEN_TTL_MS = 90 * 24 * 60 * 60 * 1000;
const ADMIN_TOKEN_TTL_MS = 12 * 60 * 60 * 1000;
const REPORTS_TOKEN_TTL_MS = 12 * 60 * 60 * 1000;
const GOOGLE_STATE_TTL_MS = 10 * 60 * 1000;

let sessionSecret = (process.env.SESSION_SECRET || "").trim();
const ADMIN_PASSCODE = (
  process.env.ADMIN_PASSCODE ||
  process.env.ADMIN_PASSWORD ||
  process.env.ADMIN_CODE ||
  ""
).trim();
// The report panel's passcode. It falls back to ADMIN_PASSCODE, because the owner wants the section to
// open with the passcode he already has: REPORTS_PASSCODE is an override, not a requirement. What the
// client gets back is still a reports-scoped token and nothing else, so sharing the passcode does not
// hand the game the gift codes or the notification admin. Both empty means the panel is closed.
const REPORTS_PASSCODE = (
  process.env.REPORTS_PASSCODE ||
  process.env.REPORTS_PASSWORD ||
  ""
).trim();
/** The value the report login actually checks: the override when it is set, otherwise the admin one. */
const REPORTS_LOGIN_PASSCODE = REPORTS_PASSCODE.length > 0 ? REPORTS_PASSCODE : ADMIN_PASSCODE;
/** Whether the panel can be opened at all. False only when there is no passcode of either kind. */
function reportsConfigured() {
  return REPORTS_LOGIN_PASSCODE.length > 0;
}
/** The three surfaces a report can name. */
const REPORT_SURFACES = new Set(["global", "dm", "duel"]);
const REPORT_RATE_WINDOW_MS = 10 * 60 * 1000;
const REPORT_RATE_MAX = 20;
const GOOGLE_CLIENT_ID = (process.env.GOOGLE_CLIENT_ID || "").trim();
const GOOGLE_CLIENT_SECRET = (process.env.GOOGLE_CLIENT_SECRET || "").trim();
const PUBLIC_BASE_URL = (
  process.env.PUBLIC_BASE_URL ||
  process.env.RENDER_EXTERNAL_URL ||
  "https://poc-online-relay.onrender.com"
).trim().replace(/\/+$/, "");

/** @type {Map<string, any>} */
const rooms = new Map();
/** @type {Map<string, Set<WebSocket>>} */
const onlineSockets = new Map();
/**
 * Whether an online player is accepting challenges right now: his answer to the launch question,
 * reported by his own client. A player who answered no is still online (his light is lit) but nobody
 * can send him a challenge, and the player list shows that with a red lamp instead of a green one.
 * The map holds only explicit answers; a missing entry means accepting, so an older client that never
 * sends the field stays challengeable instead of being silently cut off by this change.
 * @type {Map<string, boolean>}
 */
const challengeAvailability = new Map();
/** @type {Set<string>} */
const VALID_GAMES = new Set(["yugi", "kaiba", "joey"]);
/** @type {Record<string, Array<{ ws: WebSocket, playerId: string, displayName: string, joinedAt: number }>>} */
const matchmakingQueues = {
  "competitive:yugi": [],
  "competitive:kaiba": [],
  "competitive:joey": [],
  "sandbox:yugi": [],
  "sandbox:kaiba": [],
  "sandbox:joey": []
};
/** @type {Map<string, { status: string, createdAt: number, upgradePlayerId: string | null, token?: string, player?: any, message?: string }>} */
const googleStates = new Map();
/** @type {Map<string, number[]>} */
const authRateWindow = new Map();

let store = null;

function googleAuthEnabled() {
  return Boolean(GOOGLE_CLIENT_ID && GOOGLE_CLIENT_SECRET);
}

// His rule, 13 Dec: the player name is capped at 12 characters for each player, counted as code
// points rather than UTF-16 units, so an Arabic letter is one character and an emoji is one too.
const PLAYER_NAME_MAX = 12;

function sanitizeDisplayName(value) {
  if (typeof value !== "string") return "";
  const cleaned = value.replace(/[\r\n\t\u0000-\u001f]+/g, " ").trim();
  return Array.from(cleaned).slice(0, PLAYER_NAME_MAX).join("");
}

function sanitizeChatBody(value) {
  if (typeof value !== "string") return "";
  return value.replace(/[\r\n\t\u0000-\u001f]+/g, " ").trim().slice(0, 400);
}

function sanitizeUsername(value) {
  if (typeof value !== "string") return "";
  const cleaned = value.trim().toLowerCase();
  if (!/^[a-z0-9_.-]{3,24}$/.test(cleaned)) return "";
  return cleaned;
}

function normalizeCode(value) {
  if (typeof value !== "string") return "";
  const asciiDigits = value
    .replace(/[\u0660-\u0669]/g, (ch) => String(ch.charCodeAt(0) - 0x0660))
    .replace(/[\u06F0-\u06F9]/g, (ch) => String(ch.charCodeAt(0) - 0x06F0));
  return asciiDigits.replace(/[^0-9A-Za-z]/g, "").toUpperCase().slice(0, 12);
}

function safeDecodeUri(value) {
  try {
    return decodeURIComponent(value);
  } catch {
    return "";
  }
}

function normalizeGiftCode(value) {
  if (typeof value !== "string") return "";
  const asciiDigits = value
    .replace(/[\u0660-\u0669]/g, (ch) => String(ch.charCodeAt(0) - 0x0660))
    .replace(/[\u06F0-\u06F9]/g, (ch) => String(ch.charCodeAt(0) - 0x06F0));
  const cleaned = asciiDigits.trim().toUpperCase().replace(/\s+/g, "");
  if (!/^[A-Z0-9][A-Z0-9_-]{2,31}$/.test(cleaned)) return "";
  return cleaned;
}

// Deck share codes: uppercase, no spaces or dashes. Same shape the client generates.
function normalizeDeckCode(value) {
  if (typeof value !== "string") return "";
  const cleaned = value.trim().toUpperCase().replace(/[\s_-]/g, "");
  if (!/^[A-Z0-9]{4,12}$/.test(cleaned)) return "";
  return cleaned;
}

// A deck is three lists of card ids. Anything else is refused before it reaches the store.
function sanitizeDeckPayload(value) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return null;
  const limits = { main: 80, fusion: 15, side: 15 };
  const out = {};
  let total = 0;
  for (const zone of ["main", "fusion", "side"]) {
    const list = value[zone];
    if (list === undefined) {
      out[zone] = [];
      continue;
    }
    if (!Array.isArray(list) || list.length > limits[zone]) return null;
    const ids = [];
    for (const raw of list) {
      const id = Number(raw);
      // Card id 0 is a real card: `id <= 0` refused the whole payload (400 invalid_deck).
      if (!Number.isInteger(id) || id < 0 || id > 0xffff) return null;
      ids.push(id);
    }
    out[zone] = ids;
    total += ids.length;
  }
  return total > 0 ? out : null;
}

function sanitizeCardCode(value) {
  if (typeof value !== "string" && typeof value !== "number") return "";
  const asciiDigits = String(value)
    .replace(/[\u0660-\u0669]/g, (ch) => String(ch.charCodeAt(0) - 0x0660))
    .replace(/[\u06F0-\u06F9]/g, (ch) => String(ch.charCodeAt(0) - 0x06F0))
    .trim();
  const stripped = asciiDigits.replace(/^(CARD-|POC-|#)/i, "").trim();
  if (!/^[0-9A-Za-z]{1,24}$/.test(stripped)) return "";
  return stripped;
}

function sanitizeCardLabel(value) {
  if (typeof value !== "string") return "";
  return value.replace(/[\r\n\t\u0000-\u001f]+/g, " ").trim().slice(0, 64);
}

function sanitizeCollection(raw) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return {};
  const out = {};
  let keys = 0;
  for (const [k, v] of Object.entries(raw)) {
    if (keys >= 2000) break;
    const id = Number.parseInt(k, 10);
    const count = Number.parseInt(String(v), 10);
    // Card id 0 is a real card (Blue-Eyes White Dragon): the range starts at 0, not 1.
    if (Number.isInteger(id) && id >= 0 && id <= 9999 && Number.isInteger(count) && count >= 1 && count <= 99) {
      out[String(id)] = count;
      keys += 1;
    }
  }
  return out;
}

/**
 * The ceiling a one-time revert writes: for every id the revert REDUCED or REMOVED, the count the account
 * is left with (0 when the id was taken away). It covers only those ids on purpose. Pack openings never
 * reach the relay, so a ceiling over the whole collection could not tell a card he earned from a card he
 * unlocked - it would freeze every player at the revert and refuse every new card. A card that is not in
 * this map is unrestricted.
 *
 * A second revert must not widen what the first one closed, so an id already under a ceiling keeps the
 * lower of the two caps.
 */
function collectionCeilingFromRevert(before, after, existing) {
  const had = sanitizeCollection(before);
  const kept = sanitizeCollection(after);
  const prior = existing && typeof existing === "object" ? existing : {};
  const ceiling = {};
  for (const [id, n] of Object.entries(had)) {
    const still = Number(kept[id] || 0);
    if (Number(n) > still) ceiling[id] = still;
  }
  for (const [id, cap] of Object.entries(prior)) {
    const prev = Number(cap || 0);
    ceiling[id] = Object.prototype.hasOwnProperty.call(ceiling, id) ? Math.min(prev, Number(ceiling[id])) : prev;
  }
  return ceiling;
}

/** Cards in `collection` that sit above the ceiling, as {card, allowed, sent}. Empty means it passes. */
function ceilingExceeded(ceiling, collection) {
  const out = [];
  if (!ceiling || typeof ceiling !== "object") return out;
  for (const [id, cap] of Object.entries(ceiling)) {
    const have = Number(collection[id] || 0);
    const allowed = Number(cap || 0);
    if (have > allowed) out.push({ card: id, allowed, sent: have });
  }
  return out;
}

/** Union of two collections keeping the larger copy count per card (both sanitized). */
function mergeCollectionsMax(existing, incoming) {
  const out = sanitizeCollection(existing);
  for (const [id, n] of Object.entries(sanitizeCollection(incoming))) {
    if (!(id in out) || out[id] < n) out[id] = n;
  }
  return out;
}

const DECK_LIMITS = { main: 80, fusion: 20, side: 20 };
const MAX_DECKS = 60;

function sanitizeDeckList(raw, max) {
  const out = [];
  if (!Array.isArray(raw)) return out;
  for (const v of raw) {
    if (out.length >= max) break;
    const n = Number.parseInt(String(v), 10);
    // Card id 0 is a real card: dropping it here stored a 40-card deck as 37 with no error.
    if (Number.isInteger(n) && n >= 0 && n <= 9999) out.push(n);
  }
  return out;
}

function sanitizeDeck(raw) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return null;
  const d = {
    main: sanitizeDeckList(raw.main, DECK_LIMITS.main),
    fusion: sanitizeDeckList(raw.fusion, DECK_LIMITS.fusion),
    side: sanitizeDeckList(raw.side, DECK_LIMITS.side),
    updated: 0
  };
  const u = Number.parseInt(String(raw.updated), 10);
  if (Number.isInteger(u) && u >= 0 && u <= 4102444800) d.updated = u;
  if (d.main.length === 0 && d.fusion.length === 0 && d.side.length === 0) return null;
  return d;
}

function sanitizeDeckName(raw) {
  const n = typeof raw === "string" ? raw.replace(/[\u0000-\u001f]/g, "").trim() : "";
  return n.length >= 1 && n.length <= 40 && n !== "__proto__" ? n : "";
}

/** The account's decks: named decks, the three active decks and explicit deletes. */
function sanitizeDecks(raw) {
  const out = { items: {}, active: {}, deleted: {} };
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return out;
  if (raw.items && typeof raw.items === "object") {
    for (const [k, v] of Object.entries(raw.items)) {
      if (Object.keys(out.items).length >= MAX_DECKS) break;
      const name = sanitizeDeckName(k);
      const d = sanitizeDeck(v);
      if (name && d) out.items[name] = d;
    }
  }
  if (raw.active && typeof raw.active === "object") {
    for (const g of ["yugi", "kaiba", "joey"]) {
      const d = sanitizeDeck(raw.active[g]);
      if (d) out.active[g] = d;
    }
  }
  // The deck online duels are played with: one deck, not one per edition. It is what a peer may copy
  // when the owner leaves the switch on, and it is the only deck that leaves the account.
  if (raw.online) {
    const d = sanitizeDeck(raw.online);
    if (d) out.online = d;
  }
  if (raw.deleted && typeof raw.deleted === "object") {
    for (const [k, v] of Object.entries(raw.deleted)) {
      if (Object.keys(out.deleted).length >= MAX_DECKS) break;
      const name = sanitizeDeckName(k);
      const t = Number.parseInt(String(v), 10);
      if (name && Number.isInteger(t) && t > 0 && t <= 4102444800) out.deleted[name] = t;
    }
  }
  return out;
}

/**
 * Per deck, the newest "updated" wins. A deck that is missing from the incoming list is kept. A deck
 * is removed only by an explicit delete newer than its last update.
 */
function mergeDecks(existing, incoming) {
  const a = sanitizeDecks(existing);
  const b = sanitizeDecks(incoming);
  const out = { items: { ...a.items }, active: { ...a.active }, deleted: { ...a.deleted } };
  for (const [name, d] of Object.entries(b.items)) {
    if (!out.items[name] || d.updated >= out.items[name].updated) out.items[name] = d;
  }
  for (const g of Object.keys(b.active)) {
    if (!out.active[g] || b.active[g].updated >= out.active[g].updated) out.active[g] = b.active[g];
  }
  for (const [name, t] of Object.entries(b.deleted)) {
    if (!out.deleted[name] || t > out.deleted[name]) out.deleted[name] = t;
  }
  for (const [name, t] of Object.entries(out.deleted)) {
    if (out.items[name] && t > out.items[name].updated) delete out.items[name];
  }
  // The online deck merges by the same rule as the others: the newest copy wins, and a missing copy
  // never takes the stored one away.
  if (a.online) out.online = a.online;
  if (b.online && (!out.online || (b.online.updated || 0) >= (out.online.updated || 0))) out.online = b.online;
  const names = Object.keys(out.items);
  if (names.length > MAX_DECKS) {
    names.sort((x, y) => out.items[y].updated - out.items[x].updated);
    for (const n of names.slice(MAX_DECKS)) delete out.items[n];
  }
  return out;
}

// How many stored players the leaderboard sorts before taking the top of the list (enough to know
// the caller's own position too).
const RANKED_BOARD_SCAN = 1000;

// --- stats merge -----------------------------------------------------------------------------
// The bug this fixes: syncPlayerData writes `stats` wholesale, and the client never pulls the
// account's stats back into a fresh local save. A reinstall therefore sends zeros and erased the
// account's record on its first sync. Nothing in the merge below can lower a lifetime counter.
//
// Two kinds of field, and only two:
//   * MONOTONE_STATS: lifetime counters. They only ever grow, so they merge by max. A device that
//     never saw the account's history cannot lower them, and two devices that both played add up
//     to the larger of the two instead of the newer one.
//   * NON_MONOTONE_STATS: the numbers that legitimately fall (ranked points, a running streak) and
//     one plain choice (last_game). These stay last-write-wins, guarded by a single signal: if the
//     body carries a smaller collection than the account already holds, the device is behind and
//     does not get to rewrite them. `reverted` is the one client allowed to shrink a collection, so
//     it is exempt from the guard.
// total_cards and unique_cards are derived from the merged collection by sanitizeStats and are
// taken from it, never merged.
const MONOTONE_STATS = ["wins", "losses", "draws", "monsters", "spells", "traps",
  "r_wins", "r_losses", "r_draws", "best_streak",
  "s_wins", "s_losses", "s_draws", "best_streak_sandbox"];
const NON_MONOTONE_STATS = ["points", "points_sandbox", "streak", "streak_sandbox", "last_game"];

/** A stored JSONB column, whichever way the store handed it back. */
function asObject(raw) {
  if (typeof raw === "string") {
    try {
      const parsed = JSON.parse(raw);
      return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : {};
    } catch {
      return {};
    }
  }
  return raw && typeof raw === "object" && !Array.isArray(raw) ? raw : {};
}

/**
 * True when the body's collection is a strict regression of the account's: fewer copies in total or
 * fewer distinct cards. That is a reinstall, a second phone, or a save that never merged the
 * account, and such a device must not rewrite the fields that can go down.
 */
function collectionLooksBehind(storedCollection, rawCollection) {
  const stored = sanitizeCollection(asObject(storedCollection));
  const raw = sanitizeCollection(asObject(rawCollection));
  let storedTotal = 0;
  let rawTotal = 0;
  for (const n of Object.values(stored)) storedTotal += n;
  for (const n of Object.values(raw)) rawTotal += n;
  return rawTotal < storedTotal || Object.keys(raw).length < Object.keys(stored).length;
}

/** Per-game progress: `stats.games.<game>` carries the counters and the ladder of that title. */
const PROGRESS_GAMES = ["yugi", "kaiba", "joey"];
const PROGRESS_MAX_IDS = 5000;
const PROGRESS_MAX_LEVELS = 200;
const PROGRESS_MAX_IDS_PER_LEVEL = 500;

function sanitizeLadder(raw) {
  const src = asObject(raw);
  if (Object.keys(src).length === 0) return null;
  const level = Number.parseInt(String(src.level ?? 1), 10);
  const out = { level: Number.isInteger(level) && level >= 1 && level <= 9999 ? level : 1, stages: {} };
  const stages = asObject(src.stages);
  let ids = 0;
  let levels = 0;
  for (const [key, list] of Object.entries(stages)) {
    if (levels >= PROGRESS_MAX_LEVELS || ids >= PROGRESS_MAX_IDS) break;
    const lv = Number.parseInt(key, 10);
    if (!Number.isInteger(lv) || lv < 1 || lv > 9999 || !Array.isArray(list)) continue;
    const clean = [];
    for (const id of list) {
      if (ids >= PROGRESS_MAX_IDS) break;
      if (typeof id === "string" && id.length >= 1 && id.length <= 24) {
        clean.push(id);
        ids += 1;
      }
    }
    if (clean.length) {
      out.stages[String(lv)] = clean;
      levels += 1;
    }
  }
  return out;
}

function sanitizeProgress(raw) {
  const src = asObject(raw);
  const out = {};
  for (const game of PROGRESS_GAMES) {
    const row = asObject(src[game]);
    if (Object.keys(row).length === 0) continue;
    const clean = {};
    for (const [k, v] of Object.entries(row)) {
      if (k === "new_ladder") continue;
      // Numbers and short strings only. Anything nested that is not the ladder has no known shape
      // and is dropped rather than stored blind.
      if (typeof v === "number" && Number.isFinite(v) && v >= 0 && v <= 1000000) clean[k] = Math.floor(v);
      else if (typeof v === "string" && v.length <= 64) clean[k] = v;
    }
    const ladder = sanitizeLadder(row.new_ladder);
    if (ladder) clean.new_ladder = ladder;
    if (Object.keys(clean).length) out[game] = clean;
  }
  return out;
}

/** Progress only grows: max per numeric leaf, union of stage ids, highest level wins. */
function mergeProgress(storedRaw, incoming) {
  const a = sanitizeProgress(storedRaw);
  const b = sanitizeProgress(incoming);
  const out = {};
  for (const game of new Set([...Object.keys(a), ...Object.keys(b)])) {
    const ra = a[game] || {};
    const rb = b[game] || {};
    const row = { ...ra };
    for (const [k, v] of Object.entries(rb)) {
      if (k === "new_ladder") continue;
      if (typeof v === "number") row[k] = Math.max(Number(row[k] || 0), v);
      else row[k] = v;
    }
    const la = ra.new_ladder;
    const lb = rb.new_ladder;
    if (la || lb) {
      const level = Math.max(la ? la.level : 0, lb ? lb.level : 0) || 1;
      const stages = {};
      for (const src of [la, lb]) {
        if (!src) continue;
        for (const [key, list] of Object.entries(src.stages || {})) {
          const set = new Set(stages[key] || []);
          for (const id of list) set.add(id);
          stages[key] = [...set].slice(0, PROGRESS_MAX_IDS_PER_LEVEL);
        }
      }
      row.new_ladder = { level, stages };
    }
    if (Object.keys(row).length) out[game] = row;
  }
  return out;
}

/**
 * The stored stats and the incoming ones, merged. `incoming` is already sanitized against the
 * merged collection, so its derived fields are the ones to keep.
 */
function mergeStats(storedRaw, incoming, opts = {}) {
  const stored = sanitizeStats(asObject(storedRaw), opts.storedCollection || {});
  const out = { ...incoming };
  for (const k of MONOTONE_STATS) out[k] = Math.max(Number(stored[k] || 0), Number(incoming[k] || 0));
  // The revert is the one path that takes cards away, and these three counts describe the collection
  // rather than a career: they follow the reverted list instead of keeping the pre-revert numbers.
  if (opts.reverted) for (const k of ["monsters", "spells", "traps"]) out[k] = Number(incoming[k] || 0);
  for (const k of NON_MONOTONE_STATS) {
    if (opts.behind && !opts.reverted) out[k] = stored[k];
  }
  out.games = mergeProgress(asObject(storedRaw).games, incoming.games);
  return out;
}

function sanitizeStats(raw, collection) {
  const nonNeg = (v) => {
    const n = Number.parseInt(String(v || 0), 10);
    return Number.isFinite(n) && n >= 0 && n <= 1000000 ? n : 0;
  };
  let totalCards = 0;
  const uniqueCards = Object.keys(collection).length;
  for (const c of Object.values(collection)) totalCards += c;
  const s = raw && typeof raw === "object" ? raw : {};
  const lastGame = typeof s.last_game === "string" && ["yugi", "kaiba", "joey"].includes(s.last_game) ? s.last_game : "joey";
  return {
    wins: nonNeg(s.wins),
    losses: nonNeg(s.losses),
    draws: nonNeg(s.draws),
    total_cards: totalCards,
    unique_cards: uniqueCards,
    monsters: nonNeg(s.monsters),
    spells: nonNeg(s.spells),
    traps: nonNeg(s.traps),
    last_game: lastGame,
    // Ranked points and record per board (client-reported, like wins/losses); missing or invalid
    // => default.
    points: ranked.normalizePoints(s.points),
    points_sandbox: ranked.normalizePoints(s.points_sandbox),
    ...ranked.sanitizeBoards(s),
    // Per-game counters and the ladder (stats.<game>.new_ladder), which the flat fields above
    // cannot carry. A client that sends none leaves the account's copy alone.
    games: sanitizeProgress(s.games)
  };
}

function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString("hex");
  const derived = crypto.scryptSync(password, salt, 64).toString("hex");
  return `${salt}:${derived}`;
}

function verifyPassword(password, stored) {
  if (typeof stored !== "string" || !stored.includes(":")) return false;
  const [salt, expectedHex] = stored.split(":");
  if (!salt || !expectedHex) return false;
  try {
    const actual = crypto.scryptSync(password, salt, 64);
    const expected = Buffer.from(expectedHex, "hex");
    if (actual.length !== expected.length) return false;
    return crypto.timingSafeEqual(actual, expected);
  } catch {
    return false;
  }
}

function signToken(playerId) {
  const payload = Buffer.from(
    JSON.stringify({ sub: playerId, exp: Date.now() + TOKEN_TTL_MS }),
    "utf8"
  ).toString("base64url");
  const sig = crypto.createHmac("sha256", sessionSecret).update(payload).digest("base64url");
  return `v1.${payload}.${sig}`;
}

function verifyToken(token) {
  if (typeof token !== "string") return null;
  const parts = token.trim().split(".");
  if (parts.length !== 3 || parts[0] !== "v1") return null;
  const [, payload, sig] = parts;
  const expected = crypto.createHmac("sha256", sessionSecret).update(payload).digest("base64url");
  const a = Buffer.from(sig);
  const b = Buffer.from(expected);
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return null;
  try {
    const data = JSON.parse(Buffer.from(payload, "base64url").toString("utf8"));
    if (!data || typeof data.sub !== "string" || typeof data.exp !== "number" || data.exp < Date.now()) {
      return null;
    }
    return data.sub;
  } catch {
    return null;
  }
}

function signAdminToken() {
  const payload = Buffer.from(
    JSON.stringify({ role: "admin", exp: Date.now() + ADMIN_TOKEN_TTL_MS }),
    "utf8"
  ).toString("base64url");
  const sig = crypto.createHmac("sha256", sessionSecret).update("admin." + payload).digest("base64url");
  return `v1a.${payload}.${sig}`;
}

function verifyAdminToken(token) {
  if (typeof token !== "string") return false;
  const parts = token.trim().split(".");
  if (parts.length !== 3 || parts[0] !== "v1a") return false;
  const [, payload, sig] = parts;
  const expected = crypto.createHmac("sha256", sessionSecret).update("admin." + payload).digest("base64url");
  const a = Buffer.from(sig);
  const b = Buffer.from(expected);
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return false;
  try {
    const data = JSON.parse(Buffer.from(payload, "base64url").toString("utf8"));
    return Boolean(data && data.role === "admin" && typeof data.exp === "number" && data.exp >= Date.now());
  } catch {
    return false;
  }
}

function requireAdmin(req) {
  const auth = String(req.headers.authorization || "");
  if (!auth.startsWith("Bearer ")) return false;
  return verifyAdminToken(auth.slice(7));
}

// --- The report panel's own session -------------------------------------------------------------
// A second, narrower passcode. The game client signs in with this one, so a player who unpacks the
// APK and finds the string still cannot reach gift codes or card grants: the token it buys carries
// the reports scope and nothing else. An admin token is accepted too, so the web panel reads the
// same list without a second login.
function signReportsToken() {
  const payload = Buffer.from(
    JSON.stringify({ role: "reports", exp: Date.now() + REPORTS_TOKEN_TTL_MS }),
    "utf8"
  ).toString("base64url");
  const sig = crypto.createHmac("sha256", sessionSecret).update("reports." + payload).digest("base64url");
  return `v1r.${payload}.${sig}`;
}

function verifyReportsToken(token) {
  if (typeof token !== "string") return false;
  const parts = token.trim().split(".");
  if (parts.length !== 3 || parts[0] !== "v1r") return false;
  const [, payload, sig] = parts;
  const expected = crypto.createHmac("sha256", sessionSecret).update("reports." + payload).digest("base64url");
  const a = Buffer.from(sig);
  const b = Buffer.from(expected);
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return false;
  try {
    const data = JSON.parse(Buffer.from(payload, "base64url").toString("utf8"));
    return Boolean(data && data.role === "reports" && typeof data.exp === "number" && data.exp >= Date.now());
  } catch {
    return false;
  }
}

function requireReports(req) {
  const auth = String(req.headers.authorization || "");
  if (!auth.startsWith("Bearer ")) return false;
  const token = auth.slice(7);
  return verifyReportsToken(token) || verifyAdminToken(token);
}

function verifyReportsPasscode(passcode) {
  if (typeof passcode !== "string") return false;
  const trimmed = passcode.trim();
  if (trimmed.length === 0 || REPORTS_LOGIN_PASSCODE.length === 0) return false;
  const a = crypto.createHash("sha256").update(trimmed, "utf8").digest();
  const b = crypto.createHash("sha256").update(REPORTS_LOGIN_PASSCODE, "utf8").digest();
  return crypto.timingSafeEqual(a, b);
}

/**
 * The report login's own bucket, tighter than the shared auth one: this route checks the same passcode
 * /api/admin/login does, so it must never be the cheaper door of the two. 20 in five minutes per
 * address, against the shared 40.
 */
const reportsAuthWindow = new Map();
function checkReportsLoginRateLimit(req) {
  const ip = clientBucketKey(req);
  const now = Date.now();
  const windowMs = 5 * 60 * 1000;
  const entries = (reportsAuthWindow.get(ip) || []).filter((t) => now - t < windowMs);
  if (entries.length >= 20) {
    reportsAuthWindow.set(ip, entries);
    return false;
  }
  entries.push(now);
  reportsAuthWindow.set(ip, entries);
  return true;
}


async function getAdminConfigStatus() {
  if (ADMIN_PASSCODE.length > 0) {
    return { configured: true, source: "env" };
  }
  const stored = await store.getMeta("admin_passcode_hash");
  return { configured: Boolean(stored), source: stored ? "setup" : "none" };
}

async function verifyAdminPasscode(passcode) {
  if (typeof passcode !== "string") return false;
  const trimmed = passcode.trim();
  if (trimmed.length === 0) return false;
  if (ADMIN_PASSCODE.length > 0) {
    const a = crypto.createHash("sha256").update(trimmed, "utf8").digest();
    const b = crypto.createHash("sha256").update(ADMIN_PASSCODE, "utf8").digest();
    return crypto.timingSafeEqual(a, b);
  }
  const stored = await store.getMeta("admin_passcode_hash");
  if (!stored) return false;
  return verifyPassword(trimmed, stored) || verifyPassword(passcode, stored);
}

function isOnline(playerId) {
  const set = onlineSockets.get(playerId);
  return Boolean(set && set.size > 0);
}
/** Online AND not opted out: the one question a challenge, and the player list's lamp, both ask. */
function acceptsChallenges(playerId) {
  return isOnline(playerId) && challengeAvailability.get(playerId) !== false;
}

// --- Challenge ladder (decline penalty) -------------------------------------------------------
// The same ladder the client runs (game/core/challenge_penalty.gd), kept here so a ban survives a
// reinstall: the client's copy stops the ordinary player, this one is the record. Index is step - 1.
const CHALLENGE_BAN_SECONDS = [0, 900, 3600];
const CHALLENGE_MAX_STEP = 3;
// His instruction: the counter returns to the first step after 24 hours with no counted decline.
const CHALLENGE_RESET_WINDOW_MS = 86400 * 1000;
// How long a delivered invite stays claimable by a counted decline, so a stale room code cannot be
// replayed to earn a decline that never happened.
const CHALLENGE_DECLINE_CLAIM_MS = 120 * 1000;

/** The stored record with the 24-hour reset already applied. A ban that is still running outlives it. */
function challengeStateOf(player, now = Date.now()) {
  const count = Math.max(0, Math.floor(Number(player && player.challengeDeclineCount) || 0));
  const last = Math.max(0, Number(player && player.challengeLastDeclineAt) || 0);
  const banUntil = Math.max(0, Number(player && player.challengeBanUntil) || 0);
  const step = count > 0 && (last <= 0 || now - last >= CHALLENGE_RESET_WINDOW_MS) ? 0 : count;
  return { step, banUntil, lastDeclineAt: step > 0 ? last : 0 };
}

function challengeBanned(player, now = Date.now()) {
  return challengeStateOf(player, now).banUntil > now;
}

// --- Moderation bans (from a report) ----------------------------------------------------------
// A person decides these from the report panel, so they are a separate record from the challenge
// ladder's counters. A permanent ban is stored as a boolean rather than a far-future timestamp, so
// the panel can say "permanent" instead of printing a year, and lifting it is one clear.
const BAN_DAY_SECONDS = 86400;
/** The durations the panel offers, and the only ones the routes accept. */
const BAN_DURATIONS_DAYS = { "1d": 1, "2d": 2, "3d": 3, "5d": 5, "7d": 7 };

function banStateOf(player, now = Date.now()) {
  const permanent = Boolean(player && player.banPermanent);
  const until = Math.max(0, Number((player && player.bannedUntil) || 0));
  return {
    banned: permanent || until > now,
    permanent,
    until: permanent ? 0 : until,
    reason: String((player && player.banReason) || ""),
    at: Math.max(0, Number((player && player.bannedAt) || 0))
  };
}

function isBanned(player, now = Date.now()) {
  return banStateOf(player, now).banned;
}

/**
 * Did the relay itself see the message this report names?
 * global: the stored row must carry this sender and this body.
 * dm: same, and the reporter must be the receiving side of that row.
 * duel: never - duel chat is a packet between the two clients and is not stored.
 * A message id of 0 (an older client, a trimmed row) is unverified rather than an error: the report
 * is still worth keeping, it just says so, and the panel shows the difference before anyone bans.
 */
async function verifyReportedMessage({ surface, messageId, reportedId, reporterId, body }) {
  if (surface === "duel") return { verified: false, reason: "duel_chat_not_stored" };
  if (!messageId) return { verified: false, reason: "no_message_id" };
  if (surface === "global") {
    const m = await store.getGlobalMessageById(messageId);
    if (!m) return { verified: false, reason: "message_not_stored" };
    if (m.senderId !== reportedId) return { verified: false, reason: "sender_mismatch" };
    if (m.body !== body) return { verified: false, reason: "body_mismatch" };
    return { verified: true, reason: "" };
  }
  if (surface === "dm") {
    const m = await store.getDirectMessageById(messageId);
    if (!m) return { verified: false, reason: "message_not_stored" };
    if (m.fromId !== reportedId) return { verified: false, reason: "sender_mismatch" };
    if (m.toId !== reporterId) return { verified: false, reason: "not_your_conversation" };
    if (m.body !== body) return { verified: false, reason: "body_mismatch" };
    return { verified: true, reason: "" };
  }
  return { verified: false, reason: "unknown_surface" };
}

/** One report row as the panel reads it: the repeat count and both players' current ban. */
async function reportForPanel(report) {
  const reported = await store.getPlayerById(report.reportedId);
  const reporter = await store.getPlayerById(report.reporterId);
  return {
    ...report,
    repeatCount: await store.countReportsAgainst(report.reportedId),
    reportedExists: Boolean(reported),
    reporterExists: Boolean(reporter),
    reportedBan: banStateOf(reported || {}),
    reporterBan: banStateOf(reporter || {})
  };
}

/** The duration a request asked for, or null when it is not one of the offered ones. */
function parseBanDuration(body) {
  const raw = String((body && body.duration) || "");
  if (raw === "permanent") return { permanent: true, until: 0 };
  const days = BAN_DURATIONS_DAYS[raw];
  if (days) return { permanent: false, until: Date.now() + days * BAN_DAY_SECONDS * 1000 };
  // An explicit number of seconds, capped at the longest button, so a test can place a ban that runs
  // out while it watches and the panel is not limited to the five buttons if he ever wants another.
  const seconds = Math.floor(Number((body && body.durationSeconds) || 0));
  if (seconds > 0 && seconds <= 30 * BAN_DAY_SECONDS) {
    return { permanent: false, until: Date.now() + seconds * 1000 };
  }
  return null;
}


/** One counted decline: the next step, the ban it earns, and the record written back. */
async function recordChallengeDecline(player, now = Date.now()) {
  const st = challengeStateOf(player, now);
  const step = Math.min(CHALLENGE_MAX_STEP, st.step + 1);
  const banSeconds = CHALLENGE_BAN_SECONDS[step - 1] || 0;
  const banUntil = banSeconds > 0 ? now + banSeconds * 1000 : 0;
  const updated = await store.setChallengeState(player.playerId, {
    banUntil,
    declineCount: step,
    lastDeclineAt: now
  });
  return { step, banSeconds, banUntil, player: updated || player };
}

// A counted decline has to be earned: the relay remembers the invites it actually delivered, so a
// client cannot claim a decline for a challenge nobody sent it. The key is the decliner and the room.
const deliveredInvites = new Map();
function inviteKey(playerId, roomCode) {
  return String(playerId) + ":" + String(roomCode);
}
function noteDeliveredInvite(targetId, roomCode) {
  const now = Date.now();
  deliveredInvites.set(inviteKey(targetId, roomCode), now);
  for (const [k, at] of deliveredInvites) {
    if (now - at > CHALLENGE_DECLINE_CLAIM_MS) deliveredInvites.delete(k);
  }
}
function claimDeliveredInvite(playerId, roomCode) {
  const key = inviteKey(playerId, roomCode);
  const at = deliveredInvites.get(key);
  if (!at || Date.now() - at > CHALLENGE_DECLINE_CLAIM_MS) return false;
  deliveredInvites.delete(key);
  return true;
}

/** True while the player is in a paired, live duel room (both sockets open). Waiting/reserved rooms do not count. */
function isInMatch(playerId) {
  if (!playerId) return false;
  for (const room of rooms.values()) {
    if (!room.pairedAt) continue;
    const h = room.host;
    const g = room.guest;
    if (!h || !g || h.readyState !== WebSocket.OPEN || g.readyState !== WebSocket.OPEN) continue;
    if (h._playerId === playerId || g._playerId === playerId) return true;
  }
  return false;
}

function pushToPlayer(playerId, payload) {
  const set = onlineSockets.get(playerId);
  if (!set) return false;
  const text = JSON.stringify(payload);
  let delivered = false;
  for (const ws of set) {
    if (ws.readyState === WebSocket.OPEN) {
      try {
        ws.send(text);
        delivered = true;
      } catch {
        // Ignore send errors.
      }
    }
  }
  return delivered;
}

function broadcastPresence(payload) {
  const text = JSON.stringify(payload);
  for (const set of onlineSockets.values()) {
    for (const ws of set) {
      if (ws.readyState === WebSocket.OPEN) {
        try {
          ws.send(text);
        } catch {
          // Ignore send errors.
        }
      }
    }
  }
}

function normalizePool(raw) {
  const p = typeof raw === "string" ? raw.trim().toLowerCase() : "";
  return p === "sandbox" ? "sandbox" : "competitive";
}

function resolveEffectivePool(player, requestedPool) {
  const raw = typeof requestedPool === "string" ? requestedPool.trim().toLowerCase() : "";
  const unlocked = Boolean(player && player.allCardsUnlocked);
  if (unlocked) {
    if (raw === "competitive") {
      return { ok: false, error: "unlocked_account_sandbox_only", pool: "sandbox" };
    }
    return { ok: true, pool: "sandbox" };
  }
  return { ok: true, pool: raw === "sandbox" ? "sandbox" : "competitive" };
}

function publicPlayerSummary(player, includeCollection = false, friendStatus = "none") {
  const out = {
    playerId: player.playerId,
    displayName: sanitizeDisplayName(player.displayName || ""),
    username: player.username || "",
    authProvider: player.authProvider || "guest",
    avatarUrl: player.avatarUrl || "",
    online: isOnline(player.playerId),
    inMatch: isOnline(player.playerId) && isInMatch(player.playerId),
    // Online but opted out reads red in the list: he is connected, and he said no to online play.
    acceptsChallenges: acceptsChallenges(player.playerId),
    allCardsUnlocked: Boolean(player.allCardsUnlocked),
    unlockRevertedAt: Number(player.unlockRevertedAt || 0),
    // The owner's switch, and only the switch. Copying starts closed, so a record with no value (an
    // older row, a partial write, a null column) reads closed rather than open.
    allowCopy: player.allowCopy === true,
    stats: player.stats || {},
    lastSeenAt: player.lastSeenAt || 0,
    friendStatus
  };
  if (includeCollection) {
    if (friendStatus === "self") {
      // The owner sees everything that is theirs.
      out.collection = player.collection || {};
      out.decks = sanitizeDecks(player.decks);
      // His own ban, and only his own: another player never learns when someone else's ends.
      out.challengeBanUntil = challengeStateOf(player).banUntil;
      out.challengeDeclineCount = challengeStateOf(player).step;
    } else if (player.allowCopy === true) {
      // Anyone else gets the deck he plays and only that deck: not the collection, not his other saved
      // decks, not a card count. Only an explicit yes serves it, because this is the only place that
      // can promise it.
      const d = sanitizeDeck((player.decks || {}).online);
      if (d) out.deck = d;
    }
  }
  return out;
}

/**
 * Which bucket a request is counted in.
 *
 * x-forwarded-for is a client-supplied header and Render passes it straight through: measured
 * 2026-12-31 against the live service, forty-one attempts at /api/admin/login carrying one made-up
 * value gave forty 401s and then 429, and the next attempt carrying a different made-up value got a
 * fresh bucket. So anyone dialling the service directly could pick his own bucket and the per-address
 * limiter never fired. (The global counter above still stopped him; this is what makes the per-address
 * one real again.)
 *
 * The forwarded address is believed ONLY when the Cloudflare Worker in front of the relay vouched for
 * it with the shared secret. Everything else is bucketed by the address of the socket that actually
 * reached us, which a caller cannot invent. With RELAY_PROXY_SECRET unset the forwarded address is
 * ignored too: the safe answer is the one that cannot be steered, even though it costs the
 * per-player buckets that Worker traffic used to get. Set the secret in the same deploy as this code,
 * after the Worker starts sending it - not before.
 */
const PROXY_SECRET = (process.env.RELAY_PROXY_SECRET || "").trim();
const PROXY_SECRET_HEADER = "x-relay-proxy-secret";

function secretsMatch(given, expected) {
  if (typeof given !== "string" || expected.length === 0) return false;
  const a = crypto.createHash("sha256").update(given, "utf8").digest();
  const b = crypto.createHash("sha256").update(expected, "utf8").digest();
  return crypto.timingSafeEqual(a, b);
}

function clientBucketKey(req) {
  if (PROXY_SECRET.length > 0 && secretsMatch(String(req.headers[PROXY_SECRET_HEADER] || ""), PROXY_SECRET)) {
    const forwarded = String(req.headers["x-forwarded-for"] || "").split(",")[0].trim();
    if (forwarded) return "fwd:" + forwarded;
  }
  return "sock:" + (req.socket.remoteAddress || "unknown");
}

function checkRateLimit(req) {
  const ip = clientBucketKey(req);
  const now = Date.now();
  const windowMs = 5 * 60 * 1000;
  const entries = (authRateWindow.get(ip) || []).filter((t) => now - t < windowMs);
  if (entries.length >= 40) {
    authRateWindow.set(ip, entries);
    return false;
  }
  entries.push(now);
  authRateWindow.set(ip, entries);
  return true;
}

/**
 * The admin door's global cap, on top of the per-address one. The admin panel has exactly one
 * legitimate user, so a hard stop costs him a wait and costs a guesser everything: 150 failures
 * across all callers in an hour lock /api/admin/login and /api/admin/setup for fifteen minutes.
 *
 * This is what stands between a stranger and the passcode on its own, without any help from the
 * edge: a caller who rotates his address - or his x-forwarded-for, which the limiter used to key on
 * - still runs out of attempts, because this counter does not look at the address at all.
 *
 * The lock is written to server_meta, because the in-memory window dies with the process and a
 * restart must not be a way to get a clean slate.
 */
const ADMIN_FAILURE_WINDOW_MS = 60 * 60 * 1000;
const ADMIN_FAILURE_MAX = 150;
const ADMIN_LOCK_MS = 15 * 60 * 1000;
const ADMIN_LOCK_META_KEY = "admin_auth_lock_until";
let adminFailureTimes = [];
let adminLockUntil = 0;
let adminLockLoaded = false;

async function loadAdminLock() {
  if (adminLockLoaded) return;
  adminLockLoaded = true;
  try {
    const stored = Number.parseInt(String((await store.getMeta(ADMIN_LOCK_META_KEY)) || "0"), 10);
    if (Number.isFinite(stored) && stored > adminLockUntil) adminLockUntil = stored;
  } catch {
    // A store that cannot answer does not open the door: the in-memory lock still applies.
  }
}

async function adminAuthGate() {
  await loadAdminLock();
  const now = Date.now();
  if (adminLockUntil > now) {
    return { allowed: false, retryAfterSec: Math.ceil((adminLockUntil - now) / 1000) };
  }
  return { allowed: true, retryAfterSec: 0 };
}

async function noteAdminAuthFailure() {
  const now = Date.now();
  adminFailureTimes = adminFailureTimes.filter((t) => now - t < ADMIN_FAILURE_WINDOW_MS);
  adminFailureTimes.push(now);
  if (adminFailureTimes.length >= ADMIN_FAILURE_MAX && adminLockUntil <= now) {
    // The list is NOT cleared here. It is the rolling hour, and clearing it would hand the caller a
    // fresh budget the moment a lock expired: 150 guesses, wait fifteen minutes, 150 more, for ever.
    // Kept, the door stays shut until the failures that filled the window age out of it, which is
    // what turns "150 then a pause" into "150 an hour, however he rotates his addresses".
    adminLockUntil = now + ADMIN_LOCK_MS;
    try {
      await store.setMeta(ADMIN_LOCK_META_KEY, String(adminLockUntil));
    } catch {
      // The lock still holds in this process; a failed write only weakens the restart guarantee.
    }
  }
}

/**
 * A failed password for one player account, counted per account rather than globally. A global cap
 * on player logins would hand anyone a way to lock every player out with a few hundred cheap
 * requests, which is worse than the guessing it would stop; per-account is what stops guessing
 * without giving that away. Ten failures in fifteen minutes closes that username until the window
 * rolls, and a good password clears it.
 */
const LOGIN_FAILURE_WINDOW_MS = 15 * 60 * 1000;
const LOGIN_FAILURE_MAX = 10;
const LOGIN_FAILURE_KEYS_MAX = 5000;
const loginFailureTimes = new Map();

function loginAccountAllowed(username) {
  const key = String(username || "").toLowerCase();
  const now = Date.now();
  const times = (loginFailureTimes.get(key) || []).filter((t) => now - t < LOGIN_FAILURE_WINDOW_MS);
  if (times.length >= LOGIN_FAILURE_MAX) {
    loginFailureTimes.set(key, times);
    return false;
  }
  return true;
}

function noteLoginAccountFailure(username) {
  const key = String(username || "").toLowerCase();
  if (key.length === 0) return;
  const now = Date.now();
  const times = (loginFailureTimes.get(key) || []).filter((t) => now - t < LOGIN_FAILURE_WINDOW_MS);
  times.push(now);
  loginFailureTimes.set(key, times);
  if (loginFailureTimes.size > LOGIN_FAILURE_KEYS_MAX) {
    const oldest = loginFailureTimes.keys().next().value;
    if (oldest !== undefined) loginFailureTimes.delete(oldest);
  }
}

function clearLoginAccountFailures(username) {
  loginFailureTimes.delete(String(username || "").toLowerCase());
}

function writeJson(res, status, payload) {
  res.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff"
  });
  res.end(JSON.stringify(payload));
}

/** A reason is one short token: the client's peer_left_reason, a local_* code, or opponent_silent. */
function dropReason(raw) {
  const cleaned = String(raw == null ? "" : raw)
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9_:-]/g, "")
    .slice(0, DROP_REASON_MAX);
  return cleaned || "unknown";
}

/** Per-address limiter: a drop report is free to send, so one address cannot flood the counters. */
function dropRateOk(req) {
  const fwd = req && req.headers ? req.headers["x-forwarded-for"] : "";
  const addr = String(fwd ? String(fwd).split(",")[0] : (req && req.socket && req.socket.remoteAddress) || "unknown").trim() || "unknown";
  const now = Date.now();
  const hits = (dropHits.get(addr) || []).filter((t) => now - t < DROP_RATE_WINDOW_MS);
  if (hits.length >= DROP_RATE_MAX) {
    dropHits.set(addr, hits);
    return false;
  }
  hits.push(now);
  dropHits.set(addr, hits);
  if (dropHits.size > 5000) {
    for (const [key, value] of dropHits) {
      if (!value.length || now - value[value.length - 1] > DROP_RATE_WINDOW_MS) dropHits.delete(key);
    }
  }
  return true;
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    let bytes = 0;
    const chunks = [];
    req.on("data", (chunk) => {
      bytes += chunk.length;
      if (bytes > MAX_JSON_BODY_BYTES) {
        reject(new Error("BODY_TOO_LARGE"));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on("end", () => {
      if (chunks.length === 0) {
        resolve({});
        return;
      }
      try {
        const parsed = JSON.parse(Buffer.concat(chunks).toString("utf8"));
        if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
          reject(new Error("INVALID_JSON"));
          return;
        }
        resolve(parsed);
      } catch {
        reject(new Error("INVALID_JSON"));
      }
    });
    req.on("error", reject);
  });
}

async function authenticateRequest(req) {
  const auth = String(req.headers.authorization || "");
  if (!auth.startsWith("Bearer ")) return null;
  const playerId = verifyToken(auth.slice(7));
  if (!playerId) return null;
  return store.getPlayerById(playerId);
}

async function computeFriendStatus(viewerId, targetId, friendSet, incomingSet, outgoingSet) {
  if (viewerId === targetId) return "self";
  if (friendSet.has(targetId)) return "friend";
  if (incomingSet.has(targetId)) return "incoming";
  if (outgoingSet.has(targetId)) return "outgoing";
  return "none";
}

function generateRoomCode() {
  for (let i = 0; i < 64; i += 1) {
    const code = String(crypto.randomInt(100000, 1000000));
    if (!rooms.has(code)) return code;
  }
  return null;
}

/** A room's watch key: 12 characters over A-Z2-9, minted once when the room is made. */
function generateWatchKey() {
  let out = "";
  for (let i = 0; i < WATCH_KEY_LENGTH; i += 1) {
    out += WATCH_KEY_ALPHABET[crypto.randomInt(0, WATCH_KEY_ALPHABET.length)];
  }
  return out;
}

/** What a player typed, made comparable: upper case, only the alphabet's characters, 12 of them. */
function normalizeWatchKey(value) {
  if (typeof value !== "string") return "";
  const ascii = value
    .replace(/[\u0660-\u0669]/g, (ch) => String(ch.charCodeAt(0) - 0x0660))
    .replace(/[\u06F0-\u06F9]/g, (ch) => String(ch.charCodeAt(0) - 0x06F0));
  return ascii.toUpperCase().replace(/[^A-Z2-9]/g, "").slice(0, WATCH_KEY_LENGTH);
}

/**
 * Constant-time comparison of the presented key against the room's. A length mismatch is a
 * mismatch, and it never short-circuits on the first differing character.
 */
function watchKeyMatches(room, presented) {
  if (!room || typeof room.watchKey !== "string") return false;
  const given = normalizeWatchKey(presented);
  if (given.length !== room.watchKey.length) return false;
  return crypto.timingSafeEqual(Buffer.from(given), Buffer.from(room.watchKey));
}

/**
 * Sliding-window limiter for the two watch paths. Two axes, because either alone is a free
 * bypass: a new socket resets the socket window, and one address can open as many sockets as it
 * likes. Returns true when the attempt should be refused.
 */
function watchThrottled(ws, kind) {
  const now = Date.now();
  const key = `${kind}:socket`;
  const stamps = (ws[`_watch_${key}`] || []).filter((t) => now - t < WATCH_SOCKET_WINDOW_MS);
  if (stamps.length >= WATCH_SOCKET_MAX) {
    ws[`_watch_${key}`] = stamps;
    return true;
  }
  stamps.push(now);
  ws[`_watch_${key}`] = stamps;

  const addr = ws._addr || "unknown";
  const akey = `${kind}:${addr}`;
  const hits = (watchAddressHits.get(akey) || []).filter((t) => now - t < WATCH_ADDRESS_WINDOW_MS);
  if (hits.length >= WATCH_ADDRESS_MAX) {
    watchAddressHits.set(akey, hits);
    return true;
  }
  hits.push(now);
  watchAddressHits.set(akey, hits);
  if (watchAddressHits.size > 4096) {
    for (const [k, v] of watchAddressHits) {
      if (!v.length || now - v[v.length - 1] > WATCH_ADDRESS_WINDOW_MS) watchAddressHits.delete(k);
    }
  }
  return false;
}

function sendWsJson(ws, payload) {
  if (!ws || ws.readyState !== WebSocket.OPEN) return;
  try {
    ws.send(JSON.stringify(payload));
  } catch {
    // Handled on close.
  }
}

/** True when `data` is the host's spectator heartbeat frame. */
function isBeatFrame(data) {
  return (
    Buffer.isBuffer(data) &&
    data.length >= PUBLIC_VIEW_BEAT_HEAD.length &&
    data[0] === PUBLIC_VIEW_BEAT_HEAD[0] &&
    data[1] === PUBLIC_VIEW_BEAT_HEAD[1]
  );
}

/** True when `data` is the host's spectator snapshot frame. */
function isPublicViewFrame(data) {
  return (
    Buffer.isBuffer(data) &&
    data.length >= PUBLIC_VIEW_HEAD.length &&
    data[0] === PUBLIC_VIEW_HEAD[0] &&
    data[1] === PUBLIC_VIEW_HEAD[1]
  );
}

function roomObserverCount(room) {
  return room && room.observers ? room.observers.size : 0;
}

function roomIsLive(room) {
  return Boolean(
    room &&
      room.host &&
      room.guest &&
      room.host.readyState === WebSocket.OPEN &&
      room.guest.readyState === WebSocket.OPEN
  );
}

/**
 * Tells the host how many spectators are attached. This is the only thing that opens the host's
 * emitter: a host that never sees watch_attached sends no snapshot at all, so a relay without this
 * patch and a client with it stay silent together instead of poisoning each other.
 */
function notifyWatchCount(room) {
  if (!room || !room.host || room.host.readyState !== WebSocket.OPEN) return;
  sendWsJson(room.host, { type: "watch_attached", count: roomObserverCount(room) });
}

function sendToObservers(room, data) {
  if (!room || !room.observers) return 0;
  let sent = 0;
  for (const observer of room.observers) {
    if (!observer || observer.readyState !== WebSocket.OPEN) continue;
    try {
      observer.send(data, { binary: true });
      sent += 1;
    } catch {
      // Handled on socket close.
    }
  }
  return sent;
}

/**
 * Removes one spectator. It never touches the room, the players or the match: an observer leaving
 * is the one disconnect in this file that must be invisible to everyone but the host's counter.
 */
function detachObserver(ws, reason) {
  const code = ws._roomCode;
  ws._roomCode = null;
  ws._role = null;
  const room = code ? rooms.get(code) : null;
  if (!room || !room.observers) return;
  if (room.observers.delete(ws)) {
    sendWsJson(ws, { type: "watch_ended", reason: reason || "left" });
    notifyWatchCount(room);
  }
}

/**
 * One place decides whether a room may be watched: both players' own switch, nothing else. Called
 * from every path that can change it, so the live list, the attach and the host's counter cannot
 * disagree with each other.
 */
function refreshWatchable(room) {
  if (!room) return;
  const next = room.hostAllowsWatch !== false && room.guestAllowsWatch !== false;
  // Only when the decision actually changes: a refresh on a room that was already open must not
  // send the host a counter message, or the host cannot tell a real change from noise.
  if (next === room.watchable) return;
  room.watchable = next;
  if (!next) endWatching(room, "watch_disabled");
  notifyWatchCount(room);
}

/** The match is over or closed to spectators: tell everyone watching and clear their seats. */
function endWatching(room, reason) {
  if (!room || !room.observers) return;
  for (const observer of room.observers) {
    if (!observer) continue;
    observer._roomCode = null;
    observer._role = null;
    sendWsJson(observer, { type: "watch_ended", reason: reason || "match_ended" });
  }
  room.observers.clear();
  room.lastSnapshot = null;
}

function leaveRoom(ws, reason) {
  // A spectator leaving is not a player leaving. Everything below this line deletes the room and
  // tells the other player their opponent is gone; an observer's disconnect must do neither.
  if (ws._role === "observer") {
    detachObserver(ws, reason);
    return;
  }
  const code = ws._roomCode;
  if (!code) return;
  // A seat ended. Counted here because this is the one place the relay knows a room died and why;
  // the second call for the same socket finds no room code and is not counted again.
  relayCloseTotal += 1;
  const closeReason = reason || "disconnected";
  relayCloseCounts.set(closeReason, (relayCloseCounts.get(closeReason) || 0) + 1);
  ws._roomCode = null;
  const role = ws._role;
  ws._role = null;

  const room = rooms.get(code);
  if (!room) return;

  const other = role === "host" ? room.guest : room.host;
  endWatching(room, "match_ended");
  rooms.delete(code);

  if (other && other !== ws) {
    other._roomCode = null;
    other._role = null;
    if (other.readyState === WebSocket.OPEN) {
      sendWsJson(other, { type: "peer_left", reason: reason || "disconnected" });
    }
  }
}

/**
 * Reserves a room for two queued players and tells both (match_found). `a` and `b` are queue-like
 * entries { ws, playerId, displayName }. Returns false (nobody notified) when no room code is free.
 */
function createMatchRoom(queueKey, game, pool, a, b) {
  const code = generateRoomCode();
  if (!code) return false;
  if (a.ws) a.ws._matchmakingGame = null;
  if (b.ws) b.ws._matchmakingGame = null;
  // Which of the two is the host is decided once, here, and the room remembers BOTH account ids:
  // the two seats of a ranked room belong to the two accounts matchmaking paired, and to nobody
  // else. Before this, the room held no ids at all and the six-digit code was the only thing a
  // claimant had to know, so any account could take either seat (measured, test/token_binding.test.js).
  const firstIsHost = crypto.randomInt(0, 2) === 0;
  rooms.set(code, {
    code,
    game,
    pool,
    reserved: true,
    host: null,
    hostName: "",
    guest: null,
    guestName: "",
    createdAt: Date.now(),
    pairedAt: 0,
    // Spectating is on by default; the host of a match can switch it off for that match.
    watchable: true,
    // Each player's own switch, sent with the connect message and defaulting to allowed. A room is
    // watchable only when both say yes; refreshWatchable() is the only thing that combines them.
    hostAllowsWatch: true,
    guestAllowsWatch: true,
    // The watch key: minted with the room, handed to both players, required to watch. Matchmaking
    // rooms get one too, so the watch path has a single rule instead of two.
    watchKey: generateWatchKey(),
    // Never public. A matchmade room has no owner and no switch, so there is no path in this file
    // that could mark it public, and this false is not a default that something later flips. That is
    // what makes the queue safe: a room only becomes discoverable when a host decides it should be.
    publicRoom: false,
    observers: new Set(),
    lastSnapshot: null,
    snapshotAt: 0,
    // The two accounts this room was reserved for, in the seat each was told it has.
    hostId: firstIsHost ? a.playerId : b.playerId,
    guestId: firstIsHost ? b.playerId : a.playerId
  });
  sendWsJson(a.ws, {
    type: "match_found",
    game,
    pool,
    roomCode: code,
    isHost: firstIsHost,
    // Both seats get the key: either player may hand it to whoever they want watching.
    watchKey: rooms.get(code).watchKey,
    opponentId: b.playerId,
    opponentName: sanitizeDisplayName(b.displayName || "")
  });
  sendWsJson(b.ws, {
    type: "match_found",
    game,
    pool,
    roomCode: code,
    isHost: !firstIsHost,
    watchKey: rooms.get(code).watchKey,
    opponentId: a.playerId,
    opponentName: sanitizeDisplayName(a.displayName || "")
  });
  return true;
}

/** Re-checks waiting players so a window that widened with time pairs them (a queue never hangs). */
function sweepMatchmaking() {
  const now = Date.now();
  for (const queueKey of Object.keys(matchmakingQueues)) {
    const queue = matchmakingQueues[queueKey];
    for (let i = queue.length - 1; i >= 0; i -= 1) {
      const item = queue[i];
      if (!item.ws || item.ws.readyState !== WebSocket.OPEN) {
        queue.splice(i, 1);
      }
    }
    while (queue.length > 1 && rooms.size < MAX_ROOMS) {
      const pair = ranked.findSweepPair(queue, now);
      if (!pair) break;
      const [i, j] = pair;
      const second = queue.splice(j, 1)[0];
      const first = queue.splice(i, 1)[0];
      const [pool, game] = queueKey.split(":");
      if (!createMatchRoom(queueKey, game, pool, first, second)) {
        queue.push(first, second);
        break;
      }
    }
  }
}

function removeFromMatchmaking(ws) {
  for (const game of Object.keys(matchmakingQueues)) {
    const q = matchmakingQueues[game];
    const idx = q.findIndex((entry) => entry.ws === ws);
    if (idx !== -1) {
      q.splice(idx, 1);
    }
  }
  ws._matchmakingGame = null;
}

function leavePresence(ws) {
  removeFromMatchmaking(ws);
  const pid = ws._presenceId;
  if (!pid) return;
  ws._presenceId = null;
  const set = onlineSockets.get(pid);
  if (set) {
    set.delete(ws);
    if (set.size === 0) {
      onlineSockets.delete(pid);
    }
  }
  // The answer belongs to the session that gave it: a player who leaves and comes back reports
  // again on his next presence, so a stale no can never outlive the connection that said it.
  if (!isOnline(pid)) challengeAvailability.delete(pid);
}

function getBaseUrl(req) {
  if (
    (process.env.PUBLIC_BASE_URL && process.env.PUBLIC_BASE_URL.trim()) ||
    (process.env.RENDER_EXTERNAL_URL && process.env.RENDER_EXTERNAL_URL.trim())
  ) {
    return PUBLIC_BASE_URL;
  }
  const proto = String(req.headers["x-forwarded-proto"] || "http").split(",")[0].trim();
  const host = String(req.headers["x-forwarded-host"] || req.headers.host || `localhost:${PORT}`).split(",")[0].trim();
  return `${proto}://${host}`;
}

function staticAuthHtml(ok) {
  const title = ok ? "Power of Chaos Online" : "Sign-in Error";
  const heading = ok
    ? "تم تسجيل الدخول بنجاح! / Signed in successfully!"
    : "تعذر إتمام تسجيل الدخول / Sign-in could not be completed";
  const body = ok
    ? "يمكنك إغلاق هذه الصفحة والعودة مباشرة إلى اللعبة الآن.<br/>You can close this tab and return to the game now."
    : "يرجى العودة إلى اللعبة والمحاولة مرة أخرى.<br/>Please return to the game and try again.";
  const script = ok ? "<script>setTimeout(function(){try{window.close();}catch(e){}},450);</script>" : "";
  return `<!doctype html><html lang="ar"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title><style>body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#0d0914;color:#f7e4b2;font-family:system-ui,sans-serif;text-align:center;padding:24px}.card{max-width:440px;border:2px solid #d4a63a;border-radius:14px;padding:28px;background:#161020}h1{color:#ffd257;font-size:20px;margin:0 0 12px}p{line-height:1.7;margin:0;color:#efe0bc}</style></head><body><div class="card"><h1>${heading}</h1><p>${body}</p></div>${script}</body></html>`;
}

async function handleHttp(req, res) {
  const parsedUrl = new URL(req.url || "/", `http://${req.headers.host || "localhost"}`);
  const pathname = parsedUrl.pathname;

  try {
    // One row per socket end that produced no result. Fire and forget from the client: a dropped
    // player has no screen to report on, and a relay that predates this route answers 404, which the
    // client ignores, so a build carrying the counter is safe against a relay that lacks it.
    if (req.method === "POST" && pathname === "/api/online/drop") {
      if (!dropRateOk(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      let body = null;
      try {
        body = await readJsonBody(req);
      } catch {
        writeJson(res, 400, { ok: false, error: "bad_request" });
        return;
      }
      if (!body || typeof body !== "object" || Array.isArray(body)) {
        writeJson(res, 400, { ok: false, error: "bad_request" });
        return;
      }
      const reason = dropReason(body.reason);
      const role = body.role === "host" ? "host" : body.role === "guest" ? "guest" : "unknown";
      dropTotal += 1;
      dropCounts.set(reason, (dropCounts.get(reason) || 0) + 1);
      dropRoleCounts.set(role, (dropRoleCounts.get(role) || 0) + 1);
      writeJson(res, 200, { ok: true });
      return;
    }

    if (req.method === "GET" && (pathname === "/" || pathname === "/health")) {
      let duelPlayers = 0;
      for (const room of rooms.values()) duelPlayers += (room.host ? 1 : 0) + (room.guest ? 1 : 0);
      const totalAccounts = await store.countPlayers();
      const adminStatus = await getAdminConfigStatus();
      writeJson(res, 200, {
        ok: true,
        service: "poc-online-relay",
        version: "2.3.1",
        storage: store.kind,
        googleAuthEnabled: googleAuthEnabled(),
        giftCodesEnabled: true,
        adminConfigured: adminStatus.configured,
        reportsConfigured: reportsConfigured(),
        adminLockedUntil: adminLockUntil > Date.now() ? adminLockUntil : 0,
        authBuckets: PROXY_SECRET.length > 0 ? "proxy-secret" : "socket-only",
        registeredPlayers: totalAccounts,
        onlinePlayers: onlineSockets.size,
        rooms: rooms.size,
        players: duelPlayers,
        uptimeSec: Math.floor(process.uptime()),
        drops: {
          total: dropTotal,
          byReason: Object.fromEntries([...dropCounts.entries()].sort((a, b) => b[1] - a[1])),
          byRole: Object.fromEntries(dropRoleCounts)
        },
        relayCloses: {
          total: relayCloseTotal,
          byReason: Object.fromEntries([...relayCloseCounts.entries()].sort((a, b) => b[1] - a[1]))
        }
      });
      return;
    }

    if (req.method === "GET" && pathname === "/api/config") {
      writeJson(res, 200, {
        ok: true,
        googleAuthEnabled: googleAuthEnabled(),
        storage: store.kind
      });
      return;
    }

    if (req.method === "POST" && pathname === "/api/auth/guest") {
      if (!checkRateLimit(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      const body = await readJsonBody(req);
      const displayName = sanitizeDisplayName(body.displayName) || `Duelist ${crypto.randomInt(100, 999)}`;
      const player = await store.createPlayer({ displayName, authProvider: "guest" });
      const token = signToken(player.playerId);
      writeJson(res, 200, { ok: true, token, player: publicPlayerSummary(player, true, "self") });
      return;
    }

    if (req.method === "POST" && pathname === "/api/auth/register") {
      if (!checkRateLimit(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      const body = await readJsonBody(req);
      const username = sanitizeUsername(body.username);
      const password = typeof body.password === "string" ? body.password : "";
      const displayName = sanitizeDisplayName(body.displayName) || username;
      if (!username) {
        writeJson(res, 400, { ok: false, error: "invalid_username" });
        return;
      }
      if (password.length < 6 || password.length > 72) {
        writeJson(res, 400, { ok: false, error: "invalid_password" });
        return;
      }
      const existing = await store.getPlayerByUsername(username);
      if (existing) {
        writeJson(res, 409, { ok: false, error: "username_taken" });
        return;
      }
      const passwordHash = hashPassword(password);
      let player = null;
      const upgradeId = typeof body.upgradeGuestToken === "string" ? verifyToken(body.upgradeGuestToken) : null;
      if (upgradeId) {
        const guest = await store.getPlayerById(upgradeId);
        if (guest && guest.authProvider === "guest" && !guest.username) {
          player = await store.upgradePlayerAccount(upgradeId, { username, passwordHash, displayName });
        }
      }
      if (!player) {
        player = await store.createPlayer({ username, displayName, passwordHash, authProvider: "account" });
      }
      const token = signToken(player.playerId);
      writeJson(res, 200, { ok: true, token, player: publicPlayerSummary(player, true, "self") });
      return;
    }

    if (req.method === "POST" && pathname === "/api/auth/login") {
      if (!checkRateLimit(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      const body = await readJsonBody(req);
      const username = sanitizeUsername(body.username);
      const password = typeof body.password === "string" ? body.password : "";
      if (!username || !password) {
        writeJson(res, 400, { ok: false, error: "invalid_credentials" });
        return;
      }
      if (!loginAccountAllowed(username)) {
        writeJson(res, 429, { ok: false, error: "too_many_attempts" });
        return;
      }
      const player = await store.getPlayerByUsername(username);
      if (!player || !verifyPassword(password, player.passwordHash)) {
        noteLoginAccountFailure(username);
        writeJson(res, 401, { ok: false, error: "invalid_credentials" });
        return;
      }
      clearLoginAccountFailures(username);
      await store.touchLastSeen(player.playerId);
      const token = signToken(player.playerId);
      writeJson(res, 200, { ok: true, token, player: publicPlayerSummary(player, true, "self") });
      return;
    }

    if (req.method === "POST" && pathname === "/api/auth/google/start") {
      if (!checkRateLimit(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      if (!googleAuthEnabled()) {
        writeJson(res, 503, { ok: false, error: "google_not_configured" });
        return;
      }
      const body = await readJsonBody(req);
      const upgradePlayerId = typeof body.upgradeGuestToken === "string" ? verifyToken(body.upgradeGuestToken) : null;
      const state = crypto.randomBytes(24).toString("base64url");
      googleStates.set(state, { status: "pending", createdAt: Date.now(), upgradePlayerId });
      const redirectUri = `${getBaseUrl(req)}/auth/google/callback`;
      const params = new URLSearchParams({
        client_id: GOOGLE_CLIENT_ID,
        redirect_uri: redirectUri,
        response_type: "code",
        scope: "openid email profile",
        state,
        prompt: "select_account"
      });
      writeJson(res, 200, {
        ok: true,
        state,
        authUrl: `https://accounts.google.com/o/oauth2/v2/auth?${params.toString()}`
      });
      return;
    }

    if (req.method === "GET" && pathname === "/auth/google/callback") {
      const state = parsedUrl.searchParams.get("state") || "";
      const code = parsedUrl.searchParams.get("code") || "";
      const entry = googleStates.get(state);
      if (!entry || entry.status !== "pending" || !code || !googleAuthEnabled()) {
        res.writeHead(400, { "Content-Type": "text/html; charset=utf-8" });
        res.end(staticAuthHtml(false));
        return;
      }
      try {
        const redirectUri = `${getBaseUrl(req)}/auth/google/callback`;
        const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
          method: "POST",
          headers: { "Content-Type": "application/x-www-form-urlencoded" },
          body: new URLSearchParams({
            code,
            client_id: GOOGLE_CLIENT_ID,
            client_secret: GOOGLE_CLIENT_SECRET,
            redirect_uri: redirectUri,
            grant_type: "authorization_code"
          }).toString()
        });
        const tokenJson = await tokenRes.json();
        if (!tokenRes.ok || !tokenJson.access_token) {
          throw new Error("token_exchange_failed");
        }
        const userRes = await fetch("https://www.googleapis.com/oauth2/v3/userinfo", {
          headers: { Authorization: `Bearer ${tokenJson.access_token}` }
        });
        const info = await userRes.json();
        if (!userRes.ok || !info.sub) {
          throw new Error("userinfo_failed");
        }
        const googleSub = String(info.sub);
        const email = typeof info.email === "string" ? info.email : null;
        const avatarUrl = typeof info.picture === "string" ? info.picture : "";
        const gName = sanitizeDisplayName(info.name || info.given_name || "Duelist") || "Duelist";

        let player = await store.getPlayerByGoogleSub(googleSub);
        if (!player && entry.upgradePlayerId) {
          const guest = await store.getPlayerById(entry.upgradePlayerId);
          if (guest && guest.authProvider === "guest" && !guest.googleSub) {
            player = await store.linkPlayerGoogle(guest.playerId, { googleSub, email, avatarUrl, displayName: gName });
          }
        }
        if (!player) {
          player = await store.createPlayer({
            displayName: gName,
            googleSub,
            email,
            avatarUrl,
            authProvider: "google"
          });
        } else {
          await store.touchLastSeen(player.playerId);
        }
        entry.status = "done";
        entry.token = signToken(player.playerId);
        entry.player = publicPlayerSummary(player, true, "self");
        res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
        res.end(staticAuthHtml(true));
      } catch {
        entry.status = "error";
        entry.message = "google_auth_failed";
        res.writeHead(500, { "Content-Type": "text/html; charset=utf-8" });
        res.end(staticAuthHtml(false));
      }
      return;
    }

    if (req.method === "GET" && pathname === "/api/auth/google/poll") {
      const state = parsedUrl.searchParams.get("state") || "";
      const entry = googleStates.get(state);
      if (!entry) {
        writeJson(res, 404, { ok: false, status: "expired" });
        return;
      }
      if (entry.status === "pending") {
        writeJson(res, 200, { ok: true, status: "pending" });
        return;
      }
      if (!entry.retrievedAt) entry.retrievedAt = Date.now();
      if (entry.status === "done") {
        writeJson(res, 200, { ok: true, status: "done", token: entry.token, player: entry.player });
        return;
      }
      writeJson(res, 400, { ok: false, status: "error", error: entry.message || "google_auth_failed" });
      return;
    }

    if (req.method === "GET" && (pathname === "/admin" || pathname === "/admin/")) {
      res.writeHead(200, {
        "Content-Type": "text/html; charset=utf-8",
        "Cache-Control": "no-store",
        "X-Content-Type-Options": "nosniff",
        "X-Frame-Options": "DENY"
      });
      res.end(adminPanelHtml());
      return;
    }

    if (req.method === "GET" && pathname === "/api/admin/status") {
      const st = await getAdminConfigStatus();
      writeJson(res, 200, { ok: true, configured: st.configured, source: st.source });
      return;
    }

    if (req.method === "POST" && pathname === "/api/admin/setup") {
      if (!checkRateLimit(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      const gate = await adminAuthGate();
      if (!gate.allowed) {
        writeJson(res, 429, { ok: false, error: "locked_out", retryAfterSec: gate.retryAfterSec });
        return;
      }
      const st = await getAdminConfigStatus();
      if (st.configured) {
        writeJson(res, 409, { ok: false, error: "already_configured" });
        return;
      }
      const body = await readJsonBody(req);
      const passcode = typeof body.passcode === "string" ? body.passcode : "";
      if (passcode.length < 8 || passcode.length > 128) {
        await noteAdminAuthFailure();
        writeJson(res, 400, { ok: false, error: "invalid_passcode" });
        return;
      }
      const saved = await store.setMetaIfUnset("admin_passcode_hash", hashPassword(passcode));
      if (!saved) {
        writeJson(res, 409, { ok: false, error: "already_configured" });
        return;
      }
      writeJson(res, 200, { ok: true, token: signAdminToken() });
      return;
    }

    if (req.method === "POST" && pathname === "/api/admin/login") {
      if (!checkRateLimit(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      const gate = await adminAuthGate();
      if (!gate.allowed) {
        writeJson(res, 429, { ok: false, error: "locked_out", retryAfterSec: gate.retryAfterSec });
        return;
      }
      const st = await getAdminConfigStatus();
      if (!st.configured) {
        writeJson(res, 503, { ok: false, error: "admin_not_configured" });
        return;
      }
      const body = await readJsonBody(req);
      const passcode = typeof body.passcode === "string" ? body.passcode : "";
      const valid = await verifyAdminPasscode(passcode);
      if (!valid) {
        await noteAdminAuthFailure();
        writeJson(res, 401, { ok: false, error: "invalid_passcode" });
        return;
      }
      writeJson(res, 200, { ok: true, token: signAdminToken() });
      return;
    }

    if (req.method === "GET" && pathname === "/api/admin/cards/search") {
      if (!requireAdmin(req)) {
        writeJson(res, 401, { ok: false, error: "unauthorized" });
        return;
      }
      const q = (parsedUrl.searchParams.get("q") || "").trim().slice(0, 64);
      writeJson(res, 200, { ok: true, cards: searchCards(q, 12) });
      return;
    }

    if (pathname === "/api/admin/gift-codes" || pathname.startsWith("/api/admin/gift-codes/")) {
      if (!requireAdmin(req)) {
        writeJson(res, 401, { ok: false, error: "unauthorized" });
        return;
      }

      if (req.method === "GET" && pathname === "/api/admin/gift-codes") {
        const giftCodes = await store.listGiftCodes();
        writeJson(res, 200, { ok: true, giftCodes });
        return;
      }

      if (req.method === "POST" && pathname === "/api/admin/gift-codes") {
        const body = await readJsonBody(req);
        const code = normalizeGiftCode(body.code);
        const maxUses = Number.parseInt(String(body.maxUses ?? 10), 10);
        const expiresAtRaw = body.expiresAt;
        let expiresAt = null;
        if (expiresAtRaw !== undefined && expiresAtRaw !== null && expiresAtRaw !== "") {
          const parsedExp = Number(expiresAtRaw);
          if (!Number.isFinite(parsedExp) || parsedExp <= Date.now()) {
            writeJson(res, 400, { ok: false, error: "invalid_expires_at" });
            return;
          }
          expiresAt = Math.floor(parsedExp);
        }
        if (!code) {
          writeJson(res, 400, { ok: false, error: "invalid_code" });
          return;
        }
        if (!Number.isInteger(maxUses) || maxUses < 1 || maxUses > 100000) {
          writeJson(res, 400, { ok: false, error: "invalid_max_uses" });
          return;
        }

        const requestedType = String(body.rewardType || "").trim().toLowerCase();
        const isUnlockAll = requestedType === "unlock_all";
        const isDeck = !isUnlockAll && (requestedType === "deck" || (Array.isArray(body.cards) && body.cards.length > 0));

        let rewardType = "card";
        let cardCode = "";
        let cardLabel = "";
        let copies = 1;
        let sanitizedCards = [];

        if (isUnlockAll) {
          rewardType = "unlock_all";
          cardCode = "ALL";
          cardLabel = sanitizeCardLabel(body.cardLabel || "فتح كل البطاقات");
          copies = 3;
          sanitizedCards = [];
        } else if (isDeck) {
          if (!Array.isArray(body.cards) || body.cards.length === 0 || body.cards.length > 120) {
            writeJson(res, 400, { ok: false, error: "invalid_deck_cards" });
            return;
          }
          const allowedZones = new Set(["main", "side", "fusion"]);
          let totalCopies = 0;
          for (const entry of body.cards) {
            const rawCard = typeof entry === "string"
              ? entry
              : (entry && typeof entry === "object" ? entry.cardCode : "");
            const resolved = resolveCardInput(rawCard);
            const cc = resolved ? sanitizeCardCode(resolved.cardCode) : "";
            if (!cc) {
              writeJson(res, 400, { ok: false, error: "invalid_card_code" });
              return;
            }
            const rawCopies = entry && typeof entry === "object" ? entry.copies : 1;
            const cp = Number.parseInt(String(rawCopies ?? 1), 10);
            if (!Number.isInteger(cp) || cp < 1 || cp > 3) {
              writeJson(res, 400, { ok: false, error: "invalid_copies" });
              return;
            }
            totalCopies += cp;
            if (totalCopies > 150) {
              writeJson(res, 400, { ok: false, error: "deck_too_large" });
              return;
            }
            const rawZone = entry && typeof entry === "object" ? String(entry.zone || "main").toLowerCase() : "main";
            const zone = allowedZones.has(rawZone) ? rawZone : "main";
            const rawLbl = entry && typeof entry === "object" && entry.cardLabel ? entry.cardLabel : (resolved ? resolved.cardLabel : "");
            sanitizedCards.push({
              cardCode: cc,
              cardLabel: sanitizeCardLabel(rawLbl),
              copies: cp,
              zone
            });
          }
          rewardType = "deck";
          cardCode = sanitizedCards[0].cardCode;
          cardLabel = sanitizeCardLabel(body.cardLabel || body.deckName || "مجموعة هدية");
          copies = 1;
        } else {
          const resolved = resolveCardInput(body.cardCode);
          cardCode = resolved ? sanitizeCardCode(resolved.cardCode) : "";
          cardLabel = sanitizeCardLabel(body.cardLabel || (resolved ? resolved.cardLabel : ""));
          copies = Number.parseInt(String(body.copies ?? 1), 10);
          if (!cardCode) {
            writeJson(res, 400, { ok: false, error: "invalid_card_code" });
            return;
          }
          if (!Number.isInteger(copies) || copies < 1 || copies > 3) {
            writeJson(res, 400, { ok: false, error: "invalid_copies" });
            return;
          }
        }

        const created = await store.createGiftCode({
          code,
          rewardType,
          cardCode,
          cardLabel,
          copies,
          cards: sanitizedCards,
          maxUses,
          active: true,
          expiresAt
        });
        if (!created) {
          writeJson(res, 409, { ok: false, error: "code_exists" });
          return;
        }
        writeJson(res, 201, { ok: true, giftCode: created });
        return;
      }

      const redemptionsMatch = pathname.match(/^\/api\/admin\/gift-codes\/([^/]+)\/redemptions$/);
      if (req.method === "GET" && redemptionsMatch) {
        const code = normalizeGiftCode(safeDecodeUri(redemptionsMatch[1]));
        if (!code) {
          writeJson(res, 400, { ok: false, error: "invalid_code" });
          return;
        }
        const redemptions = await store.listGiftCodeRedemptions(code, 100);
        writeJson(res, 200, { ok: true, redemptions });
        return;
      }

      const itemMatch = pathname.match(/^\/api\/admin\/gift-codes\/([^/]+)$/);
      if (itemMatch) {
        const code = normalizeGiftCode(safeDecodeUri(itemMatch[1]));
        if (!code) {
          writeJson(res, 400, { ok: false, error: "invalid_code" });
          return;
        }
        if (req.method === "PATCH") {
          const body = await readJsonBody(req);
          const patch = {};
          if (typeof body.active === "boolean") patch.active = body.active;
          if (body.maxUses !== undefined) {
            const mu = Number.parseInt(String(body.maxUses), 10);
            if (!Number.isInteger(mu) || mu < 1 || mu > 100000) {
              writeJson(res, 400, { ok: false, error: "invalid_max_uses" });
              return;
            }
            patch.maxUses = mu;
          }
          if (body.cardCode !== undefined) {
            const resolved = resolveCardInput(body.cardCode);
            const cc = resolved ? sanitizeCardCode(resolved.cardCode) : "";
            if (!cc) {
              writeJson(res, 400, { ok: false, error: "invalid_card_code" });
              return;
            }
            patch.cardCode = cc;
            if (body.cardLabel === undefined && resolved && resolved.cardLabel) {
              patch.cardLabel = sanitizeCardLabel(resolved.cardLabel);
            }
          }
          if (body.cardLabel !== undefined) patch.cardLabel = sanitizeCardLabel(body.cardLabel);
          if (body.copies !== undefined) {
            const cp = Number.parseInt(String(body.copies), 10);
            if (!Number.isInteger(cp) || cp < 1 || cp > 3) {
              writeJson(res, 400, { ok: false, error: "invalid_copies" });
              return;
            }
            patch.copies = cp;
          }
          if (body.expiresAt === null) {
            patch.expiresAt = null;
          } else if (body.expiresAt !== undefined) {
            const parsedExp = Number(body.expiresAt);
            if (!Number.isFinite(parsedExp) || parsedExp <= Date.now()) {
              writeJson(res, 400, { ok: false, error: "invalid_expires_at" });
              return;
            }
            patch.expiresAt = Math.floor(parsedExp);
          }
          const updated = await store.updateGiftCode(code, patch);
          if (!updated) {
            writeJson(res, 404, { ok: false, error: "code_not_found" });
            return;
          }
          writeJson(res, 200, { ok: true, giftCode: updated });
          return;
        }
        if (req.method === "DELETE") {
          const removed = await store.deleteGiftCode(code);
          if (!removed) {
            writeJson(res, 404, { ok: false, error: "code_not_found" });
            return;
          }
          writeJson(res, 200, { ok: true });
          return;
        }
      }

      writeJson(res, 404, { ok: false, error: "not_found" });
      return;
    }

    // --- Deck share codes: public, because a code is all the other player needs ---
    // The admin half of the challenge ladder: read and write one player's ban and decline count. Same
    // auth as every other admin route (requireAdmin, the passcode token), and it writes only these
    // three numbers - nothing else about the account.
    if (pathname.startsWith("/api/admin/players/") && pathname.endsWith("/challenge")) {
      if (!requireAdmin(req)) {
        writeJson(res, 401, { ok: false, error: "unauthorized" });
        return;
      }
      const playerId = decodeURIComponent(pathname.slice("/api/admin/players/".length, -("/challenge".length)));
      const target = playerId ? await store.getPlayerById(playerId) : null;
      if (!target) {
        writeJson(res, 404, { ok: false, error: "not_found" });
        return;
      }
      if (req.method === "GET") {
        const st = challengeStateOf(target);
        writeJson(res, 200, { ok: true, playerId: target.playerId, step: st.step, banUntil: st.banUntil, lastDeclineAt: st.lastDeclineAt });
        return;
      }
      if (req.method === "POST") {
        const body = await readJsonBody(req);
        const patch = {};
        if (body.clear === true) {
          patch.banUntil = 0;
          patch.declineCount = 0;
          patch.lastDeclineAt = 0;
        } else {
          if (body.banUntil !== undefined) patch.banUntil = Math.max(0, Number(body.banUntil) || 0);
          if (body.declineCount !== undefined) patch.declineCount = Math.max(0, Math.min(CHALLENGE_MAX_STEP, Math.floor(Number(body.declineCount) || 0)));
          if (body.lastDeclineAt !== undefined) patch.lastDeclineAt = Math.max(0, Number(body.lastDeclineAt) || 0);
        }
        const updated = await store.setChallengeState(target.playerId, patch);
        const st = challengeStateOf(updated || target);
        writeJson(res, 200, { ok: true, playerId: target.playerId, step: st.step, banUntil: st.banUntil, lastDeclineAt: st.lastDeclineAt });
        return;
      }
      writeJson(res, 405, { ok: false, error: "method_not_allowed" });
      return;
    }

    // --- Reports panel (scoped token) -------------------------------------------------------
    // The game client's half of the moderation tools. Every route below needs a reports token (or an
    // admin one), so the passcode is checked here and never in the client. When REPORTS_PASSCODE is
    // unset the panel is closed rather than open: an unconfigured server refuses, it does not default.
    if (pathname === "/api/reports/status") {
      if (req.method !== "GET") {
        writeJson(res, 405, { ok: false, error: "method_not_allowed" });
        return;
      }
      writeJson(res, 200, { ok: true, configured: reportsConfigured() });
      return;
    }

    if (pathname === "/api/reports/login") {
      if (req.method !== "POST") {
        writeJson(res, 405, { ok: false, error: "method_not_allowed" });
        return;
      }
      if (!checkReportsLoginRateLimit(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      // The reports panel opens with the admin passcode unless REPORTS_PASSCODE overrides it, so
      // this door checks the same secret and has to answer to the same global counter. Its own
      // 20-in-five-minutes keys on an address like the other one, and without this line a caller
      // who rotates that address could guess the admin passcode here for ever and then walk in
      // through /api/admin/login with the answer.
      const gate = await adminAuthGate();
      if (!gate.allowed) {
        writeJson(res, 429, { ok: false, error: "locked_out", retryAfterSec: gate.retryAfterSec });
        return;
      }
      if (!reportsConfigured()) {
        writeJson(res, 503, { ok: false, error: "reports_not_configured" });
        return;
      }
      const body = await readJsonBody(req);
      if (!verifyReportsPasscode(typeof body.passcode === "string" ? body.passcode : "")) {
        await noteAdminAuthFailure();
        writeJson(res, 401, { ok: false, error: "invalid_passcode" });
        return;
      }
      writeJson(res, 200, { ok: true, token: signReportsToken() });
      return;
    }

    if (pathname === "/api/reports/list") {
      if (!requireReports(req)) {
        writeJson(res, 401, { ok: false, error: "unauthorized" });
        return;
      }
      if (req.method !== "GET") {
        writeJson(res, 405, { ok: false, error: "method_not_allowed" });
        return;
      }
      const wanted = String(parsedUrl.searchParams.get("status") || "open");
      const status = wanted === "all" || wanted === "handled" ? wanted : "open";
      const limit = Number(parsedUrl.searchParams.get("limit") || 50);
      const offset = Number(parsedUrl.searchParams.get("offset") || 0);
      const rows = await store.listReports({ status, limit, offset });
      const reports = [];
      for (const row of rows) reports.push(await reportForPanel(row));
      writeJson(res, 200, { ok: true, status, reports, counts: await store.countReports() });
      return;
    }

    const reportActionMatch = pathname.match(/^\/api\/reports\/([0-9]+)\/action$/);
    if (reportActionMatch) {
      if (!requireReports(req)) {
        writeJson(res, 401, { ok: false, error: "unauthorized" });
        return;
      }
      if (req.method !== "POST") {
        writeJson(res, 405, { ok: false, error: "method_not_allowed" });
        return;
      }
      const report = await store.getReport(reportActionMatch[1]);
      if (!report) {
        writeJson(res, 404, { ok: false, error: "not_found" });
        return;
      }
      const body = await readJsonBody(req);
      const action = String(body.action || "");
      if (action === "dismiss") {
        const updated = await store.setReportAction(report.id, {
          status: "handled",
          action: "dismiss",
          actionTarget: "",
          actionUntil: 0,
          actionPermanent: false,
          actionAt: Date.now(),
          actionBy: "panel"
        });
        writeJson(res, 200, { ok: true, report: await reportForPanel(updated || report) });
        return;
      }
      if (action !== "ban") {
        writeJson(res, 400, { ok: false, error: "bad_action" });
        return;
      }
      // The same ladder on both sides: a false report is punished on the reporter with the same
      // durations as the reported player, and the report records which of the two it was.
      const target = body.target === "reporter" ? "reporter" : "reported";
      const targetId = target === "reporter" ? report.reporterId : report.reportedId;
      const player = await store.getPlayerById(targetId);
      if (!player) {
        writeJson(res, 404, { ok: false, error: "player_not_found" });
        return;
      }
      const duration = parseBanDuration(body);
      if (!duration) {
        writeJson(res, 400, { ok: false, error: "bad_duration" });
        return;
      }
      const reason = String(body.reason || "").slice(0, 200);
      const banned = await store.setBan(targetId, {
        bannedUntil: duration.until,
        banPermanent: duration.permanent,
        banReason: reason,
        bannedAt: Date.now()
      });
      const updated = await store.setReportAction(report.id, {
        status: "handled",
        action: "ban",
        actionTarget: target,
        actionUntil: duration.until,
        actionPermanent: duration.permanent,
        actionAt: Date.now(),
        actionBy: "panel"
      });
      // Tell the banned player's open sockets now instead of at his next frame, so the refusal is
      // immediate and the same one every other route will give him.
      pushToPlayer(targetId, {
        type: "banned",
        banUntil: duration.until,
        banPermanent: duration.permanent,
        reason
      });
      writeJson(res, 200, {
        ok: true,
        report: await reportForPanel(updated || report),
        ban: banStateOf(banned || player),
        playerId: targetId,
        name: player.displayName
      });
      return;
    }

    const playerBanMatch = pathname.match(/^\/api\/reports\/players\/([0-9A-Za-z_-]{3,20})\/ban$/);
    if (playerBanMatch) {
      if (!requireReports(req)) {
        writeJson(res, 401, { ok: false, error: "unauthorized" });
        return;
      }
      const target = await store.getPlayerById(playerBanMatch[1]);
      if (!target) {
        writeJson(res, 404, { ok: false, error: "not_found" });
        return;
      }
      if (req.method === "GET") {
        writeJson(res, 200, { ok: true, playerId: target.playerId, name: target.displayName, ban: banStateOf(target) });
        return;
      }
      if (req.method !== "POST") {
        writeJson(res, 405, { ok: false, error: "method_not_allowed" });
        return;
      }
      const body = await readJsonBody(req);
      // Lifting a ban has to be as easy as placing one, or a permanent ban is a life sentence by
      // accident.
      if (body.clear === true) {
        const cleared = await store.setBan(target.playerId, { bannedUntil: 0, banPermanent: false, banReason: "", bannedAt: 0 });
        writeJson(res, 200, { ok: true, playerId: target.playerId, name: target.displayName, ban: banStateOf(cleared || target) });
        return;
      }
      const duration = parseBanDuration(body);
      if (!duration) {
        writeJson(res, 400, { ok: false, error: "bad_duration" });
        return;
      }
      const banned = await store.setBan(target.playerId, {
        bannedUntil: duration.until,
        banPermanent: duration.permanent,
        banReason: String(body.reason || "").slice(0, 200),
        bannedAt: Date.now()
      });
      pushToPlayer(target.playerId, {
        type: "banned",
        banUntil: duration.until,
        banPermanent: duration.permanent,
        reason: String(body.reason || "").slice(0, 200)
      });
      writeJson(res, 200, { ok: true, playerId: target.playerId, name: target.displayName, ban: banStateOf(banned || target) });
      return;
    }

    if (req.method === "POST" && pathname === "/api/deck-codes/publish") {
      if (!checkRateLimit(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      const body = await readJsonBody(req);
      const code = normalizeDeckCode(body.code);
      if (!code) {
        writeJson(res, 400, { ok: false, error: "invalid_code" });
        return;
      }
      const deck = sanitizeDeckPayload(body.deck);
      if (!deck) {
        writeJson(res, 400, { ok: false, error: "invalid_deck" });
        return;
      }
      const saved = await store.publishDeckCode({
        code,
        name: typeof body.name === "string" ? body.name : "",
        deck
      });
      if (!saved) {
        // The code is the primary key: a second deck can never take the same code.
        writeJson(res, 409, { ok: false, error: "code_taken" });
        return;
      }
      writeJson(res, 200, { ok: true, code: saved.code, name: saved.name, createdAt: saved.createdAt });
      return;
    }

    if (req.method === "GET" && pathname === "/api/deck-codes/get") {
      const code = normalizeDeckCode(parsedUrl.searchParams.get("code") || "");
      if (!code) {
        writeJson(res, 404, { ok: false, error: "code_not_found" });
        return;
      }
      const entry = await store.getDeckCode(code);
      if (!entry) {
        writeJson(res, 404, { ok: false, error: "code_not_found" });
        return;
      }
      writeJson(res, 200, { ok: true, code: entry.code, name: entry.name, deck: entry.deck });
      return;
    }

    // --- Authenticated routes below ---
    const me = await authenticateRequest(req);
    if (!me) {
      writeJson(res, 401, { ok: false, error: "unauthorized" });
      return;
    }

    if (req.method === "GET" && pathname === "/api/me") {
      const reqs = await store.listFriendRequests(me.playerId);
      const friends = await store.getFriendIds(me.playerId);
      writeJson(res, 200, {
        ok: true,
        player: publicPlayerSummary(me, true, "self"),
        friendCount: friends.length,
        incomingRequestCount: reqs.incoming.length
      });
      return;
    }

    if (req.method === "PATCH" && pathname === "/api/me/profile") {
      const body = await readJsonBody(req);
      const displayName = sanitizeDisplayName(body.displayName);
      if (displayName.length < 2) {
        writeJson(res, 400, { ok: false, error: "invalid_display_name" });
        return;
      }
      const updated = await store.updateDisplayName(me.playerId, displayName);
      writeJson(res, 200, { ok: true, player: publicPlayerSummary(updated, true, "self") });
      return;
    }

    // The copy switch is a property of the account, not of one device: the relay has to hold it or
    // it cannot refuse anything, and the other player's copy button has to read it from here.
    if (req.method === "PATCH" && pathname === "/api/me/privacy") {
      const body = await readJsonBody(req);
      if (typeof body.allowCopy !== "boolean") {
        writeJson(res, 400, { ok: false, error: "invalid_allow_copy" });
        return;
      }
      const updated = await store.setAllowCopy(me.playerId, body.allowCopy);
      if (!updated) {
        writeJson(res, 404, { ok: false, error: "player_not_found" });
        return;
      }
      writeJson(res, 200, { ok: true, allowCopy: updated.allowCopy === true, player: publicPlayerSummary(updated, true, "self") });
      return;
    }

    if (req.method === "POST" && pathname === "/api/me/sync") {
      const body = await readJsonBody(req);
      let collection = sanitizeCollection(body.collection);
      // A sync never takes cards away from the account unless the client says it replaces the list
      // (clients from this build on send replace:true after merging the account's cards first). An
      // older client, or a fresh install, can therefore not wipe the saved collection.
      if (body.replace !== true) collection = mergeCollectionsMax(me.collection, collection);
      // The one-time revert is the only path allowed to lower a collection, and it is the only path that
      // writes the ceiling. Every other write is checked AFTER the merge, because the merge keeps the
      // larger count per card: a check on the raw body would pass and the merge would then win.
      if (body.reverted === true) {
        const ceiling = collectionCeilingFromRevert(me.collection, collection, me.collectionCeiling);
        await store.setCollectionCeiling(me.playerId, ceiling, Date.now());
      } else {
        const exceeded = ceilingExceeded(me.collectionCeiling, collection);
        if (exceeded.length > 0) {
          writeJson(res, 409, { ok: false, error: "collection_ceiling_exceeded", cards: exceeded });
          return;
        }
      }
      // Merge against the account instead of replacing it. A body with no stats at all keeps the
      // account's (recomputed against the merged collection); a body with stats is merged by the
      // rules in mergeStats. Either way no lifetime counter can go down and a device that is behind
      // cannot rewrite the fields that can.
      const hasStats = body.stats !== undefined && body.stats !== null &&
        typeof body.stats === "object" && !Array.isArray(body.stats);
      const stats = hasStats
        ? mergeStats(me.stats, sanitizeStats(body.stats, collection), {
            behind: collectionLooksBehind(me.collection, body.collection),
            reverted: body.reverted === true,
            storedCollection: me.collection
          })
        : sanitizeStats(me.stats, collection);
      // Optional, new clients only: decks merge per deck by newest update; an old client sends none.
      const decks = body.decks !== undefined ? mergeDecks(me.decks, body.decks) : undefined;
      // Optional, new clients only: the unlock-all undo sends the flag down with the reverted list, so the
      // account stops reporting an unlock whose cards are gone. Absent means "leave it as it is".
      const allCardsUnlocked = typeof body.allCardsUnlocked === "boolean" ? body.allCardsUnlocked : undefined;
      // Stamped once by the client that ran the unlock-all undo, and kept: a device that pulled the
      // unlocked list reads it and follows the account instead of pushing the list back.
      const unlockRevertedAt = Number.isFinite(body.unlockRevertedAt) ? Number(body.unlockRevertedAt) : undefined;
      const updated = await store.syncPlayerData(me.playerId, collection, stats, decks, allCardsUnlocked, unlockRevertedAt);
      writeJson(res, 200, { ok: true, player: publicPlayerSummary(updated, true, "self") });
      return;
    }

    if (req.method === "GET" && pathname === "/api/players") {
      const q = (parsedUrl.searchParams.get("q") || "").trim().slice(0, 40);
      const onlineOnly = parsedUrl.searchParams.get("onlineOnly") === "1";
      const [players, friendIds, reqs] = await Promise.all([
        store.listPlayers(q, 80),
        store.getFriendIds(me.playerId),
        store.listFriendRequests(me.playerId)
      ]);
      const friendSet = new Set(friendIds);
      const incomingSet = new Set(reqs.incoming);
      const outgoingSet = new Set(reqs.outgoing);
      const mapped = [];
      for (const p of players) {
        const online = isOnline(p.playerId);
        if (onlineOnly && !online) continue;
        const status = await computeFriendStatus(me.playerId, p.playerId, friendSet, incomingSet, outgoingSet);
        mapped.push(publicPlayerSummary(p, false, status));
      }
      mapped.sort((a, b) => {
        if (a.online !== b.online) return a.online ? -1 : 1;
        return (b.lastSeenAt || 0) - (a.lastSeenAt || 0);
      });
      writeJson(res, 200, { ok: true, players: mapped });
      return;
    }

    // Ranked leaderboard (التصنيف): the top players by points, in the shape of their leaderboard
    // (points, tier, ranked wins/losses/draws, streaks, win rate). The caller's own row comes
    // back separately so it stays visible when they are outside the top.
    if (req.method === "GET" && pathname === "/api/ranked/leaderboard") {
      const asked = Number.parseInt(parsedUrl.searchParams.get("limit") || "100", 10);
      const limit = Number.isFinite(asked) ? Math.min(100, Math.max(1, asked)) : 100;
      // Two boards, scored apart: ?pool=sandbox is the card-test pool, anything else is ranked.
      const pool = ranked.poolOf(parsedUrl.searchParams.get("pool") || "");
      const all = await store.listRankedPlayers(RANKED_BOARD_SCAN, pool);
      const entries = all.map((p) => ranked.leaderboardEntry(p, isOnline(p.playerId), pool));
      // Equal points share a position ("1, 2, 2, 4"), the same rule as the client's list.
      let rank = 0;
      let prev = null;
      for (let i = 0; i < entries.length; i += 1) {
        if (entries[i].points !== prev) {
          rank = i + 1;
          prev = entries[i].points;
        }
        entries[i].rank = rank;
      }
      const own = entries.find((e) => e.playerId === me.playerId) || null;
      writeJson(res, 200, { ok: true, pool, entries: entries.slice(0, limit), total: entries.length, me: own });
      return;
    }

    const playerMatch = pathname.match(/^\/api\/players\/([0-9A-Za-z_-]{3,20})$/);
    if (req.method === "GET" && playerMatch) {
      const targetId = playerMatch[1];
      const target = await store.getPlayerById(targetId);
      if (!target) {
        writeJson(res, 404, { ok: false, error: "player_not_found" });
        return;
      }
      const [friendIds, reqs] = await Promise.all([
        store.getFriendIds(me.playerId),
        store.listFriendRequests(me.playerId)
      ]);
      const status = await computeFriendStatus(
        me.playerId,
        target.playerId,
        new Set(friendIds),
        new Set(reqs.incoming),
        new Set(reqs.outgoing)
      );
      writeJson(res, 200, { ok: true, player: publicPlayerSummary(target, true, status) });
      return;
    }

    if (req.method === "GET" && pathname === "/api/friends") {
      const [friendIds, reqs] = await Promise.all([
        store.getFriendIds(me.playerId),
        store.listFriendRequests(me.playerId)
      ]);
      const hydrate = async (ids, status) => {
        const out = [];
        for (const id of ids) {
          const p = await store.getPlayerById(id);
          if (p) out.push(publicPlayerSummary(p, false, status));
        }
        out.sort((a, b) => (a.online === b.online ? (b.lastSeenAt || 0) - (a.lastSeenAt || 0) : a.online ? -1 : 1));
        return out;
      };
      const [friends, incoming, outgoing] = await Promise.all([
        hydrate(friendIds, "friend"),
        hydrate(reqs.incoming, "incoming"),
        hydrate(reqs.outgoing, "outgoing")
      ]);
      writeJson(res, 200, { ok: true, friends, incoming, outgoing });
      return;
    }

    if (req.method === "POST" && pathname === "/api/friends/request") {
      const body = await readJsonBody(req);
      const targetId = String(body.targetId || "").trim();
      if (!targetId || targetId === me.playerId) {
        writeJson(res, 400, { ok: false, error: "invalid_target" });
        return;
      }
      const target = await store.getPlayerById(targetId);
      if (!target) {
        writeJson(res, 404, { ok: false, error: "player_not_found" });
        return;
      }
      if (await store.areFriends(me.playerId, targetId)) {
        writeJson(res, 200, { ok: true, status: "friend" });
        return;
      }
      const reverse = await store.getPendingRequest(targetId, me.playerId);
      if (reverse) {
        await store.addFriendship(me.playerId, targetId);
        pushToPlayer(targetId, {
          type: "friend_accepted",
          playerId: me.playerId,
          displayName: sanitizeDisplayName(me.displayName || "")
        });
        writeJson(res, 200, { ok: true, status: "friend" });
        return;
      }
      await store.createFriendRequest(me.playerId, targetId);
      pushToPlayer(targetId, {
        type: "friend_request",
        fromId: me.playerId,
        fromName: sanitizeDisplayName(me.displayName || "")
      });
      writeJson(res, 200, { ok: true, status: "outgoing" });
      return;
    }

    if (req.method === "POST" && pathname === "/api/friends/respond") {
      const body = await readJsonBody(req);
      const fromId = String(body.fromId || "").trim();
      const accept = Boolean(body.accept);
      if (!fromId) {
        writeJson(res, 400, { ok: false, error: "invalid_target" });
        return;
      }
      const pending = await store.getPendingRequest(fromId, me.playerId);
      if (!pending) {
        writeJson(res, 404, { ok: false, error: "request_not_found" });
        return;
      }
      if (accept) {
        await store.addFriendship(fromId, me.playerId);
        pushToPlayer(fromId, {
          type: "friend_accepted",
          playerId: me.playerId,
          displayName: sanitizeDisplayName(me.displayName || "")
        });
        writeJson(res, 200, { ok: true, status: "friend" });
      } else {
        await store.deleteFriendRequest(fromId, me.playerId);
        writeJson(res, 200, { ok: true, status: "rejected" });
      }
      return;
    }

    const deleteFriendMatch = pathname.match(/^\/api\/friends\/([0-9A-Za-z_-]{3,20})$/);
    if (req.method === "DELETE" && deleteFriendMatch) {
      const targetId = deleteFriendMatch[1];
      await store.removeFriendship(me.playerId, targetId);
      await store.deleteFriendRequest(me.playerId, targetId);
      await store.deleteFriendRequest(targetId, me.playerId);
      writeJson(res, 200, { ok: true });
      return;
    }

    if (req.method === "GET" && pathname === "/api/chat/global") {
      const messages = await store.getGlobalMessages(60);
      writeJson(res, 200, { ok: true, messages });
      return;
    }

    const dmMatch = pathname.match(/^\/api\/chat\/dm\/([0-9A-Za-z_-]{3,20})$/);
    if (req.method === "GET" && dmMatch) {
      const targetId = dmMatch[1];
      if (targetId === me.playerId || !(await store.areFriends(me.playerId, targetId))) {
        writeJson(res, 403, { ok: false, error: "not_friends" });
        return;
      }
      const messages = await store.getDirectMessages(me.playerId, targetId, 60);
      writeJson(res, 200, { ok: true, messages });
      return;
    }

    if (req.method === "POST" && pathname === "/api/gift-codes/redeem") {
      if (!checkRateLimit(req)) {
        writeJson(res, 429, { ok: false, error: "rate_limited" });
        return;
      }
      const body = await readJsonBody(req);
      const code = normalizeGiftCode(body.code);
      if (!code) {
        writeJson(res, 404, { ok: false, error: "code_not_found" });
        return;
      }
      const result = await store.redeemGiftCode(code, me.playerId);
      if (!result.ok) {
        const status = result.error === "code_not_found" ? 404 : 409;
        writeJson(res, status, { ok: false, error: result.error });
        return;
      }
      const gc = result.giftCode;
      // A card the server itself hands out must never be refused by a ceiling written before it arrived.
      if (gc && gc.rewardType !== "unlock_all") {
        const granted = Array.isArray(gc.cards) && gc.cards.length > 0
          ? gc.cards.map((c) => (c && typeof c === "object" ? (c.id ?? c.card ?? c.cardCode) : c))
          : (gc.cardCode !== undefined && gc.cardCode !== null && gc.cardCode !== "" ? [gc.cardCode] : []);
        const ids = granted.filter((v) => v !== undefined && v !== null && String(v) !== "");
        if (ids.length > 0) await store.widenCollectionCeiling(me.playerId, ids, gc.copies);
      }
      writeJson(res, 200, {
        ok: true,
        code: gc.code,
        rewardType: gc.rewardType || "card",
        cardCode: gc.cardCode,
        cardLabel: gc.cardLabel,
        copies: gc.copies,
        cards: Array.isArray(gc.cards) ? gc.cards : [],
        allCardsUnlocked: Boolean(me.allCardsUnlocked || gc.rewardType === "unlock_all"),
        usedCount: gc.usedCount,
        maxUses: gc.maxUses,
        remaining: gc.remaining
      });
      return;
    }

    writeJson(res, 404, { ok: false, error: "not_found" });
  } catch (err) {
    if (err && err.message === "BODY_TOO_LARGE") {
      writeJson(res, 413, { ok: false, error: "body_too_large" });
      return;
    }
    if (err && err.message === "INVALID_JSON") {
      writeJson(res, 400, { ok: false, error: "invalid_json" });
      return;
    }
    console.error("[poc-online-relay] HTTP error:", err);
    writeJson(res, 500, { ok: false, error: "internal_error" });
  }
}

const server = http.createServer((req, res) => {
  handleHttp(req, res);
});

// TCP_NODELAY on every accepted socket (plain HTTP and upgraded WebSocket alike):
// duel commands are tiny and latency-bound, so Nagle batching only adds delay.
server.on("connection", (socket) => {
  socket.setNoDelay(true);
});

const wss = new WebSocketServer({
  server,
  maxPayload: MAX_PACKET_BYTES,
  perMessageDeflate: false
});

wss.on("connection", (ws, req) => {
  ws._alive = true;
  ws._roomCode = null;
  ws._role = null;
  ws._presenceId = null;
  // The address, for the second axis of the watch throttle. One socket is free; an address is not.
  // The chain's first entry is the client: behind the proxy the socket address is the proxy's for
  // every player, which would put all of them in one bucket. remoteAddress is the fallback only.
  const fwd = req && req.headers ? req.headers["x-forwarded-for"] : "";
  ws._addr = String(fwd ? String(fwd).split(",")[0] : (req && req.socket && req.socket.remoteAddress) || "unknown").trim() || "unknown";

  ws.on("pong", () => {
    ws._alive = true;
  });

  ws.on("message", async (data, isBinary) => {
    ws._alive = true;

    // Binary frames are raw Joey duel packets forwarded verbatim between Host and Guest.
    if (isBinary) {
      const code = ws._roomCode;
      if (!code) return;
      const room = rooms.get(code);
      if (!room) return;

      // A spectator can never send. Not to the players and not to the other spectators: an observer
      // that could write is a player with no seat, and one frame of its own would end the duel it is
      // watching (an unknown packet type ends a session in duel_port_f.gd:2112). Dropped and counted.
      if (ws._role === "observer") return;
      if (!room.host || !room.guest) return;

      // The host's spectator snapshot goes to the observers and nowhere else. The guest is a player
      // client that would end its own duel on a type it does not know, so this frame must never
      // reach it, and the relay is the only place that can promise that.
      if (ws._role === "host" && (isPublicViewFrame(data) || isBeatFrame(data))) {
        if (!room.watchable || roomObserverCount(room) === 0) return;
        // Only a snapshot is worth keeping for a spectator who arrives later; a beat is about now.
        if (isPublicViewFrame(data)) {
          room.lastSnapshot = Buffer.from(data);
          room.snapshotAt = Date.now();
        }
        sendToObservers(room, data);
        return;
      }

      const target = ws._role === "host" ? room.guest : room.host;
      if (target && target.readyState === WebSocket.OPEN) {
        try {
          target.send(data, { binary: true });
        } catch {
          // Handled on socket close.
        }
      }
      return;
    }

    let msg;
    try {
      msg = JSON.parse(data.toString("utf8"));
    } catch {
      sendWsJson(ws, { type: "error", code: "bad_request", message: "Invalid JSON" });
      return;
    }
    if (!msg || typeof msg !== "object" || typeof msg.type !== "string") {
      sendWsJson(ws, { type: "error", code: "bad_request", message: "Missing message type" });
      return;
    }

    if (msg.type === "ping") {
      sendWsJson(ws, { type: "pong" });
      return;
    }

    // --- Online Presence, Matchmaking, Chat & Live Duel Invites ---
    if (msg.type === "presence") {
      const playerId = verifyToken(String(msg.token || ""));
      if (!playerId) {
        sendWsJson(ws, { type: "error", code: "unauthorized", message: "Invalid session token" });
        return;
      }
      const player = await store.getPlayerById(playerId);
      if (!player) {
        sendWsJson(ws, { type: "error", code: "unauthorized", message: "Unknown player" });
        return;
      }
      leavePresence(ws);
      ws._presenceId = playerId;
      ws._chatTimestamps = [];
      // The launch question's answer rides on the presence that opens the session. Only an explicit
      // boolean is stored: anything else (an older client, a garbled frame) leaves the player
      // challengeable rather than turning his light red on a guess.
      if (typeof msg.available === "boolean") {
        challengeAvailability.set(playerId, msg.available);
      } else {
        challengeAvailability.delete(playerId);
      }
      let set = onlineSockets.get(playerId);
      if (!set) {
        set = new Set();
        onlineSockets.set(playerId, set);
      }
      set.add(ws);
      await store.touchLastSeen(playerId);
      sendWsJson(ws, {
        type: "presence_ok",
        playerId,
        onlineCount: onlineSockets.size,
        allCardsUnlocked: Boolean(player.allCardsUnlocked),
        // The ban the relay holds for this account, so a client that just launched learns it here
        // instead of only when someone tries to challenge him.
        challengeBanUntil: challengeStateOf(player).banUntil,
        challengeDeclineCount: challengeStateOf(player).step,
        // A ban a person placed, so a client that just launched learns it here and can say so before
        // the player tries to talk or play.
        banned: isBanned(player),
        banUntil: banStateOf(player).until,
        banPermanent: banStateOf(player).permanent,
        banReason: banStateOf(player).reason
      });
      return;
    }

    // A live change of the answer, so the lamp and the challenge gate follow the settings switch
    // without the player having to reconnect.
    if (msg.type === "availability") {
      if (!ws._presenceId) {
        sendWsJson(ws, { type: "error", code: "unauthorized", message: "Sign in required" });
        return;
      }
      if (typeof msg.available === "boolean") {
        challengeAvailability.set(ws._presenceId, msg.available);
      }
      sendWsJson(ws, { type: "availability_ok", available: acceptsChallenges(ws._presenceId) });
      return;
    }

    if (msg.type === "matchmaking_join") {
      if (!ws._presenceId) {
        sendWsJson(ws, { type: "matchmaking_error", code: "unauthorized" });
        return;
      }
      const game = sanitizeDisplayName(msg.game || "joey").toLowerCase();
      if (!VALID_GAMES.has(game)) {
        sendWsJson(ws, { type: "matchmaking_error", code: "invalid_game" });
        return;
      }
      const me = await store.getPlayerById(ws._presenceId);
      if (!me) {
        sendWsJson(ws, { type: "matchmaking_error", code: "unauthorized" });
        return;
      }
      // A ban keeps him out of the queue too, not only out of the seat: queueing and being paired
      // with someone he cannot then play is a worse experience for the other player than a refusal.
      if (isBanned(me)) {
        const st = banStateOf(me);
        sendWsJson(ws, { type: "matchmaking_error", code: "banned", banUntil: st.until, banPermanent: st.permanent });
        return;
      }
      const poolCheck = resolveEffectivePool(me, msg.pool);
      if (!poolCheck.ok) {
        sendWsJson(ws, { type: "matchmaking_error", code: poolCheck.error, expectedPool: "sandbox" });
        return;
      }
      const pool = poolCheck.pool;
      const queueKey = `${pool}:${game}`;
      removeFromMatchmaking(ws);
      const queue = matchmakingQueues[queueKey];
      // Clean dead sockets or duplicate entries for this player.
      for (let i = queue.length - 1; i >= 0; i -= 1) {
        const item = queue[i];
        if (!item.ws || item.ws.readyState !== WebSocket.OPEN || item.playerId === me.playerId) {
          if (item.ws) item.ws._matchmakingGame = null;
          queue.splice(i, 1);
        }
      }
      const myPoints = ranked.normalizePoints(msg.points);
      if (queue.length > 0 && rooms.size < MAX_ROOMS) {
        // Ranked: the closest player by points who is inside the window (was: random pick).
        const pickIndex = ranked.pickRival(queue, myPoints, Date.now());
        if (pickIndex !== -1) {
          const rival = queue.splice(pickIndex, 1)[0];
          const mine = { ws, playerId: me.playerId, displayName: sanitizeDisplayName(me.displayName || "") };
          if (!createMatchRoom(queueKey, game, pool, rival, mine)) {
            queue.push(rival);
            sendWsJson(ws, { type: "matchmaking_error", code: "server_full" });
          }
          return;
        }
      }
      queue.push({ ws, playerId: me.playerId, displayName: sanitizeDisplayName(me.displayName || ""), points: myPoints, joinedAt: Date.now() });
      ws._matchmakingGame = queueKey;
      sendWsJson(ws, { type: "matchmaking_queued", game, pool, queueSize: queue.length });
      return;
    }

    if (msg.type === "matchmaking_leave") {
      removeFromMatchmaking(ws);
      sendWsJson(ws, { type: "matchmaking_left" });
      return;
    }

    if (msg.type === "chat_global_send") {
      if (!ws._presenceId) {
        sendWsJson(ws, { type: "chat_error", code: "unauthorized" });
        return;
      }
      // The ban is checked before anything else this frame needs: a banned player gets "banned", not
      // a rate limit or a friendship refusal that would read as a different problem.
      const chatSender = await store.getPlayerById(ws._presenceId);
      if (chatSender && isBanned(chatSender)) {
        const st = banStateOf(chatSender);
        sendWsJson(ws, { type: "chat_error", code: "banned", banUntil: st.until, banPermanent: st.permanent });
        return;
      }
      const text = sanitizeChatBody(msg.text || "");
      if (!text) return;
      const now = Date.now();
      const stamps = (ws._chatTimestamps || []).filter((t) => now - t < 10000);
      if (stamps.length >= 10) {
        ws._chatTimestamps = stamps;
        sendWsJson(ws, { type: "chat_error", code: "rate_limited" });
        return;
      }
      stamps.push(now);
      ws._chatTimestamps = stamps;
      const sender = await store.getPlayerById(ws._presenceId);
      if (!sender) return;
      const saved = await store.addGlobalMessage({
        senderId: sender.playerId,
        senderName: sender.displayName,
        body: text
      });
      broadcastPresence({ type: "chat_global", message: saved });
      return;
    }

    if (msg.type === "chat_dm_send") {
      if (!ws._presenceId) {
        sendWsJson(ws, { type: "chat_error", code: "unauthorized" });
        return;
      }
      // The ban is checked before anything else this frame needs: a banned player gets "banned", not
      // a rate limit or a friendship refusal that would read as a different problem.
      const chatSender = await store.getPlayerById(ws._presenceId);
      if (chatSender && isBanned(chatSender)) {
        const st = banStateOf(chatSender);
        sendWsJson(ws, { type: "chat_error", code: "banned", banUntil: st.until, banPermanent: st.permanent });
        return;
      }
      const toId = String(msg.toId || "").trim();
      const text = sanitizeChatBody(msg.text || "");
      if (!toId || !text || toId === ws._presenceId) return;
      if (!(await store.areFriends(ws._presenceId, toId))) {
        sendWsJson(ws, { type: "chat_error", code: "not_friends" });
        return;
      }
      const now = Date.now();
      const stamps = (ws._chatTimestamps || []).filter((t) => now - t < 10000);
      if (stamps.length >= 12) {
        ws._chatTimestamps = stamps;
        sendWsJson(ws, { type: "chat_error", code: "rate_limited" });
        return;
      }
      stamps.push(now);
      ws._chatTimestamps = stamps;
      const sender = await store.getPlayerById(ws._presenceId);
      if (!sender) return;
      const saved = await store.addDirectMessage({
        fromId: sender.playerId,
        toId,
        senderName: sender.displayName,
        body: text
      });
      pushToPlayer(sender.playerId, { type: "chat_dm", message: saved });
      pushToPlayer(toId, { type: "chat_dm", message: saved });
      return;
    }

    // --- Reports ---------------------------------------------------------------------------
    // A report is the reporter's own claim plus the copy his client kept. The relay does not trust
    // the copy: for a global or DM message it looks the stored row up and marks the report verified
    // only when the stored sender and body match. Duel chat never reaches the relay, so a duel report
    // is stored unverified and says why. The panel shows which is which before anyone bans on it.
    if (msg.type === "report_send") {
      if (!ws._presenceId) {
        sendWsJson(ws, { type: "report_error", code: "unauthorized" });
        return;
      }
      const reportedId = String(msg.reportedId || "").trim();
      const surface = String(msg.surface || "").trim();
      const messageId = Math.max(0, Math.floor(Number(msg.messageId) || 0));
      const body = sanitizeChatBody(msg.body || "");
      if (!reportedId || reportedId === ws._presenceId || !REPORT_SURFACES.has(surface) || body === "") {
        sendWsJson(ws, { type: "report_error", code: "bad_request" });
        return;
      }
      const now = Date.now();
      const stamps = (ws._reportTimestamps || []).filter((t) => now - t < REPORT_RATE_WINDOW_MS);
      if (stamps.length >= REPORT_RATE_MAX) {
        ws._reportTimestamps = stamps;
        sendWsJson(ws, { type: "report_error", code: "rate_limited" });
        return;
      }
      stamps.push(now);
      ws._reportTimestamps = stamps;
      const reporter = await store.getPlayerById(ws._presenceId);
      const reported = await store.getPlayerById(reportedId);
      if (!reporter || !reported) {
        sendWsJson(ws, { type: "report_error", code: "not_found" });
        return;
      }
      const check = await verifyReportedMessage({
        surface,
        messageId,
        reportedId: reported.playerId,
        reporterId: reporter.playerId,
        body
      });
      const saved = await store.addReport({
        reporterId: reporter.playerId,
        reporterName: reporter.displayName,
        reportedId: reported.playerId,
        reportedName: reported.displayName,
        surface,
        messageId,
        body,
        verified: check.verified,
        verifyReason: check.reason
      });
      sendWsJson(ws, { type: "report_ok", id: saved.id, reportedId: reported.playerId, verified: saved.verified });
      return;
    }

    if (msg.type === "invite_duel") {
      if (!ws._presenceId) {
        sendWsJson(ws, { type: "error", code: "unauthorized", message: "Sign in required" });
        return;
      }
      const targetId = String(msg.targetId || "").trim();
      const roomCode = normalizeCode(msg.roomCode);
      const game = sanitizeDisplayName(msg.game || "joey").toLowerCase() || "joey";
      if (!targetId || !roomCode || targetId === ws._presenceId) {
        sendWsJson(ws, { type: "invite_error", code: "bad_request" });
        return;
      }
      const sender = await store.getPlayerById(ws._presenceId);
      if (!sender) return;
      // A moderation ban from the report panel blocks the same two things and outlives the ladder.
      if (isBanned(sender)) {
        const st = banStateOf(sender);
        sendWsJson(ws, { type: "invite_error", code: "sender_banned", targetId, banUntil: st.until, banPermanent: st.permanent });
        return;
      }
      // A ban blocks sending as well as receiving. This is the half a reinstall cannot lift.
      if (challengeBanned(sender)) {
        sendWsJson(ws, { type: "invite_error", code: "sender_banned", targetId, banUntil: challengeStateOf(sender).banUntil });
        return;
      }
      const existingRoom = rooms.get(roomCode);
      const desiredPool = existingRoom ? existingRoom.pool : msg.pool;
      const poolCheck = resolveEffectivePool(sender, desiredPool);
      if (!poolCheck.ok) {
        sendWsJson(ws, { type: "invite_error", code: poolCheck.error, targetId });
        return;
      }
      const pool = poolCheck.pool;
      const target = await store.getPlayerById(targetId);
      if (target && target.allCardsUnlocked && pool === "competitive") {
        sendWsJson(ws, { type: "invite_error", code: "target_sandbox_only", targetId });
        return;
      }
      // A banned player is not delivered a challenge at all: the refusal happens here, so nobody can
      // send him one, and his own device is not the thing standing in the way.
      if (target && isBanned(target)) {
        const st = banStateOf(target);
        sendWsJson(ws, { type: "invite_error", code: "target_banned", targetId, banUntil: st.until, banPermanent: st.permanent });
        return;
      }
      if (target && challengeBanned(target)) {
        sendWsJson(ws, { type: "invite_error", code: "target_banned", targetId, banUntil: challengeStateOf(target).banUntil });
        return;
      }
      if (isInMatch(targetId)) {
        sendWsJson(ws, { type: "invite_error", code: "target_in_match", targetId });
        return;
      }
      // He is connected but he answered no: the challenge is refused here, at the relay, so nobody
      // can send him one. His own client also declines what slips through, but a refusal that only
      // happens on his device is a toast he has to dismiss, not a closed door.
      if (isOnline(targetId) && challengeAvailability.get(targetId) === false) {
        sendWsJson(ws, { type: "invite_error", code: "target_not_accepting", targetId });
        return;
      }
      const fromName = sanitizeDisplayName(msg.fromName) || sanitizeDisplayName(sender.displayName || "") || sender.username || "Duelist";
      const delivered = pushToPlayer(targetId, {
        type: "duel_invite",
        fromId: sender.playerId,
        fromName,
        roomCode,
        game,
        pool
      });
      if (delivered) noteDeliveredInvite(targetId, roomCode);
      sendWsJson(ws, { type: "invite_status", targetId, roomCode, pool, delivered });
      return;
    }

    // A decline the client's gate counted as the player's own. The client decides what counts (he was
    // shown the prompt, looking at it, idle in the lobby); the relay decides what it costs and keeps
    // the record. A plain invite_decline stays a courtesy note and never counts.
    if (msg.type === "challenge_decline") {
      if (!ws._presenceId) return;
      const decliner = await store.getPlayerById(ws._presenceId);
      if (!decliner) return;
      const roomCode = normalizeCode(msg.roomCode);
      if (!roomCode || !claimDeliveredInvite(decliner.playerId, roomCode)) {
        sendWsJson(ws, { type: "challenge_penalty", step: challengeStateOf(decliner).step, banUntil: challengeStateOf(decliner).banUntil, counted: false });
        return;
      }
      const out = await recordChallengeDecline(decliner);
      sendWsJson(ws, {
        type: "challenge_penalty",
        step: out.step,
        banSeconds: out.banSeconds,
        banUntil: out.banUntil,
        counted: true
      });
      return;
    }

    if (msg.type === "invite_decline") {
      if (!ws._presenceId) return;
      const fromId = String(msg.fromId || "").trim();
      const roomCode = normalizeCode(msg.roomCode);
      const decliner = await store.getPlayerById(ws._presenceId);
      if (fromId && decliner) {
        pushToPlayer(fromId, {
          type: "invite_declined",
          byId: decliner.playerId,
          byName: decliner.displayName,
          roomCode
        });
      }
      return;
    }

    // --- Duel Relay Room Hosting / Joining ---
    if (msg.type === "host") {
      if (ws._roomCode) leaveRoom(ws, "rehost");
      const game = sanitizeDisplayName(msg.game || "joey").toLowerCase() || "joey";
      const name = sanitizeDisplayName(msg.name || "Player") || "Player";
      const claimCode = normalizeCode(msg.claimCode || "");
      const hostPlayerId = ws._presenceId || verifyToken(String(msg.token || ""));
      const hostPlayer = hostPlayerId ? await store.getPlayerById(hostPlayerId) : null;
      // A banned player does not open a room, reserved or typed: this is the seat a reinstall cannot
      // hand back to him.
      if (hostPlayer && isBanned(hostPlayer)) {
        const st = banStateOf(hostPlayer);
        sendWsJson(ws, { type: "error", code: "banned", banUntil: st.until, banPermanent: st.permanent, message: "Banned" });
        return;
      }
      if (claimCode) {
        const reservedRoom = rooms.get(claimCode);
        if (!reservedRoom || !reservedRoom.reserved) {
          sendWsJson(ws, { type: "error", code: "not_found", message: "Room not found" });
          return;
        }
        // The room code is not the credential: this room was reserved for two accounts, and the
        // host seat belongs to one of them. A claimant with a valid token for any other account (or
        // with no verifiable token at all) is refused here, before it can take the seat.
        if (!hostPlayerId || hostPlayerId !== reservedRoom.hostId) {
          sendWsJson(ws, { type: "error", code: "not_your_room", message: "This room belongs to another match" });
          return;
        }
        if (reservedRoom.game !== game) {
          sendWsJson(ws, { type: "error", code: "game_mismatch", expectedGame: reservedRoom.game, message: "Game version mismatch" });
          return;
        }
        const reservedPool = reservedRoom.pool === "sandbox" ? "sandbox" : "competitive";
        if (reservedPool === "competitive" && hostPlayer && hostPlayer.allCardsUnlocked) {
          sendWsJson(ws, { type: "error", code: "unlocked_account_sandbox_only", expectedPool: "sandbox", message: "Unlocked accounts must play in Deck Testing server" });
          return;
        }
        if (reservedRoom.host && reservedRoom.host.readyState === WebSocket.OPEN) {
          sendWsJson(ws, { type: "error", code: "room_full", message: "Room already claimed" });
          return;
        }
        reservedRoom.host = ws;
        reservedRoom.hostName = name;
        reservedRoom.hostAllowsWatch = msg.allowWatch !== false;
        refreshWatchable(reservedRoom);
        ws._playerId = hostPlayerId || null;
        ws._roomCode = claimCode;
        ws._role = "host";
        sendWsJson(ws, { type: "hosted", code: claimCode, game, pool: reservedPool, watchKey: reservedRoom.watchKey });
        if (reservedRoom.guest && reservedRoom.guest.readyState === WebSocket.OPEN) {
          reservedRoom.pairedAt = Date.now();
          // opponentId rides beside opponent so a hosted duel can log who it was against: a room's
          // ready message used to carry the name only, and a match row is keyed on the id. Additive:
          // an older client ignores the field, and a missing id costs a row, never the room.
          sendWsJson(reservedRoom.host, { type: "ready", code: claimCode, role: "host", pool: reservedPool, watchKey: reservedRoom.watchKey, opponent: reservedRoom.guestName, opponentId: reservedRoom.guestId });
          sendWsJson(reservedRoom.guest, { type: "ready", code: claimCode, role: "guest", pool: reservedPool, watchKey: reservedRoom.watchKey, opponent: reservedRoom.hostName, opponentId: reservedRoom.hostId });
        }
        return;
      }
      const poolCheck = resolveEffectivePool(hostPlayer, msg.pool);
      if (!poolCheck.ok) {
        sendWsJson(ws, { type: "error", code: poolCheck.error, expectedPool: "sandbox", message: "Unlocked accounts must play in Deck Testing server" });
        return;
      }
      const pool = poolCheck.pool;
      if (rooms.size >= MAX_ROOMS) {
        sendWsJson(ws, { type: "error", code: "server_full", message: "Server is busy, try again" });
        return;
      }
      const code = generateRoomCode();
      if (!code) {
        sendWsJson(ws, { type: "error", code: "server_full", message: "Could not allocate room code" });
        return;
      }
      rooms.set(code, {
        code,
        game,
        pool,
        reserved: false,
        host: ws,
        hostName: name,
        // The seat's account, from the verified token. A room made from a typed code recorded no ids,
        // so its ready message had nothing to put in opponentId and the match row was dropped.
        hostId: hostPlayerId || null,
        guest: null,
        guestName: "",
        guestId: null,
        createdAt: Date.now(),
        pairedAt: 0,
        watchable: true,
        hostAllowsWatch: true,
        guestAllowsWatch: true,
        // The key the two friends share with whoever they want watching. A typed room code is not
        // a credential (watch_list used to hand live codes out), so the room carries its own.
        watchKey: generateWatchKey(),
        // Off unless the host asked for it when it made the room: nothing becomes discoverable by
        // accident, and a room that says nothing stays private.
        publicRoom: msg.public === true,
        observers: new Set(),
        lastSnapshot: null,
        snapshotAt: 0
      });
      ws._roomCode = code;
      ws._role = "host";
      ws._playerId = hostPlayerId || null;
      const newRoom = rooms.get(code);
      if (newRoom) {
        newRoom.hostAllowsWatch = msg.allowWatch !== false;
        refreshWatchable(newRoom);
      }
      sendWsJson(ws, { type: "hosted", code, game, pool, watchKey: rooms.get(code) ? rooms.get(code).watchKey : "" });
      return;
    }

    if (msg.type === "join") {
      if (ws._roomCode) leaveRoom(ws, "rejoin");
      const code = normalizeCode(msg.code);
      const game = sanitizeDisplayName(msg.game || "joey").toLowerCase() || "joey";
      const name = sanitizeDisplayName(msg.name || "Player") || "Player";
      if (!code) {
        sendWsJson(ws, { type: "error", code: "bad_request", message: "Room code required" });
        return;
      }
      const room = rooms.get(code);
      const hostReady = Boolean(room && room.host && room.host.readyState === WebSocket.OPEN);
      if (!room || (!room.reserved && !hostReady)) {
        if (room) {
          endWatching(room, "match_ended");
          rooms.delete(code);
        }
        sendWsJson(ws, { type: "error", code: "not_found", message: "Room not found" });
        return;
      }
      if (room.guest) {
        sendWsJson(ws, { type: "error", code: "room_full", message: "Room is full" });
        return;
      }
      if (room.game !== game) {
        sendWsJson(ws, { type: "error", code: "game_mismatch", expectedGame: room.game, message: "Game version mismatch" });
        return;
      }
      const roomPool = room.pool === "sandbox" ? "sandbox" : "competitive";
      const guestPlayerId = ws._presenceId || verifyToken(String(msg.token || ""));
      const guestPlayer = guestPlayerId ? await store.getPlayerById(guestPlayerId) : null;
      if (guestPlayer && isBanned(guestPlayer)) {
        const st = banStateOf(guestPlayer);
        sendWsJson(ws, { type: "error", code: "banned", banUntil: st.until, banPermanent: st.permanent, message: "Banned" });
        return;
      }
      // Same rule on the other seat, and only for a room matchmaking reserved: a typed room code
      // between friends stays open to whoever holds the code, which is what a private room is.
      if (room.reserved && (!guestPlayerId || guestPlayerId !== room.guestId)) {
        sendWsJson(ws, { type: "error", code: "not_your_room", message: "This room belongs to another match" });
        return;
      }
      if (roomPool === "competitive" && guestPlayer && guestPlayer.allCardsUnlocked) {
        sendWsJson(ws, { type: "error", code: "unlocked_account_sandbox_only", expectedPool: "sandbox", message: "Unlocked accounts must play in Deck Testing server" });
        return;
      }
      const requestedJoinPool = typeof msg.pool === "string" && msg.pool.trim() ? normalizePool(msg.pool) : "";
      if (requestedJoinPool && requestedJoinPool !== roomPool) {
        sendWsJson(ws, { type: "error", code: "pool_mismatch", expectedPool: roomPool, message: "Server mode mismatch" });
        return;
      }
      room.guest = ws;
      room.guestName = name;
      // Same on the other seat: keep the verified account id on a room built from a typed code.
      // A matchmaking-reserved room already carries it, and that value is the credential checked above.
      if (!room.reserved) room.guestId = guestPlayerId || null;
      // The guest's own switch counts too: being watched is about the guest's board as much as the
      // host's, so one player saying no is enough to close the room to spectators.
      room.guestAllowsWatch = msg.allowWatch !== false;
      refreshWatchable(room);
      ws._roomCode = code;
      ws._role = "guest";
      ws._playerId = guestPlayerId || null;

      if (room.host && room.host.readyState === WebSocket.OPEN) {
        room.pairedAt = Date.now();
        sendWsJson(room.host, { type: "ready", code, role: "host", pool: roomPool, watchKey: room.watchKey, opponent: room.guestName, opponentId: room.guestId });
        sendWsJson(room.guest, { type: "ready", code, role: "guest", pool: roomPool, watchKey: room.watchKey, opponent: room.hostName, opponentId: room.hostId });
      }
      return;
    }

    // --- Spectators ---
    if (msg.type === "watch") {
      if (ws._role === "host" || ws._role === "guest") {
        sendWsJson(ws, { type: "error", code: "bad_request", message: "A player cannot watch their own match" });
        return;
      }
      // INTERIM, THROTTLE ONLY. The attach gate is held until a client build sends keyAware, so a
      // caller that does not send it is served exactly as it was before the key existed. The rate
      // limit is the part that closes the enumeration and it breaks nobody.
      if (watchThrottled(ws, "watch")) {
        // The bytes a dead label already answers with, so a throttled caller cannot tell the limit
        // apart from a room that does not exist.
        sendWsJson(ws, { type: "error", code: "not_found", message: "Match not found" });
        return;
      }
      if (ws._roomCode) leaveRoom(ws, "rewatch");
      const code = normalizeCode(msg.code);
      const room = code ? rooms.get(code) : null;
      if (!room) {
        sendWsJson(ws, { type: "error", code: "not_found", message: "Match not found" });
        return;
      }
      if (!room.watchable) {
        sendWsJson(ws, { type: "error", code: "watch_disabled", message: "This match is not open to spectators" });
        return;
      }
      if (!room.observers) room.observers = new Set();
      if (room.observers.size >= MAX_OBSERVERS_PER_ROOM) {
        sendWsJson(ws, { type: "error", code: "watch_full", message: "Too many spectators on this match" });
        return;
      }
      room.observers.add(ws);
      ws._roomCode = code;
      ws._role = "observer";
      ws._watchName = sanitizeDisplayName(msg.name || "Spectator") || "Spectator";
      const live = roomIsLive(room);
      sendWsJson(ws, {
        type: "watching",
        code,
        game: room.game,
        host: room.hostName,
        guest: room.guestName,
        live,
        count: room.observers.size,
        // El visor necesita saber si este relevo manda latido: sin el, un silencio no se puede
        // distinguir de un emisor muerto y toda partida tranquila pareceria congelada.
        beat: true
      });
      // A spectator that arrives mid-match gets the board as it stands rather than an empty screen
      // until the next card moves.
      if (live && room.lastSnapshot) {
        try {
          ws.send(room.lastSnapshot, { binary: true });
        } catch {
          // Handled on socket close.
        }
      }
      notifyWatchCount(room);
      return;
    }

    if (msg.type === "unwatch") {
      if (ws._role === "observer") detachObserver(ws, "left");
      return;
    }

    if (msg.type === "watch_list") {
      // INTERIM, THROTTLE ONLY. The list answers every watchable live room again, exactly as it did
      // before the key existed, and the rate limit is the only new thing. The public-only rule is
      // held together with the attach gate, because no shipped client can mark a room public yet, so
      // turning it on alone would show every player an empty live tab.
      if (watchThrottled(ws, "watch_list")) {
        sendWsJson(ws, { type: "watch_list", matches: [] });
        return;
      }
      const matches = [];
      for (const room of rooms.values()) {
        if (!room.watchable || !roomIsLive(room)) continue;
        matches.push({
          code: room.code,
          game: room.game,
          pool: room.pool,
          host: room.hostName,
          guest: room.guestName,
          watchers: roomObserverCount(room),
          startedAt: room.pairedAt || room.createdAt
        });
      }
      matches.sort((a, b) => b.startedAt - a.startedAt);
      sendWsJson(ws, { type: "watch_list", matches: matches.slice(0, MAX_WATCH_LIST) });
      return;
    }

    if (msg.type === "set_watchable") {
      const code = ws._roomCode;
      const room = code ? rooms.get(code) : null;
      if (!room || ws._role !== "host") {
        sendWsJson(ws, { type: "error", code: "bad_request", message: "Only the host of a room can set watchable" });
        return;
      }
      // The settings switch and the in-match toggle are the same decision, so they write the same
      // field: one path, one enforcement point.
      room.hostAllowsWatch = Boolean(msg.watchable);
      refreshWatchable(room);
      sendWsJson(ws, { type: "watchable", watchable: room.watchable });
      return;
    }

    if (msg.type === "set_public") {
      const code = ws._roomCode;
      const room = code ? rooms.get(code) : null;
      if (!room || ws._role !== "host") {
        sendWsJson(ws, { type: "error", code: "bad_request", message: "Only the host of a room can open it to spectators" });
        return;
      }
      // One field, one enforcement point, the same shape as the watch switch: a room is public
      // because its owner said so, and off is what it is until then.
      room.publicRoom = msg.public === true;
      sendWsJson(ws, { type: "public", public: room.publicRoom });
      return;
    }

    sendWsJson(ws, { type: "error", code: "bad_request", message: "Unknown message type" });
  });

  ws.on("close", () => {
    leaveRoom(ws, "disconnected");
    leavePresence(ws);
  });

  ws.on("error", () => {
    leaveRoom(ws, "error");
    leavePresence(ws);
  });
});

const matchmakingSweepTimer = setInterval(sweepMatchmaking, ranked.MATCH_SWEEP_MS);
matchmakingSweepTimer.unref();

const heartbeatTimer = setInterval(() => {
  for (const ws of wss.clients) {
    if (!ws._alive) {
      leaveRoom(ws, "timeout");
      leavePresence(ws);
      ws.terminate();
      continue;
    }
    ws._alive = false;
    try {
      ws.ping();
    } catch {
      ws.terminate();
    }
  }
}, HEARTBEAT_MS);

const cleanupTimer = setInterval(() => {
  const now = Date.now();
  for (const [code, room] of rooms.entries()) {
    if ((!room.guest || !room.host) && now - room.createdAt > WAITING_ROOM_TTL_MS) {
      endWatching(room, "expired");
      rooms.delete(code);
      for (const peer of [room.host, room.guest]) {
        if (!peer) continue;
        sendWsJson(peer, { type: "error", code: "expired", message: "Room expired" });
        peer._roomCode = null;
        peer._role = null;
        try {
          peer.close(1000, "expired");
        } catch {
          // Ignore close errors.
        }
      }
    }
  }
  for (const [state, entry] of googleStates.entries()) {
    if (now - entry.createdAt > GOOGLE_STATE_TTL_MS || (entry.retrievedAt && now - entry.retrievedAt > 60 * 1000)) {
      googleStates.delete(state);
    }
  }
}, CLEANUP_INTERVAL_MS);

async function shutdown() {
  clearInterval(heartbeatTimer);
  clearInterval(cleanupTimer);
  for (const ws of wss.clients) {
    try {
      ws.close(1001, "server_shutdown");
    } catch {
      // Ignore close errors.
    }
  }
  server.close(async () => {
    if (store) await store.close();
    process.exit(0);
  });
}

process.on("SIGTERM", shutdown);
process.on("SIGINT", shutdown);

(async () => {
  store = await createStore();
  if (PROXY_SECRET.length === 0) {
    console.warn(
      "[poc-online-relay] RELAY_PROXY_SECRET is not set: rate-limit buckets use the socket address " +
        "only, so every player behind the Worker shares the Worker's address as one bucket. Set it in " +
        "the same deploy as the Worker change that sends " + PROXY_SECRET_HEADER + "."
    );
  }
  if (!sessionSecret) {
    sessionSecret = await store.getOrCreateMeta("session_secret", () => crypto.randomBytes(32).toString("hex"));
  }
  server.listen(PORT, "0.0.0.0", () => {
    console.log(`[poc-online-relay] listening on 0.0.0.0:${PORT} (storage=${store.kind}, google=${googleAuthEnabled()})`);
  });

  // Render free instances sleep after ~15 min without inbound traffic. A periodic
  // request to our own public health endpoint keeps the relay warm without moving
  // region or host. RENDER_EXTERNAL_URL is set automatically on Render; set
  // SELF_PING_URL to override (locally neither is set, so this stays off).
  const selfPingBase = (process.env.SELF_PING_URL || process.env.RENDER_EXTERNAL_URL || "").replace(/\/+$/, "");
  if (selfPingBase) {
    const KEEP_AWAKE_EVERY_MS = 10 * 60 * 1000;
    const keepAwakeTimer = setInterval(() => {
      fetch(`${selfPingBase}/health`).catch(() => {});
    }, KEEP_AWAKE_EVERY_MS);
    keepAwakeTimer.unref();
    console.log(`[poc-online-relay] keep-alive self ping every ${KEEP_AWAKE_EVERY_MS / 60000} min -> ${selfPingBase}/health`);
  }
})().catch((err) => {
  console.error("[poc-online-relay] failed to start:", err);
  process.exit(1);
});
