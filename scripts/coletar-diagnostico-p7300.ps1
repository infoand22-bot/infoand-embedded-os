param(
    [string]$Adb = "C:\platform-tools\adb.exe",
    [string]$Serial = "C4F12EB1D2D0C6E",
    [string]$Output = ".\diagnostico-p7300.txt"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $Adb)) {
    throw "ADB não encontrado em: $Adb. Ajuste o parâmetro -Adb."
}

$devices = & $Adb devices
if ($LASTEXITCODE -ne 0) { throw "Falha ao executar adb devices." }
if (-not ($devices -match ([regex]::Escape($Serial) + "\s+device"))) {
    Write-Host $devices
    throw "Tablet $Serial não está conectado/autorizado. Confira a depuração USB."
}

"DIAGNÓSTICO SOMENTE LEITURA — GALAXY TAB P7300" | Set-Content -Encoding UTF8 $Output
"Data: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Add-Content -Encoding UTF8 $Output
"Serial ADB: $Serial" | Add-Content -Encoding UTF8 $Output

$commands = @(
    @{ Name = "PROPRIEDADES ANDROID"; Cmd = "getprop" },
    @{ Name = "KERNEL"; Cmd = "uname -a" },
    @{ Name = "VERSAO DO KERNEL"; Cmd = "cat /proc/version" },
    @{ Name = "LINHA DE BOOT"; Cmd = "cat /proc/cmdline" },
    @{ Name = "CPU"; Cmd = "cat /proc/cpuinfo" },
    @{ Name = "MEMORIA"; Cmd = "cat /proc/meminfo" },
    @{ Name = "PARTICOES"; Cmd = "cat /proc/partitions" },
    @{ Name = "MONTAGENS"; Cmd = "cat /proc/mounts" },
    @{ Name = "DISPOSITIVOS DE BLOCO"; Cmd = "ls -la /dev/block" },
    @{ Name = "DISPOSITIVOS DE ENTRADA TOUCH"; Cmd = "cat /proc/bus/input/devices" },
    @{ Name = "CLASSE INPUT"; Cmd = "ls -la /sys/class/input" },
    @{ Name = "CLASSE GRAPHICS"; Cmd = "ls -la /sys/class/graphics" },
    @{ Name = "CLASSE BACKLIGHT"; Cmd = "ls -la /sys/class/backlight" },
    @{ Name = "INTERFACES DE REDE"; Cmd = "ls -la /sys/class/net" },
    @{ Name = "MMC"; Cmd = "ls -la /sys/class/mmc_host" },
    @{ Name = "BATERIA"; Cmd = "dumpsys battery" },
    @{ Name = "FIRMWARE E MODULOS"; Cmd = "ls -la /system/vendor/firmware /vendor/firmware /system/lib/modules" },
    @{ Name = "CONFIGURACAO DO KERNEL (SE DISPONIVEL)"; Cmd = "ls -l /proc/config.gz; zcat /proc/config.gz" }
)

foreach ($item in $commands) {
    "`r`n========== $($item.Name) ==========" | Add-Content -Encoding UTF8 $Output
    "COMANDO: $($item.Cmd)" | Add-Content -Encoding UTF8 $Output
    $result = & $Adb -s $Serial shell $item.Cmd 2>&1
    $exit = $LASTEXITCODE
    if ($null -eq $result -or $result.Count -eq 0) {
        "(sem saída)" | Add-Content -Encoding UTF8 $Output
    } else {
        $result | Add-Content -Encoding UTF8 $Output
    }
    "ADB_EXIT_CODE: $exit" | Add-Content -Encoding UTF8 $Output
}

Write-Host "Relatório criado: $((Resolve-Path $Output).Path)"
Write-Host "Nenhuma partição, configuração ou arquivo do tablet foi alterado."
