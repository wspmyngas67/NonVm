const inputEl = document.getElementById('input');
const outputEl = document.getElementById('output');
const btn = document.getElementById('obfuscate-btn');
const copyBtn = document.getElementById('copy-btn');

let worker;
let isReady = false;

try {
    // Since app.js is in /web/, worker.js is in /js/
    worker = new Worker('../js/worker.js', { type: 'module' });
} catch (e) {
    outputEl.value = "Failed to create Worker: " + e.message;
}

if (worker) {
    worker.onerror = (e) => {
        // This catches catastrophic Worker failures (like syntax errors)
        outputEl.value = `Worker Error: ${e.message}\nFile: ${e.filename}:${e.lineno}`;
        btn.innerText = 'Obfuscate (Error)';
        btn.disabled = false;
    };

    worker.onmessage = (e) => {
        if (e.data.type === 'ready') {
            isReady = true;
            btn.innerText = 'Obfuscate';
            btn.disabled = false;
        } else if (e.data.type === 'result') {
            outputEl.value = e.data.result;
            copyBtn.style.display = 'block';
            btn.innerText = 'Obfuscate';
            btn.disabled = false;
        } else if (e.data.type === 'error') {
            outputEl.value = `Lua Error: ${e.data.message}`;
            btn.innerText = 'Obfuscate';
            btn.disabled = false;
        }
    };
}

btn.addEventListener('click', () => {
    if (!isReady) return;
    const code = inputEl.value;
    if (!code.trim()) return;
    
    btn.innerText = 'Obfuscating...';
    btn.disabled = true;
    outputEl.value = '';
    copyBtn.style.display = 'none';
    
    worker.postMessage({ type: 'obfuscate', code });
});

copyBtn.addEventListener('click', () => {
    outputEl.select();
    document.execCommand('copy');
    copyBtn.innerText = 'Copied!';
    setTimeout(() => copyBtn.innerText = 'Copy', 2000);
});
