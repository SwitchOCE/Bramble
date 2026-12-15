// The page pins every request, including worklets loaded after a promotion.
async function startGame({ onProgress }) {
    // Godot sets the window title to the project name when the engine starts.
    const releaseTitle = document.title;
    const total = GODOT_CONFIG.fileSizes['index.pck'];
    const engine = new Engine({ ...GODOT_CONFIG, executable });
    let loaded = 0;
    const read = async (url) => {
        const response = await fetch(url, { redirect: 'error' });
        if (!response.ok) throw new Error('Could not load Bramble. Refresh to try again.');
        const data = new Uint8Array(await response.arrayBuffer());
        loaded += data.length;
        onProgress(loaded, total);
        return data;
    };
    const [chunks] = await Promise.all([Promise.all(parts.map(read)), engine.init(executable)]);
    if (loaded !== total) throw new Error('Incomplete game download. Refresh to try again.');
    const pack = new Uint8Array(total);
    let offset = 0;
    for (const chunk of chunks) {
        pack.set(chunk, offset);
        offset += chunk.length;
    }
    await engine.preloadFile(pack, 'index.pck');
    await engine.start({ args: ['--main-pack', 'index.pck', ...GODOT_CONFIG.args] });
    document.title = releaseTitle;
}
