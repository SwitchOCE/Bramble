// Only hashes of the two independently generated random keys are bound to the Worker.
const asset = /^objects\/[a-f0-9]{64}\/(?:index(?:\.audio(?:\.position)?\.worklet\.js|\.js|\.wasm|(?:\.apple-touch-icon|\.icon)?\.png)|part\.pck)$/;
const release = /^releases\/[a-f0-9]{40}\/(?:index\.html|sha256\.json)$/;
const live = 'live/index.html';

async function matches(value, digest) {
    if (!/^[a-f0-9]{64}$/.test(value)) return false;
    const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
    return Array.from(new Uint8Array(bytes), b => b.toString(16).padStart(2, '0')).join('') === digest;
}

function empty(status) {
    return new Response(null, { status, headers: { 'Cache-Control': 'no-store' } });
}

async function deploy(request, env, key) {
    const bearer = /^Bearer ([a-f0-9]{64})$/.exec(request.headers.get('Authorization'));
    if (!bearer || !await matches(bearer[1], env.DEPLOY_HASH)) return empty(404);
    if (key !== live && !asset.test(key) && !release.test(key)) return empty(404);
    if (request.method === 'GET') {
        const obj = await env.GAME.get(key);
        if (!obj) return empty(404);
        const headers = { ETag: obj.httpEtag, 'Cache-Control': 'no-store', 'Content-Type': 'application/octet-stream' };
        if (key === live) {
            headers['X-Run'] = obj.customMetadata.run;
            headers['X-Revision'] = obj.customMetadata.revision;
        }
        return new Response(obj.body, { headers });
    }
    if (request.method !== 'PUT' || !request.body) return empty(405);
    const condition = new Headers();
    const current = request.headers.get('If-Match');
    if (key === live && /^"[a-f0-9-]+"$/.test(current)) condition.set('If-Match', current);
    else if (request.headers.get('If-None-Match') === '*') condition.set('If-None-Match', '*');
    else return empty(412);
    const customMetadata = {};
    if (key === live) {
        const revision = request.headers.get('X-Revision');
        const run = request.headers.get('X-Run');
        if (!/^[a-f0-9]{40}$/.test(revision) || !/^\d+$/.test(run)) return empty(400);
        Object.assign(customMetadata, { revision, run });
    }
    const stored = await env.GAME.put(key, request.body, { onlyIf: condition, customMetadata });
    return empty(stored ? 204 : 412);
}

export default {
    async fetch(request, env) {
        const url = new URL(request.url);
        if (url.host !== env.HOST || url.protocol !== 'https:') return empty(404);
        if (url.pathname.startsWith('/deploy/')) return deploy(request, env, url.pathname.slice(8));
        const match = /^\/([a-f0-9]{64})\/(.*)$/.exec(url.pathname);
        if (!match || !await matches(match[1], env.PLAY_HASH)) return empty(404);
        if (!['GET', 'HEAD'].includes(request.method)) return empty(405);
        const key = match[2] || live;
        if (match[2] && !asset.test(key)) return empty(404);
        const file = await env.GAME.get(key);
        if (!file) return empty(404);
        const headers = {
            'X-Robots-Tag': 'noindex, nofollow, noarchive',
            'Referrer-Policy': 'no-referrer',
            'X-Content-Type-Options': 'nosniff',
            'Cross-Origin-Resource-Policy': 'same-origin',
            'X-Frame-Options': 'DENY',
            'Cache-Control': key === live ? 'private, no-store' : 'private, max-age=31536000, immutable',
            'Content-Type': { html: 'text/html; charset=utf-8', js: 'application/javascript',
                wasm: 'application/wasm', png: 'image/png', pck: 'application/octet-stream' }[key.split('.').pop()],
        };
        let body = null;
        if (key !== live && !key.endsWith('.png')) headers['Content-Encoding'] = 'gzip';
        if (request.method === 'GET') {
            // All requests stay under the same bookmark, including deferred audio worklets.
            body = key === live ? (await file.text()).replaceAll('/objects/', 'objects/') : file.body;
        }
        return new Response(body, { headers, encodeBody: 'manual' });
    },
};
