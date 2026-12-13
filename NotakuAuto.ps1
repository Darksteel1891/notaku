# NotakuAuto - menekan tuts keyboard sesuai sheet gaya Virtual Piano.
# Pakai: powershell -ExecutionPolicy Bypass -File .\NotakuAuto.ps1 -Sheet sheet_creep.txt -Bpm 92 -Delay 5
# Setelah dijalankan, klik jendela game piano Anda sebelum hitung mundur habis.
# Tekan F8 kapan saja untuk berhenti.
param([string]$Sheet = "sheet_creep.txt", [int]$Bpm = 92, [int]$Delay = 5, [string]$StopFile = "", [int]$Humanize = 40)

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class NK {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint code, uint type);
  [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey);
  [DllImport("winmm.dll")] public static extern uint timeBeginPeriod(uint period);
  [DllImport("winmm.dll")] public static extern uint timeEndPeriod(uint period);
}
"@

function Send-Vk([int]$vk, [bool]$up) {
  $sc = [NK]::MapVirtualKey($vk, 0)
  $f = 8                       # KEYEVENTF_SCANCODE
  if ($up) { $f = $f -bor 2 }  # KEYEVENTF_KEYUP
  [NK]::keybd_event(0, [byte]$sc, $f, [UIntPtr]::Zero)
}

function Wait-Until([Diagnostics.Stopwatch]$sw, [double]$seconds) {
  $remaining = $seconds - $sw.Elapsed.TotalSeconds
  while ($remaining -gt 0.012) {
    if ([NK]::GetAsyncKeyState(0x77) -band 0x8000) { return $false }
    if ($StopFile -and (Test-Path -LiteralPath $StopFile)) { return $false }
    Start-Sleep -Milliseconds 2
    $remaining = $seconds - $sw.Elapsed.TotalSeconds
  }
  while ($sw.Elapsed.TotalSeconds -lt $seconds) {
    if ([NK]::GetAsyncKeyState(0x77) -band 0x8000) { return $false }
    if ($StopFile -and (Test-Path -LiteralPath $StopFile)) { return $false }
  }
  return $true
}

$SH = '!@#$%^&*()'
$DG = '1234567890'
$VALID = '1234567890qwertyuiopasdfghjklzxcvbnm'
$DASH = "<dash>"

function Get-Key([char]$c) {
  $shift = $false
  $i = $SH.IndexOf($c)
  if ($i -ge 0) { $c = $DG[$i]; $shift = $true }
  elseif ([char]::IsUpper($c)) { $c = [char]::ToLower($c); $shift = $true }
  if ($VALID.IndexOf($c) -lt 0) { return $null }
  return @{ Vk = [int][char]::ToUpper($c); Shift = $shift }
}

$Bpm = [math]::Max(40, [math]::Min(220, $Bpm))
$Delay = [math]::Max(0, [math]::Min(30, $Delay))
$E = 30.0 / $Bpm
$t = 0.0
$events = New-Object System.Collections.ArrayList
if (-not (Test-Path -LiteralPath $Sheet -PathType Leaf)) {
  Write-Error "File sheet tidak ditemukan: $Sheet"
  exit 1
}
$text = Get-Content -Raw -Encoding UTF8 $Sheet
foreach ($line in ($text -split "`n")) {
  foreach ($gr in ($line.Trim() -split '\s+')) {
    if (-not $gr) { continue }
    $tk = New-Object System.Collections.ArrayList
    $i = 0
    while ($i -lt $gr.Length) {
      $c = $gr[$i]
      if ($c -eq '[') {
        $j = $gr.IndexOf(']', $i)
        if ($j -gt $i) { [void]$tk.Add($gr.Substring($i + 1, $j - $i - 1)); $i = $j + 1 } else { $i++ }
      } elseif ($c -eq '-') { [void]$tk.Add($DASH); $i++ }
      else { [void]$tk.Add([string]$c); $i++ }
    }
    $hd = $tk.Contains($DASH)
    $n = $tk.Count
    if ($hd) { $d = $E } else { $d = [math]::Ceiling($n / 2.0) * $E / $n }
    foreach ($k in $tk) {
      if ($k -ne $DASH) {
        $keys = @()
        foreach ($ch in $k.ToCharArray()) { $g = Get-Key $ch; if ($g) { $keys += ,$g } }
        if ($keys.Count -gt 0) { [void]$events.Add(@{ T = $t; Keys = $keys }) }
      }
      $t += $d
    }
  }
}

if ($events.Count -eq 0) {
  Write-Error "Sheet tidak berisi not yang dikenali. Periksa format sheet."
  exit 1
}

$Humanize = [math]::Max(0, [math]::Min(100, $Humanize))
$rng = New-Object System.Random
for ($ei = 0; $ei -lt $events.Count; $ei++) {
  $ev = $events[$ei]
  if ($Humanize -gt 0) {
    $jitterSeconds = (($rng.NextDouble() * 2.0) - 1.0) * ([math]::Min(0.012, $E * 0.055)) * ($Humanize / 100.0)
    $newTime = [double]$ev.T + $jitterSeconds
    $lower = 0.0
    if ($ei -gt 0) { $lower = [double]$events[$ei - 1].T }
    if ($newTime -lt $lower) { $newTime = $lower }
    $ev.T = $newTime
  }
}

Write-Host "$($events.Count) ketukan, sekitar $([math]::Round($t)) detik."
[void][NK]::timeBeginPeriod(1)
for ($s = $Delay; $s -gt 0; $s--) {
  if ($StopFile -and (Test-Path -LiteralPath $StopFile)) { [void][NK]::timeEndPeriod(1); Write-Host "Dihentikan."; return }
  if ([NK]::GetAsyncKeyState(0x77) -band 0x8000) { [void][NK]::timeEndPeriod(1); Write-Host "Dihentikan (F8)."; return }
  Write-Host "Mulai dalam $s ... klik jendela game sekarang."
  Start-Sleep -Milliseconds 100
  for ($i = 0; $i -lt 9; $i++) {
    if ($StopFile -and (Test-Path -LiteralPath $StopFile)) { [void][NK]::timeEndPeriod(1); Write-Host "Dihentikan."; return }
    if ([NK]::GetAsyncKeyState(0x77) -band 0x8000) { [void][NK]::timeEndPeriod(1); Write-Host "Dihentikan (F8)."; return }
    Start-Sleep -Milliseconds 100
  }
}

$sw = [Diagnostics.Stopwatch]::StartNew()
$pressedVks = New-Object System.Collections.Generic.HashSet[int]
$shiftPressed = $false

try {
  for ($ei = 0; $ei -lt $events.Count; $ei++) {
    $ev = $events[$ei]
    if (-not (Wait-Until $sw $ev.T)) {
      if ($StopFile -and (Test-Path -LiteralPath $StopFile)) { Write-Host "Dihentikan." }
      else { Write-Host "Dihentikan (F8)." }
      return
    }

    $chordKeys = New-Object System.Collections.Generic.HashSet[string]
    $chordShift = $false
    foreach ($g in $ev.Keys) {
      [void]$chordKeys.Add($g.Vk.ToString())
      if ($g.Shift) { $chordShift = $true }
    }

    $releaseVks = New-Object System.Collections.Generic.List[int]
    foreach ($vk in $pressedVks) {
      if (-not $chordKeys.Contains($vk.ToString())) {
        $releaseVks.Add([int]$vk)
      }
    }
    foreach ($vk in $releaseVks) {
      Send-Vk $vk $true
      [void]$pressedVks.Remove($vk)
    }

    if ($chordShift -and -not $shiftPressed) {
      Send-Vk 0x10 $false
      $shiftPressed = $true
    }
    elseif (-not $chordShift -and $shiftPressed) {
      Send-Vk 0x10 $true
      $shiftPressed = $false
    }

    $chordIndex = 0
    foreach ($vkText in $chordKeys) {
      $vk = [int]$vkText
      if ($pressedVks.Add($vk)) {
        Send-Vk $vk $false
        $chordIndex++
        if ($chordIndex -lt $chordKeys.Count) { Start-Sleep -Milliseconds 1 }
      }
    }
  }
}
finally {
  foreach ($vk in $pressedVks) { Send-Vk $vk $true }
  if ($shiftPressed) { Send-Vk 0x10 $true }
  [void][NK]::timeEndPeriod(1)
}
Write-Host "Selesai."
