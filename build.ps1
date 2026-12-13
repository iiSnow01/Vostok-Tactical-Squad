$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$path=Join-Path $PWD 'VostokTacticalSquad.vmz'
if(Test-Path $path){Copy-Item $path "$path.$([DateTime]::UtcNow.Ticks).bak";Remove-Item -LiteralPath $path}
$zip=[IO.Compression.ZipFile]::Open($path,'Create')
try{
 foreach($file in 'mod.txt','mods/VTS/Main.gd'){
  [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,"$PWD/package/$file",$file) | Out-Null
 }
}finally{$zip.Dispose()}
$zip=[IO.Compression.ZipFile]::OpenRead($path)
try{
 foreach($e in $zip.Entries){
  $r=[IO.StreamReader]::new($e.Open())
  if($r.ReadToEnd() -cne [IO.File]::ReadAllText("$PWD/package/$($e.FullName)")){throw 'Content mismatch'}
  $r.Close()
  $e.FullName
 }
}finally{$zip.Dispose()}