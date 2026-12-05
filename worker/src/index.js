// Cloudflare Worker musikku: jembatan app <-> R2 (pakai binding, tanpa access key)

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, PUT, PATCH, DELETE, OPTIONS',
  'Access-Control-Allow-Headers':
    'Authorization, Content-Type, Range, x-title, x-artist, x-duration, x-added',
  'Access-Control-Expose-Headers': 'Content-Range, Accept-Ranges, Content-Length',
};

const json = (data, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json' },
  });

const fail = (status, msg) => new Response(msg, { status, headers: CORS });

const dec = (s, fallback) => {
  try {
    return s ? decodeURIComponent(s) : fallback;
  } catch (_) {
    return fallback;
  }
};

async function listAll(bucket, prefix) {
  const out = [];
  let cursor;
  do {
    const res = await bucket.list({ prefix, cursor, include: ['customMetadata'] });
    out.push(...res.objects);
    cursor = res.truncated ? res.cursor : undefined;
  } while (cursor);
  return out;
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS });
    }

    // Auth sederhana: token harus cocok dengan secret API_TOKEN
    const auth = request.headers.get('Authorization');
    if (!env.API_TOKEN || auth !== `Bearer ${env.API_TOKEN}`) {
      return fail(401, 'Unauthorized');
    }

    const bucket = env.MUSIC_BUCKET;
    const path = new URL(request.url).pathname;

    // Daftar lagu
    if (request.method === 'GET' && path === '/list') {
      const [songs, covers] = await Promise.all([
        listAll(bucket, 'songs/'),
        listAll(bucket, 'covers/'),
      ]);
      const hasCover = new Set(
        covers.map((o) => o.key.slice('covers/'.length, -'.png'.length))
      );
      return json(
        songs.map((o) => {
          const id = o.key.slice('songs/'.length, -'.mp3'.length);
          const m = o.customMetadata || {};
          return {
            id,
            title: dec(m.title, id),
            artist: dec(m.artist, 'Unknown'),
            durationMs: Number(m.duration) || 0,
            hasCover: hasCover.has(id),
            addedAt: Number(m.added) || o.uploaded.getTime(),
          };
        })
      );
    }

    // Lagu / cover: /songs/<id>.mp3 atau /covers/<id>.png
    const match = path.match(/^\/((?:songs\/[^/]+\.mp3)|(?:covers\/[^/]+\.png))$/);
    if (!match) return fail(404, 'Not found');
    const key = match[1];
    const isSong = key.startsWith('songs/');

    if (request.method === 'PUT') {
      const h = request.headers;
      await bucket.put(key, request.body, {
        httpMetadata: { contentType: isSong ? 'audio/mpeg' : 'image/png' },
        customMetadata: isSong
          ? {
              title: h.get('x-title') || '',
              artist: h.get('x-artist') || '',
              duration: h.get('x-duration') || '0',
              added: h.get('x-added') || String(Date.now()),
            }
          : {},
      });
      return json({ ok: true });
    }

    if (request.method === 'GET') {
      // Range wajib didukung biar bisa digeser (seek) pas streaming
      const obj = await bucket.get(key, { range: request.headers });
      if (!obj) return fail(404, 'Not found');

      const headers = new Headers(CORS);
      obj.writeHttpMetadata(headers);
      headers.set('ETag', obj.httpEtag);
      headers.set('Accept-Ranges', 'bytes');

      let status = 200;
      if (obj.range) {
        let { offset, length, suffix } = obj.range;
        if (suffix !== undefined) {
          offset = obj.size - suffix;
          length = suffix;
        }
        offset = offset ?? 0;
        length = length ?? obj.size - offset;
        headers.set('Content-Range', `bytes ${offset}-${offset + length - 1}/${obj.size}`);
        headers.set('Content-Length', String(length));
        status = 206;
      }
      return new Response(obj.body, { status, headers });
    }

    // Ubah metadata lagu (durasi / judul / artis). File tidak di-upload ulang.
    if (request.method === 'PATCH' && isSong) {
      const obj = await bucket.get(key);
      if (!obj) return fail(404, 'Not found');
      const h = request.headers;
      const meta = { ...(obj.customMetadata || {}) };
      if (h.has('x-duration')) meta.duration = h.get('x-duration') || '0';
      if (h.has('x-title')) meta.title = h.get('x-title') || '';
      if (h.has('x-artist')) meta.artist = h.get('x-artist') || '';
      await bucket.put(key, obj.body, {
        httpMetadata: obj.httpMetadata,
        customMetadata: meta,
      });
      return json({ ok: true });
    }

    // Hapus lagu sekaligus cover-nya dari R2
    if (request.method === 'DELETE' && isSong) {
      const id = key.slice('songs/'.length, -'.mp3'.length);
      await bucket.delete([key, `covers/${id}.png`]);
      return json({ ok: true });
    }

    return fail(405, 'Method not allowed');
  },
};
