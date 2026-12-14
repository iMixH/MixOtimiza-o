# ============================================================
# MIX OTIMIZACOES - SESSAO DE JOGO SEGURA
# Ajusta somente a prioridade do processo escolhido e restaura
# a prioridade original quando o jogo fecha. Sem servicos/tweaks.
# ============================================================
$ErrorActionPreference = "Continue"
$Host.UI.RawUI.WindowTitle = "MIX OTIMIZACOES - SESSAO SEGURA"

function Pause-Mix { Write-Host ""; Read-Host "Pressione ENTER para voltar" | Out-Null }

Clear-Host
Write-Host ""
Write-Host "  MIX OTIMIZACOES - SESSAO DE JOGO SEGURA" -ForegroundColor Cyan
Write-Host "  ------------------------------------------------------------"
Write-Host "  Perfil conservador: prioridade AboveNormal, nunca High/Realtime."
Write-Host "  Nenhum servico, registro, anti-cheat ou arquivo do jogo e alterado."
Write-Host ""

$nome = (Read-Host "Nome do processo do jogo (sem .exe, ex: FortniteClient-Win64-Shipping)").Trim()
$nome = [IO.Path]::GetFileNameWithoutExtension($nome)
if ([string]::IsNullOrWhiteSpace($nome) -or $nome -notmatch '^[a-zA-Z0-9_. -]+$') {
    Write-Host "Nome invalido." -ForegroundColor Red
    Pause-Mix
    return
}

$processo = Get-Process -Name $nome -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $processo) {
    Write-Host ""
    Write-Host "Aguardando $nome abrir (ate 5 minutos). Abra o jogo normalmente." -ForegroundColor Yellow
    $limite = (Get-Date).AddMinutes(5)
    while (-not $processo -and (Get-Date) -lt $limite) {
        Start-Sleep -Seconds 2
        $processo = Get-Process -Name $nome -ErrorAction SilentlyContinue | Select-Object -First 1
    }
}
if (-not $processo) {
    Write-Host "Processo nao encontrado. Nenhuma alteracao foi feita." -ForegroundColor Red
    Pause-Mix
    return
}

$pidJogo = $processo.Id
try {
    $prioridadeOriginal = $processo.PriorityClass
} catch {
    Write-Host "Nao foi possivel ler a prioridade atual." -ForegroundColor Red
    Pause-Mix
    return
}

try {
    $processo.PriorityClass = [System.Diagnostics.ProcessPriorityClass]::AboveNormal
    Write-Host ""
    Write-Host "Sessao ativa: $nome (PID $pidJogo)" -ForegroundColor Green
    Write-Host "Prioridade: $prioridadeOriginal -> AboveNormal" -ForegroundColor Green
    Write-Host "Mantenha esta janela aberta. Ao fechar o jogo, a prioridade sera restaurada."
    Write-Host "Pressione Ctrl+C para interromper o monitoramento; a restauracao sera tentada."
    while (-not $processo.HasExited) {
        Start-Sleep -Seconds 2
        $processo.Refresh()
    }
    Write-Host "Jogo encerrado." -ForegroundColor Cyan
} catch {
    Write-Host "O Windows nao permitiu alterar a prioridade: $($_.Exception.Message)" -ForegroundColor Yellow
} finally {
    try {
        $atual = Get-Process -Id $pidJogo -ErrorAction Stop
        $atual.PriorityClass = $prioridadeOriginal
        Write-Host "Prioridade original restaurada." -ForegroundColor Green
    } catch {
        Write-Host "O processo ja foi encerrado; nao ha prioridade ativa para restaurar." -ForegroundColor DarkGray
    }
}
Pause-Mix
