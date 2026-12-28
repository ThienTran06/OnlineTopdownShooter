import { randomUUID } from 'node:crypto';
import { Router } from 'express';
import { requireUser } from './auth.mjs';
import { db, transaction } from './database.mjs';
import { fail } from './http.mjs';

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const fields = `id, map_id AS mapId, source, mode, team, roster, status, started_at AS startedAt,
  finished_at AS finishedAt, blue_score AS blueScore, red_score AS redScore, duration_seconds AS durationSeconds`;

const createMatch = db.prepare(`
  INSERT INTO matches (id, user_id, attempt_id, map_id, source, mode, status, started_at)
  VALUES (?, ?, ?, ?, ?, ?, 'started', ?)
  ON CONFLICT (user_id, attempt_id) DO NOTHING
  RETURNING ${fields}
`);
const findAttempt = db.prepare(`SELECT ${fields} FROM matches WHERE user_id = ? AND attempt_id = ?`);
const findFinished = db.prepare(`SELECT ${fields} FROM matches WHERE user_id = ? AND id = ? AND status = 'finished'`);
const finishMatch = db.prepare(`
  UPDATE matches SET status = 'finished', finished_at = ?, blue_score = ?, red_score = ?, duration_seconds = ?, roster = ?
  WHERE user_id = ? AND id = ? AND status = 'started' AND mode != 'pvp'
  RETURNING ${fields}
`);
const listMatches = db.prepare(`
  SELECT ${fields} FROM matches WHERE user_id = ? AND status = 'finished' AND source = 'game' AND mode = ?
  ORDER BY finished_at DESC, id DESC LIMIT ? OFFSET ?
`);
const summarize = db.prepare(`
  SELECT COUNT(*) AS totalMatches,
    COUNT(CASE WHEN (blue_score > red_score AND team=0) OR (blue_score < red_score AND team=1) THEN 1 END) AS wins,
    COUNT(CASE WHEN (blue_score < red_score AND team=0) OR (blue_score > red_score AND team=1) THEN 1 END) AS losses,
    COUNT(CASE WHEN blue_score = red_score THEN 1 END) AS draws
  FROM matches WHERE user_id = ? AND status = 'finished' AND source = 'game' AND mode = ?
`);

function result(match) {
  const { blueScore, redScore } = match;
  return { ...match, roster: JSON.parse(match.roster ?? '[]'), outcome: blueScore === redScore ? 'draw' : (blueScore > redScore) === (match.team === 0) ? 'win' : 'loss' };
}

function positiveInt(value) {
  return typeof value === 'string' && /^[1-9]\d*$/.test(value) ? Number(value) : NaN;
}

function matchMissing(response) {
  return fail(response, 404, 'MATCH_NOT_FOUND', 'Không tìm thấy trận này trong lịch sử của bạn.');
}

export const matchApi = Router();

matchApi.post('/matches', requireUser, (request, response) => {
  const { attemptId, mapId, source = 'game' } = request.body ?? {};
  if (typeof attemptId !== 'string' || !uuid.test(attemptId) || mapId !== 'outpost' || !['sample', 'game'].includes(source)) {
    return fail(response, 400, 'INVALID_MATCH', 'Mã lượt, bản đồ hoặc nguồn kết quả không hợp lệ.');
  }
  const attempt = attemptId.toLowerCase();
  const created = createMatch.get(randomUUID(), request.user.id, attempt, mapId, source, source === 'sample' ? 'sample' : 'bots', new Date().toISOString());
  if (created) return response.status(201).json(created);
  const existing = findAttempt.get(request.user.id, attempt);
  if (existing.mapId !== mapId || existing.source !== source) {
    return fail(response, 409, 'ATTEMPT_CONFLICT', 'Mã lượt này đã được dùng với thiết lập khác.');
  }
  response.json(existing.status === 'finished' ? result(existing) : existing);
});

matchApi.put('/matches/:id/result', requireUser, (request, response) => {
  const { blueScore, redScore, durationSeconds } = request.body ?? {};
  if (!uuid.test(request.params.id)) return matchMissing(response);
  if (![blueScore, redScore, durationSeconds].every(value => Number.isSafeInteger(value) && value >= 0)
      || blueScore > 5 || redScore > 5 || durationSeconds > 600) {
    return fail(response, 400, 'INVALID_RESULT', 'Tỉ số và thời lượng phải là số nguyên không âm.');
  }
  const id = request.params.id.toLowerCase();
  const roster = request.body?.roster;
  if (roster !== undefined && !validRoster(roster)) return fail(response,400,'INVALID_ROSTER','Invalid roster.');
  const finished = finishMatch.get(new Date().toISOString(), blueScore, redScore, durationSeconds, roster ? JSON.stringify(roster) : null, request.user.id, id);
  if (finished) return response.json(result(finished));
  const existing = findFinished.get(request.user.id, id);
  if (!existing) return matchMissing(response);
  if (existing.blueScore !== blueScore || existing.redScore !== redScore || existing.durationSeconds !== durationSeconds) {
    return fail(response, 409, 'RESULT_CONFLICT', 'Trận này đã được lưu với kết quả khác.');
  }
  response.json(result(existing));
});

matchApi.get('/matches', requireUser, (request, response) => {
  const page = positiveInt(request.query.page ?? '1');
  const limit = positiveInt(request.query.limit ?? '10');
  const offset = (page - 1) * limit;
  if (!Number.isSafeInteger(offset) || !Number.isSafeInteger(page) || !Number.isSafeInteger(limit) || limit > 50) {
    return fail(response, 400, 'INVALID_PAGINATION', 'Số trang hoặc số kết quả mỗi trang không hợp lệ.');
  }
  const { totalMatches: total } = summarize.get(request.user.id, historyMode(request));
  const items = listMatches.all(request.user.id, historyMode(request), limit, offset).map(result);
  response.json({ items, page, limit, total });
});

matchApi.get('/matches/:id', requireUser, (request, response) => {
  if (!uuid.test(request.params.id)) return matchMissing(response);
  const row = findFinished.get(request.user.id, request.params.id.toLowerCase());
  if (!row) return matchMissing(response);
  response.json(result(row));
});

matchApi.get('/profile/summary', requireUser, (request, response) => {
  response.json(summarize.get(request.user.id, historyMode(request)));
});

function historyMode(request) {
  return request.query.mode === 'bots' ? 'bots' : 'pvp';
}

function validRoster(rows) {
  return Array.isArray(rows) && rows.length === 10 && rows.filter(row => row?.self).length === 1
    && rows.filter(row => row?.team === 0).length === 5 && rows.every(row =>
      typeof row?.name === 'string' && row.name.length <= 64 && [0,1].includes(row.team)
      && [row.kills,row.deaths].every(n => Number.isSafeInteger(n) && n >= 0 && n <= 10000));
}

// Never exposed as an HTTP write. Only the coordinator consumes room stdout.
const storePvP = db.prepare(`INSERT INTO matches
  (id,user_id,attempt_id,map_id,source,mode,status,started_at,finished_at,blue_score,red_score,duration_seconds,team,roster)
  VALUES (?, ?, ?, 'outpost','game','pvp','finished',?,?,?,?,?,?,?)
  ON CONFLICT(user_id,attempt_id) DO NOTHING`);

export function saveRoom(room, result) {
  transaction(() => {
    for (const [id, member] of room.members) {
      if (!member.user || !member.entered) continue;
      const roster = result.rows.map((row,i) => ({...row, self:result.owners[i] === id}));
      if (!roster.some(row => row.self)) {
        if (!member.departed) continue;
        roster.push({...member.departed, self:true, left:true});
      }
      storePvP.run(randomUUID(),member.user,room.id,room.started,new Date().toISOString(),
        ...result.scores,result.elapsed,member.team,JSON.stringify(roster));
    }
  });
}
