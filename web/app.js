const inputEl = document.getElementById('input');
const outputEl = document.getElementById('output');
const btn = document.getElementById('obfuscate-btn');
const copyBtn = document.getElementById('copy-btn');

const workerCode = `
self.onmessage = async (e) => {
    if (e.data.type === 'obfuscate') {
        try {
            const { code } = e.data;
            
            self.postMessage({ type: 'status', msg: "Initializing VM..." });
            
            // The factory is globally available from the CDN script
            const LuaFactory = self.LuaFactory;
            if (!LuaFactory) throw new Error("LuaFactory still not found in worker.");
            
            // Point to your LOCAL .wasm file (up one level from /web/)
            const factory = new LuaFactory('../assets/liblua5.1.wasm');
            const lua = await factory.createEngine();
            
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
                if (!res.ok) throw new Error('Failed to load ' + f);
                const luaCode = await res.text();
                await lua.doString(luaCode);
            }

            lua.global.set('__js_input', code);
            const result = await lua.doString('local out = obfuscate(__js_input) return out');
            
            self.postMessage({ type: 'result', result: result });
        } catch (err) {
            self.postMessage({ type: 'error', message: err.toString() });
        }
    }
};

// Inject the CDN import into the blob worker so it has LuaFactory too
const cdnScript = "importScripts('https://cdn.jsdelivr.net/npm/wasmoon@1.16.0/dist/index.js');";
const blob = new Blob([cdnScript, workerCode], { type: 'application/javascript' });
const worker = new Worker(URL.createObjectURL(blob));

let isReady = false;

window.onload = () => {
    if (window.LuaFactory) {
        isReady = true;
        btn.innerText = 'Obfuscate';
        btn.disabled = false;
        outputEl.value = "Ready.";
    } else {
        outputEl.value = "Error: LuaFactory not found in main window. CDN might be blocked.";
        btn.innerText = 'Error';
    }
};

worker.onmessage = (e) => {
    if (e.data.type === 'status') {
        outputEl.value = e.data.msg;
    } else if (e.data.type === 'result') {
        outputEl.value = e.data.result;
        copyBtn.style.display = 'block';
        btn.innerText = 'Obfuscate';
        btn.disabled = false;
    } else if (e.data.type === 'error') {
        outputEl.value = `Error: ${e.data.message}`;
        btn.innerText = 'Obfuscate';
        btn.disabled = false;
    }
};

btn.addEventListener('click', () => {
    if (!isReady) return;
    const code = inputEl.value;
    if (!code.trim()) return;
    
    btn.innerText = 'Obfuscating...';
    btn.disabled = true;
    outputEl.value = '';
    copyBtn.style.display = 'none';
    
    worker.postMessage({ type: 'obfuscate', code: code });
});
