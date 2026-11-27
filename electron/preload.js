const { contextBridge, ipcRenderer } = require("electron");

contextBridge.exposeInMainWorld("petApi", {
  isElectron: true,
  quit() {
    return ipcRenderer.invoke("pet:quit");
  },
  setState(state) {
    ipcRenderer.invoke("pet:set-state", state);
  },
  setPanelOpen(open) {
    ipcRenderer.invoke("pet:set-panel-open", open);
  },
  setAlwaysOnTop(top) {
    ipcRenderer.invoke("pet:set-always-on-top", top);
  },
  setWindowHeight(h) {
    ipcRenderer.invoke("pet:set-window-height", h);
  },
  stabilizeLayout() {
    ipcRenderer.invoke("pet:stabilize-layout");
  },
  onMenuAction(callback) {
    const subscription = (_event, data) => callback(data);
    ipcRenderer.on("pet-menu-action", subscription);
    return () => ipcRenderer.removeListener("pet-menu-action", subscription);
  },
  getConfig() {
    return ipcRenderer.invoke("pet:get-config");
  },
  saveProfile(profile) {
    return ipcRenderer.invoke("pet:save-profile", profile);
  },
  deleteProfile(id) {
    return ipcRenderer.invoke("pet:delete-profile", id);
  },
  setActiveProfile(id) {
    return ipcRenderer.invoke("pet:set-active-profile", id);
  },
  setEffort(level) {
    return ipcRenderer.invoke("pet:set-effort", level);
  },
  listModels(options) {
    return ipcRenderer.invoke("pet:list-models", options);
  },
  testProfile(options) {
    return ipcRenderer.invoke("pet:test-profile", options);
  },
  saveSearch(options) {
    return ipcRenderer.invoke("pet:save-search", options);
  },
  testSearch(options) {
    return ipcRenderer.invoke("pet:test-search", options);
  },
  chat(options) {
    return ipcRenderer.invoke("pet:chat", options);
  },
  search(options) {
    return ipcRenderer.invoke("pet:search", options);
  },
  captureScreen(scope = "window") {
    return ipcRenderer.invoke("pet:capture-screen", { scope });
  },
  onChatChunk(callback) {
    const subscription = (_event, content) => callback(content);
    ipcRenderer.on("pet:chat-chunk", subscription);
    return () => ipcRenderer.removeListener("pet:chat-chunk", subscription);
  },
  loadFile() {
    return ipcRenderer.invoke("pet:load-file");
  },
  loadImage() {
    return ipcRenderer.invoke("pet:load-image");
  },
  readFile(filePath) {
    return ipcRenderer.invoke("pet:read-file", filePath);
  },
  openBrowser() {
    return ipcRenderer.invoke("pet:open-browser");
  },
  closeBrowser() {
    return ipcRenderer.invoke("pet:close-browser");
  },
  addMessage(msg) {
    return ipcRenderer.invoke("pet:add-message", msg);
  },
  syncReminders(reminders) {
    return ipcRenderer.invoke("pet:sync-reminders", reminders);
  },
  syncSchedule(schedule) {
    return ipcRenderer.invoke("pet:sync-schedule", schedule);
  },
  syncTodos(todos) {
    return ipcRenderer.invoke("pet:sync-todos", todos);
  },
  notifyReminder(options) {
    return ipcRenderer.invoke("pet:notify-reminder", options);
  },
  addKnowledgeFile(file) {
    return ipcRenderer.invoke("pet:add-knowledge-file", file);
  },
  removeKnowledgeFile(name) {
    return ipcRenderer.invoke("pet:remove-knowledge-file", name);
  },
  getSharedState() {
    return ipcRenderer.invoke("pet:get-shared-state");
  },
  clearChat() {
    return ipcRenderer.invoke("pet:clear-chat");
  },
  onSyncMessages(callback) {
    const subscription = (_event, data) => callback(data);
    ipcRenderer.on("pet:sync-messages", subscription);
    return () => ipcRenderer.removeListener("pet:sync-messages", subscription);
  },
  onRemoteMessage(callback) {
    const subscription = (_event, msg) => callback(msg);
    ipcRenderer.on("pet:remote-message", subscription);
    return () => ipcRenderer.removeListener("pet:remote-message", subscription);
  },
  onSelectionAsk(callback) {
    const subscription = (_event, text) => callback(text);
    ipcRenderer.on("pet:selection-ask", subscription);
    return () => ipcRenderer.removeListener("pet:selection-ask", subscription);
  },
  onRemoteKnowledgeFile(callback) {
    const subscription = (_event, file) => callback(file);
    ipcRenderer.on("pet:remote-knowledge-file", subscription);
    return () => ipcRenderer.removeListener("pet:remote-knowledge-file", subscription);
  },
  onRemoteRemoveFile(callback) {
    const subscription = (_event, name) => callback(name);
    ipcRenderer.on("pet:remote-remove-file", subscription);
    return () => ipcRenderer.removeListener("pet:remote-remove-file", subscription);
  },
  onProactiveNudge(callback) {
    const subscription = () => callback();
    ipcRenderer.on("pet:proactive-nudge", subscription);
    return () => ipcRenderer.removeListener("pet:proactive-nudge", subscription);
  },
  onReminderEvent(callback) {
    const subscription = (_event, data) => callback(data);
    ipcRenderer.on("pet:reminder-event", subscription);
    return () => ipcRenderer.removeListener("pet:reminder-event", subscription);
  },
  notify(options) {
    // Use renderer-side Notification API which properly handles macOS permission flow
    if (typeof Notification !== "undefined" && Notification.permission !== "denied") {
      Notification.requestPermission().then(() => {
        new Notification(options.title || "Amadeus", { body: options.body || "" });
      });
      return true;
    }
    // Fallback to main process
    return ipcRenderer.invoke("pet:notify", options);
  }
});
