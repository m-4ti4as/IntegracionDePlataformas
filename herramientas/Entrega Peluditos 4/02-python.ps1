. (Join-Path $PSScriptRoot 'comun.ps1')

function Hash-PaquetePython([string]$Ruta) {
    $SHA = [Security.Cryptography.SHA256]::Create()
    $ArchivoAbierto = [IO.File]::OpenRead($Ruta)
    try { return [BitConverter]::ToString($SHA.ComputeHash($ArchivoAbierto)).Replace('-', '') }
    finally { $ArchivoAbierto.Dispose(); $SHA.Dispose() }
}

function Probar-Python([string]$Ruta) {
    if (-not $Ruta -or -not (Test-Path -LiteralPath $Ruta -PathType Leaf)) { return $false }
    try {
        & $Ruta -I -c 'import ensurepip, sqlite3, ssl, sys, venv; sys.exit(sys.version_info < (3, 12))' 2>$null
        return ($LASTEXITCODE -eq 0)
    } catch { return $false }
}

$Version = '3.12.10'
$Destino = Join-Path $Runtime "python-portable-$Version"
$RutaGuardada = Join-Path $Runtime 'python-path.txt'
$Candidatos = @($env:PELUDITOS_PYTHON, (Join-Path $Destino 'tools\python.exe'))
if (Test-Path -LiteralPath $RutaGuardada) {
    $Candidatos += (Get-Content -LiteralPath $RutaGuardada -Raw -Encoding UTF8)
}
$Candidatos += Join-Path $Runtime 'Python312\python.exe'
$Python = $null
foreach ($Ruta in $Candidatos) {
    if ($Ruta -and (Probar-Python $Ruta.Trim())) {
        $Python = (Resolve-Path -LiteralPath $Ruta.Trim()).Path
        break
    }
}

if (-not $Python) {
    # El paquete oficial de CPython incluye venv, ensurepip y las DLL de Windows.
    Write-Host "Preparando Python portable $Version para Windows x64..."
    $Archivo = Join-Path $Descargas "python-$Version.nupkg"
    $Hash = '0EB85C2DFCCCCF1B17352DE4C397F69194035B7D37149EACC16F1147D93DE3B8'
    if (-not (Test-Path -LiteralPath $Archivo) -or (Hash-PaquetePython $Archivo) -ne $Hash) {
        $Parcial = "$Archivo.$([guid]::NewGuid()).part"
        try {
            Descargar "https://api.nuget.org/v3-flatcontainer/python/$Version/python.$Version.nupkg" $Parcial
            if ((Hash-PaquetePython $Parcial) -ne $Hash) { throw 'Descarga de Python incompleta o distinta de la esperada. Repite el paso 02.' }
            Move-Item -LiteralPath $Parcial -Destination $Archivo -Force
        } finally {
            if (Test-Path -LiteralPath $Parcial) { Remove-Item -LiteralPath $Parcial }
        }
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Temporal = Join-Path $Runtime ("python-extraido-" + [guid]::NewGuid())
    [IO.Compression.ZipFile]::ExtractToDirectory($Archivo, $Temporal)
    # Conserva cualquier copia incompleta anterior para poder revisarla.
    if (-not (Test-Path -LiteralPath $Destino)) {
        Rename-Item -LiteralPath $Temporal -NewName (Split-Path -Leaf $Destino)
    } else { $Destino = $Temporal }
    $Python = Join-Path $Destino 'tools\python.exe'
    & $Python -I -c 'import ensurepip, sqlite3, ssl, sys, venv; print(sys.version)'
    if ($LASTEXITCODE -ne 0) { throw "El Python portable no pudo arrancar (codigo $LASTEXITCODE). Revisa el mensaje anterior." }
}
Set-Content -LiteralPath $RutaGuardada -Value $Python -Encoding UTF8
Write-Host "Python preparado: $Python"
