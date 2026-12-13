param([int]$Count=2)
$ErrorActionPreference='Stop'
$env:APPDATA="$PWD\tests"
Copy-Item package/mods/VTS/Main.gd tests/Main.gd
$exe=(Get-Item engine/*_console.exe).FullName
$processes=foreach($i in 1..$Count){
 $role=if($i -eq 1){'host'}else{'client'}
 Start-Process -FilePath $exe -WindowStyle Hidden -ArgumentList "--headless --path tests --log-file peer$i.log --script run.gd -- $role $Count" -PassThru
 Start-Sleep -Milliseconds 180
}
foreach($p in $processes){if(!$p.WaitForExit(15000)){throw 'timeout'}; $p.ExitCode}
foreach($i in 1..$Count){Get-Content tests/peer$i.log -TotalCount 10}
if($processes.ExitCode -ne 0){throw "Test failed"}