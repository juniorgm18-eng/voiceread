# VoiceRead - Deploy Script (PowerShell)
# Execute: .\deploy.ps1

param(
    [string]$SiteName = "",
    [string]$DeployDir = "build/web"
)

$ErrorActionPreference = "Stop"

Write-Host "VoiceRead - Deploy Script" -ForegroundColor Cyan
Write-Host "==========================`n"

if (-not $SiteName) {
    $SiteName = Read-Host "Digite o nome do site Netlify (ex: voiceread)"
}

$DeployPath = if (Test-Path $DeployDir) { $DeployDir } else {
    Write-Host "Erro: Pasta '$DeployDir' não encontrada. Execute 'flutter build web' primeiro." -ForegroundColor Red
    exit 1
}

Write-Host "📦 Criando arquivo zip..." -ForegroundColor Yellow
$ZipName = "voiceread-deploy-$(Get-Date -Format 'yyyyMMdd-HHmmss').zip"
Compress-Archive -Path "$DeployPath\*" -DestinationPath $ZipName

Write-Host "🚀 Fazendo deploy para Netlify..." -ForegroundColor Yellow
$Token = $env:NETLIFY_AUTH_TOKEN
if (-not $Token) {
    Write-Host "Erro: Variável NETLIFY_AUTH_TOKEN não definida." -ForegroundColor Red
    Write-Host "Defina com: $env:NETLIFY_AUTH_TOKEN='seu-token'" -ForegroundColor Yellow
    exit 1
}

$Response = Invoke-RestMethod -Uri "https://api.netlify.com/api/v1/sites" `
    -Method Post `
    -Header @{ Authorization = "Bearer $Token" } `
    -Form @{ 
        "site" = Get-Item $ZipName
        "site_name" = $SiteName
    }

if ($Response) {
    Write-Host "`n✅ Deploy concluído!" -ForegroundColor Green
    Write-Host "URL: $($Response.url)" -ForegroundColor Cyan
} else {
    Write-Host "`n❌ Erro no deploy" -ForegroundColor Red
}

Remove-Item $ZipName -ErrorAction SilentlyContinue