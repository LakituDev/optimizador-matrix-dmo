# Motor: detectar el equipo, recomendar, aplicar y restaurar. Sin interfaz.
$ErrorActionPreference = 'Stop'
if (-not ('MatrixDmo.Pantalla' -as [type])) {
    Add-Type -TypeDefinition ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Nativo.cs')))
}

$Version        = '0.5.1'
$Repo           = 'https://github.com/LakituDev/optimizador-matrix-dmo'
$ExeJuego       = 'Jogadores.exe'
$PerfilNvidia   = 'Matrix DMO'
$ClaveGpu       = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$ClaveCapas     = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
$ClaveJuego     = 'HKCU:\Software\Microsoft\GameBar'
$CarpetaDatos   = Join-Path $env:LOCALAPPDATA 'MatrixDMO-Optimizador'
$ArchivoBackup  = Join-Path $CarpetaDatos 'respaldo.json'
$ArchivoLauncher = Join-Path $CarpetaDatos 'launcher.txt'   # solo si se elige a mano
$FpsMin = 30
$FpsMax = 240

# ---------- Registro ----------

function Get-ArchivoRegistro { Join-Path $CarpetaDatos 'registro.txt' }

function Write-Registro([string]$Texto) {
    # Nunca estorba: si no se puede escribir, el programa sigue igual.
    try {
        $f = Get-ArchivoRegistro
        $enc = New-Object Text.UTF8Encoding $true
        New-Item $CarpetaDatos -ItemType Directory -Force | Out-Null
        if ((Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 500KB) {
            $l = [IO.File]::ReadAllLines($f)
            [IO.File]::WriteAllLines($f, [string[]]$l[[int]($l.Count / 2)..($l.Count - 1)], $enc)   # se queda con lo mas reciente
        }
        # El archivo se envia a otras personas: el nombre de usuario de Windows no hace falta.
        $t = $Texto -replace '(?i)([a-z]:\\+Users\\+)[^\\/:*?"<>|\r\n]+', '$1(usuario)' -replace '\r?\n', "`r`n                     "
        [IO.File]::AppendAllText($f, "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $t`r`n", $enc)
    } catch { }
}

function Write-Inicio($Equipo, [string]$Exe, [string]$Launcher) {
    # Todo lo que hace falta para entender un fallo sin tener el PC delante.
    try {
        $w = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        $l = @("===== Optimizador $Version abierto =====")
        $nombre = if ([int]$w.CurrentBuild -ge 22000) { $w.ProductName -replace 'Windows 10', 'Windows 11' } else { $w.ProductName }   # Windows 11 se sigue presentando como 10
        $l += "Windows: $nombre $($w.DisplayVersion), compilación $($w.CurrentBuild).$($w.UBR). PowerShell $($PSVersionTable.PSVersion). Administrador: $(if ($admin) { 'sí' } else { 'no' })"
        $l += "Procesador: $($Equipo.Cpu), $($Equipo.Hilos) hilos. Memoria: $($Equipo.RamGB) GB"
        foreach ($g in $Equipo.Gpus) { $l += "Gráfica$(if ($g.Nombre -eq $Equipo.Gpu.Nombre) { ' elegida' }): $($g.Nombre), $($g.VramGB) GB, controlador $($g.Controlador)" }
        $l += "Pantalla: $($Equipo.Ancho) x $($Equipo.Alto) a $($Equipo.Hz) Hz, escala $($Equipo.Escala) %"
        $l += "Juego: $(if ($Exe) { $Exe } else { 'no encontrado' }). Launcher: $(if ($Launcher) { $Launcher } else { 'no encontrado' })"
        if ($Exe) {
            $fps = try { Format-Fps (Get-LimiteActual $Equipo.Gpu.Marca ((Split-Path $Exe -Leaf).ToLower())).Fps } catch { "no se pudo leer ($($_.Exception.GetBaseException().Message))" }
            $x = try { Get-Extras $Equipo.Gpu.Marca $Exe } catch { $null }
            $l += "Puesto ahora: imagen $(Format-Imagen (Read-VideoIni (Get-RutaIni $Exe))); gráfica $(Format-Pref (Get-PrefGpu $Exe)); límite $fps; compatibilidad «$($x.Capas)»; energía $($x.Energia); VSync $($x.VSync); modo de juego $(Get-ModoJuego)"
        }
        Write-Registro ($l -join "`n")
    } catch { Write-Registro "No pude anotar los datos del equipo: $(Get-Tecnico $_)" }
}

function Get-Tecnico($Fallo) {
    $x = $Fallo.Exception.GetBaseException()
    $donde = if ($Fallo.InvocationInfo.ScriptName) { " en $(Split-Path $Fallo.InvocationInfo.ScriptName -Leaf):$($Fallo.InvocationInfo.ScriptLineNumber)" }
    "$($x.GetType().FullName) 0x$($x.HResult.ToString('X8')): $($x.Message)$donde"
}

function Get-Motivo($Fallo) {
    # El mismo fallo, contado para quien juega: que paso y que puede hacer.
    $x = $Fallo.Exception.GetBaseException()
    $codigo = $x.HResult -band 0xFFFF
    $admin = 'Cierra el optimizador y abre Optimizador.cmd con clic derecho, «Ejecutar como administrador».'
    if ($x -is [UnauthorizedAccessException] -or $x -is [Security.SecurityException]) { "Windows no dio permiso. $admin Si sigue igual, mira si el antivirus lo bloquea." }
    elseif ($x.Message -match 'permisos de administrador') { "$($x.Message). $admin" }
    elseif ($x -is [IO.DirectoryNotFoundException] -or $x -is [IO.DriveNotFoundException]) { 'Ya no encuentro la carpeta del juego. Pulsa «Cambiar carpeta» y elígela otra vez.' }
    elseif ($x -is [IO.IOException] -and $codigo -in 32, 33) { 'Otro programa está usando el archivo. Cierra el juego y el launcher, e inténtalo otra vez.' }
    elseif ($x -is [IO.IOException] -and $codigo -in 39, 112) { 'No queda espacio en el disco. Libera un poco e inténtalo otra vez.' }
    elseif ($x -is [DllNotFoundException] -or $x -is [EntryPointNotFoundException]) { 'No encuentro el controlador de tu gráfica. Instálalo o actualízalo, reinicia el PC e inténtalo otra vez.' }
    elseif ($x.Message -match '^(NVIDIA|Intel): .*\(codigo') { "El controlador de $($Matches[1]) no lo aceptó. Reinicia el PC; si sigue igual, actualiza el controlador. $($x.Message)" }
    else { $x.Message }
}

# ---------- Deteccion ----------

function Get-TipoGpu([string]$Nombre, [string]$Pnp, [double]$VramGB) {
    $marca = switch -Regex ($Pnp) {
        'VEN_10DE'      { 'NVIDIA' }
        'VEN_1002'      { 'AMD' }
        'VEN_8086'      { 'Intel' }
        default         { return $null }   # adaptadores virtuales
    }
    $integrada = switch ($marca) {
        'NVIDIA' { $false }
        'Intel'  { $Nombre -notmatch 'Arc.*\b[AB]\d{3}' }
        'AMD'    {
            if ($Nombre -match 'Vega \d+ Graphics|Radeon(\(TM\))?( R\d| HD \d+\w?)? Graphics|Radeon(\(TM\))? \d{3}M\b') { $true }
            else { $false }
        }
    }
    # Nivel 1 basico, 2 medio, 3 alto
    $nivel = if (-not $integrada) {
        if ($VramGB -ge 5.5) { 3 } elseif ($VramGB -ge 2.5) { 2 } else { 1 }
    }
    elseif ($marca -eq 'Intel') { if ($Nombre -match 'Iris.*Xe|Arc|^Intel\(R\) Graphics') { 2 } else { 1 } }
    else { if ($Nombre -match 'Radeon(\(TM\))? (R\d|HD)') { 1 } else { 2 } }

    [pscustomobject]@{ Nombre = $Nombre; Marca = $marca; Integrada = $integrada; VramGB = $VramGB; Nivel = $nivel }
}

function Get-Gpus {
    # AdapterRAM se queda en 4 GB: la memoria real esta en el registro del controlador.
    $vram = @{}
    Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0*' -ErrorAction SilentlyContinue |
        ForEach-Object {
            $v = $_.'HardwareInformation.qwMemorySize'
            if ($v -and $_.DriverDesc) { $vram[$_.DriverDesc] = [double]$v / 1GB }
        }
    foreach ($g in Get-CimInstance Win32_VideoController) {
        $gb = if ($vram[$g.Name]) { $vram[$g.Name] } else { [double]$g.AdapterRAM / 1GB }
        $x = Get-TipoGpu $g.Name $g.PNPDeviceID ([math]::Round($gb, 1))
        if ($x) { $x | Add-Member Controlador $g.DriverVersion -PassThru }
    }
}

function Select-GpuJuego($Gpus) {
    # La que Windows elegira con "alto rendimiento": dedicada antes que integrada.
    $Gpus | Sort-Object @{ e = 'Integrada' }, @{ e = 'Nivel'; Descending = $true }, @{ e = 'VramGB'; Descending = $true } | Select-Object -First 1
}

function Get-Equipo {
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $gpus = @(Get-Gpus)
    $p = [MatrixDmo.Pantalla]::Actual()
    $bat = Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue | Select-Object -First 1
    [pscustomobject]@{
        Cpu       = ($cpu.Name -replace '\((R|TM)\)', '' -replace '\s+', ' ').Trim()
        Hilos     = [int]$cpu.NumberOfLogicalProcessors
        RamGB     = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
        Gpus      = $gpus
        Gpu       = Select-GpuJuego $gpus
        Ancho     = $p[0]; Alto = $p[1]; Hz = $p[2]
        Modos     = [MatrixDmo.Pantalla]::Modos()
        SinCargar = [bool]($bat -and $bat.BatteryStatus -eq 1)
        Escala    = [MatrixDmo.Pantalla]::Escala()
    }
}

# ---------- Recomendacion ----------

function Get-Nivel($Equipo) {
    $cpu = if ($Equipo.Hilos -ge 12) { 3 } elseif ($Equipo.Hilos -ge 8) { 2 } else { 1 }
    $ram = if ($Equipo.RamGB -ge 15) { 3 } elseif ($Equipo.RamGB -ge 7) { 2 } else { 1 }
    $gpu = if ($Equipo.Gpu) { $Equipo.Gpu.Nivel } else { 1 }
    ($cpu, $ram, $gpu | Measure-Object -Minimum).Minimum   # manda el componente mas flojo
}

function Get-Resoluciones($Equipo) {
    # Solo modos que la pantalla admite y con su misma proporcion: no deforman la imagen.
    $prop = $Equipo.Ancho / $Equipo.Alto
    $lista = foreach ($m in $Equipo.Modos) {
        $w, $h = [int[]]($m -split 'x')
        if ($h -ge 720 -and $h -le $Equipo.Alto -and [math]::Abs($w / $h - $prop) -lt 0.02) {
            [pscustomobject]@{ Ancho = $w; Alto = $h; Texto = "$w x $h" }
        }
    }
    $nativa = [pscustomobject]@{ Ancho = $Equipo.Ancho; Alto = $Equipo.Alto; Texto = "$($Equipo.Ancho) x $($Equipo.Alto)" }
    @(@($nativa) + @($lista | Where-Object { $_.Texto -ne $nativa.Texto }) | Sort-Object Alto -Descending)
}

# FPS y alto maximo de imagen para cada nivel de PC (basico, medio, alto).
$Perfiles = [ordered]@{
    Ahorro      = @{ Fps = 30, 45, 60; Alto = 800, 1080, 1440 }
    Equilibrado = @{ Fps = 45, 60, 80; Alto = 900, 1440, 99999 }
    Calidad     = @{ Fps = 60, 80, 120; Alto = 1080, 99999, 99999 }
}

function Get-Perfil($Equipo, [string]$Nombre) {
    $i = (Get-Nivel $Equipo) - 1
    $fps = $Perfiles[$Nombre].Fps[$i]
    if ($Equipo.Hz -ge $FpsMin -and $fps -gt $Equipo.Hz) { $fps = $Equipo.Hz }
    # En pantallas de 60 o 75 Hz, Ahorro quedaria igual que Equilibrado: baja a tres cuartos.
    if ($Nombre -eq 'Ahorro') { $fps = [math]::Max($FpsMin, [math]::Min($fps, 5 * [math]::Floor((Get-Perfil $Equipo 'Equilibrado').Fps * 0.75 / 5))) }
    $res = @(Get-Resoluciones $Equipo)
    $elegida = $res | Where-Object { $_.Alto -le $Perfiles[$Nombre].Alto[$i] } | Select-Object -First 1
    if (-not $elegida) { $elegida = $res[-1] }
    [pscustomobject]@{ Nombre = $Nombre; Fps = [int]$fps; Resolucion = $elegida }
}

function Get-Recomendacion($Equipo) {
    $nivel = Get-Nivel $Equipo
    $p = Get-Perfil $Equipo 'Equilibrado'
    [pscustomobject]@{
        Nivel = $nivel; NivelTexto = ('Básico', 'Medio', 'Alto')[$nivel - 1]
        Fps = $p.Fps; Resolucion = $p.Resolucion
    }
}

# ---------- Juego ----------

function Find-Juego {
    # 1) si ya tiene preferencia de GPU en Windows, ahi esta la ruta
    $k = Get-Item $ClaveGpu -ErrorAction SilentlyContinue
    if ($k) {
        $r = $k.GetValueNames() | Where-Object { $_ -like "*\$ExeJuego" -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
        if ($r) { return $r }
    }
    # 2) carpetas habituales; 3) resto de discos
    $u = $env:USERPROFILE
    $cerca = @("$u\Downloads", [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('MyDocuments'), "$u\Games")
    $r = [MatrixDmo.Buscador]::Buscar($cerca, $ExeJuego, 4, 3000)
    if ($r) { return $r }
    $discos = [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object { $_.RootDirectory.FullName }
    [MatrixDmo.Buscador]::Buscar(@($discos), $ExeJuego, 4, 5000)
}

function Test-EsLauncher([string]$Ruta) {
    # Por dentro, no por el nombre: el launcher de este juego menciona el ejecutable que abre.
    try {
        $f = Get-Item -LiteralPath $Ruta
        if ($f.Extension -ne '.exe' -or $f.Name -eq $ExeJuego -or $f.Length -gt 30MB) { return $false }
        $t = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($f.FullName))
        $t.Contains($ExeJuego) -or $t.Contains(($ExeJuego.ToCharArray() -join "`0"))
    } catch { $false }
}

function Find-Launcher([string]$Exe) {
    if (-not $Exe) { return $null }
    $carpeta = Split-Path $Exe
    # 1) el que se eligio a mano para este juego
    if (Test-Path -LiteralPath $ArchivoLauncher) {
        $juego, $ruta = @(Get-Content -LiteralPath $ArchivoLauncher -Encoding UTF8)
        if ($juego -eq $Exe -and $ruta -and (Test-Path -LiteralPath $ruta)) { return $ruta }
    }
    # 2) el de siempre
    $normal = Join-Path $carpeta 'Launcher.exe'
    if (Test-Path -LiteralPath $normal) { return $normal }
    # 3) con otro nombre, junto al juego o en la carpeta de arriba. El de una actualizacion a medias, el ultimo.
    foreach ($d in $carpeta, (Split-Path $carpeta)) {
        if (-not $d) { continue }
        $r = Get-ChildItem -LiteralPath $d -Filter *.exe -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like '*launcher*' -or $_.VersionInfo.OriginalFilename -eq 'Launcher.exe' } |
            Sort-Object { $_.Name -like '*_update*' }, Name | Where-Object { Test-EsLauncher $_.FullName } | Select-Object -First 1
        if ($r) { return $r.FullName }
    }
    # 4) un acceso directo del escritorio o del menu Inicio
    try {
        $w = New-Object -ComObject WScript.Shell
        foreach ($d in 'Desktop', 'CommonDesktopDirectory', 'Programs', 'CommonPrograms') {
            $d = [Environment]::GetFolderPath($d)
            if (-not $d) { continue }
            foreach ($l in Get-ChildItem -LiteralPath $d -Recurse -Filter *.lnk -File -ErrorAction SilentlyContinue) {
                $r = $w.CreateShortcut($l.FullName).TargetPath
                if (($r -like '*launcher*.exe' -or $r -like "$carpeta\*.exe") -and (Test-Path -LiteralPath $r) -and (Test-EsLauncher $r)) { return $r }
            }
        }
    } catch { }
    $null
}

function Save-Launcher([string]$Exe, [string]$Ruta) {
    New-Item $CarpetaDatos -ItemType Directory -Force | Out-Null
    $Exe, $Ruta | Set-Content -LiteralPath $ArchivoLauncher -Encoding UTF8
}

function Get-Abierto([string]$Exe, [string]$Launcher) {
    # 'juego', 'launcher' o nada.
    $carpeta = Split-Path $Exe
    $suyo = if ($Launcher) { [IO.Path]::GetFileNameWithoutExtension($Launcher) } else { 'Launcher' }
    if (Get-Process ([IO.Path]::GetFileNameWithoutExtension($Exe)) -ErrorAction SilentlyContinue) { return 'juego' }
    foreach ($p in Get-Process -Name (@('Launcher', $suyo) | Select-Object -Unique) -ErrorAction SilentlyContinue) {
        # El launcher corre como administrador y Windows oculta su ruta: en la duda, cuenta como abierto.
        if (-not $p.Path -or $p.Path -eq $Launcher -or (Split-Path $p.Path) -eq $carpeta) { return 'launcher' }
    }
}

function Test-JuegoAbierto([string]$Exe, [string]$Launcher) { [bool](Get-Abierto $Exe $Launcher) }

function Get-RutaIni([string]$Exe) { Join-Path (Split-Path $Exe) 'UserData\VideoSettings.ini' }

function Read-VideoIni([string]$Ini) {
    # Lo que pone de verdad el archivo del juego. $null si no existe.
    if (-not (Test-Path -LiteralPath $Ini)) { return $null }
    $t = [IO.File]::ReadAllText($Ini)
    $v = @{}
    foreach ($k in 'Width', 'Height', 'Fullscreen') { $v[$k] = if ($t -match "(?im)^$k[ \t]*=[ \t]*(\d+)") { [int]$Matches[1] } else { 0 } }
    [pscustomobject]@{ Texto = "$($v.Width) x $($v.Height)"; Completa = $v.Fullscreen -eq 1 }
}

function Format-Imagen($V) { if ($V) { "$($V.Texto) en $(if ($V.Completa) { 'pantalla completa' } else { 'ventana' })" } else { 'sin configurar' } }

function Format-Fps([int]$Fps) { if ($Fps -gt 0) { "$Fps FPS" } else { 'sin límite' } }

function Get-PrefGpu([string]$Exe) {
    $k = Get-Item $ClaveGpu -ErrorAction SilentlyContinue
    if ($k) { $k.GetValue($Exe, $null) }
}

function Format-Pref([string]$Valor) {
    switch -Regex ($Valor) { 'GpuPreference=2' { return 'la más potente' } 'GpuPreference=1' { return 'la de ahorro' } }
    'la que elija Windows'
}

function Set-VideoIni([string]$Ini, [int]$Ancho, [int]$Alto, [bool]$PantallaCompleta) {
    if ((Test-Path -LiteralPath $Ini) -and (Get-Item -LiteralPath $Ini -Force).IsReadOnly) {
        throw 'VideoSettings.ini está marcado como «Solo lectura». Está en la carpeta UserData del juego: clic derecho, Propiedades, y quita esa marca.'
    }
    $valores = [ordered]@{ Width = $Ancho; Height = $Alto; Fullscreen = [int]$PantallaCompleta }
    $enc = [Text.Encoding]::Default
    if (Test-Path -LiteralPath $Ini) { $t = [IO.File]::ReadAllText($Ini, $enc) }
    else {
        New-Item (Split-Path $Ini) -ItemType Directory -Force | Out-Null
        $t = "[Video]`r`nWidth=0`r`nHeight=0`r`nFullscreen=0`r`nRenderer=dx11`r`n"
    }
    foreach ($k in $valores.Keys) {
        $re = "(?im)^$k[ \t]*=[^\r\n]*"
        if ($t -match $re) { $t = $t -replace $re, "$k=$($valores[$k])" }
        elseif ($t -match '(?im)^\[Video\]') { $t = $t -replace '(?im)^\[Video\][^\r\n]*', "[Video]`r`n$k=$($valores[$k])" }
        else { $t = "[Video]`r`n$k=$($valores[$k])`r`n" + $t }
    }
    [IO.File]::WriteAllText($Ini, $t, $enc)
}

# ---------- Archivos basura ----------

function Get-Basura([string]$Exe) {
    # Informes que el juego guarda en "crashs" cuando falla. $null si no existe la carpeta.
    if (-not $Exe) { return $null }
    $d = Get-Item -LiteralPath (Join-Path (Split-Path $Exe) 'crashs') -Force -ErrorAction SilentlyContinue
    # Un enlace podria apuntar a otra carpeta: ahi no se borra nada.
    if (-not $d -or -not $d.PSIsContainer -or ($d.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return $null }
    $f = @($d.GetFiles() | Where-Object { $_.Extension -in '.dmp', '.log', '.txt' })
    [pscustomobject]@{ Archivos = $f; Total = $f.Count; Bytes = [long]($f | Measure-Object Length -Sum).Sum }
}

function Clear-Basura([string]$Exe) {
    $b = Get-Basura $Exe
    $r = [pscustomobject]@{ Borrados = 0; Bytes = [long]0; Fallos = 0 }
    if ($b) {
        foreach ($f in $b.Archivos) {
            try { $n = $f.Length; [IO.File]::Delete($f.FullName); $r.Borrados++; $r.Bytes += $n } catch { $r.Fallos++ }
        }
    }
    $r
}

function Invoke-Limpiar([string]$Exe) {
    $r = Clear-Basura $Exe
    New-Paso 'Archivos borrados' 'ok' "$($r.Borrados)"
    New-Paso 'Espacio liberado' 'ok' (Format-Peso $r.Bytes)
    if ($r.Fallos) { New-Paso 'Sin borrar' 'error' "$($r.Fallos)" }
}

function Format-Peso([long]$Bytes) {
    $es = [Globalization.CultureInfo]::GetCultureInfo('es-ES')
    if ($Bytes -ge 1GB) { ($Bytes / 1GB).ToString('N1', $es) + ' GB' }
    elseif ($Bytes -ge 1MB) { ($Bytes / 1MB).ToString('N0', $es) + ' MB' }
    else { [math]::Ceiling($Bytes / 1KB).ToString('N0', $es) + ' KB' }
}

# ---------- Limite de FPS segun la marca ----------

function Get-LimiteActual([string]$Marca, [string]$App) {
    # Fps -1 = sin limite; Perfil = ya existia un perfil NVIDIA para el juego
    if ($Marca -eq 'NVIDIA') {
        $n = New-Object MatrixDmo.Nvidia
        try {
            $h = $n.PerfilDeExe($App)
            if ($h -eq [IntPtr]::Zero) { return [pscustomobject]@{ Fps = -1; Perfil = $false } }
            return [pscustomobject]@{ Fps = $n.Leer($h, [MatrixDmo.Nvidia]::FPS); Perfil = $true }
        } finally { $n.Dispose() }
    }
    if ($Marca -eq 'Intel') {
        $i = New-Object MatrixDmo.Intel
        try { return [pscustomobject]@{ Fps = $i.LeerFps($App); Perfil = $false } } finally { $i.Dispose() }
    }
    [pscustomobject]@{ Fps = -1; Perfil = $false }
}

function Set-Limite([string]$Marca, [string]$App, [int]$Fps) {
    if ($Marca -eq 'NVIDIA') {
        $n = New-Object MatrixDmo.Nvidia
        try {
            $h = $n.PerfilDeExe($App)
            if ($h -eq [IntPtr]::Zero) { $h = $n.Crear($PerfilNvidia, $App) }
            $n.Poner($h, [MatrixDmo.Nvidia]::FPS, $Fps); $n.Guardar()
        } finally { $n.Dispose() }
    }
    elseif ($Marca -eq 'Intel') {
        $i = New-Object MatrixDmo.Intel
        try {
            if (-not $i.Compatible) { throw 'Esta gráfica Intel no permite limitar FPS por juego' }
            $i.PonerFps($App, $Fps)
        } finally { $i.Dispose() }
    }
    # Se vuelve a leer del controlador: solo cuenta si de verdad quedo guardado.
    $v = (Get-LimiteActual $Marca $App).Fps
    if ($v -ne $Fps) { throw "El controlador no guardó el límite (leído: $v)" }
}

function Set-Valor($N, $H, [uint32]$Id, [int]$Valor) {
    if ($Valor -ge 0) { $N.Poner($H, $Id, $Valor) } else { $N.Quitar($H, $Id) }   # -1 = sin valor propio
}

function Reset-Limite([string]$Marca, [string]$App, $Antes, $Extras) {
    if ($Marca -eq 'NVIDIA') {
        $n = New-Object MatrixDmo.Nvidia
        try {
            $h = $n.PerfilDeExe($App)
            if ($h -eq [IntPtr]::Zero) {
                if (-not $Antes.Perfil) { return }
                $h = $n.Crear($PerfilNvidia, $App)   # lo borro "Dejar de fabrica"
            }
            if (-not $Antes.Perfil -and $n.Nombre($h) -eq $PerfilNvidia) { $n.Borrar($h) }
            else {
                Set-Valor $n $h ([MatrixDmo.Nvidia]::FPS) $Antes.Fps
                if ($Extras) {
                    Set-Valor $n $h ([MatrixDmo.Nvidia]::ENERGIA) $Extras.Energia
                    Set-Valor $n $h ([MatrixDmo.Nvidia]::VSYNC) $Extras.VSync
                }
            }
            $n.Guardar()
        } finally { $n.Dispose() }
    }
    elseif ($Marca -eq 'Intel') {
        $i = New-Object MatrixDmo.Intel
        try { if ($Antes.Fps -ge 0) { $i.PonerFps($App, $Antes.Fps) } else { $i.QuitarFps($App) } } finally { $i.Dispose() }
    }
}

# ---------- Opciones extra ----------

function Get-Extras([string]$Marca, [string]$Exe) {
    # Lo que hay puesto ahora mismo. Capas = opciones de compatibilidad de Windows para el juego.
    $k = Get-Item $ClaveCapas -ErrorAction SilentlyContinue
    $r = [pscustomobject]@{ Capas = $null; Energia = -1; VSync = -1 }
    if ($k) { $r.Capas = $k.GetValue($Exe, $null) }
    if ($Marca -eq 'NVIDIA') {
        $n = New-Object MatrixDmo.Nvidia
        try {
            $h = $n.PerfilDeExe((Split-Path $Exe -Leaf).ToLower())
            if ($h -ne [IntPtr]::Zero) {
                $r.Energia = $n.Leer($h, [MatrixDmo.Nvidia]::ENERGIA)
                $r.VSync = $n.Leer($h, [MatrixDmo.Nvidia]::VSYNC)
            }
        } finally { $n.Dispose() }
    }
    $r
}

function Set-Capas([string]$Exe, $Valor) {
    if ($Valor) {
        if (-not (Test-Path $ClaveCapas)) { New-Item $ClaveCapas -Force | Out-Null }
        New-ItemProperty $ClaveCapas -Name $Exe -Value $Valor -PropertyType String -Force | Out-Null
    }
    else { (Get-Item $ClaveCapas -ErrorAction SilentlyContinue) | Remove-ItemProperty -Name $Exe -ErrorAction SilentlyContinue }
}

function Set-Nitidez([string]$Exe) {
    # Solo toca lo relativo al escalado; respeta otras opciones de compatibilidad que tenga el juego.
    $lista = @("$((Get-Extras '' $Exe).Capas)" -split '\s+' | Where-Object { $_ -and $_ -ne '~' -and $_ -notmatch 'DPIAWARE|DPIUNAWARE' })
    Set-Capas $Exe ('~ ' + (($lista + 'HIGHDPIAWARE') -join ' '))
}

function Get-ModoJuego {
    # Modo de juego de Windows: 1 activado, 0 apagado, -1 sin valor (activado de fabrica).
    $v = (Get-ItemProperty $ClaveJuego -ErrorAction SilentlyContinue).AutoGameModeEnabled
    if ($null -eq $v) { -1 } else { [int]$v }
}

function Set-ModoJuego([int]$Valor) {
    if ($Valor -ge 0) {
        if (-not (Test-Path $ClaveJuego)) { New-Item $ClaveJuego -Force | Out-Null }
        New-ItemProperty $ClaveJuego -Name AutoGameModeEnabled -Value $Valor -PropertyType DWord -Force | Out-Null
    }
    else { Remove-ItemProperty $ClaveJuego -Name AutoGameModeEnabled -ErrorAction SilentlyContinue }
}

function Set-ExtrasNvidia([string]$App, [bool]$Energia, [bool]$VSync, $Antes) {
    # Lo que no se marca vuelve al valor que tenia antes de usar el optimizador.
    $n = New-Object MatrixDmo.Nvidia
    try {
        $h = $n.PerfilDeExe($App)
        if ($h -eq [IntPtr]::Zero) {
            if (-not $Energia -and -not $VSync) { return }
            $h = $n.Crear($PerfilNvidia, $App)
        }
        Set-Valor $n $h ([MatrixDmo.Nvidia]::ENERGIA) $(if ($Energia) { [MatrixDmo.Nvidia]::ENERGIA_MAXIMA } else { $Antes.Energia })
        Set-Valor $n $h ([MatrixDmo.Nvidia]::VSYNC) $(if ($VSync) { [MatrixDmo.Nvidia]::VSYNC_ACTIVADO } else { $Antes.VSync })
        $n.Guardar()
    } finally { $n.Dispose() }
}

# ---------- Aplicar y restaurar ----------

function Get-Aplicado($Equipo, [string]$Exe) {
    # Lo que se aplico la ultima vez, para mostrarlo al volver a abrir. $null si no hay nada aplicado.
    if (-not $Exe -or -not (Test-Path -LiteralPath $ArchivoBackup)) { return $null }
    $b = Get-Content -LiteralPath $ArchivoBackup -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($b.DeFabrica) { return $null }
    $ini = Get-RutaIni $Exe
    if ($b.Exe -ne $Exe -or -not (Test-Path -LiteralPath $ini)) { return $null }
    $v = Read-VideoIni $ini
    $fps = try { (Get-LimiteActual $Equipo.Gpu.Marca ((Split-Path $Exe -Leaf).ToLower())).Fps } catch { -1 }
    [pscustomobject]@{ Texto = $v.Texto; Completa = $v.Completa; Fps = $fps }
}

function New-Paso([string]$Nombre, [string]$Estado, [string]$Detalle, [string]$Nota, [string]$Tecnico) {
    # Estado: ok | manual | omitido | error. Nota explica el porque; Tecnico va solo al registro.
    [pscustomobject]@{ Nombre = $Nombre; Estado = $Estado; Detalle = $Detalle; Nota = $Nota; Tecnico = $Tecnico }
}

function Invoke-Paso([string]$Nombre, [scriptblock]$Hacer) {
    try { & $Hacer } catch { New-Paso $Nombre 'error' (Get-Motivo $_) '' (Get-Tecnico $_) }
}

function Confirm-Cambio($Leido, $Esperado) {
    # Que no haya habido error no basta: se vuelve a leer y tiene que coincidir.
    if ("$Leido" -ne "$Esperado") {
        $hay = if ("$Leido") { $Leido } else { 'nada' }
        throw "Lo cambié, pero al comprobarlo no se quedó guardado (ahora pone: $hay). Otro programa pudo impedirlo, como el antivirus."
    }
}

function Get-Nota([string]$Antes, [string]$Ahora, [string]$Donde) {
    if ($Antes -eq $Ahora) { "Ya estaba así. Comprobado en $Donde." } else { "Antes: $Antes. Comprobado en $Donde." }
}

function Save-Respaldo($B) { $B | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $ArchivoBackup -Encoding UTF8 }

function Get-Respaldo([string]$Marca, [string]$Exe, [bool]$DeFabrica) {
    # Guarda el estado original una sola vez; aplicar de nuevo no lo pisa.
    if (-not (Test-Path -LiteralPath $ArchivoBackup)) {
        $ini = Get-RutaIni $Exe
        $lim = try { Get-LimiteActual $Marca ((Split-Path $Exe -Leaf).ToLower()) } catch { [pscustomobject]@{ Fps = -1; Perfil = $false } }
        $k = Get-Item $ClaveGpu -ErrorAction SilentlyContinue
        $iniAntes = $null
        if (Test-Path -LiteralPath $ini) { $iniAntes = [Convert]::ToBase64String([IO.File]::ReadAllBytes($ini)) }
        $pref = $null
        if ($k) { $pref = $k.GetValue($Exe, $null) }
        New-Item $CarpetaDatos -ItemType Directory -Force | Out-Null
        Save-Respaldo ([pscustomobject]@{ Exe = $Exe; Marca = $Marca; Limite = $lim; GpuPref = $pref; Ini = $iniAntes; Extras = (Get-Extras $Marca $Exe) })
    }
    $b = Get-Content -LiteralPath $ArchivoBackup -Raw -Encoding UTF8 | ConvertFrom-Json
    # Un respaldo de la version 0.1 no trae Extras porque no los tocaba: lo que hay ahora es lo original.
    if (-not $b.Extras) { $b | Add-Member Extras (Get-Extras $Marca $Exe) -Force }
    $b | Add-Member DeFabrica $DeFabrica -Force
    Save-Respaldo $b
    $b
}

function Invoke-Aplicar($Equipo, [string]$Exe, [int]$Ancho, [int]$Alto, [bool]$PantallaCompleta, [int]$Fps, [bool]$Nitidez, [bool]$Energia, [bool]$VSync, $ModoJuego = $null) {
    $app = (Split-Path $Exe -Leaf).ToLower()
    $ini = Get-RutaIni $Exe
    $marca = $Equipo.Gpu.Marca

    $b = Get-Respaldo $marca $Exe $false

    Invoke-Paso 'Imagen' {
        $antes = Format-Imagen (Read-VideoIni $ini)
        $quiero = "$Ancho x $Alto en $(if ($PantallaCompleta) { 'pantalla completa' } else { 'ventana' })"
        Set-VideoIni $ini $Ancho $Alto $PantallaCompleta
        Confirm-Cambio (Format-Imagen (Read-VideoIni $ini)) $quiero
        New-Paso 'Imagen' 'ok' $quiero (Get-Nota $antes $quiero 'el archivo del juego')
    }

    Invoke-Paso 'Gráfica' {
        $antes = Format-Pref (Get-PrefGpu $Exe)
        if (-not (Test-Path $ClaveGpu)) { New-Item $ClaveGpu -Force | Out-Null }
        New-ItemProperty $ClaveGpu -Name $Exe -Value 'GpuPreference=2;' -PropertyType String -Force | Out-Null
        Confirm-Cambio (Get-PrefGpu $Exe) 'GpuPreference=2;'
        New-Paso 'Gráfica' 'ok' ($Equipo.Gpu.Nombre -replace '^(NVIDIA|AMD|Intel(\(R\))?) ') (Get-Nota $antes 'la más potente' 'Windows')
    }

    if ($marca -eq 'AMD') {
        New-Paso 'Límite de FPS' 'manual' "En AMD se pone a mano: mira los pasos para $Fps FPS" 'No puedo ponerlo yo: AMD solo deja a los programas limitar todos los juegos a la vez.'
    } else {
        Invoke-Paso 'Límite de FPS' {
            $antes = Format-Fps (Get-LimiteActual $marca $app).Fps
            Set-Limite $marca $app $Fps   # ya se comprueba dentro
            New-Paso 'Límite de FPS' 'ok' "$Fps FPS, solo en Matrix DMO" (Get-Nota $antes "$Fps FPS" "el controlador de $marca")
        }
    }

    Invoke-Paso 'Imagen nítida' {
        if ($Nitidez) {
            Set-Nitidez $Exe
            Confirm-Cambio ("$((Get-Extras '' $Exe).Capas)" -match '\bHIGHDPIAWARE\b') $true
            New-Paso 'Imagen nítida' 'ok' 'Windows ya no estira el juego' 'Comprobado en las opciones de compatibilidad de Windows.'
        }
        else {
            Set-Capas $Exe $b.Extras.Capas
            Confirm-Cambio (Get-Extras '' $Exe).Capas $b.Extras.Capas
            if ($Equipo.Escala -gt 100) { New-Paso 'Imagen nítida' 'omitido' 'Sin marcar' "Windows amplía tu pantalla al $($Equipo.Escala) %: márcala si ves el juego borroso." }
            else { New-Paso 'Imagen nítida' 'omitido' 'No hace falta' 'Windows no amplía tu pantalla, así que no emborrona el juego.' }
        }
    }

    # Es un ajuste de todo Windows: solo se toca, y se guarda en el respaldo, si de verdad cambia.
    if ($null -ne $ModoJuego) {
        Invoke-Paso 'Modo de juego' {
            $antes = Get-ModoJuego
            if ([bool]$ModoJuego -ne ($antes -ne 0)) {
                if ($null -eq $b.ModoJuego) {
                    $b | Add-Member ModoJuego $antes -Force
                    Save-Respaldo $b
                }
                Set-ModoJuego ([int][bool]$ModoJuego)
                Confirm-Cambio (Get-ModoJuego) ([int][bool]$ModoJuego)
            }
            $que = if ($ModoJuego) { 'Activado' } else { 'Desactivado' }
            New-Paso 'Modo de juego' 'ok' "$que para todos tus juegos" (Get-Nota $(if ($antes -ne 0) { 'Activado' } else { 'Desactivado' }) $que 'Windows')
        }
    }

    if ($marca -ne 'NVIDIA') {
        New-Paso 'Extras de NVIDIA' 'omitido' 'No disponibles' "Máximo rendimiento y VSync solo los puedo cambiar en gráficas NVIDIA. La tuya es $marca."
        return
    }
    Invoke-Paso 'Extras de NVIDIA' {
        $conVSync = $VSync -and $PantallaCompleta   # en ventana Windows ya evita la imagen cortada
        $antes = Get-Extras $marca $Exe
        Set-ExtrasNvidia $app $Energia $conVSync $b.Extras
        $ahora = Get-Extras $marca $Exe
        Invoke-Paso 'Máximo rendimiento' {
            $quiero = if ($Energia) { [MatrixDmo.Nvidia]::ENERGIA_MAXIMA } else { $b.Extras.Energia }
            Confirm-Cambio $ahora.Energia $quiero
            if ($Energia) { New-Paso 'Máximo rendimiento' 'ok' 'Activado, solo en Matrix DMO' (Get-Nota $(if ($antes.Energia -eq $quiero) { 'Activado' } else { 'desactivado' }) 'Activado' 'el controlador de NVIDIA') }
            else { New-Paso 'Máximo rendimiento' 'omitido' 'Sin marcar' 'Márcalo solo si notas tirones: gasta y calienta más.' }
        }
        Invoke-Paso 'VSync' {
            $quiero = if ($conVSync) { [MatrixDmo.Nvidia]::VSYNC_ACTIVADO } else { $b.Extras.VSync }
            Confirm-Cambio $ahora.VSync $quiero
            if ($conVSync) { New-Paso 'VSync' 'ok' 'Activado, solo en Matrix DMO' (Get-Nota $(if ($antes.VSync -eq $quiero) { 'Activado' } else { 'desactivado' }) 'Activado' 'el controlador de NVIDIA') }
            elseif ($VSync) { New-Paso 'VSync' 'omitido' 'No se aplica en ventana' 'Ahí Windows ya evita la imagen cortada. Solo sirve en pantalla completa.' }
            else { New-Paso 'VSync' 'omitido' 'Sin marcar' 'Márcalo si juegas en pantalla completa y ves la imagen cortada.' }
        }
    }
}

function Invoke-Fabrica($Equipo, [string]$Exe) {
    # Como recien instalado. El respaldo se conserva, asi que Restaurar tambien deshace esto.
    $app = (Split-Path $Exe -Leaf).ToLower()
    $marca = $Equipo.Gpu.Marca
    $b = Get-Respaldo $marca $Exe $true

    # Los valores con los que el launcher crea VideoSettings.ini la primera vez.
    Invoke-Paso 'Imagen' {
        $ini = Get-RutaIni $Exe
        $antes = Format-Imagen (Read-VideoIni $ini)
        $quiero = '1024 x 768 en pantalla completa'
        Set-VideoIni $ini 1024 768 $true
        Confirm-Cambio (Format-Imagen (Read-VideoIni $ini)) $quiero
        New-Paso 'Imagen' 'ok' $quiero (Get-Nota $antes $quiero 'el archivo del juego')
    }

    Invoke-Paso 'Gráfica' {
        $antes = Format-Pref (Get-PrefGpu $Exe)
        (Get-Item $ClaveGpu -ErrorAction SilentlyContinue) | Remove-ItemProperty -Name $Exe -ErrorAction SilentlyContinue
        Confirm-Cambio (Get-PrefGpu $Exe) ''
        New-Paso 'Gráfica' 'ok' 'La que elija Windows' (Get-Nota $antes 'la que elija Windows' 'Windows')
    }

    if ($marca -eq 'AMD') { New-Paso 'Límite de FPS' 'manual' 'Si activaste Radeon Chill, desactívalo en AMD Software' }
    else {
        Invoke-Paso 'Límite de FPS' {
            $antes = (Get-LimiteActual $marca $app).Fps
            if ($marca -eq 'NVIDIA' -or $antes -ge 0) {
                Reset-Limite $marca $app ([pscustomobject]@{ Fps = -1; Perfil = $false }) ([pscustomobject]@{ Energia = -1; VSync = -1 })
            }
            Confirm-Cambio (Format-Fps (Get-LimiteActual $marca $app).Fps) 'sin límite'
            New-Paso 'Límite de FPS' 'ok' 'Sin límite' (Get-Nota (Format-Fps $antes) 'sin límite' "el controlador de $marca")
        }
    }

    Invoke-Paso 'Opciones extra' {
        Set-Capas $Exe $null
        $x = Get-Extras $marca $Exe
        Confirm-Cambio "$($x.Capas)|$($x.Energia)|$($x.VSync)" '|-1|-1'
        New-Paso 'Opciones extra' 'ok' 'Quitadas' 'Comprobado: no queda ninguna puesta en el juego.'
    }

    # El Modo de juego es de todo Windows: solo se devuelve si lo cambio este programa.
    if ($null -ne $b.ModoJuego) { Reset-ModoJuego $b.ModoJuego }
}

function Reset-ModoJuego([int]$Valor) {
    Invoke-Paso 'Modo de juego' {
        Set-ModoJuego $Valor
        Confirm-Cambio (Get-ModoJuego) $Valor
        New-Paso 'Modo de juego' 'ok' 'Como lo tenías' "$(if ($Valor -ne 0) { 'Activado' } else { 'Desactivado' }). Comprobado en Windows."
    }
}

function Invoke-Restaurar {
    if (-not (Test-Path -LiteralPath $ArchivoBackup)) { throw 'No hay nada que restaurar.' }
    $b = Get-Content -LiteralPath $ArchivoBackup -Raw -Encoding UTF8 | ConvertFrom-Json
    $app = (Split-Path $b.Exe -Leaf).ToLower()
    $fallos = 0
    & {
        Invoke-Paso 'Imagen' {
            $ini = Get-RutaIni $b.Exe
            if ($b.Ini) { [IO.File]::WriteAllBytes($ini, [Convert]::FromBase64String($b.Ini)) }
            elseif (Test-Path -LiteralPath $ini) { Remove-Item -LiteralPath $ini }
            $hay = if (Test-Path -LiteralPath $ini) { [Convert]::ToBase64String([IO.File]::ReadAllBytes($ini)) }
            if ("$hay" -ne "$($b.Ini)") { Confirm-Cambio (Format-Imagen (Read-VideoIni $ini)) 'lo que tenías' }
            New-Paso 'Imagen' 'ok' 'Como la tenías' "Ahora: $(Format-Imagen (Read-VideoIni $ini)). Comprobado en el archivo del juego."
        }
        Invoke-Paso 'Gráfica' {
            if ($b.GpuPref) { New-ItemProperty $ClaveGpu -Name $b.Exe -Value $b.GpuPref -PropertyType String -Force | Out-Null }
            else { (Get-Item $ClaveGpu -ErrorAction SilentlyContinue) | Remove-ItemProperty -Name $b.Exe -ErrorAction SilentlyContinue }
            Confirm-Cambio (Get-PrefGpu $b.Exe) $b.GpuPref
            New-Paso 'Gráfica' 'ok' 'Como la tenías' "Ahora: $(Format-Pref $b.GpuPref). Comprobado en Windows."
        }
        Invoke-Paso 'Límite de FPS' {
            Reset-Limite $b.Marca $app $b.Limite $b.Extras
            if ($b.Marca -eq 'AMD') { New-Paso 'Límite de FPS' 'manual' 'Si activaste Radeon Chill, desactívalo en AMD Software' }
            else {
                $antes = Format-Fps $b.Limite.Fps
                Confirm-Cambio (Format-Fps (Get-LimiteActual $b.Marca $app).Fps) $antes
                New-Paso 'Límite de FPS' 'ok' 'Como lo tenías' "Ahora: $antes. Comprobado en el controlador de $($b.Marca)."
            }
        }
        if ($b.Extras) {
            Invoke-Paso 'Opciones extra' {
                Set-Capas $b.Exe $b.Extras.Capas
                $x = Get-Extras $b.Marca $b.Exe
                Confirm-Cambio "$($x.Capas)|$($x.Energia)|$($x.VSync)" "$($b.Extras.Capas)|$($b.Extras.Energia)|$($b.Extras.VSync)"
                New-Paso 'Opciones extra' 'ok' 'Como las tenías' 'Comprobadas una a una.'
            }
        }
        if ($null -ne $b.ModoJuego) { Reset-ModoJuego $b.ModoJuego }
    } | ForEach-Object { if ($_.Estado -eq 'error') { $fallos++ }; $_ }
    if (-not $fallos) { Remove-Item -LiteralPath $ArchivoBackup }   # si algo fallo, se conserva para reintentar
}

# ---------- Actualizar desde GitHub (solo si se pide) ----------

function Get-UltimaVersion {
    # GitHub redirige /releases/latest a la pagina de la ultima version publicada.
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $r = [Net.WebRequest]::Create("$Repo/releases/latest")
    $r.AllowAutoRedirect = $false; $r.Timeout = 10000; $r.UserAgent = 'MatrixDMO-Optimizador'
    $resp = $r.GetResponse()
    try { $destino = $resp.Headers['Location'] } finally { $resp.Close() }
    if ($destino -notmatch '/releases/tag/v(\d+\.\d+\.\d+)$') { throw 'GitHub no devolvió ninguna versión.' }
    [version]$Matches[1]
}

function Save-Zip([version]$V, [string]$Archivo) {
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest "$Repo/archive/refs/tags/v$V.zip" -OutFile $Archivo -UseBasicParsing -TimeoutSec 60 -UserAgent 'MatrixDMO-Optimizador'
}

function Test-Descarga([string]$Carpeta, [version]$V) {
    foreach ($f in 'Optimizador.cmd', 'src\Interfaz.ps1', 'src\Nucleo.ps1', 'src\Nativo.cs') {
        if (-not (Test-Path -LiteralPath (Join-Path $Carpeta $f))) { throw "La descarga está incompleta: falta $f." }
    }
    foreach ($f in Get-ChildItem -LiteralPath $Carpeta -Recurse -Filter *.ps1) {
        $errores = $null
        [void][Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$errores)
        if ($errores) { throw "La descarga está dañada: $($f.Name)." }
    }
    # Si el numero no coincide, se ofreceria la misma actualizacion una y otra vez.
    if ([IO.File]::ReadAllText((Join-Path $Carpeta 'src\Nucleo.ps1')) -notmatch "(?m)^\`$Version\s*=\s*'$([regex]::Escape("$V"))'") {
        throw "La descarga no corresponde a la versión $V."
    }
}

function Install-Version([version]$V, [string]$Destino) {
    $tmp = Join-Path ([IO.Path]::GetTempPath()) "MatrixDMO-Optimizador-$([guid]::NewGuid().ToString('N'))"
    try {
        New-Item "$tmp\antes" -ItemType Directory -Force | Out-Null
        Save-Zip $V "$tmp\v.zip"
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        try { [IO.Compression.ZipFile]::ExtractToDirectory("$tmp\v.zip", "$tmp\zip") }
        catch { throw 'La descarga está dañada. Inténtalo otra vez.' }
        $nuevo = (Get-ChildItem -LiteralPath "$tmp\zip" -Directory | Select-Object -First 1).FullName
        if (-not $nuevo) { throw 'La descarga está vacía.' }
        Test-Descarga $nuevo $V

        $rutas = @(Get-ChildItem -LiteralPath $nuevo -Recurse -File -Force | ForEach-Object { $_.FullName.Substring($nuevo.Length + 1) })
        $previos = @($rutas | Where-Object { Test-Path -LiteralPath (Join-Path $Destino $_) })
        foreach ($f in $previos) { Copy-Archivo (Join-Path $Destino $f) (Join-Path "$tmp\antes" $f) }
        try { foreach ($f in $rutas) { Copy-Archivo (Join-Path $nuevo $f) (Join-Path $Destino $f) } }
        catch {
            foreach ($f in $previos) { try { Copy-Archivo (Join-Path "$tmp\antes" $f) (Join-Path $Destino $f) } catch { } }
            throw 'No pude cambiar los archivos, así que sigues con la versión que tenías. Mueve la carpeta al Escritorio e inténtalo otra vez.'
        }
    }
    finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

function Copy-Archivo([string]$De, [string]$A) {
    New-Item (Split-Path $A) -ItemType Directory -Force | Out-Null
    Copy-Item -LiteralPath $De -Destination $A -Force
}
