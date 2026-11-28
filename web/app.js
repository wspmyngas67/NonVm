const inputEl = document.getElementById('input');
const outputEl = document.getElementById('output');
const btn = document.getElementById('obfuscate-btn');
const copyBtn = document.getElementById('copy-btn');

// Create standard worker (NO { type: 'module' })
const worker = new Worker('worker.js');
let isReady = false;

worker.onerror = (e) => {
    outputEl.value = `Worker Crash:\nMessage: ${e.message}\nFile: ${e.filename}\nLine: ${e.lineno}`;
    btn.innerText = 'Error';
};

worker.onmessage = (e) => {
    if (e.data.type === 'status') {
        outputEl.value += e.data.msg + "\n";
    } else if (e.data.type === 'ready') {
        isReady = true;
        btn.innerText = 'Obfuscate';
        btn.disabled = false;
    } else if (e.data.type === 'result') {
        outputEl.value = e.data.result;
        copyBtn.style.display = 'block';
        btn.innerText = 'Obfuscate';
        btn.disabled = false;
    } else if (e.data.type === 'error') {
        outputEl.value += "\n" + e.data.message;
        btn.innerText = 'Obfuscate';
        btn.disabled = false;
    }
};

btn.innerText = 'Loading VM...';
btn.disabled = true;
outputEl.value = "Starting...\n";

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
