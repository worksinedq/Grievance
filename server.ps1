$ErrorActionPreference = "Stop"
$Port = 8080
$SheetId = "1bbUhuMdlloMUqricasZELagDDmdQ9t2_XDYfYOBgIRM"
$Gid = "6309739"
$SheetCsvUrl = "https://docs.google.com/spreadsheets/d/$SheetId/export?format=csv&gid=$Gid"
$RootDir = Split-Path -Parent $MyInvocation.MyCommand.Path

$LanIp = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } |
    Select-Object -First 1 -ExpandProperty IPAddress)

$Listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $Port)
$Listener.Start()

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Projects Complaints Dashboard Backend Running!" -ForegroundColor Green
Write-Host " Local URL:   http://localhost:$Port/" -ForegroundColor Yellow
if ($LanIp) {
    Write-Host " Any Device (Same Wi-Fi): http://${LanIp}:$Port/" -ForegroundColor Yellow
}
Write-Host " Press Ctrl+C to stop." -ForegroundColor Gray
Write-Host "==========================================================" -ForegroundColor Cyan

function Send-HttpResponse($Stream, [int]$StatusCode, [string]$StatusText, [string]$ContentType, [byte[]]$BodyBytes) {
    $HeaderText = "HTTP/1.1 $StatusCode $StatusText`r`n" +
                  "Content-Type: $ContentType`r`n" +
                  "Content-Length: $($BodyBytes.Length)`r`n" +
                  "Cache-Control: no-store, no-cache, must-revalidate`r`n" +
                  "Access-Control-Allow-Origin: *`r`n" +
                  "Connection: close`r`n`r`n"
    $HeaderBytes = [System.Text.Encoding]::ASCII.GetBytes($HeaderText)
    $Stream.Write($HeaderBytes, 0, $HeaderBytes.Length)
    $Stream.Write($BodyBytes, 0, $BodyBytes.Length)
    $Stream.Flush()
}

try {
    while ($true) {
        $Client = $Listener.AcceptTcpClient()
        try {
            $Stream = $Client.GetStream()
            $Reader = New-Object System.IO.StreamReader($Stream, [System.Text.Encoding]::ASCII, $false, 4096, $true)
            $RequestLine = $Reader.ReadLine()
            if (-not $RequestLine) { $Client.Close(); continue }

            # Drain remaining request headers
            while ($true) {
                $Line = $Reader.ReadLine()
                if ([string]::IsNullOrEmpty($Line)) { break }
            }

            $Parts = $RequestLine.Split(" ")
            $RawPath = if ($Parts.Length -ge 2) { $Parts[1] } else { "/" }
            $Path = ($RawPath -split "\?")[0]

            if ($Path -eq "/api/data") {
                $Headers = @{ "Cache-Control" = "no-cache"; "Pragma" = "no-cache" }
                $WebResp = Invoke-WebRequest -Uri $SheetCsvUrl -Headers $Headers -UseBasicParsing -TimeoutSec 20
                $Bytes = [System.Text.Encoding]::UTF8.GetBytes($WebResp.Content)
                Send-HttpResponse $Stream 200 "OK" "text/csv; charset=utf-8" $Bytes
            }
            elseif ($Path -eq "/" -or $Path -eq "/index.html") {
                $HtmlPath = Join-Path $RootDir "index.html"
                $Bytes = [System.IO.File]::ReadAllBytes($HtmlPath)
                Send-HttpResponse $Stream 200 "OK" "text/html; charset=utf-8" $Bytes
            }
            else {
                $Bytes = [System.Text.Encoding]::UTF8.GetBytes("Not Found")
                Send-HttpResponse $Stream 404 "Not Found" "text/plain; charset=utf-8" $Bytes
            }
        }
        catch {
            try {
                $ErrBytes = [System.Text.Encoding]::UTF8.GetBytes("Error: $($_.Exception.Message)")
                Send-HttpResponse $Stream 502 "Bad Gateway" "text/plain; charset=utf-8" $ErrBytes
            } catch {}
        }
        finally {
            $Client.Close()
        }
    }
}
finally {
    $Listener.Stop()
}
