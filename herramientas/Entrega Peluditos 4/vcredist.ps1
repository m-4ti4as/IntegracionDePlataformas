# Dependencia de los binarios de PostgreSQL para Windows x64.
function Probar-VCRedist {
    $Registro = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
    try {
        $Clave = $Registro.OpenSubKey('SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64')
        if (-not $Clave) { return $false }
        try {
            if ($Clave.GetValue('Installed') -ne 1 -or $Clave.GetValue('Major') -lt 14) { return $false }
        } finally { $Clave.Dispose() }
    } finally { $Registro.Dispose() }
    foreach ($Dll in 'vcruntime140.dll', 'vcruntime140_1.dll', 'msvcp140.dll') {
        if (-not (Test-Path -LiteralPath (Join-Path ([Environment]::SystemDirectory) $Dll) -PathType Leaf)) {
            return $false
        }
    }
    return $true
}

function Instalar-VCRedist {
    if (Probar-VCRedist) {
        Write-Host 'Microsoft Visual C++ v14 x64 ya esta instalado.'
        return
    }
    $Instalador = Join-Path $Descargas 'vc_redist.x64.exe'
    Descargar 'https://aka.ms/vc14/vc_redist.x64.exe' $Instalador
    $Firma = Get-AuthenticodeSignature -LiteralPath $Instalador
    if ($Firma.Status -ne 'Valid' -or $Firma.SignerCertificate.GetNameInfo('SimpleName', $false) -ne 'Microsoft Corporation') {
        throw 'La firma de Microsoft del instalador Visual C++ no es valida.'
    }
    Write-Host 'Firma de Microsoft verificada. Acepta el aviso de Windows para instalar Visual C++.'
    $Proceso = Start-Process -FilePath $Instalador -ArgumentList '/install', '/passive', '/norestart' -Verb RunAs -Wait -PassThru
    if ($Proceso.ExitCode -in 1641, 3010) {
        throw 'Visual C++ solicita reiniciar Windows. Reinicia y vuelve a abrir Instalar Peluditos.cmd.'
    }
    if ($Proceso.ExitCode -notin 0, 1638 -or -not (Probar-VCRedist)) {
        throw "Visual C++ x64 no quedo instalado. Codigo del instalador $($Proceso.ExitCode)."
    }
    Write-Host 'Microsoft Visual C++ v14 x64 instalado y verificado.'
}
