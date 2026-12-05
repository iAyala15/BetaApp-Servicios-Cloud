param([ValidateRange(1,1000)][int]$Muestras = 30)
$fallos = 0
$resultados = for ($i=0; $i -lt $Muestras; $i++) {
    $reloj = [Diagnostics.Stopwatch]::StartNew()
    $ok = $false
    $replica = ''
    try {
        $respuesta = Invoke-WebRequest http://localhost:4200/salud -UseBasicParsing -TimeoutSec 8 -ErrorAction Stop
        $ok = ($respuesta.Content | ConvertFrom-Json).status -eq 'UP'
        $replica = $respuesta.Headers['X-BetaApp-Replica'] -join ','
    } catch { $ok = $false }
    $reloj.Stop()
    if (!$ok) { $fallos++ }
    [pscustomobject]@{fecha=(Get-Date).ToString('o'); disponible=$ok; ms=$reloj.ElapsedMilliseconds; replica=$replica}
    Start-Sleep -Milliseconds 200
}
$resultados | Format-Table
$latencia = ($resultados | Measure-Object ms -Average).Average
Write-Host ("Disponibilidad {0:P1} | Errores {1} | Latencia media {2:N0} ms" -f (1-$fallos/$Muestras),$fallos,$latencia)
if ($fallos -gt 0 -or $latencia -gt 1000) { Write-Warning 'Alerta de disponibilidad o latencia'; exit 1 }
