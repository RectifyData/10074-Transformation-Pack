$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
foreach ($file in Get-ChildItem -LiteralPath $root -Recurse -Filter '*.ps1') {
    $tokens=$null; $errors=$null
    [void][Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw ($errors | Out-String) }
}
. (Join-Path $root 'Core.ps1')
$script:Assets=Join-Path $env:TEMP ('10074-tests-'+[guid]::NewGuid())
try {
    $profile=@(Get-Profile)
    if ($profile.Count -ne 6) { throw 'Unexpected base profile count' }
    if (($profile | Where-Object Name -eq 'TaskbarAl').Value -ne 0) { throw 'Taskbar not left-aligned' }
    $keys=@($profile | ForEach-Object {$_.Key+'|'+$_.Name})
    if (@($keys | Select-Object -Unique).Count -ne $keys.Count) { throw 'Duplicate profile entries' }
    $snapshot=@($profile | ForEach-Object { Read-Entry $_ })
    if ($snapshot.Count -ne $profile.Count) { throw 'Backup count mismatch' }
    Initialize-Native
    if (!('PackNative' -as [type])) { throw 'Native interop unavailable' }
    Write-Host 'Syntax, profile, backup read and native interop smoke checks passed. No changes applied.'
} finally { if (Test-Path $script:Assets) { Remove-Item -LiteralPath $script:Assets -Recurse -Force } }
