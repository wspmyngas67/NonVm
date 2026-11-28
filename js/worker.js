import { LuaFactory } from '../assets/index.min.js';
const factory = new LuaFactory('../assets/liblua5.1.wasm');
let lua = null;
async function loadLuaFile(path) {
    const res = await fetch(path);
    if (!res.ok) throw new Error(`Failed to load ${path} (HTTP ${res.status})`);
    return await res.text();
}
async function loadPrometheus() {
    const baseUrl = 'https://raw.githubusercontent.com/prometheus-lua/Prometheus/main/src/';
    const files = [
        'parser.lua',
        'generator.lua',
        'steps/Constants.lua',
        'steps/AntiTamper.lua',
        'steps/Vmify.lua',
        'steps/ControlFlow.lua',
        'steps/EncryptStrings.lua'
    ];
    let combinedCode = "";
    for (const f of files) {
        const res = await fetch(baseUrl + f);
        if (!res.ok) throw new Error(`Failed to fetch Prometheus ${f}`);
        let code = await res.text();
        code = code.replace(/local\s+\w+\s*=\s*require\([^)]+\)/g, '');
        combinedCode += code + "\n\n";
    }
    combinedCode += `
_G.prometheus_obfuscate = function(src)
    local ast = Prometheus.Parse(src) 
    local steps = {
        Prometheus.Steps.Constants,
        Prometheus.Steps.EncryptStrings,
        Prometheus.Steps.ControlFlow,
        Prometheus.Steps.Vmify
    }
    for _, step in ipairs(steps) do
        ast = step(ast)
    end
    return Prometheus.Generate(ast)
end
    `;
    return combinedCode;
}

async function init() {
    try {
        lua = await factory.createEngine();
        const localFiles = [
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

        for (const f of localFiles) {
            const code = await loadLuaFile(f);
            await lua.doString(code);
        }
        const promCode = await loadPrometheus();
        await lua.doString(promCode);

        self.postMessage({ type: 'ready' });
    } catch (err) {
        console.error("Worker Init Error:", err);
        self.postMessage({ type: 'error', message: err.toString() });
    }
}
