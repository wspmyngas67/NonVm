console.log("Worker script started.");

self.onmessage = (e) => {
    console.log("Worker received:", e.data);
    if (e.data.type === 'test') {
        self.postMessage({ type: 'result', result: "SUCCESS! The Worker is alive and communicating." });
    }
};

// Tell the UI we are ready
self.postMessage({ type: 'status', msg: "Worker script loaded. Waiting for test message..." });
