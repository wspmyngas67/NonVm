// 1. Create a fake CommonJS environment for your local file
self.exports = {};
self.module = { exports: self.exports };

// 2. Load your local Wasmoon file
try {
    importScripts('../assets/index.min.js');
} catch (e) {
    self.postMessage({ type: 'error', message: "Failed to load local Wasmoon: " + e.message });
}

async function startWorker() {
    try {
        // 3. Find LuaFactory in either the global scope or the fake exports
        const LuaFactory = self.LuaFactory || (self.exports && self.exports.LuaFactory);

        if (!LuaFactory) {
            throw new Error("LuaFactory not found. The file loaded, but didn't export it.");
        }

        self.postMessage({ type: 'status', msg: "1. Wasmoon loaded. Initializing VM..." });

        // 4. Use your local .wasm file
        const factory = new LuaFactory('../assets/liblua5.1.wasm');
        const lua = await factory.createEngine();

        self.postMessage({ type: 'status', msg: "2. Lua VM created. Loading scripts..." });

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
            const res = await fetch('../' + f);
            if (!res.ok) throw new Error(`Failed to load ${f} (HTTP ${res.status})`);
            const code = await res.text();
            await lua.doString(code);
        }

        self.postMessage({ type: 'status', msg: "3. All scripts loaded. Ready!" });
        self.postMessage({ type: 'ready' });

        self.onmessage = async (e) => {
            if (e.data.type === 'obfuscate') {
                try {
                    lua.global.set('__js_input', e.data.code);
                    const result = await lua.doString(`
                        local out = obfuscate(__js_input)
                        return out
                    `);
                    self.postMessage({ type: 'result', result: result });
                } catch (luaErr) {
                    self.postMessage({ type: 'error', message: "Lua Error: " + luaErr.toString() });
                }
            }
        };

    } catch (err) {
        self.postMessage({ type: 'error', message: "Worker Init Failed: " + err.toString() });
    }
}

startWorker();
