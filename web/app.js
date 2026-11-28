const outputEl = document.getElementById('output');
const btn = document.getElementById('obfuscate-btn');

// Point exactly to the js folder (up one level from web/)
const worker = new Worker('../js/worker.js', { type: 'module' });

worker.onerror = (e) => {
    outputEl.value = `CRITICAL WORKER ERROR:\nMessage: ${e.message}\nFilename: ${e.filename}\nLine: ${e.lineno}`;
    btn.innerText = 'Error';
};

worker.onmessage = (e) => {
    if (e.data.type === 'status') {
        outputEl.value = e.data.msg;
    } else if (e.data.type === 'result') {
        outputEl.value = e.data.result;
        btn.innerText = 'Obfuscate';
        btn.disabled = false;
    }
};

// Test the connection immediately on page load
outputEl.value = "Creating worker...";
btn.innerText = 'Waiting...';
btn.disabled = true;

// Send a test message after 1 second to ensure worker is ready
setTimeout(() => {
    if (worker) {
        worker.postMessage({ type: 'test' });
    }
}, 1000);
