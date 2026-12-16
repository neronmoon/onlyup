// Аналитика «Глубин»: события игры (сессии, забеги, шаги новичка, выбор предметов) и сводка для дашборда.
// POST /onlyup-api/ev    {initData?, anon?, kind, ...}  — без ответа по сути, ошибки молча
//   kind: session | step | run | error {msg, scene?} | ping
// GET  /onlyup-api/stats  (заголовок X-Stats-Key)     — сводка за 30 дней для docs/stats.html
const DAY = 86400000;
const day = (t) => new Date(t).toISOString().slice(0, 10);
const str = (v, n = 32) => String(v == null ? "" : v).replace(/[^\w .:,+\-Ѐ-ӿ]/g, "").slice(0, n);
const int = (v, lo = 0, hi = 1e9) => { const x = Math.floor(Number(v)); return Number.isFinite(x) ? Math.min(hi, Math.max(lo, x)) : 0; };
const STEPS = ["run_start", "tutorial", "floor3", "floor6", "win", "endless"];

export async function handleEvent(req, env, verifyTelegram) {
  const b = await req.json();
  const user = b.initData ? await verifyTelegram(b.initData, env.BOT_TOKEN) : null;
  const pid = user && user.id ? "t" + user.id : (/^a[a-z0-9]{8,24}$/.test(b.anon || "") ? b.anon : null);
  if (!pid) return { error: "id" };
  const now = Date.now(), today = day(now);
  const sid = str(b.sid, 24);
  const db = env.DB;
  const touch = [
    db.prepare("INSERT INTO players (pid, first_at, first_day, last_day, platform, tg) VALUES (?1,?2,?3,?3,?4,?5) " +
      "ON CONFLICT(pid) DO UPDATE SET last_day=?3").bind(pid, now, today, str(b.platform, 16), user ? 1 : 0),
    db.prepare("INSERT OR IGNORE INTO activity (pid, day) VALUES (?1, ?2)").bind(pid, today),
  ];
  if (sid) touch.push(db.prepare("UPDATE sessions SET last_at=?2 WHERE sid=?1").bind(sid, now));
  const q = [];
  if (b.kind === "session") {
    q.push(db.prepare("INSERT OR IGNORE INTO sessions (sid, pid, day, start_at, last_at, platform, device, ver, runs) VALUES (?1,?2,?3,?4,?4,?5,?6,?7,0)")
      .bind(sid, pid, today, now, str(b.platform, 16), str(b.device, 16), str(b.ver, 16)));
  } else if (b.kind === "step") {
    if (STEPS.includes(b.step)) q.push(db.prepare("INSERT OR IGNORE INTO steps (pid, step, at) VALUES (?1,?2,?3)").bind(pid, b.step, now));
  } else if (b.kind === "run") {
    const items = String(b.items || "").split(",").filter((x) => /^[a-z_0-9]{1,32}:[0-9]{1,3}$/.test(x)).slice(0, 80);
    const won = b.won ? 1 : 0;
    q.push(db.prepare("INSERT INTO runs (pid, sid, day, at, hero, power, mode, asc_, floor, won, abandoned, cause, turns, play_s, score, kills, items, novice, tower, diff) " +
      "VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11,?12,?13,?14,?15,?16,?17,?18,?19,?20)").bind(
      pid, sid, today, now, str(b.hero, 24), str(b.power, 24), b.mode === "endless" ? "endless" : "tower", int(b.asc, 0, 8),
      int(b.floor, 1, 1000), won, b.abandoned ? 1 : 0, str(b.cause, 32), int(b.turns, 0, 100000), int(b.play, 0, 86400),
      int(b.score, 0, 1e6), int(b.kills, 0, 100000), items.join(","), b.novice ? 1 : 0,
      str(b.tower, 24), int(b.diff, 1, 3)));
    if (sid) q.push(db.prepare("UPDATE sessions SET runs=runs+1 WHERE sid=?1").bind(sid));
    for (const it of items) {
      const id = it.split(":")[0];
      q.push(db.prepare("INSERT INTO item_stats (item, offered, taken, runs_with, wins_with) VALUES (?1,0,0,1,?2) " +
        "ON CONFLICT(item) DO UPDATE SET runs_with=runs_with+1, wins_with=wins_with+?2").bind(id, won));
    }
    // выбор предметов в сундуках: "a.b.c>b" (взят b) или "a.b.c>" (пропуск)
    for (const p of String(b.picks || "").split(",").slice(0, 60)) {
      const m = /^([a-z_0-9.]{1,200})>([a-z_0-9]{0,32})$/.exec(p);
      if (!m) continue;
      for (const id of m[1].split(".").filter(Boolean).slice(0, 6))
        q.push(db.prepare("INSERT INTO item_stats (item, offered, taken, runs_with, wins_with) VALUES (?1,1,?2,0,0) " +
          "ON CONFLICT(item) DO UPDATE SET offered=offered+1, taken=taken+?2").bind(id, id === m[2] ? 1 : 0));
    }
  } else if (b.kind === "error") {
    // ошибка клиента (Lua или JS): одна строка на (подпись, игрок, день), повторы считаются в n
    const msg = String(b.msg == null ? "" : b.msg).replace(/[\x00-\x08\x0b-\x1f\x7f]/g, "").slice(0, 3000);
    if (!msg) return { error: "msg" };
    const sig = msg.split("\n").find((l) => l.trim() && !/^(LUA ERROR|JS|Promise):?\s*$/.test(l.trim())) || msg;
    q.push(db.prepare("INSERT INTO errors (sig, pid, day, first_at, last_at, n, msg, platform, device, ver, scene) VALUES (?1,?2,?3,?4,?4,1,?5,?6,?7,?8,?9) " +
      "ON CONFLICT(sig, pid, day) DO UPDATE SET n=n+1, last_at=?4, msg=?5, ver=?8, scene=?9").bind(
      sig.slice(0, 300), pid, today, now, msg, str(b.platform, 16), str(b.device, 16), str(b.ver, 16), str(b.scene, 24)));
  } else if (b.kind !== "ping") return { error: "kind" };
  await db.batch([...touch, ...q]);
  return { ok: 1 };
}

export async function handleStats(env, days = 30) {
  const db = env.DB, now = Date.now(), from = day(now - days * DAY);
  const all = async (sql, ...p) => (await db.prepare(sql).bind(...p).all()).results;
  const one = async (sql, ...p) => await db.prepare(sql).bind(...p).first();
  const [totals, dau, newp, ret, sess, funnel, floors, causes, heroes, items, platforms, modes, levels, playtime] = await Promise.all([
    one("SELECT (SELECT COUNT(*) FROM players) AS players, (SELECT COUNT(*) FROM runs) AS runs, " +
      "(SELECT COUNT(*) FROM players WHERE last_day=?1) AS today, (SELECT COUNT(*) FROM players WHERE tg=1) AS tg", day(now)),
    all("SELECT day, COUNT(*) AS n FROM activity WHERE day>=?1 GROUP BY day ORDER BY day", from),
    all("SELECT first_day AS day, COUNT(*) AS n FROM players WHERE first_day>=?1 GROUP BY first_day ORDER BY first_day", from),
    // возвращаемость: доля когорты, игравшая ровно на N-й день после первого (D1, D7) и в 30-й (D30, с окном ±0)
    all("SELECT p.first_day AS day, COUNT(*) AS n, " +
      "SUM(EXISTS(SELECT 1 FROM activity a WHERE a.pid=p.pid AND a.day=date(p.first_day,'+1 day'))) AS d1, " +
      "SUM(EXISTS(SELECT 1 FROM activity a WHERE a.pid=p.pid AND a.day=date(p.first_day,'+7 day'))) AS d7, " +
      "SUM(EXISTS(SELECT 1 FROM activity a WHERE a.pid=p.pid AND a.day=date(p.first_day,'+30 day'))) AS d30, " +
      "SUM((SELECT COUNT(*) FROM activity a WHERE a.pid=p.pid) > 1) AS back " +
      "FROM players p WHERE p.first_day>=?1 GROUP BY p.first_day ORDER BY p.first_day", day(now - 60 * DAY)),
    one("SELECT COUNT(*) AS n, AVG(last_at-start_at)/1000.0 AS avg_s, AVG(runs) AS avg_runs, " +
      "SUM(runs=0) AS no_runs FROM sessions WHERE day>=?1", from),
    all("SELECT step, COUNT(*) AS n FROM steps s JOIN players p ON p.pid=s.pid WHERE p.first_day>=?1 GROUP BY step", from),
    all("SELECT mode, floor, COUNT(*) AS n, SUM(won) AS won, SUM(abandoned) AS abandoned FROM runs WHERE day>=?1 GROUP BY mode, floor ORDER BY mode, floor", from),
    all("SELECT cause, COUNT(*) AS n FROM runs WHERE day>=?1 AND won=0 AND abandoned=0 AND cause<>'' GROUP BY cause ORDER BY n DESC LIMIT 15", from),
    all("SELECT hero, COUNT(*) AS n, SUM(won) AS won, AVG(floor) AS floor, SUM(abandoned) AS abandoned, AVG(play_s) AS play " +
      "FROM runs WHERE day>=?1 AND mode='tower' GROUP BY hero ORDER BY n DESC", from),
    all("SELECT item, offered, taken, runs_with, wins_with FROM item_stats ORDER BY runs_with DESC"),
    all("SELECT platform, COUNT(*) AS n FROM players GROUP BY platform ORDER BY n DESC"),
    all("SELECT mode, asc_, COUNT(*) AS n, SUM(won) AS won FROM runs WHERE day>=?1 GROUP BY mode, asc_ ORDER BY mode, asc_", from),
    all("SELECT tower, diff, COUNT(*) AS n, SUM(won) AS won, AVG(floor) AS floor FROM runs WHERE day>=?1 AND tower<>'' GROUP BY tower, diff ORDER BY tower, diff", from),
    all("SELECT day, SUM(play_s) AS play, COUNT(*) AS runs FROM runs WHERE day>=?1 GROUP BY day ORDER BY day", from),
  ]);
  // ошибки клиентов за 7 дней: подпись (первая строка), сколько раз и у скольких игроков, свежий текст с трассировкой
  const errors = await all("SELECT sig, SUM(n) AS n, COUNT(DISTINCT pid) AS players, MAX(last_at) AS last_at, " +
    "GROUP_CONCAT(DISTINCT device) AS devices, GROUP_CONCAT(DISTINCT ver) AS vers, " +
    "(SELECT e2.msg FROM errors e2 WHERE e2.sig=e.sig ORDER BY e2.last_at DESC LIMIT 1) AS msg " +
    "FROM errors e WHERE day>=?1 GROUP BY sig ORDER BY last_at DESC LIMIT 50", day(now - 7 * DAY)).catch(() => []);
  const newIn = (await one("SELECT COUNT(*) AS n FROM players WHERE first_day>=?1", from)).n;
  return { at: now, days, totals, newIn, dau, newp, ret, sess, funnel, floors, causes, heroes, items, platforms, modes, levels, playtime, errors };
}
