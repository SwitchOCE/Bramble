import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import test from 'node:test';
import worker from './worker.mjs';

const play = 'a'.repeat(64);
const deploy = 'b'.repeat(64);
const asset = 'objects/' + 'c'.repeat(64) + '/index.wasm';
const hash = text => createHash('sha256').update(text).digest('hex');
const env = { HOST: 'play.test', PLAY_HASH: hash(play), DEPLOY_HASH: hash(deploy) };
const request = (path, options, game, host = 'play.test') =>
    worker.fetch(new Request('https://' + host + '/' + path, options), { ...env, GAME: game });

test('missing and incorrect keys, preview hosts and private paths never reach storage', async () => {
    for (const path of ['', asset, deploy + '/', 'deploy/' + asset, play + '/live/index.html',
        play + '/releases/' + 'a'.repeat(40) + '/index.html', play + '/objects/x/index.wasm']) {
        assert.equal((await request(path)).status, 404);
    }
    assert.equal((await request(play + '/', {}, null, 'preview.test')).status, 404);
    assert.equal((await request('deploy/' + asset, { headers: { Authorization: 'Bearer ' + play } })).status, 404);
    assert.equal((await request(play + '/' + asset, { method: 'PUT', body: 'invalid' })).status, 405);
});

test('bookmark pins assets under its own path with a fresh page and private cache', async () => {
    const game = { get: async key => {
        if (key === 'live/index.html') return new Response('"/' + asset + '"');
        if (key === asset) return new Response('encoded');
        return null;
    } };
    const page = await request(play + '/', {}, game);
    assert.equal(await page.text(), '"' + asset + '"');
    assert.match(page.headers.get('Cache-Control'), /no-store/);
    assert.equal(page.headers.get('Referrer-Policy'), 'no-referrer');
    const wasm = await request(play + '/' + asset, {}, game);
    assert.equal(wasm.headers.get('Content-Type'), 'application/wasm');
    assert.equal(wasm.headers.get('Content-Encoding'), 'gzip');
    assert.match(wasm.headers.get('Cache-Control'), /^private, .*immutable/);
    assert.equal((await request(play + '/' + asset.replace('wasm', 'js'), {}, game)).status, 404);
});

test('only conditional writes can move the live page and immutable blobs cannot be replaced', async () => {
    const headers = { Authorization: 'Bearer ' + deploy };
    const put = { method: 'PUT', body: 'new', headers };
    const live = 'deploy/live/index.html';
    assert.equal((await request(live, put)).status, 412);
    headers['If-Match'] = '"abcd"';
    assert.equal((await request('deploy/' + asset, put)).status, 412);
    assert.equal((await request(live, put)).status, 400);
    headers['X-Revision'] = 'f'.repeat(40);
    headers['X-Run'] = '5';
    const game = { put: async (key, body, options) => {
        assert.equal(key, 'live/index.html');
        assert.equal(options.onlyIf.get('If-Match'), '"abcd"');
        assert.equal(options.customMetadata.run, '5');
        return null;
    } };
    assert.equal((await request(live, put, game)).status, 412);
});
