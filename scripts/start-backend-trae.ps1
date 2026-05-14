$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $root ".env.oss.local"
$backendDir = Join-Path $root "discrete-learning-backend"

if (-not (Test-Path -LiteralPath $envFile)) {
    throw "缺少 .env.oss.local，请先复制 .env.oss.local.example 并填入阿里云 OSS AccessKey。"
}

Get-Content -LiteralPath $envFile | ForEach-Object {
    $line = $_.Trim()
    if ($line.Length -eq 0 -or $line.StartsWith("#")) {
        return
    }
    $index = $line.IndexOf("=")
    if ($index -le 0) {
        return
    }
    $name = $line.Substring(0, $index).Trim()
    $value = $line.Substring($index + 1).Trim()
    [Environment]::SetEnvironmentVariable($name, $value, "Process")
}

Push-Location -LiteralPath $backendDir
try {
    mvn spring-boot:run
} finally {
    Pop-Location
}
