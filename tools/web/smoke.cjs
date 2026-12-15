// Exercise the exact exported bytes and Worker paths on loopback, without deployment credentials.
const assert = require('node:assert/strict');
const { createHash, randomBytes } = require('node:crypto');
const fs = require('node:fs/promises');
const http = require('node:http');
const path = require('node:path');
const { chromium } = require('playwright');

async function serve(site) {
    const worker = (await import('./worker.mjs')).default;
    const key = randomBytes(32).toString('hex');
    const env = {
        HOST: 'play.test',
        PLAY_HASH: createHash('sha256').update(key).digest('hex'),
        GAME: {
            async get(name) {
                const file = name === 'live/index.html' ? 'index.html' : name;
                try {
                    return new Response(await fs.readFile(path.join(site, file)));
                } catch (err) {
                    if (err.code === 'ENOENT') return null;
                    throw err;
                }
            },
        },
    };
    const server = http.createServer(async (req, res) => {
        try {
            const reply = await worker.fetch(new Request('https://play.test' + req.url), env);
            res.writeHead(reply.status, Object.fromEntries(reply.headers));
            res.end(Buffer.from(await reply.arrayBuffer()));
        } catch (err) {
            console.error(err.message);
            res.destroy();
        }
    });
    await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
    return { server, url: 'http://127.0.0.1:' + server.address().port + '/' + key + '/' };
}

async function play(browser, url) {
    const errors = [];
    const page = await browser.newPage({ viewport: { width: 640, height: 360 } });
    page.setDefaultTimeout(150000);
    page.on('pageerror', err => errors.push(err.message));
    page.on('response', r => { if (!r.ok()) errors.push('HTTP ' + r.status()); });
    page.on('console', m => {
        if (m.type() === 'error' || /SCRIPT ERROR|ERROR:/.test(m.text())) errors.push(m.text());
    });
    // Inspect samples at the actual destination, after the game's mixer.
    await page.addInitScript(() => {
        const connect = AudioNode.prototype.connect;
        window.audible = false;
        AudioNode.prototype.connect = function (target, ...args) {
            if (target !== this.context.destination) return connect.call(this, target, ...args);
            const analyser = this.context.createAnalyser();
            const data = new Float32Array(analyser.fftSize);
            connect.call(analyser, target);
            const timer = setInterval(() => {
                analyser.getFloatTimeDomainData(data);
                if (data.some(x => Math.abs(x) > 0.0001)) window.audible = true;
                if (window.audible) clearInterval(timer);
            }, 100);
            return connect.call(this, analyser, ...args);
        };
    });
    await page.goto(url);
    const revision = await page.locator('meta[name=revision]').getAttribute('content');
    assert.match(revision, /^[a-f0-9]{40}$/);
    await page.waitForSelector('#status', { state: 'detached' });
    const click = async (x, y) => {
        await page.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))));
        await page.mouse.click(x, y);
    };
    const shop = turn => page.waitForEvent('console', m => m.text() === 'shop trial: shift turn ' + turn);
    await Promise.all([shop(1), click(320, 288)]);
    await page.waitForFunction(() => window.audible);
    console.log('First shop and Web Audio ready', await page.evaluate(() => ({
        ms: Math.round(performance.now()),
        bytes: [...performance.getEntriesByType('navigation'), ...performance.getEntriesByType('resource')]
            .reduce((sum, entry) => sum + entry.transferSize, 0),
    })));
    await page.keyboard.press('Escape');
    await click(320, 149); // Quit to start
    await click(248, 325); // Practice
    await Promise.all([shop(7), click(320, 230)]); // One Bad Apple
    assert.equal(await page.title(), 'Bramble · ' + revision.slice(0, 10));
    assert.deepEqual(errors, []);
    console.log('Practice reached turn 7');
}

async function main() {
    const { server, url } = await serve(process.argv[2]);
    try {
        const browser = await chromium.launch({ args: ['--enable-unsafe-swiftshader'] });
        try {
            await play(browser, url);
        } finally {
            await browser.close();
        }
    } finally {
        server.close();
    }
}

main().catch(err => { console.error(err); process.exitCode = 1; });
