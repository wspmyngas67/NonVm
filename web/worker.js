async function startWorker() {
    try {
        self.postMessage({ type: 'status', msg: "1. Worker started. Loading Wasmoon from ESM..." });

        // Import the module and capture all exports
        const wasmoon = await import('https://esm.sh/wasmoon-lua5.1');
        
        // The constructor might be the default export, or inside LuaFactory
        const LuaFactory = wasmoon.LuaFactory || wasmoon.default?.LuaFactory || wasmoon.default;

        if (!LuaFactory) {
            throw new Error("Could not find LuaFactory in the module exports.");
        }

        self.postMessage({ type: 'status', msg: "2. Wasmoon loaded. Initializing .wasm..." });

        const factory = new LuaFactory('../assets/liblua5.1.wasm');
        const lua = await factory.createEngine();

        self.postMessage({ type: 'status', msg: "3. Lua 5.1 VM created. Loading scripts..." });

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
