# Notaku – open source project (v1.1)
- index.html : aplikasi (piano, pemutar MIDI, sheet, ekspor .mid, panel "Main otomatis" khusus desktop)
- main.js, preload.js : pembungkus Electron + jembatan ke pemutar otomatis
- auto/NotakuAuto.ps1 : menekan tuts keyboard sesuai sheet (Windows PowerShell), F8 untuk berhenti
- installer.nsi : installer Windows (NSIS). NotakuPiano.client.lua : script Roblox Studio.

Web: buka index.html.  Desktop: npm install && npm start.
Installer di Windows: npm install && npm run dist  (hasil di dist/).
Di Linux/macOS: npx electron-builder --win dir --x64, lalu makensis installer.nsi
You can customize the appearance however you like; if you’d prefer to use a different application, just let us know.
