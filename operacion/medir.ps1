param(
    [ValidateRange(1,1000)][int]$Muestras = 30,
    [uri]$Url = 'http://localhost:4200/salud',
    [string]$Csv
)
if ($Url.Scheme -notin 'http','https' -or $Url.UserInfo -or $Url.Query -or $Url.Fragment) {
    throw 'Usa una URL HTTP(S) de salud sin credenciales, parámetros ni fragmentos.'
}
$resultados = for ($i = 0; $i -lt $Muestras; $i++) {
    $reloj = [Diagnostics.Stopwatch]::StartNew()
    $ok = $false
    $replica = ''
    $solicitud = ''
    $codigo = 0
    try {
        $respuesta = Invoke-WebRequest $Url -UseBasicParsing -TimeoutSec 8 -MaximumRedirection 0 -ErrorAction Stop
        $codigo = [int]$respuesta.StatusCode
        $contenido = $respuesta.Content
        if ($contenido -is [byte[]]) {
            $contenido = [Text.Encoding]::UTF8.GetString($contenido)
        }
        $estado = (ConvertFrom-Json -InputObject $contenido -ErrorAction Stop).status
        $ok = ($codigo -ge 200 -and $codigo -lt 300 -and $estado -eq 'UP')
        $replica = $respuesta.Headers['X-BetaApp-Replica'] -join ','
        $solicitud = $respuesta.Headers['X-Railway-Request-Id'] -join ','
    } catch {
        if ($_.Exception.Response) { $codigo = [int]$_.Exception.Response.StatusCode }
    }
    $reloj.Stop()
    [pscustomobject]@{
        fecha = (Get-Date).ToString('o')
        codigo = $codigo
        disponible = $ok
        ms = $reloj.ElapsedMilliseconds
        replica = $replica
        solicitud = $solicitud
    }
    if ($i -lt $Muestras - 1) { Start-Sleep -Milliseconds 200 }
}
if ($Csv) { $resultados | Export-Csv -LiteralPath $Csv -NoTypeInformation -Encoding UTF8 -ErrorAction Stop }
$resultados | Format-Table -AutoSize
$fallos = @($resultados | Where-Object { !$_.disponible }).Count
$latencia = ($resultados | Measure-Object ms -Average).Average
Write-Host ("Muestras {0} | Disponibilidad {1:P1} | Errores {2}/{0} ({3:P1}) | Latencia media {4:N0} ms" -f $Muestras,(1-$fallos/$Muestras),$fallos,($fallos/$Muestras),$latencia)
$resultados | Where-Object { $_.replica } | Group-Object replica | Select-Object Name,Count | Format-Table
if ($fallos -gt 0 -or $latencia -gt 1000) { Write-Warning 'Alerta de disponibilidad o latencia'; exit 1 }
