// We use dynamic import inside a try/catch to catch missing file errors
async function startWorker() {
    try {
        self.postMessage({ type: 'status', msg: "1. Worker started. Loading Wasmoon..." });

        // 1. Load Wasmoon JS from assets folder (up one level)
        const wasmoonModule = await import('../assets/index.min.js');
        const LuaFactory = wasmoonModule.LuaFactory;

        self.postMessage({ type: 'status', msg: "2. Wasmoon JS loaded. Initializing .wasm..." });

        // 2. Initialize the Lua 5.1 factory
        const factory = new LuaFactory('../assets/liblua5.1.wasm');
        const lua = await factory.createEngine();

        self.postMessage({ type: 'status', msg: "3. Lua 5.1 VM created. Loading Lua scripts..." });

        // 3. Load all our custom Lua files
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
            // Fetch from root (up one level from /web/)
            const res = await fetch('../' + f);
            if (!res.ok) throw new Error(`Failed to load ${f} (HTTP ${res.status})`);
            const code = await res.text();
            
            // Execute the Lua script in the VM
            await lua.doString(code);
        }

        self.postMessage({ type: 'status', msg: "4. All Lua scripts loaded. Ready!" });

        // 4. Tell the UI we are ready to obfuscate
        self.postMessage({ type: 'ready' });

        // 5. Handle the obfuscation request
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
        // If ANYTHING fails (fetch, import, wasm init), catch it and send to UI
        self.postMessage({ type: 'error', message: "Worker Init Failed: " + err.toString() });
    }
}

// Start the process
startWorker();
