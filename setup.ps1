[CmdletBinding()]
param(
    [ValidateSet('4b', '9b')]
    [string]$Size = '4b'
)

$ErrorActionPreference = 'Stop'
$ollama = Get-Command ollama.exe -CommandType Application -ErrorAction SilentlyContinue
if ($ollama) {
    $ollamaPath = $ollama.Source
} else {
    $ollamaPath = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'
    if (-not (Test-Path -LiteralPath $ollamaPath -PathType Leaf)) {
        throw 'Install and open Ollama for Windows: https://ollama.com/download/windows'
    }
}

$base = "qwen3.5:${Size}-q4_K_M"
$model = "qwen-draft:${Size}"
$modelfile = Join-Path $PSScriptRoot 'Modelfile'

Write-Host "[1/2] Fetching $base with Ollama" -ForegroundColor Cyan
& $ollamaPath pull $base
if ($LASTEXITCODE -ne 0) {
    throw "Failed to pull $base. Check that Ollama is running and has internet access."
}

$temporaryFile = $null
try {
    if ($Size -eq '9b') {
        $recipe = Get-Content -LiteralPath $modelfile -Raw -Encoding UTF8
        $recipe = $recipe -replace '(?m)^FROM [^\r\n]+', "FROM $base"
        $recipe = $recipe -replace '(?m)^PARAMETER num_ctx [^\r\n]+', 'PARAMETER num_ctx 4096'
        $temporaryFile = [System.IO.Path]::GetTempFileName()
        [System.IO.File]::WriteAllText($temporaryFile, $recipe, [System.Text.UTF8Encoding]::new($false))
        $modelfile = $temporaryFile
    }

    Write-Host "[2/2] Creating $model from your Modelfile" -ForegroundColor Cyan
    & $ollamaPath create $model -f $modelfile
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to create $model."
    }
} finally {
    if ($temporaryFile) {
        Remove-Item -LiteralPath $temporaryFile
    }
}

Write-Host "Start a chat with this command" -ForegroundColor Green
Write-Host "  ollama run $model"
