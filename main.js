const { app, BrowserWindow, Menu, ipcMain } = require('electron');
const { spawn } = require('child_process');
const fs = require('fs'), path = require('path'), os = require('os');
app.commandLine.appendSwitch('autoplay-policy', 'no-user-gesture-required');
let win, proc = null, stopFile = null, stopRequested = false;
const boundedInt = (value, fallback, min, max) => {
  const number = Number(value);
  return Number.isFinite(number) ? Math.min(max, Math.max(min, Math.round(number))) : fallback;
};
function createWindow() {
  win = new BrowserWindow({ width: 1200, height: 800, title: 'Notaku', autoHideMenuBar: true, backgroundColor: '#0f2a33',
    webPreferences: { preload: path.join(__dirname, 'preload.js') } });
  Menu.setApplicationMenu(null);
  win.loadFile('index.html');
}
const say = m => win && !win.isDestroyed() && win.webContents.send('auto-status', m);
ipcMain.handle('auto-start', (e, text, bpm, delay, humanize) => {
  if (process.platform !== 'win32') return 'Fitur ini hanya untuk Windows.';
  if (proc) return 'Pemutar otomatis masih berjalan.';
  if (typeof text !== 'string' || !text.trim()) return 'Sheet kosong. Tempel sheet dulu.';
  const dir = app.isPackaged ? path.join(process.resourcesPath, 'auto') : path.join(__dirname, 'auto');
  const sheet = path.join(os.tmpdir(), 'notaku_sheet.txt');
  const runStopFile = path.join(os.tmpdir(), `notaku_stop_${process.pid}_${Date.now()}.txt`);
  try {
    fs.writeFileSync(sheet, text, 'utf8');
    const child = spawn('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(dir, 'NotakuAuto.ps1'),
      '-Sheet', sheet, '-Bpm', String(boundedInt(bpm, 92, 40, 220)), '-Delay', String(boundedInt(delay, 5, 0, 30)),
      '-StopFile', runStopFile, '-Humanize', String(boundedInt(humanize, 40, 0, 100))], { windowsHide: true });
    proc = child;
    stopFile = runStopFile;
    stopRequested = false;
    const out = d => {
      for (const line of String(d).split(/\r?\n/).filter(Boolean)) {
        if (/^Dihentikan/.test(line)) stopRequested = true;
        say('Auto: ' + line);
      }
    };
    child.stdout.on('data', out);
    child.stderr.on('data', out);
    child.on('error', error => say('Auto: gagal menjalankan PowerShell: ' + error.message));
    child.on('close', (code, signal) => {
      const wasStopped = stopRequested;
      if (proc === child) proc = null;
      if (stopFile === runStopFile) stopFile = null;
      if (proc === null) stopRequested = false;
      try { fs.unlinkSync(runStopFile); } catch (_) {}
      if (wasStopped) say('Auto: dihentikan.');
      else if (code === 0) say('Auto: selesai.');
      else if (signal) say(`Auto: proses dihentikan (${signal}).`);
      else say(`Auto: gagal (kode keluar ${code}). Periksa sheet dan coba lagi.`);
    });
  } catch (error) {
    try { fs.unlinkSync(runStopFile); } catch (_) {}
    if (proc === null) stopFile = null;
    return 'Gagal memulai pemutar otomatis: ' + error.message;
  }
  return 'Dimulai. Klik jendela game sekarang. Tekan F8 untuk berhenti.';
});
ipcMain.handle('auto-stop', () => {
  if (!proc) return 'Tidak ada pemutar yang berjalan.';
  stopRequested = true;
  if (stopFile) fs.writeFileSync(stopFile, 'stop', 'utf8');
  const current = proc;
  setTimeout(() => {
    if (proc === current) current.kill();
  }, 1000);
  return 'Dihentikan.';
});
app.whenReady().then(createWindow);
app.on('window-all-closed', () => {
  if (!proc) return app.quit();
  if (stopFile) fs.writeFileSync(stopFile, 'stop', 'utf8');
  setTimeout(() => {
    if (proc) proc.kill();
    app.quit();
  }, 1000);
});
