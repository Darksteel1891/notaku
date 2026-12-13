const { contextBridge, ipcRenderer } = require('electron');
contextBridge.exposeInMainWorld('notakuAuto', {
  start: (text, bpm, delay, humanize) => ipcRenderer.invoke('auto-start', text, bpm, delay, humanize),
  stop: () => ipcRenderer.invoke('auto-stop'),
  onStatus: cb => ipcRenderer.on('auto-status', (_, m) => cb(m))
});
