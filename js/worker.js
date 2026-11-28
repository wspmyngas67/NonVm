import { LuaFactory } from '../assets/index.min.js';

const factory = new LuaFactory('../assets/liblua5.1.wasm');
let lua = null;

async function loadLuaFile(path) {
    const res = await fetch(path);
    if (!res.ok) throw new Error(`Failed to load ${path} (HTTP ${res.status})`);
    return await res.text();
}

async function init() {
    try {
        lua = await factory.createEngine();
        
        const files = [
            'lua/config.lua',
            'lua/ironbrew/banner.lua',
            'lua/ironbrew/base36.lua',
            'lua/ironbrew/xor.lua',
            'lua/ironbrew/wrapper.lua',
            'lua/passes/00_parse.lua',
            'lua/passes/10_controlflow.lua',
            'lua/passes/20_constants.lua',
            'lua/passes/30_vmgen.lua',
            'lua/passes/40_vmstub.lua',
            'lua/passes/50_minify.lua',
            'lua/main.lua'
        ];

        for (const f of files) {
            const code = await loadLuaFile(f);
            await lua.doString(code);
        }

        self.postMessage({ type: 'ready' });
    } catch (err) {
        console.error("Worker Init Error:", err);
        self.postMessage({ type: 'error', message: err.toString() });
    }
}

init();

self.onmessage = async (e) => {
    if (e.data.type === 'obfuscate') {
        try {
            lua.global.set('__js_input', e.data.code);
            
            // Call our Lua orchestrator (no preset needed anymore)
            const result = await lua.doString(`
                local out = obfuscate(__js_input)
                return out
            `);
            
            self.postMessage({ type: 'result', result: result });
        } catch (err) {
            console.error("Obfuscation Error:", err);
            self.postMessage({ type: 'error', message: err.toString() });
        }
    }
};
