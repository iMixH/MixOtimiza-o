# ============================================================
# MIX OTIMIZACOES - BACKUP DE CONFIGURACOES
# Exporta chaves comuns de ajustes e plano de energia. Nao altera
# o sistema. Restauracao exige confirmacao e importa arquivos .reg.
# ============================================================
$ErrorActionPreference = "Continue"
$Host.UI.RawUI.WindowTitle = "MIX OTIMIZACOES - BACKUP"
$base = Join-Path $env:USERPROFILE "Desktop\MixPrefix_Backups"
if (-not (Test-Path $base)) { New-Item -Path $base -ItemType Directory -Force | Out-Null }

$chaves = @(
    "HKCU\Software\Microsoft\GameBar",
    "HKCU\System\GameConfigStore",
    "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects",
    "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize",
    "HKCU\Control Panel\Desktop",
    "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"
)

function Pause-Mix { Write-Host ""; Read-Host "Pressione ENTER para voltar" | Out-Null }

while ($true) {
    Clear-Host
    Write-Host ""
    Write-Host "  MIX OTIMIZACOES - BACKUP / RESTAURACAO" -ForegroundColor Cyan
    Write-Host "  [1] Criar backup das configuracoes conhecidas"
    Write-Host "  [2] Restaurar backup (importar arquivos .reg)"
    Write-Host "  [0] Voltar"
    Write-Host ""
    $op = Read-Host "Escolha"

    if ($op -eq "0") { break }

    if ($op -eq "1") {
        $dest = Join-Path $base ("Backup_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
        New-Item -Path $dest -ItemType Directory -Force | Out-Null
        $ok = 0
        foreach ($key in $chaves) {
            $nome = ($key -replace '[\\/:*?"<>| ]','_') + ".reg"
            $arquivo = Join-Path $dest $nome
            & reg.exe export $key $arquivo /y 2>$null | Out-Null
            if (Test-Path $arquivo) { $ok++ }
        }
        $plano = Join-Path $dest "PlanoEnergia.pow"
        $ativo = (powercfg /getactivescheme) -join " "
        $guid = [regex]::Match($ativo, '[0-9a-fA-F-]{36}').Value
        if ($guid) { powercfg /export $plano $guid | Out-Null }
        @"
MIX OTIMIZACOES - BACKUP
Data: $(Get-Date -Format "dd/MM/yyyy HH:mm:ss")
Chaves exportadas: $ok de $($chaves.Count)
Plano ativo: $ativo

Para restaurar, abra este modulo e escolha Restaurar.
A importacao de .reg altera o Registro do Windows. Leia os arquivos
e confirme somente se deseja recuperar exatamente este estado.
O arquivo .pow pode ser importado manualmente com powercfg /import.
"@ | Set-Content -Path (Join-Path $dest "LEIA-ME.txt") -Encoding UTF8
        Write-Host ""
        Write-Host "Backup criado: $dest" -ForegroundColor Green
        Write-Host "Chaves exportadas: $ok de $($chaves.Count)"
        Pause-Mix
        continue
    }

    if ($op -eq "2") {
        $pastas = Get-ChildItem -Path $base -Directory | Sort-Object LastWriteTime -Descending
        if (-not $pastas) {
            Write-Host "Nenhum backup encontrado em $base" -ForegroundColor Yellow
            Pause-Mix
            continue
        }
        Write-Host ""
        for ($i=0; $i -lt $pastas.Count; $i++) {
            Write-Host ("[{0}] {1}" -f ($i+1), $pastas[$i].Name)
        }
        $escolha = 0
        if (-not [int]::TryParse((Read-Host "Numero do backup"), [ref]$escolha) -or $escolha -lt 1 -or $escolha -gt $pastas.Count) {
            Write-Host "Selecao invalida." -ForegroundColor Red
            Pause-Mix
            continue
        }
        $selecionada = $pastas[$escolha-1]
        Write-Host ""
        Write-Host "ATENCAO: os arquivos .reg selecionados substituirao valores atuais das chaves exportadas." -ForegroundColor Yellow
        $confirma = Read-Host "Digite RESTAURAR para continuar"
        if ($confirma -ne "RESTAURAR") { Write-Host "Cancelado."; Pause-Mix; continue }
        $restaurados = 0
        Get-ChildItem -Path $selecionada.FullName -Filter "*.reg" | ForEach-Object {
            & reg.exe import $_.FullName 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { $restaurados++ }
        }
        Write-Host "Arquivos .reg importados: $restaurados" -ForegroundColor Green
        Write-Host "Reinicie o Windows se algum ajuste exigir." -ForegroundColor Yellow
        Pause-Mix
        continue
    }
    Write-Host "Opcao invalida." -ForegroundColor Red
    Start-Sleep -Seconds 1
}
