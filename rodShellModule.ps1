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
function get-Scan {
     Get-NetNeighbor
}
#
#########################################################################################################################################################################################
#
# htop for windows with funny color drench, strictly for windows based powershell since it uses C#
#
function htop-lolcat {

Add-Type -TypeDefinition @'
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;

public static class LolcatHtopMetrics
{
    [StructLayout(LayoutKind.Sequential)]
    private struct MEMORYSTATUSEX
    {
        public uint dwLength;
        public uint dwMemoryLoad;
        public ulong ullTotalPhys;
        public ulong ullAvailPhys;
        public ulong ullTotalPageFile;
        public ulong ullAvailPageFile;
        public ulong ullTotalVirtual;
        public ulong ullAvailVirtual;
        public ulong ullAvailExtendedVirtual;
    }

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool GlobalMemoryStatusEx(ref MEMORYSTATUSEX lpBuffer);

    private static readonly object sync = new object();
    private static long previousIdle, previousKernel, previousUser;
    private static bool hasCpuSample = false;

    [DllImport("kernel32.dll")]
    private static extern bool GetSystemTimes(out long idle, out long kernel, out long user);

    public static double GetCpuPercent()
    {
        long idle, kernel, user;
        if (!GetSystemTimes(out idle, out kernel, out user)) return 0.0;

        lock (sync)
        {
            if (!hasCpuSample)
            {
                previousIdle = idle; previousKernel = kernel; previousUser = user;
                hasCpuSample = true;
                Thread.Sleep(250);
                return GetCpuPercent();
            }

            long idleDelta = idle - previousIdle;
            long kernelDelta = kernel - previousKernel;
            long userDelta = user - previousUser;
            long total = kernelDelta + userDelta;
            previousIdle = idle; previousKernel = kernel; previousUser = user;
            if (total <= 0) return 0.0;
            double pct = 100.0 * (total - idleDelta) / total;
            return Math.Max(0.0, Math.Min(100.0, pct));
        }
    }

    public static ulong[] GetMemory()
    {
        MEMORYSTATUSEX m = new MEMORYSTATUSEX();
        m.dwLength = (uint)Marshal.SizeOf(typeof(MEMORYSTATUSEX));
        if (!GlobalMemoryStatusEx(ref m)) return new ulong[] { 0, 0, 0 };
        return new ulong[] { m.ullTotalPhys, m.ullAvailPhys, m.ullTotalPhys - m.ullAvailPhys };
    }
}
'@

# Enable ANSI escape sequences in the classic Windows console host.
$null = Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class LolcatHtopConsole
{
    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern IntPtr GetStdHandle(int nStdHandle);
    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern bool GetConsoleMode(IntPtr hConsoleHandle, out uint lpMode);
    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern bool SetConsoleMode(IntPtr hConsoleHandle, uint dwMode);
}
'@ -ErrorAction SilentlyContinue

$stdoutHandle = [LolcatHtopConsole]::GetStdHandle(-11)
$consoleMode = [uint32]0
if ([LolcatHtopConsole]::GetConsoleMode($stdoutHandle, [ref]$consoleMode)) {
    [void][LolcatHtopConsole]::SetConsoleMode($stdoutHandle, ($consoleMode -bor 0x0004))
}

$esc = [char]27
$script:rainbowPhase = 0.0
function Write-RainbowLine {
    param([string]$Text)
    $sb = New-Object System.Text.StringBuilder
    for ($i = 0; $i -lt $Text.Length; $i++) {
        $h = (Get-Random -Minimum 0 -Maximum 6) * 60.0
        $hi = [int][Math]::Floor($h / 60.0)
        $f = ($h / 60.0) - $hi
        $v = 1.0; $s = 1.0
        $q = $v * (1.0 - $f)
        $t = $v * $f
        switch ($hi) {
            0 { $r=1.0; $g=$t;   $b=0.0 }
            1 { $r=$q;   $g=1.0; $b=0.0 }
            2 { $r=0.0;  $g=1.0; $b=$t }
            3 { $r=0.0;  $g=$q;   $b=1.0 }
            4 { $r=$t;   $g=0.0;  $b=1.0 }
            default { $r=1.0; $g=0.0; $b=$q }
        }
        $rr = [int]([Math]::Max(0,[Math]::Min(255,$r*255)))
        $gg = [int]([Math]::Max(0,[Math]::Min(255,$g*255)))
        $bb = [int]([Math]::Max(0,[Math]::Min(255,$b*255)))
        [void]$sb.Append("${esc}[38;2;$rr;$gg;${bb}m")
        [void]$sb.Append($Text[$i])
    }
    [void]$sb.Append($esc + "[0m")
    [Console]::WriteLine($sb.ToString())
}

$sortMode = 'CPU'
$selectedIndex = 0
$refreshMs = 250
$oldCursorVisible = [Console]::CursorVisible
try {
    [Console]::CursorVisible = $false
    [Console]::Clear()
    while ($true) {
        $cpu = [LolcatHtopMetrics]::GetCpuPercent()
        $mem = [LolcatHtopMetrics]::GetMemory()
        $totalGB = $mem[0] / 1GB
        $usedGB = $mem[2] / 1GB
        $memPct = if ($mem[0] -gt 0) { 100.0 * $mem[2] / $mem[0] } else { 0 }

        $procs = @()
        foreach ($proc in [System.Diagnostics.Process]::GetProcesses()) {
            try {
                $ws = $proc.WorkingSet64
                $cpuTime = $proc.TotalProcessorTime.TotalSeconds
                $procs += [pscustomobject]@{
                    Id = $proc.Id
                    Name = $proc.ProcessName
                    MemoryMB = [Math]::Round($ws / 1MB, 1)
                    CpuSeconds = [Math]::Round($cpuTime, 2)
                }
            } catch {}
            finally { $proc.Dispose() }
        }
        if ($sortMode -eq 'Memory') {
            $procs = @($procs | Sort-Object MemoryMB -Descending)
        } else {
            # CPU seconds is cumulative; use it as an initial useful sort approximation.
            $procs = @($procs | Sort-Object CpuSeconds -Descending)
        }

        $height = [Console]::WindowHeight
        $width = [Console]::WindowWidth
        $visibleRows = [Math]::Max(5, $height - 8)
        $selectedIndex = [Math]::Max(0, [Math]::Min($selectedIndex, $procs.Count - 1))

        [Console]::SetCursorPosition(0,0)
        Write-RainbowLine (" lolcat-htop  |  Windows system monitor  |  {0:HH:mm:ss} " -f (Get-Date))
        Write-RainbowLine (" CPU {0,5:N1}%     RAM {1,5:N1}%  ({2:N2}/{3:N2} GB) " -f $cpu,$memPct,$usedGB,$totalGB)
        Write-RainbowLine (" Sort: {0}  |  UP/DOWN select  P CPU-sort  M memory-sort  R refresh  Q quit " -f $sortMode)
        Write-RainbowLine ('-' * [Math]::Max(20, $width - 1))
        Write-RainbowLine ("{0,6} {1,-28} {2,12} {3,12}" -f 'PID','PROCESS','MEMORY MB','CPU SECONDS')
        Write-RainbowLine ('-' * [Math]::Max(20, $width - 1))

        $start = [Math]::Max(0, $selectedIndex - [Math]::Floor($visibleRows / 2))
        $end = [Math]::Min($procs.Count - 1, $start + $visibleRows - 1)
        for ($i = $start; $i -le $end; $i++) {
            $p = $procs[$i]
            $line = "{0,6} {1,-28} {2,12:N1} {3,12:N2}" -f $p.Id,$p.Name,$p.MemoryMB,$p.CpuSeconds
            if ($i -eq $selectedIndex) {
                [Console]::Write($esc + "[7m" + $line + $esc + "[0m")
                [Console]::WriteLine()
            } else {
                Write-RainbowLine $line
            }
        }

        $script:rainbowPhase = ($script:rainbowPhase + 3) % 360
        $deadline = [DateTime]::UtcNow.AddMilliseconds($refreshMs)
        while ([DateTime]::UtcNow -lt $deadline) {
            if ([Console]::KeyAvailable) {
                $key = [Console]::ReadKey($true)
                switch ($key.Key) {
                    'Q' { return }
                    'Escape' { return }
                    'UpArrow' { $selectedIndex = [Math]::Max(0, $selectedIndex - 1) }
                    'DownArrow' { $selectedIndex = [Math]::Min($procs.Count - 1, $selectedIndex + 1) }
                    'P' { $sortMode = 'CPU' }
                    'M' { $sortMode = 'Memory' }
                    'R' { $deadline = [DateTime]::UtcNow }
                }
            }
            Start-Sleep -Milliseconds 10
        }
    }
}
finally {
    [Console]::CursorVisible = $oldCursorVisible
    [Console]::Write($esc + "[0m")
    [Console]::Clear()
}
}

