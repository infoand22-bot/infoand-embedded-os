param(
    [string]$Adb = "C:\platform-tools\adb.exe",
    [string]$Serial = "C4F12EB1D2D0C6E",
    [string]$Output = ".\diagnostico-p7300.txt"
)

$ErrorActionPreference = "Stop"
# O ADB pode escrever avisos/negativas de permissao em stderr. Isso deve ser registrado,
# nao tratado como erro fatal pelo PowerShell 7.3+.
$PSNativeCommandUseErrorActionPreference = $false

if (-not (Test-Path -LiteralPath $Adb)) {
    throw "ADB not found at: $Adb. Adjust the -Adb parameter."
}

$devices = & $Adb devices
if ($LASTEXITCODE -ne 0) { throw "Failed to run adb devices." }
if (-not ($devices -match ([regex]::Escape($Serial) + "\s+device"))) {
    Write-Host $devices
    throw "Tablet $Serial is not connected or authorized. Check USB debugging."
}

"READ-ONLY DIAGNOSTIC - GALAXY TAB P7300" | Set-Content -Encoding UTF8 $Output
"Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Add-Content -Encoding UTF8 $Output
"ADB Serial: $Serial" | Add-Content -Encoding UTF8 $Output

$commands = @(
    @{ Name = "ANDROID PROPERTIES"; Cmd = "getprop" },
    @{ Name = "KERNEL"; Cmd = "uname -a" },
    @{ Name = "KERNEL VERSION"; Cmd = "cat /proc/version" },
    @{ Name = "BOOT COMMAND LINE"; Cmd = "cat /proc/cmdline" },
    @{ Name = "CPU"; Cmd = "cat /proc/cpuinfo" },
    @{ Name = "MEMORY"; Cmd = "cat /proc/meminfo" },
    @{ Name = "PARTITIONS"; Cmd = "cat /proc/partitions" },
    @{ Name = "MOUNTS"; Cmd = "cat /proc/mounts" },
    @{ Name = "BLOCK DEVICES"; Cmd = "ls -la /dev/block" },
    @{ Name = "TOUCH INPUT DEVICES"; Cmd = "cat /proc/bus/input/devices" },
    @{ Name = "INPUT CLASS"; Cmd = "ls -la /sys/class/input" },
    @{ Name = "GRAPHICS CLASS"; Cmd = "ls -la /sys/class/graphics" },
    @{ Name = "BACKLIGHT CLASS"; Cmd = "ls -la /sys/class/backlight" },
    @{ Name = "NETWORK INTERFACES"; Cmd = "ls -la /sys/class/net" },
    @{ Name = "MMC"; Cmd = "ls -la /sys/class/mmc_host" },
    @{ Name = "BATTERY"; Cmd = "dumpsys battery" },
    @{ Name = "FIRMWARE AND MODULES"; Cmd = "ls -la /system/vendor/firmware /vendor/firmware /system/lib/modules" },
    @{ Name = "KERNEL CONFIG (IF AVAILABLE)"; Cmd = "ls -l /proc/config.gz; zcat /proc/config.gz" }
)

foreach ($item in $commands) {
    "`r`n========== $($item.Name) ==========" | Add-Content -Encoding UTF8 $Output
    "COMMAND: $($item.Cmd)" | Add-Content -Encoding UTF8 $Output
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $result = & $Adb -s $Serial shell $item.Cmd 2>&1
        $exit = $LASTEXITCODE
    } catch {
        $result = @($_.ToString())
        $exit = if ($LASTEXITCODE -ne $null) { $LASTEXITCODE } else { 1 }
    } finally {
        $ErrorActionPreference = $previousPreference
    }
    if ($null -eq $result -or $result.Count -eq 0) {
        "(no output)" | Add-Content -Encoding UTF8 $Output
    } else {
        $result | Add-Content -Encoding UTF8 $Output
    }
    "ADB_EXIT_CODE: $exit" | Add-Content -Encoding UTF8 $Output
}

Write-Host "Report created: $((Resolve-Path $Output).Path)"
Write-Host "No tablet partition, setting, or file was modified."
