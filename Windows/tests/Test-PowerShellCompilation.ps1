param(
    [string]$SourceDirectory = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$windowsPowerShell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$work = Join-Path ([IO.Path]::GetTempPath()) ('ForestCompileTest-' + [guid]::NewGuid().ToString('N'))
$resources = Join-Path $work 'Resources'
$game = Join-Path $work 'Game'
$status = Join-Path $work 'status.txt'
$gamePath = Join-Path $work 'game-path.txt'

try {
    New-Item -ItemType Directory -Path $resources, $game | Out-Null
    foreach ($file in 'install.ps1', 'ForestInstaller.cs') {
        Copy-Item -LiteralPath (Join-Path $SourceDirectory $file) -Destination $resources
    }

    # Reach the runtime compiler without requiring a real game or a language pack.
    [IO.File]::WriteAllBytes((Join-Path $game 'The Forest of Love.exe'), [byte[]]@())
    $pin = '0' * 64
    & $windowsPowerShell -NoProfile -NonInteractive -ExecutionPolicy Bypass `
        -File (Join-Path $resources 'install.ps1') -BaseDirectory $work `
        -StatusFile $status -GamePathFile $gamePath -Locale zh `
        -PayloadSha256 $pin -CodecSha256 $pin -GamePath $game
    $exitCode = $LASTEXITCODE
    $message = [IO.File]::ReadAllText($status)
    $expected = 'The language package is missing or damaged. Extract the complete installer again.'
    if ($exitCode -ne 1 -or $message -ne $expected) {
        throw "Expected Windows PowerShell to compile the adapter and reach the package check. Exit: $exitCode. Status: $message"
    }
    Write-Output 'PASS: Windows PowerShell compiled the adapter and reached package validation.'
} finally {
    if (Test-Path -LiteralPath $work) {
        Remove-Item -LiteralPath $work -Recurse -Force
    }
}
