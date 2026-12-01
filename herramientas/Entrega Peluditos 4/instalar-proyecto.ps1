. (Join-Path $PSScriptRoot 'requisitos.ps1')

$WindowsPowerShell = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
function Preparar-Componente([string]$Script) {
    & $WindowsPowerShell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot $Script)
    if ($LASTEXITCODE -ne 0) { throw "Fallo $Script. Revisa el mensaje anterior y reintenta la instalacion." }
}

Write-Host 'Peluditos Pet Chile - Instalacion para Windows' -ForegroundColor Cyan
Mostrar-Paso '1 de 8. Comprobar carpeta y archivos' {
    Verificar-Carpeta
    if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) { throw 'Windows necesita curl.exe para descargar los componentes.' }
    Verificar-Integraciones
}
Mostrar-Paso '2 de 8. Comprobar o instalar Microsoft Visual C++ x64' { Instalar-VCRedist }
Mostrar-Paso '3 de 8. Preparar Flowable OSS 7.2.0' { Preparar-Componente '01-flowable.ps1' }
Mostrar-Paso '4 de 8. Preparar Python y el external worker' {
    Preparar-Componente '02-python.ps1'
    Preparar-Componente '05-python-bibliotecas.ps1'
}
Mostrar-Paso '5 de 8. Preparar Java 21 y Maven' {
    Preparar-Componente '03-java.ps1'
    Preparar-Componente '04-maven.ps1'
}
Mostrar-Paso '6 de 8. Descargar bibliotecas y compilar el servicio web' {
    Preparar-Componente '06-java-bibliotecas.ps1'
    Preparar-Componente '07-compilar-java.ps1'
}
Mostrar-Paso '7 de 8. Preparar y comprobar PostgreSQL' {
    $EstabaActivo = $false
    if ((Test-Path -LiteralPath $PostgresControl) -and (Test-Path -LiteralPath (Join-Path $PostgresData 'PG_VERSION'))) {
        & $PostgresControl status -D $PostgresData | Out-Null
        $EstabaActivo = $LASTEXITCODE -eq 0
    }
    try { Preparar-Componente '08-postgresql.ps1' }
    finally {
        if (-not $EstabaActivo -and (Test-Path -LiteralPath $PostgresControl)) { Detener-Postgres }
    }
}
Mostrar-Paso '8 de 8. Verificar que la instalacion este completa' {
    . (Join-Path $PSScriptRoot 'configuracion.ps1')
    Verificar-Requisitos
    Verificar-Integraciones
}
Write-Host ""
Write-Host 'Instalacion completada. Ahora abre Abrir Peluditos.cmd.' -ForegroundColor Green
