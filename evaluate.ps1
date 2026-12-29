[CmdletBinding()]
param(
    [string]$Model = 'qwen-draft:4b',
    [ValidateRange(2048, 32768)]
    [int]$Context = 4096,
    [switch]$Think
)

$ErrorActionPreference = 'Stop'
$api = 'http://127.0.0.1:11434'
$cases = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'eval\prompts.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$resultsDir = Join-Path $PSScriptRoot 'results'
New-Item -ItemType Directory -Path $resultsDir -Force | Out-Null
$label = $Model -replace '[^a-zA-Z0-9_-]', '-'
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$generationLimit = $Context - 1024

$step = 0
Write-Host "Evaluating $Model | context $Context | reasoning $([bool]$Think)"
foreach ($case in $cases) {
    $step++
    Write-Host "[$step/$($cases.Count)] $($case.id)" -ForegroundColor Cyan
    $body = @{
        model = $Model
        stream = $false
        think = [bool]$Think
        options = @{ seed = 42; temperature = 0.3; num_ctx = $Context; num_predict = $generationLimit }
        messages = @(@{ role = 'user'; content = $case.prompt })
    } | ConvertTo-Json -Depth 5 -Compress

    try {
        $response = Invoke-RestMethod -Uri "$api/api/chat" -Method Post -TimeoutSec 600 `
            -ContentType 'application/json; charset=utf-8' -Body ([System.Text.Encoding]::UTF8.GetBytes($body))
    } catch {
        throw "Ollama request failed for $($case.id). Open Ollama and check that '$Model' exists. $($_.Exception.Message)"
    }

    $result = [ordered]@{
        model = $Model
        case = $case.id
        context = $Context
        generation_limit = $generationLimit
        think = [bool]$Think
        criteria = $case.criteria
        answer = $response.message.content
        done_reason = $response.done_reason
        generated_tokens = $response.eval_count
    }
    if ($response.eval_duration -gt 0) {
        $result.tokens_per_second = [Math]::Round($response.eval_count * 1e9 / $response.eval_duration, 1)
    }
    $output = Join-Path $resultsDir "$timestamp-$label-$($case.id).json"
    $result | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $output -Encoding UTF8
    if ($response.done_reason -eq 'length') {
        Write-Host '  The answer reached the generation limit. Check the last lines.' -ForegroundColor Yellow
    }
    if ($response.eval_duration -gt 0) {
        Write-Host "  $($result.generated_tokens) tokens at $($result.tokens_per_second) tokens/s"
    }
    Write-Host "  Saved $output"
}
Write-Host 'Open index.html and select the JSON files in results to compare answers.' -ForegroundColor Green
