param([int]$Port=8080)
$root=Join-Path $PSScriptRoot 'portfolio'
$types=@{'.html'='text/html; charset=utf-8';'.css'='text/css';'.jpg'='image/jpeg';'.jpeg'='image/jpeg'}
$files=@{}
foreach($file in Get-ChildItem -LiteralPath $root -File){
 if($types.ContainsKey($file.Extension)){$files['/'+$file.Name]=$file}
}
$files['/']=$files['/index.html']
$listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$Port)
$listener.Start()
Write-Host "http://127.0.0.1:$Port/"
try {
 while($true){
  $client=$listener.AcceptTcpClient()
  try {
   $client.ReceiveTimeout=2000
   $stream=$client.GetStream()
   $reader=[IO.StreamReader]::new($stream)
   $request=$reader.ReadLine() -split ' '
   while($reader.ReadLine()){}
   $file=$files[($request[1] -split '\?')[0]]
   if($file){
    $data=[IO.File]::ReadAllBytes($file.FullName)
    $type=$types[$file.Extension]
    $status='200 OK'
   }else{
    $data=[byte[]]@()
    $type='text/plain'
    $status='404 Not Found'
   }
   $header=[Text.Encoding]::ASCII.GetBytes("HTTP/1.1 $status`r`nContent-Type: $type`r`nContent-Length: $($data.Length)`r`nConnection: close`r`nCache-Control: no-store`r`n`r`n")
   $stream.Write($header,0,$header.Length)
   if($request[0] -ne 'HEAD'){$stream.Write($data,0,$data.Length)}
  }catch {Write-Verbose $_}finally{$client.Dispose()}
 }
}finally{$listener.Stop()}
