#########################################################################################################################################################################################
#
# rodShell Scripts.ps1
#
# [load this into your powershell session by running ". .\rodShellModule.ps1" MIND THE SPCACE, POWERSHELL IS SENSITIVE AS FUCK]
#
#########################################################################################################################################################################################
#
# This takes the powershell window and pins it to the foreground
#
function pinPS {
     Add-Type @"
     using System;
     using System.Runtime.InteropServices;

     public class WinAPI2
     {
     [DllImport("user32.dll")]
     public static extern IntPtr GetForegroundWindow();

     [DllImport("user32.dll")]
     public static extern bool SetWindowPos(
          IntPtr hWnd,
          IntPtr hWndInsertAfter,
          int X,
          int Y,
          int cx,
          int cy,
          uint uFlags
     );
     }
"@
     $hwnd = [WinAPI2]::GetForegroundWindow()
     [WinAPI2]::SetWindowPos(
     $hwnd,
     [IntPtr](-1),
     0,
     0,
     0,
     0,
     0x0001 -bor 0x0002
     )
}

#########################################################################################################################################################################################
#
# Print first 20 Processes in Memory Usage (descending)
#
function listProc {
     Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 20 ProcessName, Id, @{Name="Memory (MB)"; Expression={[math]::Round($_.WorkingSet64 / 1MB, 2)}}
}
#########################################################################################################################################################################################
#
# NetScanner (quick)
