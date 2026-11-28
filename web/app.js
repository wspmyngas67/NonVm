const inputEl = document.getElementById('input');
const outputEl = document.getElementById('output');
const btn = document.getElementById('obfuscate-btn');
const copyBtn = document.getElementById('copy-btn');

const worker = new Worker('../js/worker.js', { type: 'module' });
let isReady = false;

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
        outputEl.value = `Error: ${e.data.message}\n\nCheck browser console for details.`;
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
    worker.postMessage({ type: 'obfuscate', code });
});

copyBtn.addEventListener('click', () => {
    outputEl.select();
    document.execCommand('copy');
    copyBtn.innerText = 'Copied!';
    setTimeout(() => copyBtn.innerText = 'Copy', 2000);
});
