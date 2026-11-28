// Load local Wasmoon as a classic script (importScripts works in Workers)
try {
    importScripts('../assets/index.min.js');
} catch (e) {
    self.postMessage({ type: 'error', message: "Failed to load local Wasmoon: " + e.message });
}

async function startWorker() {
    try {
        self.postMessage({ type: 'status', msg: "1. Worker started. Wasmoon loaded locally." });

        // Check if LuaFactory was exposed globally
        if (typeof LuaFactory === 'undefined') {
            throw new Error("LuaFactory is not defined. The local index.min.js may not be a proper browser build.");
        }

        self.postMessage({ type: 'status', msg: "2. LuaFactory found. Initializing VM..." });

        // Initialize the factory. 
        // Note: If your index.min.js expects a .wasm path, pass it here:
        const factory = new LuaFactory('../assets/liblua5.1.wasm');
        const lua = await factory.createEngine();

        self.postMessage({ type: 'status', msg: "3. Lua VM created. Loading scripts..." });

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

        self.postMessage({ type: 'status', msg: "4. All scripts loaded. Ready!" });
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
