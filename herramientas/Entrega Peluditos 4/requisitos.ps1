. (Join-Path $PSScriptRoot 'comun.ps1')
. (Join-Path $PSScriptRoot 'postgresql.ps1')
. (Join-Path $PSScriptRoot 'vcredist.ps1')

$WarPeluditos = Join-Path $Runtime 'flowable-rest.war'
$JarPeluditos = Join-Path $Proyecto 'servicio-java\target\servicio-mensajes-1.0.0.jar'
$PythonPeluditos = Join-Path $Runtime 'venv\Scripts\python.exe'
$MavenPeluditos = Join-Path $Runtime 'apache-maven-3.9.11\bin\mvn.cmd'
$PsqlPeluditos = Join-Path $PostgresBin 'psql.exe'

function Mostrar-Paso([string]$Titulo, [scriptblock]$Accion) {
    Write-Host ""
    Write-Host "[EN CURSO] $Titulo" -ForegroundColor Cyan
    try { & $Accion }
    catch {
        Write-Host "[ERROR] $Titulo" -ForegroundColor Red
        throw
    }
    Write-Host "[OK] $Titulo" -ForegroundColor Green
}

function Verificar-Carpeta {
    if (-not [Environment]::Is64BitProcess -or
        [Environment]::GetEnvironmentVariable('PROCESSOR_ARCHITECTURE') -ne 'AMD64') {
        throw 'Abre el proyecto en Windows x64 con PowerShell de 64 bits.'
    }
    foreach ($Archivo in 'BPMN\gestion-leads.bpmn', 'BPMN\oportunidades-fechas.bpmn',
        'panel-peluditos\index.html', 'panel-peluditos\server.py', 'panel-peluditos\esquema.sql',
        'worker-python\worker.py', 'worker-python\requirements.txt', 'servicio-java\pom.xml') {
        if (-not (Test-Path -LiteralPath (Join-Path $Proyecto $Archivo) -PathType Leaf)) {
            throw "Falta $Archivo. Extrae el ZIP completo en una carpeta local."
        }
    }
}

function Verificar-Requisitos {
    Verificar-Carpeta
    if (-not (Probar-VCRedist)) { throw 'Falta Microsoft Visual C++ x64. Abre Instalar Peluditos.cmd.' }
    Write-Host '  Visual C++ v14 x64 y DLL de Windows: OK'
    $Java = Leer-Ruta 'java-path.txt' 'Instalar Peluditos.cmd'
    $VersionJava = @(& $Java --version)
    if ($LASTEXITCODE -ne 0 -or $VersionJava.Count -eq 0 -or $VersionJava[0] -notmatch '^(openjdk|java) 21(?:\.|\s|$)') {
        throw 'No se pudo comprobar Java 21. Repite Instalar Peluditos.cmd.'
    }
    Write-Host "  $($VersionJava[0])"
    foreach ($Ruta in $WarPeluditos, $JarPeluditos, $PythonPeluditos, $MavenPeluditos,
        $PostgresControl, $PsqlPeluditos, $JdbcArchivo, (Join-Path $PostgresData 'PG_VERSION')) {
        if (-not (Test-Path -LiteralPath $Ruta -PathType Leaf)) {
            throw "Falta $(Split-Path -Leaf $Ruta). Abre Instalar Peluditos.cmd."
        }
    }
    if ((Get-Item -LiteralPath $WarPeluditos).Length -ne 91273507) {
        throw 'El archivo de Flowable esta incompleto. Repite Instalar Peluditos.cmd.'
    }
    & $PythonPeluditos -I -c 'import sqlite3, ssl, sys, requests; from flowable.external_worker_client import ExternalWorkerClient; assert sys.version_info >= (3,12); print(sys.version.split()[0])'
    if ($LASTEXITCODE -ne 0) { throw 'Fallaron Python o sus bibliotecas. Repite Instalar Peluditos.cmd.' }
    & $PsqlPeluditos --version
    if ($LASTEXITCODE -ne 0) { throw 'PostgreSQL no puede ejecutarse en este equipo. Repite Instalar Peluditos.cmd.' }
    if ($env:FLOWABLE_DB_URL -notmatch '^jdbc:postgresql://' -or -not $env:FLOWABLE_DB_USER -or
        -not $env:FLOWABLE_DB_PASSWORD -or -not (Usar-PostgresDelProyecto $env:FLOWABLE_DB_URL)) {
        throw 'Falta la configuracion local de PostgreSQL. Abre Instalar Peluditos.cmd.'
    }
    Write-Host '  Flowable 7.2, servicio Jakarta REST, Maven y JDBC: OK'
}

function Verificar-Integraciones {
    $Privada = Test-Path -LiteralPath (Join-Path $PSScriptRoot 'edicion-duena.txt')
    if ($Privada -or $env:PELUDITOS_CORREO_URL -or $env:PELUDITOS_CORREO_CLAVE) {
        if ($env:PELUDITOS_CORREO_URL -notmatch '^https://script\.google\.com/macros/s/[\w-]+/exec$' -or
            $env:PELUDITOS_CORREO_CLAVE.Length -lt 32) {
            if ($Privada) { throw 'Falta la configuracion privada de Gmail. Extrae el ZIP privado completo.' }
            throw 'La configuracion de Gmail esta incompleta. Consulta google-correo\README.md.'
        }
        Write-Host '  Configuracion local de Gmail: OK'
    } else { Write-Host '  Gmail requiere configuracion para enviar correos.' }
    $ArchivoForms = Join-Path $Proyecto 'config.local.forms'
    if (Test-Path -LiteralPath $ArchivoForms) {
        $LineasForms = Get-Content -LiteralPath $ArchivoForms -Raw -Encoding UTF8
        if ($LineasForms -notmatch '(?m)^GOOGLE_FORMS_PUBLIC_URL=https://(docs\.google\.com/forms/|forms\.gle/)\S+' -or
            $LineasForms -notmatch '(?m)^GOOGLE_FORMS_EXEC_URL=https://script\.google\.com/macros/s/[\w-]+/exec\s*$' -or
            $LineasForms -notmatch '(?m)^GOOGLE_FORMS_SYNC_KEY=\S{32,}\s*$') {
            throw 'El archivo privado de Google Forms esta incompleto.'
        }
        Write-Host '  Configuracion local de Google Forms: OK'
    } elseif ($Privada) { throw 'Falta config.local.forms. Extrae el ZIP privado completo.' }
    else { Write-Host '  Google Forms se puede configurar desde google-forms\README.md.' }
}
