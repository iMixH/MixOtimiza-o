# ============================================================
# MIX OTIMIZACOES - MONITOR DE DESEMPENHO
# PowerShell 5.1+ | Somente leitura: nao altera configuracoes.
# ============================================================
$ErrorActionPreference = "SilentlyContinue"
$Host.UI.RawUI.WindowTitle = "MIX OTIMIZACOES - MONITOR"
$intervalo = 2
$amostrasCPU = @{}

function Get-MixSystemSnapshot {
    $cpu = Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average
    $os = Get-CimInstance Win32_OperatingSystem
    $totalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    $livreGB = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
    $usadaGB = [math]::Round($totalGB - $livreGB, 1)
    $usoRAM = if ($totalGB -gt 0) { [math]::Round(($usadaGB / $totalGB) * 100, 1) } else { 0 }
    $gpu = Get-CimInstance Win32_VideoController | Select-Object -First 1
    $disco = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'" | Select-Object -First 1
    [pscustomobject]@{
        CPU = [math]::Round($cpu.Average, 0)
        RAM = $usoRAM
        RAMUsada = $usadaGB
        RAMTotal = $totalGB
        GPU = if ($gpu) { $gpu.Name } else { "Nao detectada" }
        DriverGPU = if ($gpu) { $gpu.DriverVersion } else { "N/D" }
        DiscoLivre = if ($disco) { [math]::Round($disco.FreeSpace / 1GB, 1) } else { 0 }
        DiscoTotal = if ($disco) { [math]::Round($disco.Size / 1GB, 1) } else { 0 }
    }
}

function Show-MixBar([string]$Label, [double]$Value) {
    $v = [math]::Max(0, [math]::Min(100, $Value))
    $filled = [int][math]::Round($v / 5)
    $bar = ("#" * $filled).PadRight(20, "-")
    $color = if ($v -ge 90) { "Red" } elseif ($v -ge 75) { "Yellow" } else { "Green" }
    Write-Host (" {0,-8} [{1}] {2,5:N0}%" -f $Label, $bar, $v) -ForegroundColor $color
}

while ($true) {
    Clear-Host
    Write-Host ""
    Write-Host "  MIX OTIMIZACOES - MONITOR EM TEMPO REAL" -ForegroundColor Cyan
    Write-Host "  Atualizacao: $intervalo segundos | Somente leitura" -ForegroundColor DarkGray
    Write-Host "  Pressione Q para sair" -ForegroundColor DarkGray
    Write-Host "  ------------------------------------------------------------" -ForegroundColor DarkCyan

    $s = Get-MixSystemSnapshot
    Write-Host ""
    Show-MixBar "CPU" $s.CPU
    Show-MixBar "RAM" $s.RAM
    Write-Host ("  Memoria: {0:N1} / {1:N1} GB" -f $s.RAMUsada, $s.RAMTotal)
    Write-Host ("  GPU: {0}" -f $s.GPU) -ForegroundColor White
    Write-Host ("  Driver GPU: {0}" -f $s.DriverGPU) -ForegroundColor DarkGray
    Write-Host ("  Disco {0}: {1:N1} GB livres de {2:N1} GB" -f $env:SystemDrive, $s.DiscoLivre, $s.DiscoTotal)
    Write-Host ""
    Write-Host "  PROCESSOS COM MAIOR USO DE CPU (amostra instantanea)" -ForegroundColor Yellow
    Get-Process | Sort-Object CPU -Descending | Select-Object -First 7 |
        Format-Table -Property @{Label="Processo";Expression={$_.ProcessName}}, Id,
            @{Label="CPU acumulada (s)";Expression={if ($_.CPU) {[math]::Round($_.CPU,1)} else {0}}},
            @{Label="RAM (MB)";Expression={[math]::Round($_.WorkingSet64/1MB,0)}} -AutoSize

    Write-Host "  Observacao: o Windows nao fornece FPS/frametime confiaveis por este script." -ForegroundColor DarkGray
    Write-Host "  Para FPS e frametime, use o overlay do jogo ou uma ferramenta de captura dedicada." -ForegroundColor DarkGray
    Write-Host ""
    Start-Sleep -Seconds $intervalo
    if ([Console]::KeyAvailable) {
        $key = [Console]::ReadKey($true)
        if ($key.Key -eq "Q") { break }
    }
}
