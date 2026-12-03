param (
    [Parameter(Mandatory = $false)]
    [string] $ListenUri = 'http://*:8080/',

    [Parameter(Mandatory = $false)]
    [string] $ContentFilePath = 'C:\Temp\webcontent.txt'
)

$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add($ListenUri)
$listener.Start()

try {
    while ($true) {
        $pending = $listener.BeginGetContext($null, $null)
        Write-Host ('Waiting for an incoming request on {0}' -f $ListenUri)
        while (-not $pending.IsCompleted) {
            Start-Sleep -Milliseconds 100
        }
        $ctx = $listener.EndGetContext($pending)

        $data = [PSCustomObject] @{
            timestamp             = [System.TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([System.DateTimeOffset]::Now, 'Tokyo Standard Time').ToString('o')
            webServerComputerName = $env:ComputerName
            isLocal               = $ctx.Request.IsLocal
            httpMethod            = $ctx.Request.HttpMethod
            #contentLength         = $ctx.Request.ContentLength64
            queryString           = $ctx.Request.Url.Query
            localEndPoint         = '[{0}]:{1}' -f $ctx.Request.LocalEndPoint.Address.ToString(), $ctx.Request.LocalEndPoint.Port
            remoteEndPoint        = '[{0}]:{1}' -f $ctx.Request.RemoteEndPoint.Address.ToString(), $ctx.Request.RemoteEndPoint.Port
            content               = if (Test-Path -PathType Leaf -LiteralPath $ContentFilePath) {
                [string] (Get-Content -LiteralPath $ContentFilePath -Encoding utf8 -TotalCount 1)
            } else {
                $null
            }
        }
        Write-Host ('  {0} - A request recieved from {1}' -f $data.timestamp, $data.remoteEndPoint)

        $bytes = [System.Text.Encoding]::UTF8.GetBytes(($data | ConvertTo-Json))
        $ctx.Response.ContentType = 'application/json'
        $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
        $ctx.Response.Close()
    }
}
finally {
    $listener.Stop()
}
