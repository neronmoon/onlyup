// Таблица лидеров «Глубин»: Cloudflare Worker + D1.
// POST /onlyup-api/score  {initData, board, score, floor, hero, asc, won, items: "id:n,..."} — результат забега (подпись Telegram обязательна)
// GET  /onlyup-api/top?board=tower|endless|ny_*&uid=123 — топ-50 и место игрока
// POST /onlyup-api/profile/get {initData} — профиль игрока из облака
// POST /onlyup-api/profile {initData, t, runs, n, room, data} — сохранить профиль и комнату
// GET  /onlyup-api/rooms — недавно обновлённые комнаты; GET /room?uid=123|random — одна комната
// GET  /onlyup-api/seasons — открытые сезоны
import { handleEvent, handleStats } from "./analytics.js";
const BOARDS = {
  tower: { maxFloor: 11, maxScore: 20000 }, endless: { maxFloor: 1000, maxScore: 500000 },
  ny_forest: { maxFloor: 11, maxScore: 20000 }, ny_caves: { maxFloor: 11, maxScore: 20000 }, ny_workshop: { maxFloor: 11, maxScore: 20000 },
};
// сезонные паки: у каждой башни своя доска (10 этажей)
for (const id of ["mg_library", "mg_greenhouse", "mg_halls", "vd_cathedral", "vd_forge", "vd_spire", "dr_cliff", "dr_vale", "dr_border"]) {
  BOARDS[id] = { maxFloor: 11, maxScore: 20000 };
}
// открытые сезоны по умолчанию; переопределяется строкой в таблице config (key = 'seasons'), без пересборки игры
const DEFAULT_SEASONS = "dungeon,newyear,magic,void";
const ORIGINS = ["https://vkrasnoperov.me", "https://neronmoon.github.io"];

function cors(req) {
  const o = req.headers.get("Origin");
  return {
    "Access-Control-Allow-Origin": ORIGINS.includes(o) || (o || "").startsWith("http://localhost") ? o : ORIGINS[0],
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, X-Stats-Key",
    "Vary": "Origin",
  };
}
const json = (req, data, status = 200) =>
  new Response(JSON.stringify(data), { status, headers: { "Content-Type": "application/json; charset=utf-8", ...cors(req) } });

async function hmac(key, msg) {
  const k = await crypto.subtle.importKey("raw", typeof key === "string" ? new TextEncoder().encode(key) : key,
    { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return new Uint8Array(await crypto.subtle.sign("HMAC", k, new TextEncoder().encode(msg)));
}
const hex = (b) => [...b].map((x) => x.toString(16).padStart(2, "0")).join("");

// проверка initData мини-приложения: https://core.telegram.org/bots/webapps#validating-data-received-via-the-mini-app
async function verifyTelegram(initData, botToken) {
  const p = new URLSearchParams(initData || "");
  const hash = p.get("hash");
  if (!hash) return null;
  p.delete("hash");
  const check = [...p.entries()].sort(([a], [b]) => (a < b ? -1 : 1)).map(([k, v]) => k + "=" + v).join("\n");
  const secret = await hmac("WebAppData", botToken);
  if (hex(await hmac(secret, check)) !== hash) return null;
  const age = Date.now() / 1000 - Number(p.get("auth_date") || 0);
  if (!(age < 7 * 86400)) return null;
  try { return JSON.parse(p.get("user")); } catch { return null; }
}

function displayName(u) {
  const n = [u.first_name, u.last_name].filter(Boolean).join(" ").trim() || (u.username ? "@" + u.username : "Игрок");
  return n.replace(/[\x00-\x1f]/g, " ").slice(0, 24);
}

// место: сколько записей строго лучше + 1
async function rankOf(db, board, floor, score) {
  const q = board === "endless"
    ? db.prepare("SELECT COUNT(*) AS n FROM scores WHERE board=?1 AND (floor>?2 OR (floor=?2 AND score>?3))").bind(board, floor, score)
    : db.prepare("SELECT COUNT(*) AS n FROM scores WHERE board=?1 AND score>?2").bind(board, score);
  return (await q.first()).n + 1;
}

export default {
  async fetch(req, env) {
    if (req.method === "OPTIONS") return new Response(null, { headers: cors(req) });
    const url = new URL(req.url);
    const path = url.pathname.replace(/^\/onlyup-api/, "");
    try {
      if (path === "/top" && req.method === "GET") {
        const board = url.searchParams.get("board");
        if (!BOARDS[board]) return json(req, { error: "board" }, 400);
        const order = board === "endless" ? "floor DESC, score DESC, at ASC" : "score DESC, at ASC";
        const { results } = await env.DB.prepare(
          "SELECT uid, name, hero, floor, score, won, asc_, items FROM scores WHERE board=?1 ORDER BY " + order + " LIMIT 50").bind(board).all();
        const total = (await env.DB.prepare("SELECT COUNT(*) AS n FROM scores WHERE board=?1").bind(board).first()).n;
        let me = null;
        const uid = Number(url.searchParams.get("uid"));
        if (uid) {
          const r = await env.DB.prepare("SELECT uid, name, hero, floor, score, won, asc_, items FROM scores WHERE board=?1 AND uid=?2").bind(board, uid).first();
          if (r) me = { ...r, rank: await rankOf(env.DB, board, r.floor, r.score) };
        }
        return json(req, { board, total, top: results, me });
      }
      if (path === "/score" && req.method === "POST") {
        const b = await req.json();
        const user = await verifyTelegram(b.initData, env.BOT_TOKEN);
        if (!user || !user.id) return json(req, { error: "auth" }, 403);
        const lim = BOARDS[b.board];
        const floor = Math.floor(Number(b.floor)), score = Math.floor(Number(b.score)), asc = Math.floor(Number(b.asc) || 0);
        if (!lim || !(floor >= 1 && floor <= lim.maxFloor) || !(score >= 0 && score <= lim.maxScore) || !(asc >= 0 && asc <= 8))
          return json(req, { error: "range" }, 400);
        const hero = String(b.hero || "").replace(/[^a-z_0-9]/g, "").slice(0, 24);
        const name = displayName(user);
        // предметы забега: "id:n,id:n"
        const items = String(b.items || "").split(",").filter((x) => /^[a-z_0-9]{1,32}:[0-9]{1,3}$/.test(x)).slice(0, 80).join(",");
        const better = b.board === "endless" ? "(excluded.floor>scores.floor OR (excluded.floor=scores.floor AND excluded.score>scores.score))" : "excluded.score>scores.score";
        const pick = (c) => c + "=CASE WHEN " + better + " THEN excluded." + c + " ELSE scores." + c + " END";
        await env.DB.prepare(
          "INSERT INTO scores (board, uid, name, hero, floor, score, won, asc_, at, items) VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10) " +
          "ON CONFLICT(board, uid) DO UPDATE SET name=excluded.name, " +
          ["hero", "won", "asc_", "at", "items", "floor", "score"].map(pick).join(", ")   // score последним: CASE видит старые значения
        ).bind(b.board, user.id, name, hero, floor, score, b.won ? 1 : 0, asc, Date.now(), items).run();
        const best = await env.DB.prepare("SELECT floor, score FROM scores WHERE board=?1 AND uid=?2").bind(b.board, user.id).first();
        return json(req, {
          uid: user.id, name,
          rank: await rankOf(env.DB, b.board, floor, score),
          bestRank: await rankOf(env.DB, b.board, best.floor, best.score),
          newBest: best.floor === floor && best.score === score,
        });
      }
      if (path === "/seasons" && req.method === "GET") {
        const r = await env.DB.prepare("SELECT value FROM config WHERE key='seasons'").first().catch(() => null);
        const open = String((r && r.value) || DEFAULT_SEASONS).split(",").map((s) => s.trim()).filter((s) => /^[a-z_0-9]{1,24}$/.test(s));
        return json(req, { open });
      }
      if (path === "/profile/get" && req.method === "POST") {
        const b = await req.json();
        const user = await verifyTelegram(b.initData, env.BOT_TOKEN);
        if (!user || !user.id) return json(req, { error: "auth" }, 403);
        const r = await env.DB.prepare("SELECT data, t FROM profiles WHERE uid=?1").bind(user.id).first();
        return json(req, r ? { data: r.data, t: r.t } : { data: "", t: 0 });
      }
      if (path === "/profile" && req.method === "POST") {
        const b = await req.json();
        const user = await verifyTelegram(b.initData, env.BOT_TOKEN);
        if (!user || !user.id) return json(req, { error: "auth" }, 403);
        const data = String(b.data || ""), room = String(b.room || "");
        if (data.length > 300000 || room.length > 12000 || !data.startsWith("return {")) return json(req, { error: "range" }, 400);
        // комната: только строка формата v1 из безопасных символов
        if (room && !/^v1\|[0-9a-z_:;,|-]*$/.test(room)) return json(req, { error: "room" }, 400);
        const t = Math.floor(Number(b.t) || 0), runs = Math.floor(Number(b.runs) || 0), n = Math.min(10000, Math.max(0, Math.floor(Number(b.n) || 0)));
        // не затирать профиль, в котором больше забегов (другое устройство ушло вперёд)
        await env.DB.prepare(
          "INSERT INTO profiles (uid, name, data, t, runs, room, n, at) VALUES (?1,?2,?3,?4,?5,?6,?7,?8) " +
          "ON CONFLICT(uid) DO UPDATE SET name=excluded.name, room=excluded.room, n=excluded.n, at=excluded.at, " +
          "data=CASE WHEN excluded.runs>=profiles.runs THEN excluded.data ELSE profiles.data END, " +
          "t=CASE WHEN excluded.runs>=profiles.runs THEN excluded.t ELSE profiles.t END, " +
          "runs=MAX(excluded.runs, profiles.runs)"
        ).bind(user.id, displayName(user), data, t, runs, room, n, Date.now()).run();
        return json(req, { ok: true });
      }
      if (path === "/rooms" && req.method === "GET") {
        const { results } = await env.DB.prepare("SELECT uid, name, n FROM profiles WHERE room!='' AND n>0 ORDER BY at DESC LIMIT 40").all();
        return json(req, { rooms: results });
      }
      if (path === "/room" && req.method === "GET") {
        const q = url.searchParams.get("uid");
        const r = q === "random"
          ? await env.DB.prepare("SELECT uid, name, room FROM profiles WHERE room!='' AND n>0 ORDER BY RANDOM() LIMIT 1").first()
          : await env.DB.prepare("SELECT uid, name, room FROM profiles WHERE uid=?1").bind(Number(q) || 0).first();
        return json(req, r || { error: "none" }, r ? 200 : 404);
      }
      if (path === "/ev" && req.method === "POST") return json(req, await handleEvent(req, env, verifyTelegram));
      if (path === "/stats" && req.method === "GET") {
        if (!env.STATS_KEY || req.headers.get("X-Stats-Key") !== env.STATS_KEY) return json(req, { error: "auth" }, 403);
        return json(req, await handleStats(env, Math.min(90, Math.max(1, Number(url.searchParams.get("days")) || 30))));
      }
      return json(req, { error: "not found" }, 404);
    } catch (e) {
      return json(req, { error: "server" }, 500);
    }
  },
};
