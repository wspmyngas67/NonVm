// Since the worker is in /web/, we need to go up one level to find /assets/
const ASSET_PATH = '../assets';

async function init() {
    try {
        // Load the Wasmoon wrapper dynamically
        // (If this fails, we send the error to the UI instead of crashing silently)
        const module = await import(`${ASSET_PATH}/index.min.js`);
        const LuaFactory = module.LuaFactory;
        
        const factory = new LuaFactory(`${ASSET_PATH}/liblua5.1.wasm`);
        const lua = await factory.createEngine();
        
        // Fetch Lua files from the root /lua/ folder
        const files = [
            'lua/nonvm/banner.lua',
            'lua/nonvm/base36.lua',
            'lua/nonvm/xor.lua',
            'lua/nonvm/wrapper.lua',
            'lua/passes/00_parse.lua',
            'lua/passes/10_controlflow.lua',
            'lua/passes/20_constants.lua',
            'lua/passes/30_vmgen.lua',
            'lua/passes/40_vmstub.lua',
            'lua/passes/50_minify.lua',
            'lua/main.lua'
        ];

        for (const f of files) {
            const res = await fetch(`../${f}`);
            if (!res.ok) throw new Error(`Failed to load ${f}`);
            const code = await res.text();
            await lua.doString(code);
        }

        // Tell UI we are ready
        self.postMessage({ type: 'ready' });

        // Handle obfuscation requests
        self.onmessage = async (e) => {
            if (e.data.type === 'obfuscate') {
                try {
                    lua.global.set('__js_input', e.data.code);
                    const result = await lua.doString(`
                        local out = obfuscate(__js_input)
                        return out
                    `);
                    self.postMessage({ type: 'result', result: result });
                } catch (err) {
                    self.postMessage({ type: 'error', message: err.toString() });
                }
            }
        };

    } catch (err) {
        // Send the exact error back to the UI
        self.postMessage({ type: 'error', message: "INIT FAILED: " + err.toString() });
    }
}

init();
