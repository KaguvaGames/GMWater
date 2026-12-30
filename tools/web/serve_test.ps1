# A tiny test server for GMWater's HTML5 build (Windows PowerShell, no other software).
# Serves -Root at http://localhost:<Port>/ and writes every POST /save?name=<file> body to the folder -Save.
# run_web.ps1 starts it and stops it when the test ends.
param(
    [int]$Port = 18991,
    [string]$Root = '.',
    [string]$Save = 'out'
)
$ErrorActionPreference = 'Continue'
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Start()

$types = @{ '.html' = 'text/html'; '.js' = 'application/javascript'; '.png' = 'image/png'; '.jpg' = 'image/jpeg';
            '.json' = 'application/json'; '.wasm' = 'application/wasm'; '.ogg' = 'audio/ogg'; '.mp3' = 'audio/mpeg';
            '.css' = 'text/css'; '.ico' = 'image/x-icon'; '.txt' = 'text/plain' }
$rootFull = (Resolve-Path $Root).Path
$saveFull = (Resolve-Path $Save).Path
while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $req = $ctx.Request; $res = $ctx.Response
    try {
        if ($req.HttpMethod -eq 'POST' -and $req.Url.AbsolutePath -eq '/save') {
            $name = [IO.Path]::GetFileName($req.QueryString['name'])
            if ($name -like 'gmwater_*') {
                $file = [IO.File]::Create((Join-Path $saveFull ($name + '.part')))
                $req.InputStream.CopyTo($file)
                $file.Close()
                Move-Item -Force (Join-Path $saveFull ($name + '.part')) (Join-Path $saveFull $name)
            }
            $res.StatusCode = 204
        } else {
            $rel = [Uri]::UnescapeDataString($req.Url.AbsolutePath.TrimStart('/'))
            if ($rel -eq '') { $rel = 'index.html' }
            $path = [IO.Path]::GetFullPath((Join-Path $rootFull $rel))
            if ($path.StartsWith($rootFull) -and (Test-Path $path -PathType Leaf)) {
                $bytes = [IO.File]::ReadAllBytes($path)
                $ext = [IO.Path]::GetExtension($path).ToLower()
                $res.ContentType = $(if ($types.ContainsKey($ext)) { $types[$ext] } else { 'application/octet-stream' })
                $res.OutputStream.Write($bytes, 0, $bytes.Length)
            } else { $res.StatusCode = 404 }
        }
    } catch { $res.StatusCode = 500 }
    try { $res.Close() } catch { }
}
