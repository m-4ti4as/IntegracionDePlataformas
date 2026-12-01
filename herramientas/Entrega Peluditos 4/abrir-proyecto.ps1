param([switch]$ComprobarArranque)

. (Join-Path $PSScriptRoot 'requisitos.ps1')

$ProcesosPeluditos = [Collections.Generic.List[Diagnostics.Process]]::new()
$RegistrosPeluditos = Join-Path $Runtime 'registros'
$InicioPostgres = $false

function Puerto-Local([string]$Valor, [int]$Predeterminado) {
    if (-not $Valor) { return $Predeterminado }
    $Puerto = 0
    if (-not [int]::TryParse($Valor, [ref]$Puerto) -or $Puerto -lt 1024 -or $Puerto -gt 65535) {
        throw 'Revisa los puertos configurados en config.local.'
    }
    return $Puerto
}

function Comprobar-Puerto([int]$Puerto) {
    $Cliente = [Net.Sockets.TcpClient]::new()
    try {
        try { $Cliente.Connect('127.0.0.1', $Puerto) }
        catch [Net.Sockets.SocketException] {
            if ($_.Exception.SocketErrorCode -ne [Net.Sockets.SocketError]::ConnectionRefused) { throw }
        }
        if ($Cliente.Connected) {
            throw "El puerto $Puerto ya esta ocupado. Si Peluditos ya esta abierto, cierra su otra ventana primero."
        }
    } finally { $Cliente.Dispose() }
}

function Iniciar-Componente([string]$Nombre, [string]$Ejecutable, [string[]]$Argumentos) {
    $Salida = Join-Path $RegistrosPeluditos "$Nombre.log"
    $Errores = Join-Path $RegistrosPeluditos "$Nombre-errores.log"
    $Opciones = @{
        WorkingDirectory = $Proyecto
        ArgumentList = $Argumentos
        RedirectStandardOutput = $Salida
        RedirectStandardError = $Errores
        WindowStyle = 'Hidden'
        PassThru = $true
    }
    $Proceso = Start-Process -FilePath $Ejecutable @Opciones
    $ProcesosPeluditos.Add($Proceso)
    return $Proceso
}

function Esperar-Componente([string]$Nombre, $Proceso, [scriptblock]$Prueba, [int]$Segundos = 90) {
    $Reloj = [Diagnostics.Stopwatch]::StartNew()
    $ProximoAviso = 15
    $UltimaRespuesta = 'sin una respuesta valida'
    do {
        if ($Proceso.HasExited) {
            throw "$Nombre se cerro con codigo $($Proceso.ExitCode). Revisa .runtime\registros."
        }
        try {
            if (& $Prueba) { return }
        } catch [Net.WebException] {
            $Respuesta = $_.Exception.Response
            $UltimaRespuesta = if ($Respuesta -is [Net.HttpWebResponse]) {
                'HTTP ' + [int]$Respuesta.StatusCode
            } else { [string]$_.Exception.Status }
        } catch {
            $UltimaRespuesta = $_.Exception.GetType().Name
        }
        $Transcurridos = [int][Math]::Floor($Reloj.Elapsed.TotalSeconds)
        if ($Transcurridos -ge $ProximoAviso -and $Transcurridos -lt $Segundos) {
            Write-Host "  Esperando a $Nombre ($Transcurridos de $Segundos segundos)..." -ForegroundColor DarkCyan
            $ProximoAviso = $Transcurridos + 15
        }
        Start-Sleep -Seconds 1
    } while ($Reloj.Elapsed.TotalSeconds -lt $Segundos)
    throw "$Nombre no quedo listo en $Segundos segundos ($UltimaRespuesta). Revisa .runtime\registros."
}

function Confirmar-Postgres {
    $Anterior = $env:PGPASSWORD
    try {
        $env:PGPASSWORD = $env:FLOWABLE_DB_PASSWORD
        $Conexion = Leer-ConexionPostgres
        $Prueba = & $PsqlPeluditos -X -w -At -h 127.0.0.1 -p $Conexion.puerto -U $env:FLOWABLE_DB_USER -d $NombreBase -c 'SELECT 1;'
        if ($LASTEXITCODE -ne 0 -or $Prueba -ne '1') {
            throw 'Flowable no puede conectarse a su base. Abre Instalar Peluditos.cmd.'
        }
    } finally { $env:PGPASSWORD = $Anterior }
}

try {
    Write-Host 'Peluditos Pet Chile - Inicio de servicios' -ForegroundColor Cyan
    Mostrar-Paso '1 de 5. Comprobar instalacion, configuracion y puertos' {
        Verificar-Requisitos
        Verificar-Integraciones
        $PuertoFlowable = Puerto-Local $env:FLOWABLE_PORT 8080
        $PuertoJava = Puerto-Local $env:PELUDITOS_API_PORT 8091
        $PuertoPanel = Puerto-Local $env:PELUDITOS_UI_PORT 8092
        $Puertos = @($PuertoFlowable, $PuertoJava, $PuertoPanel, [int](Leer-ConexionPostgres).puerto)
        if (($Puertos | Sort-Object -Unique).Count -ne $Puertos.Count) { throw 'Los servicios necesitan puertos distintos.' }
        foreach ($Puerto in $Puertos[0..2]) { Comprobar-Puerto $Puerto }
        & $PostgresControl status -D $PostgresData | Out-Null
        if ($LASTEXITCODE -ne 0) { Comprobar-Puerto $Puertos[3] }
        $env:SERVER_PORT = "$PuertoFlowable"
        $env:PELUDITOS_API_PORT = "$PuertoJava"
        $env:PELUDITOS_UI_PORT = "$PuertoPanel"
    }
    $env:SERVER_ADDRESS = '127.0.0.1'
    $env:FLOWABLE_BASE = "http://127.0.0.1:$env:SERVER_PORT/flowable-rest"
    $env:PELUDITOS_API_HOST = '127.0.0.1'
    $env:PELUDITOS_API = "http://127.0.0.1:$env:PELUDITOS_API_PORT"
    $env:PELUDITOS_UI_HOST = '127.0.0.1'
    $env:PELUDITOS_PANEL = "http://127.0.0.1:$env:PELUDITOS_UI_PORT"
    $env:PYTHONUTF8 = '1'
    $env:PYTHONUNBUFFERED = '1'
    $env:SPRING_DATASOURCE_URL = $env:FLOWABLE_DB_URL
    $env:SPRING_DATASOURCE_USERNAME = $env:FLOWABLE_DB_USER
    $env:SPRING_DATASOURCE_PASSWORD = $env:FLOWABLE_DB_PASSWORD
    $env:SPRING_DATASOURCE_DRIVER_CLASS_NAME = 'org.postgresql.Driver'
    $UsuarioApi = if ($env:FLOWABLE_USER) { $env:FLOWABLE_USER } else { 'rest-admin' }
    $ClaveApi = if ($env:FLOWABLE_PASSWORD) { $env:FLOWABLE_PASSWORD } else { 'test' }
    $env:FLOWABLE_REST_APP_ADMIN_USERID = $UsuarioApi
    $env:FLOWABLE_REST_APP_ADMIN_PASSWORD = $ClaveApi
    $DatosApi = [Text.Encoding]::UTF8.GetBytes($UsuarioApi + ':' + $ClaveApi)
    $Cabeceras = @{ Authorization = 'Basic ' + [Convert]::ToBase64String($DatosApi) }
    $Java = Leer-Ruta 'java-path.txt' 'Instalar Peluditos.cmd'
    New-Item -ItemType Directory -Path $RegistrosPeluditos -Force | Out-Null

    & $PostgresControl status -D $PostgresData | Out-Null
    $InicioPostgres = $LASTEXITCODE -ne 0
    Mostrar-Paso '2 de 5. Iniciar PostgreSQL y comprobar conexion' {
        Iniciar-Postgres
        Confirmar-Postgres
    }
    Mostrar-Paso '3 de 5. Iniciar Flowable y publicar los BPMN si cambiaron' {
        $Classpath = "WEB-INF/classes,WEB-INF/lib,WEB-INF/lib-provided,$JdbcArchivo"
        $Flowable = Iniciar-Componente 'flowable' $Java @(
            ('"-Dloader.path={0}"' -f $Classpath), '-cp', ('"{0}"' -f $WarPeluditos),
            'org.springframework.boot.loader.launch.PropertiesLauncher')
        # En una instalacion nueva, el motor crea su esquema antes de habilitar REST.
        Esperar-Componente 'Flowable' $Flowable {
            $Parametros = @{ Headers = $Cabeceras; TimeoutSec = 5; UseBasicParsing = $true }
            $Estado = Invoke-RestMethod "$env:FLOWABLE_BASE/service/repository/process-definitions?size=1" @Parametros
            return $null -ne $Estado.total
        } 300
        & $PythonPeluditos (Join-Path $PSScriptRoot 'preparar-bpmn.py') --desplegar-si-cambio
        if ($LASTEXITCODE -ne 0) { throw 'No se pudieron desplegar los BPMN. Revisa .runtime\registros.' }
    }
    Mostrar-Paso '4 de 5. Iniciar el servicio Java y el panel' {
        $ServicioJava = Iniciar-Componente 'servicio-java' $Java @(
            '-Djavax.net.ssl.trustStoreType=Windows-ROOT', '-Djavax.net.ssl.trustStore=NONE',
            '-jar', ('"{0}"' -f $JarPeluditos))
        Esperar-Componente 'Servicio Java' $ServicioJava {
            return (Invoke-WebRequest "$env:PELUDITOS_API/health" -TimeoutSec 5 -UseBasicParsing).StatusCode -eq 200
        }
        $PanelApp = Iniciar-Componente 'panel' $PythonPeluditos @(('"{0}"' -f (Join-Path $Proyecto 'panel-peluditos\server.py')))
        Esperar-Componente 'Panel' $PanelApp {
            $Estado = Invoke-RestMethod "$env:PELUDITOS_PANEL/api/health" -TimeoutSec 5 -UseBasicParsing
            return $Estado.flowable -eq 'ok' -and $Estado.desplegados -ge 2
        }
    }
    Mostrar-Paso '5 de 5. Iniciar el worker y confirmar sus suscripciones' {
        $Worker = Iniciar-Componente 'worker' $PythonPeluditos @(('"{0}"' -f (Join-Path $Proyecto 'worker-python\worker.py')))
        Esperar-Componente 'Worker' $Worker {
            $Suscripciones = Select-String -LiteralPath (Join-Path $RegistrosPeluditos 'worker.log') -Pattern '^Suscrito a '
            return @($Suscripciones).Count -ge 8
        } 25
    }
    Write-Host ""
    Write-Host "Peluditos esta listo en $env:PELUDITOS_PANEL" -ForegroundColor Green
    if (-not $ComprobarArranque) {
        Start-Process $env:PELUDITOS_PANEL
        [void](Read-Host 'Manten esta ventana abierta. Presiona Enter para cerrar Peluditos')
    }
} finally {
    for ($Indice = $ProcesosPeluditos.Count - 1; $Indice -ge 0; $Indice--) {
        $Proceso = $ProcesosPeluditos[$Indice]
        if (-not $Proceso.HasExited) { Stop-Process -Id $Proceso.Id -ErrorAction SilentlyContinue }
        $Proceso.Dispose()
    }
    if ($InicioPostgres) { Detener-Postgres }
    if ($ProcesosPeluditos.Count) { Write-Host 'Servicios de esta sesion detenidos.' }
}
