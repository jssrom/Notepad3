param([string]$RunDir)
# The file named in the issue.
Copy-Item -LiteralPath (Join-Path $PSScriptRoot '..\..\..\language\np3_en_us\menu_en_us.rc') -Destination $RunDir
