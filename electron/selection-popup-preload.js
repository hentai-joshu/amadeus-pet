const { contextBridge, ipcRenderer } = require("electron");

contextBridge.exposeInMainWorld("selectionApi", {
  onData(callback) {
    const subscription = (_event, data) => callback(data);
    ipcRenderer.on("selection:data", subscription);
    return () => ipcRenderer.removeListener("selection:data", subscription);
  },
  translate() {
    return ipcRenderer.invoke("selection:translate");
  },
  summarize() {
    return ipcRenderer.invoke("selection:summarize");
  },
  ask() {
    return ipcRenderer.invoke("selection:ask");
  },
  onTaskChunk(callback) {
    const subscription = (_event, data) => callback(data);
    ipcRenderer.on("selection:task-chunk", subscription);
    return () => ipcRenderer.removeListener("selection:task-chunk", subscription);
  },
  onTaskDone(callback) {
    const subscription = (_event, data) => callback(data);
    ipcRenderer.on("selection:task-done", subscription);
    return () => ipcRenderer.removeListener("selection:task-done", subscription);
  },
  resize(height) {
    return ipcRenderer.invoke("selection:resize", height);
  },
  close() {
    return ipcRenderer.invoke("selection:close");
  },
  copy(text) {
    return ipcRenderer.invoke("selection:copy", text);
  }
});
