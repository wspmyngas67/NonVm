const inputEl = document.getElementById('input');
const outputEl = document.getElementById('output');
const btn = document.getElementById('obfuscate-btn');
const copyBtn = document.getElementById('copy-btn');

// 1. Define the worker code as a string (no importScripts needed)
const workerCode = `
self.onmessage = async (e) => {
    if (e.data.type === 'obfuscate') {
        try {
            const { LuaFactory, code } = e.data;
            
            self.postMessage({ type: 'status', msg: "Initializing VM..." });
            
            // Use the LuaFactory passed from the main thread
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
`;

// 2. Create a Blob URL for the worker
const blob = new Blob([workerCode], { type: 'application/javascript' });
const worker = new Worker(URL.createObjectURL(blob));

let isReady = false;

// Enable the button once the main window loads
window.onload = () => {
    if (window.LuaFactory || window.exports?.LuaFactory) {
        isReady = true;
        btn.innerText = 'Obfuscate';
        btn.disabled = false;
        outputEl.value = "Ready.";
    } else {
        outputEl.value = "Error: LuaFactory not found in main window. Check index.min.js.";
        btn.innerText = 'Error';
    }
};

worker.onerror = (e) => {
    outputEl.value = `Worker Crash: ${e.message}`;
    btn.innerText = 'Obfuscate';
    btn.disabled = false;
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
    
    // Pass the factory from the main thread to the worker
    const LuaFactory = window.LuaFactory || (window.exports && window.exports.LuaFactory);
    
    worker.postMessage({ 
        type: 'obfuscate', 
        code: code, 
        LuaFactory: LuaFactory 
    });
});

copyBtn.addEventListener('click', () => {
    outputEl.select();
    document.execCommand('copy');
    copyBtn.innerText = 'Copied!';
    setTimeout(() => copyBtn.innerText = 'Copy', 2000);
});
