param([int]$ProcId, [string]$Seq, [string]$Shot)
# Seq: semicolon-separated tokens; each token = hex VK codes joined by '+' (combo)
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class K {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int max);
  [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint vk, uint map);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
}
"@
$p = Get-Process -Id $ProcId
[K]::keybd_event(0x12, 0x38, 0, [UIntPtr]::Zero)
[K]::keybd_event(0x12, 0x38, 2, [UIntPtr]::Zero)
[K]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 700
$sb = New-Object System.Text.StringBuilder 256
[K]::GetWindowText([K]::GetForegroundWindow(), $sb, 256) | Out-Null
Write-Output ("FG_WINDOW=" + $sb.ToString())
foreach ($tok in $Seq.Split(';')) {
  $vks = @($tok.Split('+') | ForEach-Object { [Convert]::ToUInt32($_, 16) })
  foreach ($vk in $vks) {
    $scan = [K]::MapVirtualKey($vk, 0)
    [K]::keybd_event([byte]$vk, [byte]$scan, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 100
  }
  [array]::Reverse($vks)
  foreach ($vk in $vks) {
    $scan = [K]::MapVirtualKey($vk, 0)
    [K]::keybd_event([byte]$vk, [byte]$scan, 2, [UIntPtr]::Zero)
  }
  Start-Sleep -Milliseconds 500
}
if ($Shot) { devecocli ui screenshot --device "127.0.0.1:5555" --path $Shot }
