"use strict";

const crypto = require("node:crypto");
const fs = require("node:fs");
const path = require("node:path");
const { Pool } = require("pg");
const ranked = require("./ranked_match");

const DATA_DIR = process.env.STORE_DATA_DIR
  ? path.resolve(process.env.STORE_DATA_DIR)
  : path.resolve(__dirname, "data");
const STORE_PATH = path.join(DATA_DIR, "store.json");

function defaultStats() {
  return {
    wins: 0,
    losses: 0,
    draws: 0,
    total_cards: 0,
    unique_cards: 0,
    monsters: 0,
    spells: 0,
    traps: 0,
    last_game: "joey",
    points: ranked.DEFAULT_POINTS,
    points_sandbox: ranked.DEFAULT_POINTS,
    // Ranked records (التصنيف), one per board: wins/losses/draws and streaks of ranked duels only.
    ...ranked.sanitizeBoards({})
  };
}

function normalizePair(a, b) {
  return a < b ? [a, b] : [b, a];
}

function generateNumericId() {
  return String(crypto.randomInt(100000, 1000000));
}

class JsonStore {
  constructor() {
    this.kind = "json";
    this.state = {
      players: {},
      friendships: [],
      friendRequests: [],
      globalMessages: [],
      directMessages: [],
      giftCodes: {},
      giftRedemptions: [],
      deckCodes: {},
      reports: [],
      meta: {}
    };
  }

  async init() {
    fs.mkdirSync(DATA_DIR, { recursive: true });
    if (fs.existsSync(STORE_PATH)) {
      try {
        const parsed = JSON.parse(fs.readFileSync(STORE_PATH, "utf8"));
        if (parsed && typeof parsed === "object") {
          this.state.players = parsed.players && typeof parsed.players === "object" ? parsed.players : {};
          this.state.friendships = Array.isArray(parsed.friendships) ? parsed.friendships : [];
          this.state.friendRequests = Array.isArray(parsed.friendRequests) ? parsed.friendRequests : [];
          this.state.globalMessages = Array.isArray(parsed.globalMessages) ? parsed.globalMessages : [];
          this.state.directMessages = Array.isArray(parsed.directMessages) ? parsed.directMessages : [];
          this.state.giftCodes = parsed.giftCodes && typeof parsed.giftCodes === "object" ? parsed.giftCodes : {};
          this.state.giftRedemptions = Array.isArray(parsed.giftRedemptions) ? parsed.giftRedemptions : [];
          this.state.deckCodes = parsed.deckCodes && typeof parsed.deckCodes === "object" ? parsed.deckCodes : {};
          this.state.meta = parsed.meta && typeof parsed.meta === "object" ? parsed.meta : {};
          this.state.reports = Array.isArray(parsed.reports) ? parsed.reports : [];
        }
      } catch {
        // Start clean if local file was corrupt.
      }
    }
    // migration:allow_copy_closed_by_default - the local store's half of the one-time migration the
    // Postgres store runs below. It deliberately overwrites a stored true: the deck a peer copies is
    // new in this series and the switch did not exist before it, so no stored true can be a player's
    // choice. The key is what makes it run once, so a player who opens the switch afterwards keeps it.
    const migrationKey = "migration:allow_copy_closed_by_default";
    if (!this.state.meta[migrationKey]) {
      for (const p of Object.values(this.state.players)) {
        if (p && typeof p === "object") p.allowCopy = false;
      }
      this.state.meta[migrationKey] = "2026-12-10";
      this._persist();
    }
    // Reverse the closed-by-default migration once. This opens all existing closed settings,
    // including any a player chose after the earlier migration. Later changes are kept.
    const reopenKey = "migration:allow_copy_reopened_2026_12_10";
    if (!this.state.meta[reopenKey]) {
      for (const p of Object.values(this.state.players)) {
        if (p && typeof p === "object") p.allowCopy = true;
      }
      this.state.meta[reopenKey] = "2026-12-10";
      this._persist();
    }
  }

  async getMeta(key) {
    return typeof this.state.meta[key] === "string" && this.state.meta[key].length > 0
      ? this.state.meta[key]
      : null;
  }

  async setMetaIfUnset(key, value) {
    if (typeof this.state.meta[key] === "string" && this.state.meta[key].length > 0) {
      return false;
    }
    this.state.meta[key] = String(value);
    this._persist();
    return true;
  }

  async setMeta(key, value) {
    this.state.meta[key] = String(value);
    this._persist();
    return true;
  }

  async getOrCreateMeta(key, generator) {
    if (typeof this.state.meta[key] === "string" && this.state.meta[key].length > 0) {
      return this.state.meta[key];
    }
    const value = String(generator());
    this.state.meta[key] = value;
    this._persist();
    return value;
  }

  _persist() {
    fs.mkdirSync(DATA_DIR, { recursive: true });
    const tmp = STORE_PATH + ".tmp";
    fs.writeFileSync(tmp, JSON.stringify(this.state, null, 2), "utf8");
    fs.renameSync(tmp, STORE_PATH);
  }

  _allocatePlayerId() {
    for (let i = 0; i < 200; i += 1) {
      const id = generateNumericId();
      if (!this.state.players[id]) return id;
    }
    return String(Date.now()).slice(-8);
  }

  async createPlayer({ username = null, displayName, passwordHash = null, googleSub = null, email = null, avatarUrl = "", authProvider = "guest" }) {
    const now = Date.now();
    const playerId = this._allocatePlayerId();
    const player = {
      playerId,
      username: username ? username.toLowerCase() : null,
      displayName,
      passwordHash,
      googleSub,
      email,
      avatarUrl,
      authProvider,
      collection: {},
      stats: defaultStats(),
      allCardsUnlocked: false,
      // The ids the one-time revert took away, and when it ran. Empty and 0 until a revert happens.
      collectionCeiling: {},
      unlockRevertedAt: 0,
      // Copying another player's deck starts open. The owner closes it from the hub's settings tab;
      // a missing or unreadable value reads closed everywhere (see publicPlayerSummary in server.js).
      allowCopy: true,
      // The challenge ladder, and the ban it can end in. Server-side because a ban kept only on the
      // player's own device is lifted by reinstalling. All three start at zero, so a record written
      // before these columns existed reads as "never declined, not banned".
      challengeBanUntil: 0,
      challengeDeclineCount: 0,
      challengeLastDeclineAt: 0,
      // Moderation bans from the report panel. Deliberately separate from the challenge ladder above:
      // this one is decided by a person reading a report, not by a count of declines, and it covers
      // chat, invites and room entry too. bannedUntil 0 with banPermanent false means not banned.
      bannedUntil: 0,
      banPermanent: false,
      banReason: "",
      bannedAt: 0,
      createdAt: now,
      lastSeenAt: now
    };
    this.state.players[playerId] = player;
    this._persist();
    return { ...player };
  }

  async getPlayerById(playerId) {
    const p = this.state.players[playerId];
    return p ? { ...p } : null;
  }

  async getPlayerByUsername(username) {
    const lower = username.toLowerCase();
    for (const p of Object.values(this.state.players)) {
      if (p.username === lower) return { ...p };
    }
    return null;
  }

  async getPlayerByGoogleSub(googleSub) {
    for (const p of Object.values(this.state.players)) {
      if (p.googleSub === googleSub) return { ...p };
    }
    return null;
  }

  async upgradePlayerAccount(playerId, { username, passwordHash, displayName }) {
    const p = this.state.players[playerId];
    if (!p) return null;
    p.username = username.toLowerCase();
    p.passwordHash = passwordHash;
    if (displayName) p.displayName = displayName;
    p.authProvider = "account";
    p.lastSeenAt = Date.now();
    this._persist();
    return { ...p };
  }

  async linkPlayerGoogle(playerId, { googleSub, email, avatarUrl, displayName }) {
    const p = this.state.players[playerId];
    if (!p) return null;
    p.googleSub = googleSub;
    if (email) p.email = email;
    if (avatarUrl) p.avatarUrl = avatarUrl;
    if (displayName && p.authProvider === "guest") p.displayName = displayName;
    p.authProvider = "google";
    p.lastSeenAt = Date.now();
    this._persist();
    return { ...p };
  }

  async updateDisplayName(playerId, displayName) {
    const p = this.state.players[playerId];
    if (!p) return null;
    p.displayName = displayName;
    p.lastSeenAt = Date.now();
    this._persist();
    return { ...p };
  }

  async touchLastSeen(playerId) {
    const p = this.state.players[playerId];
    if (!p) return;
    p.lastSeenAt = Date.now();
    this._persist();
  }

  async syncPlayerData(playerId, collection, stats, decks, allCardsUnlocked, unlockRevertedAt) {
    const p = this.state.players[playerId];
    if (!p) return null;
    p.collection = collection;
    if (decks !== undefined) p.decks = decks;
    if (typeof allCardsUnlocked === "boolean") p.allCardsUnlocked = allCardsUnlocked;
    if (Number.isFinite(unlockRevertedAt) && unlockRevertedAt > 0) {
      p.unlockRevertedAt = Math.max(Number(p.unlockRevertedAt || 0), Math.floor(unlockRevertedAt));
    }
    p.stats = { ...defaultStats(), ...stats };
    p.lastSeenAt = Date.now();
    this._persist();
    return { ...p };
  }

  async setAllowCopy(playerId, allow) {
    const p = this.state.players[playerId];
    if (!p) return null;
    p.allowCopy = allow === true;
    this._persist();
    return { ...p };
  }

  // The challenge ladder's record: when the ban ends, how many declines are counted, and when the last
  // counted decline happened (the 24-hour reset reads that one). Written by the counted-decline frame
  // and by the admin endpoint, never by a plain invite_decline.
  async setChallengeState(playerId, { banUntil, declineCount, lastDeclineAt } = {}) {
    const p = this.state.players[playerId];
    if (!p) return null;
    if (banUntil !== undefined) p.challengeBanUntil = Math.max(0, Number(banUntil) || 0);
    if (declineCount !== undefined) p.challengeDeclineCount = Math.max(0, Math.floor(Number(declineCount) || 0));
    if (lastDeclineAt !== undefined) p.challengeLastDeclineAt = Math.max(0, Number(lastDeclineAt) || 0);
    this._persist();
    return { ...p };
  }

  // --- Reports (moderation) ---------------------------------------------------------------------
  // A report carries a COPY of what was said, not a pointer: chat rows are trimmed, and duel chat
  // never reaches the relay at all, so the panel has to be able to show the words later. `verified` is
  // the relay's own answer to "did I see this message": true only when the stored row for messageId
  // carries this sender and this body. A duel report is always false, because nothing was stored.
  async addReport({ reporterId, reporterName, reportedId, reportedName, surface, messageId, body, verified, verifyReason }) {
    let max = 0;
    for (const r of this.state.reports) max = Math.max(max, Number(r.id) || 0);
    const entry = {
      id: max + 1,
      reporterId,
      reporterName,
      reportedId,
      reportedName,
      surface,
      messageId: Number(messageId) || 0,
      body,
      verified: verified === true,
      verifyReason: String(verifyReason || ""),
      createdAt: Date.now(),
      status: "open",
      action: "",
      actionTarget: "",
      actionUntil: 0,
      actionPermanent: false,
      actionAt: 0,
      actionBy: ""
    };
    this.state.reports.push(entry);
    if (this.state.reports.length > 2000) {
      this.state.reports = this.state.reports.slice(-2000);
    }
    this._persist();
    return { ...entry };
  }

  async getReport(id) {
    const r = this.state.reports.find((x) => Number(x.id) === Number(id));
    return r ? { ...r } : null;
  }

  async listReports({ status = "open", limit = 50, offset = 0 } = {}) {
    const all = this.state.reports.slice().sort((a, b) => Number(b.createdAt) - Number(a.createdAt) || Number(b.id) - Number(a.id));
    const filtered = status === "all" ? all : all.filter((r) => r.status === status);
    const n = Math.max(1, Math.min(200, Number(limit) || 50));
    const o = Math.max(0, Number(offset) || 0);
    return filtered.slice(o, o + n).map((r) => ({ ...r }));
  }

  async countReports() {
    let open = 0;
    for (const r of this.state.reports) if (r.status === "open") open += 1;
    return { open, total: this.state.reports.length };
  }

  /** How many reports name this player, in any status. This is the "repeated" flag the panel shows. */
  async countReportsAgainst(reportedId) {
    let n = 0;
    for (const r of this.state.reports) if (r.reportedId === reportedId) n += 1;
    return n;
  }

  async setReportAction(id, patch = {}) {
    const r = this.state.reports.find((x) => Number(x.id) === Number(id));
    if (!r) return null;
    if (patch.status !== undefined) r.status = String(patch.status);
    if (patch.action !== undefined) r.action = String(patch.action);
    if (patch.actionTarget !== undefined) r.actionTarget = String(patch.actionTarget);
    if (patch.actionUntil !== undefined) r.actionUntil = Math.max(0, Number(patch.actionUntil) || 0);
    if (patch.actionPermanent !== undefined) r.actionPermanent = patch.actionPermanent === true;
    if (patch.actionAt !== undefined) r.actionAt = Math.max(0, Number(patch.actionAt) || 0);
    if (patch.actionBy !== undefined) r.actionBy = String(patch.actionBy);
    this._persist();
    return { ...r };
  }

  /** The ban a person placed, or a clear of it. Kept apart from the challenge ladder's fields. */
  async setBan(playerId, { bannedUntil, banPermanent, banReason, bannedAt } = {}) {
    const p = this.state.players[playerId];
    if (!p) return null;
    if (bannedUntil !== undefined) p.bannedUntil = Math.max(0, Number(bannedUntil) || 0);
    if (banPermanent !== undefined) p.banPermanent = banPermanent === true;
    if (banReason !== undefined) p.banReason = String(banReason || "");
    if (bannedAt !== undefined) p.bannedAt = Math.max(0, Number(bannedAt) || 0);
    this._persist();
    return { ...p };
  }

  // Lookups the intake uses to check a claimed message against what the relay actually stored.
  async getGlobalMessageById(id) {
    const n = Number(id) || 0;
    if (n <= 0) return null;
    const m = this.state.globalMessages.find((x) => Number(x.id) === n);
    return m ? { ...m } : null;
  }

  async getDirectMessageById(id) {
    const n = Number(id) || 0;
    if (n <= 0) return null;
    const m = this.state.directMessages.find((x) => Number(x.id) === n);
    return m ? { ...m } : null;
  }

  // The ids the one-time revert took away, and when it ran. Written only by the revert itself.
  async setCollectionCeiling(playerId, ceiling, revertedAt) {
    const p = this.state.players[playerId];
    if (!p) return null;
    p.collectionCeiling = ceiling && typeof ceiling === "object" ? ceiling : {};
    p.unlockRevertedAt = Number(revertedAt || 0);
    this._persist();
    return { ...p };
  }

  // A redemption raises the ceiling for the ids it granted, so a card the server itself handed out is
  // never refused by a ceiling written before it arrived.
  async widenCollectionCeiling(playerId, ids, copies) {
    const p = this.state.players[playerId];
    if (!p || !p.collectionCeiling || typeof p.collectionCeiling !== "object") return null;
    const add = Math.max(1, Number(copies || 1));
    let changed = false;
    for (const id of ids) {
      const key = String(id);
      if (!Object.prototype.hasOwnProperty.call(p.collectionCeiling, key)) continue;
      p.collectionCeiling[key] = Number(p.collectionCeiling[key] || 0) + add;
      changed = true;
    }
    if (changed) this._persist();
    return { ...p };
  }

  async listPlayers(query = "", limit = 60) {
    const q = query.trim().toLowerCase();
    const list = Object.values(this.state.players).filter((p) => {
      if (!q) return true;
      return (
        p.playerId.toLowerCase().includes(q) ||
        p.displayName.toLowerCase().includes(q) ||
        (p.username && p.username.includes(q))
      );
    });
    list.sort((a, b) => (b.lastSeenAt || 0) - (a.lastSeenAt || 0));
    return list.slice(0, limit).map((p) => ({ ...p }));
  }

  /** Players ordered for one board's leaderboard: most points first, ties by id so the order is
   *  the same on every read. */
  async listRankedPlayers(limit = 1000, pool = ranked.POOL_COMPETITIVE) {
    const points = (p) => ranked.poolPoints(p.stats, pool);
    const list = Object.values(this.state.players).slice();
    list.sort((a, b) => points(b) - points(a) || (a.playerId < b.playerId ? -1 : a.playerId > b.playerId ? 1 : 0));
    return list.slice(0, limit).map((p) => ({ ...p }));
  }

  async areFriends(a, b) {
    const [p1, p2] = normalizePair(a, b);
    return this.state.friendships.some((f) => f.playerA === p1 && f.playerB === p2);
  }

  async addFriendship(a, b) {
    const [p1, p2] = normalizePair(a, b);
    if (!this.state.friendships.some((f) => f.playerA === p1 && f.playerB === p2)) {
      this.state.friendships.push({ playerA: p1, playerB: p2, createdAt: Date.now() });
    }
    this.state.friendRequests = this.state.friendRequests.filter(
      (r) => !((r.fromId === a && r.toId === b) || (r.fromId === b && r.toId === a))
    );
    this._persist();
  }

  async removeFriendship(a, b) {
    const [p1, p2] = normalizePair(a, b);
    this.state.friendships = this.state.friendships.filter((f) => !(f.playerA === p1 && f.playerB === p2));
    this._persist();
  }

  async getFriendIds(playerId) {
    const ids = [];
    for (const f of this.state.friendships) {
      if (f.playerA === playerId) ids.push(f.playerB);
      else if (f.playerB === playerId) ids.push(f.playerA);
    }
    return ids;
  }

  async getPendingRequest(fromId, toId) {
    return this.state.friendRequests.find((r) => r.fromId === fromId && r.toId === toId) || null;
  }

  async createFriendRequest(fromId, toId) {
    if (!this.state.friendRequests.some((r) => r.fromId === fromId && r.toId === toId)) {
      this.state.friendRequests.push({ fromId, toId, createdAt: Date.now() });
      this._persist();
    }
  }

  async deleteFriendRequest(fromId, toId) {
    this.state.friendRequests = this.state.friendRequests.filter(
      (r) => !(r.fromId === fromId && r.toId === toId)
    );
    this._persist();
  }

  async listFriendRequests(playerId) {
    const incoming = this.state.friendRequests.filter((r) => r.toId === playerId).map((r) => r.fromId);
    const outgoing = this.state.friendRequests.filter((r) => r.fromId === playerId).map((r) => r.toId);
    return { incoming, outgoing };
  }

  async countPlayers() {
    return Object.keys(this.state.players).length;
  }

  async addGlobalMessage({ senderId, senderName, body }) {
    const entry = {
      id: Date.now() * 1000 + crypto.randomInt(0, 1000),
      senderId,
      senderName,
      body,
      createdAt: Date.now()
    };
    this.state.globalMessages.push(entry);
    if (this.state.globalMessages.length > 300) {
      this.state.globalMessages = this.state.globalMessages.slice(-300);
    }
    this._persist();
    return { ...entry };
  }

  async getGlobalMessages(limit = 60) {
    const n = Math.max(1, Math.min(100, Number(limit) || 60));
    return this.state.globalMessages.slice(-n).map((m) => ({ ...m }));
  }

  async addDirectMessage({ fromId, toId, senderName, body }) {
    const entry = {
      id: Date.now() * 1000 + crypto.randomInt(0, 1000),
      fromId,
      toId,
      senderName,
      body,
      createdAt: Date.now()
    };
    this.state.directMessages.push(entry);
    if (this.state.directMessages.length > 4000) {
      this.state.directMessages = this.state.directMessages.slice(-4000);
    }
    this._persist();
    return { ...entry };
  }

  async getDirectMessages(userA, userB, limit = 60) {
    const n = Math.max(1, Math.min(100, Number(limit) || 60));
    const list = this.state.directMessages.filter(
      (m) => (m.fromId === userA && m.toId === userB) || (m.fromId === userB && m.toId === userA)
    );
    return list.slice(-n).map((m) => ({ ...m }));
  }

  _formatGiftCode(gc) {
    if (!gc) return null;
    const maxUses = Math.max(1, Number(gc.maxUses || 1));
    const usedCount = Math.max(0, Number(gc.usedCount || 0));
    const expiresAt = gc.expiresAt ? Number(gc.expiresAt) : null;
    const cards = Array.isArray(gc.cards) ? gc.cards : [];
    const rewardType = gc.rewardType === "unlock_all"
      ? "unlock_all"
      : (gc.rewardType === "deck" && cards.length > 0 ? "deck" : "card");
    return {
      code: gc.code,
      rewardType,
      cardCode: gc.cardCode,
      cardLabel: gc.cardLabel || "",
      copies: Math.max(1, Math.min(3, Number(gc.copies || 1))),
      cards,
      maxUses,
      usedCount,
      remaining: Math.max(0, maxUses - usedCount),
      active: Boolean(gc.active),
      exhausted: usedCount >= maxUses,
      expired: Boolean(expiresAt && Date.now() > expiresAt),
      expiresAt,
      createdAt: Number(gc.createdAt || 0)
    };
  }

  async createGiftCode({ code, rewardType = "card", cardCode, cardLabel = "", copies = 1, cards = [], maxUses = 10, active = true, expiresAt = null }) {
    if (this.state.giftCodes[code]) return null;
    const normCards = Array.isArray(cards) ? cards : [];
    const normType = rewardType === "unlock_all"
      ? "unlock_all"
      : (rewardType === "deck" && normCards.length > 0 ? "deck" : "card");
    const entry = {
      code,
      rewardType: normType,
      cardCode,
      cardLabel,
      copies,
      cards: normCards,
      maxUses,
      usedCount: 0,
      active: Boolean(active),
      expiresAt: expiresAt ? Number(expiresAt) : null,
      createdAt: Date.now()
    };
    this.state.giftCodes[code] = entry;
    this._persist();
    return this._formatGiftCode(entry);
  }

  async getGiftCode(code) {
    return this._formatGiftCode(this.state.giftCodes[code]);
  }

  // Deck share codes: the code is the primary key, so it can never repeat.
  async publishDeckCode({ code, name = "", deck = {}, playerId = "" }) {
    if (this.state.deckCodes[code]) return null;
    const entry = {
      code,
      name: String(name || "").slice(0, 60),
      deck,
      playerId: String(playerId || ""),
      createdAt: Date.now()
    };
    this.state.deckCodes[code] = entry;
    this._persist();
    return entry;
  }

  async getDeckCode(code) {
    return this.state.deckCodes[code] || null;
  }

  async listGiftCodes() {
    const list = Object.values(this.state.giftCodes).map((g) => this._formatGiftCode(g));
    list.sort((a, b) => (b.createdAt || 0) - (a.createdAt || 0));
    return list;
  }

  async updateGiftCode(code, patch) {
    const gc = this.state.giftCodes[code];
    if (!gc) return null;
    if (typeof patch.active === "boolean") gc.active = patch.active;
    if (typeof patch.maxUses === "number" && Number.isInteger(patch.maxUses) && patch.maxUses >= 1) {
      gc.maxUses = patch.maxUses;
    }
    if (patch.rewardType === "card" || patch.rewardType === "deck" || patch.rewardType === "unlock_all") {
      gc.rewardType = patch.rewardType;
    }
    if (Array.isArray(patch.cards)) {
      gc.cards = patch.cards;
    }
    if (typeof patch.cardCode === "string" && patch.cardCode.length > 0) gc.cardCode = patch.cardCode;
    if (typeof patch.cardLabel === "string") gc.cardLabel = patch.cardLabel;
    if (typeof patch.copies === "number" && Number.isInteger(patch.copies) && patch.copies >= 1 && patch.copies <= 3) {
      gc.copies = patch.copies;
    }
    if (patch.expiresAt === null || typeof patch.expiresAt === "number") {
      gc.expiresAt = patch.expiresAt;
    }
    this._persist();
    return this._formatGiftCode(gc);
  }

  async deleteGiftCode(code) {
    if (!this.state.giftCodes[code]) return false;
    delete this.state.giftCodes[code];
    this.state.giftRedemptions = this.state.giftRedemptions.filter((r) => r.code !== code);
    this._persist();
    return true;
  }

  async listGiftCodeRedemptions(code, limit = 50) {
    const n = Math.max(1, Math.min(200, Number(limit) || 50));
    const list = this.state.giftRedemptions
      .filter((r) => r.code === code)
      .sort((a, b) => (b.redeemedAt || 0) - (a.redeemedAt || 0))
      .slice(0, n)
      .map((r) => {
        const p = this.state.players[r.playerId];
        return {
          playerId: r.playerId,
          displayName: p ? p.displayName : r.playerId,
          redeemedAt: Number(r.redeemedAt || 0)
        };
      });
    return list;
  }

  async redeemGiftCode(code, playerId) {
    const gc = this.state.giftCodes[code];
    if (!gc) return { ok: false, error: "code_not_found" };
    if (!gc.active) return { ok: false, error: "code_inactive" };
    if (gc.expiresAt && Date.now() > Number(gc.expiresAt)) {
      return { ok: false, error: "code_expired" };
    }
    const already = this.state.giftRedemptions.some((r) => r.code === code && r.playerId === playerId);
    if (already) return { ok: false, error: "already_redeemed" };
    if (Number(gc.usedCount || 0) >= Number(gc.maxUses || 1)) {
      return { ok: false, error: "code_exhausted" };
    }
    gc.usedCount = Number(gc.usedCount || 0) + 1;
    this.state.giftRedemptions.push({ code, playerId, redeemedAt: Date.now() });
    if (gc.rewardType === "unlock_all" && this.state.players[playerId]) {
      this.state.players[playerId].allCardsUnlocked = true;
    }
    this._persist();
    return { ok: true, giftCode: this._formatGiftCode(gc) };
  }

  async close() {}
}

function resolveInitialSsl(connectionString) {
  try {
    const parsed = new URL(connectionString);
    const sslMode = (parsed.searchParams.get("sslmode") || "").toLowerCase();
    if (sslMode === "disable") return false;
    if (sslMode === "require" || sslMode === "verify-ca" || sslMode === "verify-full") {
      return { rejectUnauthorized: false };
    }
    const host = (parsed.hostname || "").toLowerCase();
    // Localhost or Render Internal Postgres hostnames (e.g. dpg-xxxx-a, no dot) default to no SSL.
    if (!host || host === "localhost" || host === "127.0.0.1" || !host.includes(".")) {
      return false;
    }
    return { rejectUnauthorized: false };
  } catch {
    return connectionString.includes("localhost") || connectionString.includes("127.0.0.1")
      ? false
      : { rejectUnauthorized: false };
  }
}

class PostgresStore {
  constructor(connectionString) {
    this.kind = "postgres";
    this.connectionString = connectionString;
    this._ssl = resolveInitialSsl(connectionString);
    this.pool = new Pool({ connectionString, ssl: this._ssl, max: 10 });
  }

  async _ensureSchema() {
    await this.pool.query(`
      CREATE TABLE IF NOT EXISTS server_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS players (
        player_id TEXT PRIMARY KEY,
        username TEXT UNIQUE,
        display_name TEXT NOT NULL,
        password_hash TEXT,
        google_sub TEXT UNIQUE,
        email TEXT,
        avatar_url TEXT NOT NULL DEFAULT '',
        auth_provider TEXT NOT NULL DEFAULT 'guest',
        collection JSONB NOT NULL DEFAULT '{}'::jsonb,
        stats JSONB NOT NULL DEFAULT '{}'::jsonb,
        all_cards_unlocked BOOLEAN NOT NULL DEFAULT FALSE,
        -- The collection ceiling: cardId -> the count the account legitimately had at the moment of the
        -- one-time revert. It covers ONLY the ids the revert took away. A card that is not in this map is
        -- unrestricted, so packs and anything earned later save normally; widening it to the whole
        -- collection would freeze every player at the revert and refuse every new card.
        collection_ceiling JSONB NOT NULL DEFAULT '{}'::jsonb,
        -- When the account was reverted, so the client can tell it has already been done. 0 = never.
        unlock_reverted_at BIGINT NOT NULL DEFAULT 0,
        created_at BIGINT NOT NULL,
        last_seen_at BIGINT NOT NULL
      );
      ALTER TABLE players ADD COLUMN IF NOT EXISTS all_cards_unlocked BOOLEAN NOT NULL DEFAULT FALSE;
      ALTER TABLE players ADD COLUMN IF NOT EXISTS decks JSONB NOT NULL DEFAULT '{}'::jsonb;
      ALTER TABLE players ADD COLUMN IF NOT EXISTS allow_copy BOOLEAN NOT NULL DEFAULT TRUE;
      -- The challenge ladder. Additive and nullable-with-default on purpose: the server runs with or
      -- without this migration, and a row written before it reads as never declined and not banned.
      ALTER TABLE players ADD COLUMN IF NOT EXISTS challenge_ban_until BIGINT NOT NULL DEFAULT 0;
      ALTER TABLE players ADD COLUMN IF NOT EXISTS challenge_decline_count INTEGER NOT NULL DEFAULT 0;
      ALTER TABLE players ADD COLUMN IF NOT EXISTS challenge_last_decline_at BIGINT NOT NULL DEFAULT 0;
      ALTER TABLE players ADD COLUMN IF NOT EXISTS collection_ceiling JSONB NOT NULL DEFAULT '{}'::jsonb;
      ALTER TABLE players ADD COLUMN IF NOT EXISTS unlock_reverted_at BIGINT NOT NULL DEFAULT 0;
      -- Moderation bans from the report panel. Separate from the challenge ladder's columns: a person
      -- decides these from a report, and they cover chat, invites and room entry as well.
      ALTER TABLE players ADD COLUMN IF NOT EXISTS banned_until BIGINT NOT NULL DEFAULT 0;
      ALTER TABLE players ADD COLUMN IF NOT EXISTS ban_permanent BOOLEAN NOT NULL DEFAULT FALSE;
      ALTER TABLE players ADD COLUMN IF NOT EXISTS ban_reason TEXT NOT NULL DEFAULT '';
      ALTER TABLE players ADD COLUMN IF NOT EXISTS banned_at BIGINT NOT NULL DEFAULT 0;
      ALTER TABLE players ALTER COLUMN allow_copy SET DEFAULT TRUE;
      CREATE TABLE IF NOT EXISTS friendships (
        player_a TEXT NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
        player_b TEXT NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
        created_at BIGINT NOT NULL,
        PRIMARY KEY (player_a, player_b)
      );
      CREATE TABLE IF NOT EXISTS friend_requests (
        from_id TEXT NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
        to_id TEXT NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
        created_at BIGINT NOT NULL,
        PRIMARY KEY (from_id, to_id)
      );
      CREATE TABLE IF NOT EXISTS global_messages (
        id BIGSERIAL PRIMARY KEY,
        sender_id TEXT NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
        sender_name TEXT NOT NULL,
        body TEXT NOT NULL,
        created_at BIGINT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS direct_messages (
        id BIGSERIAL PRIMARY KEY,
        from_id TEXT NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
        to_id TEXT NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
        sender_name TEXT NOT NULL,
        body TEXT NOT NULL,
        created_at BIGINT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS gift_codes (
        code TEXT PRIMARY KEY,
        reward_type TEXT NOT NULL DEFAULT 'card',
        card_code TEXT NOT NULL,
        card_label TEXT NOT NULL DEFAULT '',
        copies INTEGER NOT NULL DEFAULT 1,
        cards_json JSONB NOT NULL DEFAULT '[]'::jsonb,
        max_uses INTEGER NOT NULL,
        used_count INTEGER NOT NULL DEFAULT 0,
        active BOOLEAN NOT NULL DEFAULT TRUE,
        expires_at BIGINT,
        created_at BIGINT NOT NULL
      );
      ALTER TABLE gift_codes ADD COLUMN IF NOT EXISTS reward_type TEXT NOT NULL DEFAULT 'card';
      ALTER TABLE gift_codes ADD COLUMN IF NOT EXISTS cards_json JSONB NOT NULL DEFAULT '[]'::jsonb;
      CREATE TABLE IF NOT EXISTS gift_code_redemptions (
        code TEXT NOT NULL REFERENCES gift_codes(code) ON DELETE CASCADE,
        player_id TEXT NOT NULL REFERENCES players(player_id) ON DELETE CASCADE,
        redeemed_at BIGINT NOT NULL,
        PRIMARY KEY (code, player_id)
      );
      CREATE INDEX IF NOT EXISTS idx_players_last_seen ON players (last_seen_at DESC);
      CREATE INDEX IF NOT EXISTS idx_friend_requests_to ON friend_requests (to_id);
      CREATE INDEX IF NOT EXISTS idx_global_messages_created ON global_messages (created_at DESC, id DESC);
      CREATE INDEX IF NOT EXISTS idx_dm_pair ON direct_messages (LEAST(from_id, to_id), GREATEST(from_id, to_id), created_at DESC, id DESC);
      CREATE INDEX IF NOT EXISTS idx_gift_codes_created ON gift_codes (created_at DESC);
      CREATE INDEX IF NOT EXISTS idx_gift_redemptions_code ON gift_code_redemptions (code, redeemed_at DESC);
      -- Reports. No foreign key on purpose: a report is evidence and has to outlive the account it
      -- names. The two names are the ones at report time, so the panel still reads after a rename.
      CREATE TABLE IF NOT EXISTS reports (
        id BIGSERIAL PRIMARY KEY,
        reporter_id TEXT NOT NULL,
        reporter_name TEXT NOT NULL,
        reported_id TEXT NOT NULL,
        reported_name TEXT NOT NULL,
        surface TEXT NOT NULL,
        message_id BIGINT NOT NULL DEFAULT 0,
        body TEXT NOT NULL,
        verified BOOLEAN NOT NULL DEFAULT FALSE,
        verify_reason TEXT NOT NULL DEFAULT '',
        created_at BIGINT NOT NULL,
        status TEXT NOT NULL DEFAULT 'open',
        action TEXT NOT NULL DEFAULT '',
        action_target TEXT NOT NULL DEFAULT '',
        action_until BIGINT NOT NULL DEFAULT 0,
        action_permanent BOOLEAN NOT NULL DEFAULT FALSE,
        action_at BIGINT NOT NULL DEFAULT 0,
        action_by TEXT NOT NULL DEFAULT ''
      );
      CREATE INDEX IF NOT EXISTS idx_reports_reported ON reports (reported_id, created_at DESC);
      CREATE INDEX IF NOT EXISTS idx_reports_status ON reports (status, created_at DESC);
      CREATE TABLE IF NOT EXISTS deck_codes (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL DEFAULT '',
        deck_json JSONB NOT NULL,
        player_id TEXT NOT NULL DEFAULT '',
        created_at BIGINT NOT NULL
      );
      CREATE INDEX IF NOT EXISTS idx_deck_codes_created ON deck_codes (created_at DESC);
    `);
  }

  async init() {
    try {
      await this._ensureSchema();
    } catch (err) {
      const msg = String(err && err.message ? err.message : "").toLowerCase();
      const sslMismatch =
        msg.includes("does not support ssl") ||
        msg.includes("ssl") ||
        msg.includes("no pg_hba.conf entry");
      if (!sslMismatch) throw err;
      await this.pool.end().catch(() => {});
      this._ssl = this._ssl ? false : { rejectUnauthorized: false };
      this.pool = new Pool({ connectionString: this.connectionString, ssl: this._ssl, max: 10 });
      await this._ensureSchema();
    }
    await this._migrate();
  }

  // Migrations that must run once per database. Each is a single statement, so a half-applied
  // migration cannot exist, and each is keyed in server_meta, so a second start is a no-op instead of
  // a reset that would overwrite a player's choice.
  async _migrate() {
    // migration:allow_copy_closed_by_default - 2026-12-10.
    // Copying another player's deck starts closed, so every account that already exists is set closed.
    // It deliberately overwrites a stored TRUE: the deck a peer copies is new in this series and the
    // switch did not exist before it, so no stored TRUE can represent a player's choice. The INSERT
    // names the run and the UPDATE only fires when that INSERT was the one that created the name.
    await this.pool.query(`
      WITH applied AS (
        INSERT INTO server_meta (key, value)
        VALUES ('migration:allow_copy_closed_by_default', '2026-12-10')
        ON CONFLICT (key) DO NOTHING
        RETURNING key
      )
      UPDATE players SET allow_copy = FALSE
      WHERE allow_copy = TRUE
        AND EXISTS (SELECT 1 FROM applied)
    `);
    // Reverse the closed-by-default migration once. This opens all existing closed settings,
    // including any a player chose after the earlier migration. Later changes are kept.
    await this.pool.query(`
      WITH applied AS (
        INSERT INTO server_meta (key, value)
        VALUES ('migration:allow_copy_reopened_2026_12_10', '2026-12-10')
        ON CONFLICT (key) DO NOTHING
        RETURNING key
      )
      UPDATE players SET allow_copy = TRUE
      WHERE allow_copy = FALSE
        AND EXISTS (SELECT 1 FROM applied)
    `);
  }

  async getMeta(key) {
    const res = await this.pool.query("SELECT value FROM server_meta WHERE key = $1", [key]);
    if (res.rowCount > 0 && res.rows[0].value) {
      return String(res.rows[0].value);
    }
    return null;
  }

  async setMetaIfUnset(key, value) {
    const res = await this.pool.query(
      "INSERT INTO server_meta (key, value) VALUES ($1, $2) ON CONFLICT (key) DO NOTHING RETURNING key",
      [key, String(value)]
    );
    return res.rowCount > 0;
  }

  async setMeta(key, value) {
    await this.pool.query(
      "INSERT INTO server_meta (key, value) VALUES ($1, $2) ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value",
      [key, String(value)]
    );
    return true;
  }

  async getOrCreateMeta(key, generator) {
    const existing = await this.pool.query("SELECT value FROM server_meta WHERE key = $1", [key]);
    if (existing.rowCount > 0 && existing.rows[0].value) {
      return String(existing.rows[0].value);
    }
    const generated = String(generator());
    await this.pool.query(
      "INSERT INTO server_meta (key, value) VALUES ($1, $2) ON CONFLICT (key) DO NOTHING",
      [key, generated]
    );
    const after = await this.pool.query("SELECT value FROM server_meta WHERE key = $1", [key]);
    return after.rowCount > 0 ? String(after.rows[0].value) : generated;
  }

  _rowToPlayer(row) {
    if (!row) return null;
    return {
      playerId: row.player_id,
      username: row.username,
      displayName: row.display_name,
      passwordHash: row.password_hash,
      googleSub: row.google_sub,
      email: row.email,
      avatarUrl: row.avatar_url || "",
      authProvider: row.auth_provider || "guest",
      collection: row.collection && typeof row.collection === "object" ? row.collection : {},
      stats: { ...defaultStats(), ...(row.stats && typeof row.stats === "object" ? row.stats : {}) },
      allCardsUnlocked: Boolean(row.all_cards_unlocked),
      collectionCeiling: row.collection_ceiling && typeof row.collection_ceiling === "object" ? row.collection_ceiling : {},
      unlockRevertedAt: Number(row.unlock_reverted_at || 0),
      allowCopy: row.allow_copy === true,
      challengeBanUntil: Number(row.challenge_ban_until || 0),
      challengeDeclineCount: Number(row.challenge_decline_count || 0),
      challengeLastDeclineAt: Number(row.challenge_last_decline_at || 0),
      bannedUntil: Number(row.banned_until || 0),
      banPermanent: row.ban_permanent === true,
      banReason: String(row.ban_reason || ""),
      bannedAt: Number(row.banned_at || 0),
      decks: row.decks && typeof row.decks === "object" ? row.decks : {},
      createdAt: Number(row.created_at || 0),
      lastSeenAt: Number(row.last_seen_at || 0)
    };
  }

  async _allocatePlayerId() {
    for (let i = 0; i < 64; i += 1) {
      const id = generateNumericId();
      const res = await this.pool.query("SELECT 1 FROM players WHERE player_id = $1", [id]);
      if (res.rowCount === 0) return id;
    }
    return String(Date.now()).slice(-8);
  }

  async createPlayer({ username = null, displayName, passwordHash = null, googleSub = null, email = null, avatarUrl = "", authProvider = "guest" }) {
    const now = Date.now();
    const playerId = await this._allocatePlayerId();
    const res = await this.pool.query(
      `INSERT INTO players (
         player_id, username, display_name, password_hash, google_sub, email,
         avatar_url, auth_provider, collection, stats, created_at, last_seen_at
       ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9::jsonb,$10::jsonb,$11,$12)
       RETURNING *`,
      [
        playerId,
        username ? username.toLowerCase() : null,
        displayName,
        passwordHash,
        googleSub,
        email,
        avatarUrl || "",
        authProvider,
        JSON.stringify({}),
        JSON.stringify(defaultStats()),
        now,
        now
      ]
    );
    return this._rowToPlayer(res.rows[0]);
  }

  async getPlayerById(playerId) {
    const res = await this.pool.query("SELECT * FROM players WHERE player_id = $1", [playerId]);
    return this._rowToPlayer(res.rows[0]);
  }

  async getPlayerByUsername(username) {
    const res = await this.pool.query("SELECT * FROM players WHERE username = $1", [username.toLowerCase()]);
    return this._rowToPlayer(res.rows[0]);
  }

  async getPlayerByGoogleSub(googleSub) {
    const res = await this.pool.query("SELECT * FROM players WHERE google_sub = $1", [googleSub]);
    return this._rowToPlayer(res.rows[0]);
  }

  async upgradePlayerAccount(playerId, { username, passwordHash, displayName }) {
    const res = await this.pool.query(
      `UPDATE players
       SET username = $2, password_hash = $3, display_name = COALESCE($4, display_name),
           auth_provider = 'account', last_seen_at = $5
       WHERE player_id = $1 RETURNING *`,
      [playerId, username.toLowerCase(), passwordHash, displayName || null, Date.now()]
    );
    return this._rowToPlayer(res.rows[0]);
  }

  async linkPlayerGoogle(playerId, { googleSub, email, avatarUrl, displayName }) {
    const res = await this.pool.query(
      `UPDATE players
       SET google_sub = $2,
           email = COALESCE($3, email),
           avatar_url = COALESCE($4, avatar_url),
           display_name = CASE WHEN auth_provider = 'guest' AND $5 IS NOT NULL THEN $5 ELSE display_name END,
           auth_provider = 'google',
           last_seen_at = $6
       WHERE player_id = $1 RETURNING *`,
      [playerId, googleSub, email || null, avatarUrl || null, displayName || null, Date.now()]
    );
    return this._rowToPlayer(res.rows[0]);
  }

  async updateDisplayName(playerId, displayName) {
    const res = await this.pool.query(
      "UPDATE players SET display_name = $2, last_seen_at = $3 WHERE player_id = $1 RETURNING *",
      [playerId, displayName, Date.now()]
    );
    return this._rowToPlayer(res.rows[0]);
  }

  async touchLastSeen(playerId) {
    await this.pool.query("UPDATE players SET last_seen_at = $2 WHERE player_id = $1", [playerId, Date.now()]);
  }

  async syncPlayerData(playerId, collection, stats, decks, allCardsUnlocked, unlockRevertedAt) {
    const mergedStats = { ...defaultStats(), ...stats };
    // The unlock flag is only touched when the client sends it: the unlock-all undo clears it together
    // with the collection it reverts, and an older client leaves it alone.
    const unlock = typeof allCardsUnlocked === "boolean" ? allCardsUnlocked : null;
    const revertedAt = Number.isFinite(unlockRevertedAt) && unlockRevertedAt > 0 ? Math.floor(unlockRevertedAt) : null;
    const res = decks === undefined
      ? await this.pool.query(
        "UPDATE players SET collection = $2::jsonb, stats = $3::jsonb, last_seen_at = $4, all_cards_unlocked = COALESCE($5, all_cards_unlocked), unlock_reverted_at = GREATEST(unlock_reverted_at, COALESCE($6, 0)) WHERE player_id = $1 RETURNING *",
        [playerId, JSON.stringify(collection), JSON.stringify(mergedStats), Date.now(), unlock, revertedAt]
      )
      : await this.pool.query(
        "UPDATE players SET collection = $2::jsonb, stats = $3::jsonb, decks = $5::jsonb, last_seen_at = $4, all_cards_unlocked = COALESCE($6, all_cards_unlocked), unlock_reverted_at = GREATEST(unlock_reverted_at, COALESCE($7, 0)) WHERE player_id = $1 RETURNING *",
        [playerId, JSON.stringify(collection), JSON.stringify(mergedStats), Date.now(), JSON.stringify(decks), unlock, revertedAt]
      );
    return this._rowToPlayer(res.rows[0]);
  }

  async setAllowCopy(playerId, allow) {
    const res = await this.pool.query(
      "UPDATE players SET allow_copy = $2 WHERE player_id = $1 RETURNING *",
      [playerId, allow === true]
    );
    return res.rowCount > 0 ? this._rowToPlayer(res.rows[0]) : null;
  }

  async setCollectionCeiling(playerId, ceiling, revertedAt) {
    const res = await this.pool.query(
      "UPDATE players SET collection_ceiling = $2::jsonb, unlock_reverted_at = $3 WHERE player_id = $1 RETURNING *",
      [playerId, JSON.stringify(ceiling && typeof ceiling === "object" ? ceiling : {}), Number(revertedAt || 0)]
    );
    return res.rowCount > 0 ? this._rowToPlayer(res.rows[0]) : null;
  }

  async setChallengeState(playerId, { banUntil, declineCount, lastDeclineAt } = {}) {
    const res = await this.pool.query(
      "UPDATE players SET challenge_ban_until = COALESCE($2, challenge_ban_until), challenge_decline_count = COALESCE($3, challenge_decline_count), challenge_last_decline_at = COALESCE($4, challenge_last_decline_at) WHERE player_id = $1 RETURNING *",
      [
        playerId,
        banUntil === undefined ? null : Math.max(0, Number(banUntil) || 0),
        declineCount === undefined ? null : Math.max(0, Math.floor(Number(declineCount) || 0)),
        lastDeclineAt === undefined ? null : Math.max(0, Number(lastDeclineAt) || 0)
      ]
    );
    return res.rowCount > 0 ? this._rowToPlayer(res.rows[0]) : null;
  }

  // --- Reports (moderation) ---------------------------------------------------------------------
  // Same contract as the JSON store's half: a copy of the message, the relay's own verified flag, and
  // a ban a person placed kept apart from the challenge ladder's columns.
  _rowToReport(row) {
    if (!row) return null;
    return {
      id: Number(row.id),
      reporterId: row.reporter_id,
      reporterName: row.reporter_name,
      reportedId: row.reported_id,
      reportedName: row.reported_name,
      surface: row.surface,
      messageId: Number(row.message_id || 0),
      body: row.body,
      verified: row.verified === true,
      verifyReason: row.verify_reason || "",
      createdAt: Number(row.created_at || 0),
      status: row.status,
      action: row.action || "",
      actionTarget: row.action_target || "",
      actionUntil: Number(row.action_until || 0),
      actionPermanent: row.action_permanent === true,
      actionAt: Number(row.action_at || 0),
      actionBy: row.action_by || ""
    };
  }

  async addReport({ reporterId, reporterName, reportedId, reportedName, surface, messageId, body, verified, verifyReason }) {
    const res = await this.pool.query(
      `INSERT INTO reports (
         reporter_id, reporter_name, reported_id, reported_name, surface,
         message_id, body, verified, verify_reason, created_at
       ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)
       RETURNING *`,
      [
        reporterId,
        reporterName,
        reportedId,
        reportedName,
        surface,
        Number(messageId) || 0,
        body,
        verified === true,
        String(verifyReason || ""),
        Date.now()
      ]
    );
    return this._rowToReport(res.rows[0]);
  }

  async getReport(id) {
    const res = await this.pool.query("SELECT * FROM reports WHERE id = $1", [Number(id) || 0]);
    return res.rowCount > 0 ? this._rowToReport(res.rows[0]) : null;
  }

  async listReports({ status = "open", limit = 50, offset = 0 } = {}) {
    const n = Math.max(1, Math.min(200, Number(limit) || 50));
    const o = Math.max(0, Number(offset) || 0);
    const res = status === "all"
      ? await this.pool.query("SELECT * FROM reports ORDER BY created_at DESC, id DESC LIMIT $1 OFFSET $2", [n, o])
      : await this.pool.query(
        "SELECT * FROM reports WHERE status = $1 ORDER BY created_at DESC, id DESC LIMIT $2 OFFSET $3",
        [String(status), n, o]
      );
    return res.rows.map((r) => this._rowToReport(r));
  }

  async countReports() {
    const res = await this.pool.query(
      "SELECT count(*) FILTER (WHERE status = 'open') AS open_count, count(*) AS total FROM reports"
    );
    return { open: Number(res.rows[0].open_count || 0), total: Number(res.rows[0].total || 0) };
  }

  async countReportsAgainst(reportedId) {
    const res = await this.pool.query("SELECT count(*) AS n FROM reports WHERE reported_id = $1", [reportedId]);
    return Number(res.rows[0].n || 0);
  }

  async setReportAction(id, patch = {}) {
    const res = await this.pool.query(
      `UPDATE reports SET
         status = COALESCE($2, status),
         action = COALESCE($3, action),
         action_target = COALESCE($4, action_target),
         action_until = COALESCE($5, action_until),
         action_permanent = COALESCE($6, action_permanent),
         action_at = COALESCE($7, action_at),
         action_by = COALESCE($8, action_by)
       WHERE id = $1
       RETURNING *`,
      [
        Number(id) || 0,
        patch.status === undefined ? null : String(patch.status),
        patch.action === undefined ? null : String(patch.action),
        patch.actionTarget === undefined ? null : String(patch.actionTarget),
        patch.actionUntil === undefined ? null : Math.max(0, Number(patch.actionUntil) || 0),
        patch.actionPermanent === undefined ? null : patch.actionPermanent === true,
        patch.actionAt === undefined ? null : Math.max(0, Number(patch.actionAt) || 0),
        patch.actionBy === undefined ? null : String(patch.actionBy)
      ]
    );
    return res.rowCount > 0 ? this._rowToReport(res.rows[0]) : null;
  }

  async setBan(playerId, { bannedUntil, banPermanent, banReason, bannedAt } = {}) {
    const res = await this.pool.query(
      `UPDATE players SET
         banned_until = COALESCE($2, banned_until),
         ban_permanent = COALESCE($3, ban_permanent),
         ban_reason = COALESCE($4, ban_reason),
         banned_at = COALESCE($5, banned_at)
       WHERE player_id = $1
       RETURNING *`,
      [
        playerId,
        bannedUntil === undefined ? null : Math.max(0, Number(bannedUntil) || 0),
        banPermanent === undefined ? null : banPermanent === true,
        banReason === undefined ? null : String(banReason || ""),
        bannedAt === undefined ? null : Math.max(0, Number(bannedAt) || 0)
      ]
    );
    return res.rowCount > 0 ? this._rowToPlayer(res.rows[0]) : null;
  }

  async getGlobalMessageById(id) {
    const n = Number(id) || 0;
    if (n <= 0) return null;
    const res = await this.pool.query(
      "SELECT id, sender_id, sender_name, body, created_at FROM global_messages WHERE id = $1",
      [n]
    );
    if (res.rowCount === 0) return null;
    const r = res.rows[0];
    return { id: Number(r.id), senderId: r.sender_id, senderName: r.sender_name, body: r.body, createdAt: Number(r.created_at) };
  }

  async getDirectMessageById(id) {
    const n = Number(id) || 0;
    if (n <= 0) return null;
    const res = await this.pool.query(
      "SELECT id, from_id, to_id, sender_name, body, created_at FROM direct_messages WHERE id = $1",
      [n]
    );
    if (res.rowCount === 0) return null;
    const r = res.rows[0];
    return { id: Number(r.id), fromId: r.from_id, toId: r.to_id, senderName: r.sender_name, body: r.body, createdAt: Number(r.created_at) };
  }

  async widenCollectionCeiling(playerId, ids, copies) {
    const player = await this.getPlayerById(playerId);
    if (!player || !player.collectionCeiling || typeof player.collectionCeiling !== "object") return player;
    const ceiling = { ...player.collectionCeiling };
    const add = Math.max(1, Number(copies || 1));
    let changed = false;
    for (const id of ids) {
      const key = String(id);
      if (!Object.prototype.hasOwnProperty.call(ceiling, key)) continue;
      ceiling[key] = Number(ceiling[key] || 0) + add;
      changed = true;
    }
    if (!changed) return player;
    return this.setCollectionCeiling(playerId, ceiling, player.unlockRevertedAt || 0);
  }

  async listPlayers(query = "", limit = 60) {
    const q = query.trim();
    if (!q) {
      const res = await this.pool.query("SELECT * FROM players ORDER BY last_seen_at DESC LIMIT $1", [limit]);
      return res.rows.map((r) => this._rowToPlayer(r));
    }
    const pattern = `%${q}%`;
    const res = await this.pool.query(
      `SELECT * FROM players
       WHERE player_id ILIKE $1 OR display_name ILIKE $1 OR COALESCE(username, '') ILIKE $1
       ORDER BY last_seen_at DESC LIMIT $2`,
      [pattern, limit]
    );
    return res.rows.map((r) => this._rowToPlayer(r));
  }

  /** Players ordered for one board's leaderboard: most points first, ties by id. */
  async listRankedPlayers(limit = 1000, pool = ranked.POOL_COMPETITIVE) {
    const key = ranked.POOL_KEYS[ranked.poolOf(pool)].points;
    const res = await this.pool.query(
      `SELECT * FROM players
       ORDER BY COALESCE((stats->>$2)::int, 0) DESC, player_id ASC
       LIMIT $1`,
      [limit, key]
    );
    return res.rows.map((r) => this._rowToPlayer(r));
  }

  async areFriends(a, b) {
    const [p1, p2] = normalizePair(a, b);
    const res = await this.pool.query(
      "SELECT 1 FROM friendships WHERE player_a = $1 AND player_b = $2",
      [p1, p2]
    );
    return res.rowCount > 0;
  }

  async addFriendship(a, b) {
    const [p1, p2] = normalizePair(a, b);
    await this.pool.query(
      "INSERT INTO friendships (player_a, player_b, created_at) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING",
      [p1, p2, Date.now()]
    );
    await this.pool.query(
      "DELETE FROM friend_requests WHERE (from_id = $1 AND to_id = $2) OR (from_id = $2 AND to_id = $1)",
      [a, b]
    );
  }

  async removeFriendship(a, b) {
    const [p1, p2] = normalizePair(a, b);
    await this.pool.query("DELETE FROM friendships WHERE player_a = $1 AND player_b = $2", [p1, p2]);
  }

  async getFriendIds(playerId) {
    const res = await this.pool.query(
      `SELECT CASE WHEN player_a = $1 THEN player_b ELSE player_a END AS fid
       FROM friendships WHERE player_a = $1 OR player_b = $1`,
      [playerId]
    );
    return res.rows.map((r) => r.fid);
  }

  async getPendingRequest(fromId, toId) {
    const res = await this.pool.query(
      "SELECT from_id, to_id, created_at FROM friend_requests WHERE from_id = $1 AND to_id = $2",
      [fromId, toId]
    );
    if (res.rowCount === 0) return null;
    return { fromId: res.rows[0].from_id, toId: res.rows[0].to_id, createdAt: Number(res.rows[0].created_at) };
  }

  async createFriendRequest(fromId, toId) {
    await this.pool.query(
      "INSERT INTO friend_requests (from_id, to_id, created_at) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING",
      [fromId, toId, Date.now()]
    );
  }

  async deleteFriendRequest(fromId, toId) {
    await this.pool.query("DELETE FROM friend_requests WHERE from_id = $1 AND to_id = $2", [fromId, toId]);
  }

  async listFriendRequests(playerId) {
    const inc = await this.pool.query("SELECT from_id FROM friend_requests WHERE to_id = $1 ORDER BY created_at DESC", [playerId]);
    const out = await this.pool.query("SELECT to_id FROM friend_requests WHERE from_id = $1 ORDER BY created_at DESC", [playerId]);
    return {
      incoming: inc.rows.map((r) => r.from_id),
      outgoing: out.rows.map((r) => r.to_id)
    };
  }

  async countPlayers() {
    const res = await this.pool.query("SELECT COUNT(*)::int AS c FROM players");
    return Number(res.rows[0].c || 0);
  }

  async addGlobalMessage({ senderId, senderName, body }) {
    const now = Date.now();
    const res = await this.pool.query(
      `INSERT INTO global_messages (sender_id, sender_name, body, created_at)
       VALUES ($1, $2, $3, $4)
       RETURNING id, sender_id, sender_name, body, created_at`,
      [senderId, senderName, body, now]
    );
    const r = res.rows[0];
    return {
      id: Number(r.id),
      senderId: r.sender_id,
      senderName: r.sender_name,
      body: r.body,
      createdAt: Number(r.created_at)
    };
  }

  async getGlobalMessages(limit = 60) {
    const n = Math.max(1, Math.min(100, Number(limit) || 60));
    const res = await this.pool.query(
      `SELECT id, sender_id, sender_name, body, created_at
       FROM global_messages
       ORDER BY created_at DESC, id DESC
       LIMIT $1`,
      [n]
    );
    return res.rows.reverse().map((r) => ({
      id: Number(r.id),
      senderId: r.sender_id,
      senderName: r.sender_name,
      body: r.body,
      createdAt: Number(r.created_at)
    }));
  }

  async addDirectMessage({ fromId, toId, senderName, body }) {
    const now = Date.now();
    const res = await this.pool.query(
      `INSERT INTO direct_messages (from_id, to_id, sender_name, body, created_at)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, from_id, to_id, sender_name, body, created_at`,
      [fromId, toId, senderName, body, now]
    );
    const r = res.rows[0];
    return {
      id: Number(r.id),
      fromId: r.from_id,
      toId: r.to_id,
      senderName: r.sender_name,
      body: r.body,
      createdAt: Number(r.created_at)
    };
  }

  async getDirectMessages(userA, userB, limit = 60) {
    const n = Math.max(1, Math.min(100, Number(limit) || 60));
    const res = await this.pool.query(
      `SELECT id, from_id, to_id, sender_name, body, created_at
       FROM direct_messages
       WHERE (from_id = $1 AND to_id = $2) OR (from_id = $2 AND to_id = $1)
       ORDER BY created_at DESC, id DESC
       LIMIT $3`,
      [userA, userB, n]
    );
    return res.rows.reverse().map((r) => ({
      id: Number(r.id),
      fromId: r.from_id,
      toId: r.to_id,
      senderName: r.sender_name,
      body: r.body,
      createdAt: Number(r.created_at)
    }));
  }

  _rowToGiftCode(row) {
    if (!row) return null;
    const maxUses = Math.max(1, Number(row.max_uses || 1));
    const usedCount = Math.max(0, Number(row.used_count || 0));
    const expiresAt = row.expires_at != null ? Number(row.expires_at) : null;
    const cards = Array.isArray(row.cards_json) ? row.cards_json : [];
    const rewardType = row.reward_type === "unlock_all"
      ? "unlock_all"
      : (row.reward_type === "deck" && cards.length > 0 ? "deck" : "card");
    return {
      code: row.code,
      rewardType,
      cardCode: row.card_code,
      cardLabel: row.card_label || "",
      copies: Math.max(1, Math.min(3, Number(row.copies || 1))),
      cards,
      maxUses,
      usedCount,
      remaining: Math.max(0, maxUses - usedCount),
      active: Boolean(row.active),
      exhausted: usedCount >= maxUses,
      expired: Boolean(expiresAt && Date.now() > expiresAt),
      expiresAt,
      createdAt: Number(row.created_at || 0)
    };
  }

  async createGiftCode({ code, rewardType = "card", cardCode, cardLabel = "", copies = 1, cards = [], maxUses = 10, active = true, expiresAt = null }) {
    const normCards = Array.isArray(cards) ? cards : [];
    const normType = rewardType === "unlock_all"
      ? "unlock_all"
      : (rewardType === "deck" && normCards.length > 0 ? "deck" : "card");
    const res = await this.pool.query(
      `INSERT INTO gift_codes (code, reward_type, card_code, card_label, copies, cards_json, max_uses, used_count, active, expires_at, created_at)
       VALUES ($1, $2, $3, $4, $5, $6::jsonb, $7, 0, $8, $9, $10)
       ON CONFLICT (code) DO NOTHING
       RETURNING *`,
      [code, normType, cardCode, cardLabel, copies, JSON.stringify(normCards), maxUses, Boolean(active), expiresAt ? Number(expiresAt) : null, Date.now()]
    );
    return res.rowCount > 0 ? this._rowToGiftCode(res.rows[0]) : null;
  }

  async getGiftCode(code) {
    const res = await this.pool.query("SELECT * FROM gift_codes WHERE code = $1", [code]);
    return res.rowCount > 0 ? this._rowToGiftCode(res.rows[0]) : null;
  }

  _rowToDeckCode(row) {
    return {
      code: String(row.code || ""),
      name: String(row.name || ""),
      deck: row.deck_json && typeof row.deck_json === "object" ? row.deck_json : {},
      playerId: String(row.player_id || ""),
      createdAt: Number(row.created_at || 0)
    };
  }

  // The code is the PRIMARY KEY: a second publish of the same code inserts nothing.
  async publishDeckCode({ code, name = "", deck = {}, playerId = "" }) {
    const res = await this.pool.query(
      `INSERT INTO deck_codes (code, name, deck_json, player_id, created_at)
       VALUES ($1, $2, $3::jsonb, $4, $5)
       ON CONFLICT (code) DO NOTHING
       RETURNING *`,
      [code, String(name || "").slice(0, 60), JSON.stringify(deck || {}), String(playerId || ""), Date.now()]
    );
    return res.rowCount > 0 ? this._rowToDeckCode(res.rows[0]) : null;
  }

  async getDeckCode(code) {
    const res = await this.pool.query("SELECT * FROM deck_codes WHERE code = $1", [code]);
    return res.rowCount > 0 ? this._rowToDeckCode(res.rows[0]) : null;
  }

  async listGiftCodes() {
    const res = await this.pool.query("SELECT * FROM gift_codes ORDER BY created_at DESC");
    return res.rows.map((r) => this._rowToGiftCode(r));
  }

  async updateGiftCode(code, patch) {
    const sets = [];
    const values = [code];
    let idx = 2;
    if (typeof patch.active === "boolean") {
      sets.push(`active = $${idx++}`);
      values.push(patch.active);
    }
    if (typeof patch.maxUses === "number" && Number.isInteger(patch.maxUses) && patch.maxUses >= 1) {
      sets.push(`max_uses = $${idx++}`);
      values.push(patch.maxUses);
    }
    if (patch.rewardType === "card" || patch.rewardType === "deck" || patch.rewardType === "unlock_all") {
      sets.push(`reward_type = $${idx++}`);
      values.push(patch.rewardType);
    }
    if (Array.isArray(patch.cards)) {
      sets.push(`cards_json = $${idx++}::jsonb`);
      values.push(JSON.stringify(patch.cards));
    }
    if (typeof patch.cardCode === "string" && patch.cardCode.length > 0) {
      sets.push(`card_code = $${idx++}`);
      values.push(patch.cardCode);
    }
    if (typeof patch.cardLabel === "string") {
      sets.push(`card_label = $${idx++}`);
      values.push(patch.cardLabel);
    }
    if (typeof patch.copies === "number" && Number.isInteger(patch.copies) && patch.copies >= 1 && patch.copies <= 3) {
      sets.push(`copies = $${idx++}`);
      values.push(patch.copies);
    }
    if (patch.expiresAt === null || typeof patch.expiresAt === "number") {
      sets.push(`expires_at = $${idx++}`);
      values.push(patch.expiresAt);
    }
    if (sets.length === 0) {
      return this.getGiftCode(code);
    }
    const res = await this.pool.query(
      `UPDATE gift_codes SET ${sets.join(", ")} WHERE code = $1 RETURNING *`,
      values
    );
    return res.rowCount > 0 ? this._rowToGiftCode(res.rows[0]) : null;
  }

  async deleteGiftCode(code) {
    const res = await this.pool.query("DELETE FROM gift_codes WHERE code = $1", [code]);
    return res.rowCount > 0;
  }

  async listGiftCodeRedemptions(code, limit = 50) {
    const n = Math.max(1, Math.min(200, Number(limit) || 50));
    const res = await this.pool.query(
      `SELECT r.player_id, COALESCE(p.display_name, r.player_id) AS display_name, r.redeemed_at
       FROM gift_code_redemptions r
       LEFT JOIN players p ON p.player_id = r.player_id
       WHERE r.code = $1
       ORDER BY r.redeemed_at DESC
       LIMIT $2`,
      [code, n]
    );
    return res.rows.map((r) => ({
      playerId: r.player_id,
      displayName: r.display_name,
      redeemedAt: Number(r.redeemed_at || 0)
    }));
  }

  async redeemGiftCode(code, playerId) {
    const client = await this.pool.connect();
    try {
      await client.query("BEGIN");
      const gcRes = await client.query("SELECT * FROM gift_codes WHERE code = $1 FOR UPDATE", [code]);
      if (gcRes.rowCount === 0) {
        await client.query("ROLLBACK");
        return { ok: false, error: "code_not_found" };
      }
      const row = gcRes.rows[0];
      if (!row.active) {
        await client.query("ROLLBACK");
        return { ok: false, error: "code_inactive" };
      }
      if (row.expires_at != null && Date.now() > Number(row.expires_at)) {
        await client.query("ROLLBACK");
        return { ok: false, error: "code_expired" };
      }
      const dupRes = await client.query(
        "SELECT 1 FROM gift_code_redemptions WHERE code = $1 AND player_id = $2",
        [code, playerId]
      );
      if (dupRes.rowCount > 0) {
        await client.query("ROLLBACK");
        return { ok: false, error: "already_redeemed" };
      }
      if (Number(row.used_count || 0) >= Number(row.max_uses || 1)) {
        await client.query("ROLLBACK");
        return { ok: false, error: "code_exhausted" };
      }
      await client.query(
        "INSERT INTO gift_code_redemptions (code, player_id, redeemed_at) VALUES ($1, $2, $3)",
        [code, playerId, Date.now()]
      );
      const updRes = await client.query(
        "UPDATE gift_codes SET used_count = used_count + 1 WHERE code = $1 RETURNING *",
        [code]
      );
      if (row.reward_type === "unlock_all") {
        await client.query(
          "UPDATE players SET all_cards_unlocked = TRUE WHERE player_id = $1",
          [playerId]
        );
      }
      await client.query("COMMIT");
      return { ok: true, giftCode: this._rowToGiftCode(updRes.rows[0]) };
    } catch (err) {
      await client.query("ROLLBACK").catch(() => {});
      throw err;
    } finally {
      client.release();
    }
  }

  async close() {
    await this.pool.end();
  }
}

async function createStore() {
  const dbUrl = (
    process.env.DATABASE_URL ||
    process.env.POSTGRES_URL ||
    process.env.POSTGRESQL_URL ||
    ""
  ).trim();
  const store = dbUrl ? new PostgresStore(dbUrl) : new JsonStore();
  await store.init();
  return store;
}

module.exports = { createStore, defaultStats };
