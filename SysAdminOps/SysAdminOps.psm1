Set-StrictMode -Version Latest
foreach ($f in Get-ChildItem -Path (Join-Path $PSScriptRoot 'Private'), (Join-Path $PSScriptRoot 'Public') -Filter *.ps1) { . $f.FullName }
