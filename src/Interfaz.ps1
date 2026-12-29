# Ventana del optimizador. La logica esta en Nucleo.ps1.
param([switch]$SoloCrear)   # crea la ventana sin mostrarla (para pruebas)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
# La consola esta oculta: un fallo al arrancar debe verse.
trap { [void][Windows.MessageBox]::Show("$_", 'Optimizador de Matrix DMO'); exit 1 }
. (Join-Path $PSScriptRoot 'Nucleo.ps1')

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Optimizador de Matrix DMO" Width="560" SizeToContent="Height" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen" Background="#14171F" Foreground="#EEF1F6"
        FontFamily="Segoe UI" FontSize="14" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style TargetType="Border" x:Key="Tarjeta">
      <Setter Property="Background" Value="#1D222D"/><Setter Property="CornerRadius" Value="8"/>
      <Setter Property="Padding" Value="16,12"/><Setter Property="Margin" Value="0,0,0,12"/>
    </Style>
    <Style TargetType="TextBlock" x:Key="Titulo">
      <Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Margin" Value="0,0,0,8"/>
    </Style>
    <Style TargetType="TextBlock" x:Key="Nota">
      <Setter Property="Foreground" Value="#A3ADBE"/><Setter Property="FontSize" Value="12.5"/><Setter Property="TextWrapping" Value="Wrap"/>
    </Style>
    <ControlTemplate x:Key="Plantilla" TargetType="ButtonBase">
      <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
              BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6" Padding="{TemplateBinding Padding}">
        <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
      </Border>
      <ControlTemplate.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.88"/></Trigger>
        <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#EEF1F6"/></Trigger>
        <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
      </ControlTemplate.Triggers>
    </ControlTemplate>
    <Style TargetType="ButtonBase" x:Key="Boton">
      <Setter Property="Template" Value="{StaticResource Plantilla}"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Background" Value="#2A3140"/><Setter Property="Foreground" Value="#EEF1F6"/>
      <Setter Property="BorderBrush" Value="#3A4356"/><Setter Property="BorderThickness" Value="1"/><Setter Property="Padding" Value="14,8"/>
    </Style>
    <Style TargetType="CheckBox" x:Key="Opcion">
      <Setter Property="Foreground" Value="#EEF1F6"/><Setter Property="Margin" Value="0,4,0,0"/><Setter Property="Cursor" Value="Hand"/>
      <Style.Triggers><Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger></Style.Triggers>
    </Style>
    <Style TargetType="RadioButton" x:Key="Modo" BasedOn="{StaticResource Boton}">
      <Setter Property="Padding" Value="10,14"/>
      <Style.Triggers>
        <Trigger Property="IsChecked" Value="True">
          <Setter Property="Background" Value="#3B2C14"/><Setter Property="BorderBrush" Value="#FFA62B"/>
        </Trigger>
      </Style.Triggers>
    </Style>
  </Window.Resources>
  <ScrollViewer VerticalScrollBarVisibility="Auto" Focusable="False">
  <StackPanel x:Name="Panel" Margin="20,16,20,18">
    <TextBlock Text="Optimizador de Matrix DMO" FontSize="21" FontWeight="SemiBold" Margin="0,0,0,12"/>

    <Border Style="{StaticResource Tarjeta}">
      <StackPanel>
        <DockPanel>
          <TextBlock x:Name="Nivel" DockPanel.Dock="Right" Foreground="#FFA62B" FontWeight="SemiBold"/>
          <TextBlock Text="Tu PC" Style="{StaticResource Titulo}"/>
        </DockPanel>
        <TextBlock x:Name="Specs" Text="Detectando..." TextWrapping="Wrap" LineHeight="21"/>
        <TextBlock x:Name="Aviso" Style="{StaticResource Nota}" Foreground="#FFC670" Margin="0,8,0,0" Visibility="Collapsed"/>
      </StackPanel>
    </Border>

    <Border Style="{StaticResource Tarjeta}">
      <DockPanel>
        <Button x:Name="Buscar" DockPanel.Dock="Right" Content="Cambiar" Style="{StaticResource Boton}" VerticalAlignment="Center"/>
        <StackPanel Margin="0,0,12,0">
          <TextBlock Text="Carpeta del juego" Style="{StaticResource Titulo}" Margin="0,0,0,3"/>
          <TextBlock x:Name="Ruta" Style="{StaticResource Nota}" Text="Buscando..."/>
        </StackPanel>
      </DockPanel>
    </Border>

    <Border Style="{StaticResource Tarjeta}">
      <StackPanel>
        <TextBlock Text="¿Cómo quieres jugar?" Style="{StaticResource Titulo}"/>
        <UniformGrid Columns="2">
          <RadioButton x:Name="Ventana" Content="Ventana" GroupName="m" Style="{StaticResource Modo}" Margin="0,0,5,0"/>
          <RadioButton x:Name="Completa" Content="Pantalla completa" GroupName="m" Style="{StaticResource Modo}" Margin="5,0,0,0"/>
        </UniformGrid>
        <Grid Margin="0,16,0,0">
          <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions>
          <StackPanel Margin="0,0,5,0">
            <TextBlock Text="Resolución" Style="{StaticResource Titulo}"/>
            <ComboBox x:Name="Res" Height="40" DisplayMemberPath="Texto" VerticalContentAlignment="Center" Padding="10,0" Foreground="#14171F"/>
          </StackPanel>
          <StackPanel Grid.Column="1" Margin="5,0,0,0">
            <TextBlock Text="Límite de FPS" Style="{StaticResource Titulo}"/>
            <DockPanel Height="40">
              <RepeatButton x:Name="Menos" DockPanel.Dock="Left" Content="◀" Width="48" Padding="0" Style="{StaticResource Boton}" AutomationProperties.Name="Bajar FPS"/>
              <RepeatButton x:Name="Mas" DockPanel.Dock="Right" Content="▶" Width="48" Padding="0" Style="{StaticResource Boton}" AutomationProperties.Name="Subir FPS"/>
              <TextBlock x:Name="Fps" FontSize="22" FontWeight="SemiBold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </DockPanel>
          </StackPanel>
        </Grid>
        <TextBlock x:Name="Consejo" Style="{StaticResource Nota}" Margin="0,10,0,0"/>
      </StackPanel>
    </Border>

    <Border x:Name="Extras" Style="{StaticResource Tarjeta}" Visibility="Collapsed">
      <StackPanel>
        <TextBlock Text="Opciones extra" Style="{StaticResource Titulo}" Margin="0,0,0,3"/>
        <StackPanel x:Name="ZonaNitidez">
          <CheckBox x:Name="Nitidez" Content="Imagen más nítida" Style="{StaticResource Opcion}"/>
          <TextBlock x:Name="NotaNitidez" Style="{StaticResource Nota}" Margin="22,1,0,4"/>
        </StackPanel>
        <StackPanel x:Name="ZonaNvidia">
          <CheckBox x:Name="Energia" Content="Máximo rendimiento de la gráfica" Style="{StaticResource Opcion}"/>
          <TextBlock Style="{StaticResource Nota}" Margin="22,1,0,4" Text="Solo si notas tirones. Gasta y calienta más."/>
          <CheckBox x:Name="VSync" Content="VSync, evita la imagen cortada" Style="{StaticResource Opcion}"/>
          <TextBlock Style="{StaticResource Nota}" Margin="22,1,0,0" Text="Solo en pantalla completa. En ventana no hace falta."/>
        </StackPanel>
      </StackPanel>
    </Border>

    <Border x:Name="Resultado" Style="{StaticResource Tarjeta}" Visibility="Collapsed">
      <TextBlock x:Name="Texto" TextWrapping="Wrap" LineHeight="21"/>
    </Border>

    <DockPanel>
      <Button x:Name="Restaurar" DockPanel.Dock="Left" Content="Restaurar" Style="{StaticResource Boton}" Margin="0,0,10,0" ToolTip="Vuelve a la configuración que tenías antes"/>
      <Button x:Name="Aplicar" Content="Aplicar" Style="{StaticResource Boton}" Background="#FFA62B" BorderBrush="#FFA62B" Foreground="#14171F" FontWeight="SemiBold" FontSize="15"/>
    </DockPanel>
  </StackPanel>
  </ScrollViewer>
</Window>
'@

$ventana = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xaml))
$ventana.MaxHeight = [Windows.SystemParameters]::WorkArea.Height
$ui = @{}
foreach ($n in 'Nivel','Specs','Aviso','Buscar','Ruta','Ventana','Completa','Res','Menos','Mas','Fps','Consejo','Extras','ZonaNitidez','Nitidez','NotaNitidez','ZonaNvidia','Energia','VSync','Resultado','Texto','Restaurar','Aplicar') {
    $ui[$n] = $ventana.FindName($n)
}
$estado = @{ Equipo = $null; Rec = $null; Exe = $null; Fps = 60 }

function Update-Botones {
    $modo = $ui.Ventana.IsChecked -or $ui.Completa.IsChecked
    $ui.Aplicar.IsEnabled = [bool]($estado.Equipo -and $estado.Equipo.Gpu -and $estado.Exe -and $modo)
    $ui.Aplicar.Content = if ($estado.Equipo -and -not $estado.Exe) { 'Elige la carpeta del juego' }
                          elseif (-not $modo) { 'Elige ventana o pantalla completa' } else { 'Aplicar' }
    $ui.Restaurar.IsEnabled = Test-Path -LiteralPath $ArchivoBackup
    $ui.VSync.IsEnabled = [bool]$ui.Completa.IsChecked
}

function Update-Extras {
    # Muestra solo lo que sirve en este PC, marcado segun lo que ya este puesto.
    $e = $estado.Equipo
    if (-not $e) { return }
    $escala = $e.Escala -gt 100
    $nvidia = $e.Gpu -and $e.Gpu.Marca -eq 'NVIDIA'
    $ui.ZonaNitidez.Visibility = if ($escala) { 'Visible' } else { 'Collapsed' }
    $ui.ZonaNvidia.Visibility = if ($nvidia) { 'Visible' } else { 'Collapsed' }
    $ui.Extras.Visibility = if ($escala -or $nvidia) { 'Visible' } else { 'Collapsed' }
    $ui.NotaNitidez.Text = "Tu Windows amplía todo al $($e.Escala) % y eso puede emborronar el juego. Los textos del juego pueden verse más pequeños."
    $ui.Nitidez.IsChecked = $false; $ui.Energia.IsChecked = $false; $ui.VSync.IsChecked = $false
    if (-not $estado.Exe) { return }
    try {
        $x = Get-Extras $(if ($nvidia) { 'NVIDIA' }) $estado.Exe
        $ui.Nitidez.IsChecked = $escala -and "$($x.Capas)" -match '\bHIGHDPIAWARE\b'
        $ui.Energia.IsChecked = $x.Energia -eq [MatrixDmo.Nvidia]::ENERGIA_MAXIMA
        $ui.VSync.IsChecked = $x.VSync -eq [MatrixDmo.Nvidia]::VSYNC_ACTIVADO
    } catch { }   # si el controlador no responde, se quedan sin marcar
}

function Set-Fps([int]$Valor) {
    $estado.Fps = [math]::Max($FpsMin, [math]::Min($FpsMax, $Valor))
    $ui.Fps.Text = "$($estado.Fps)"
    $r = $estado.Rec
    if (-not $r) { return }
    $ui.Consejo.Text = if ($estado.Fps -gt $estado.Equipo.Hz) { "Tu pantalla muestra $($estado.Equipo.Hz) FPS como máximo: subir más solo gasta recursos." }
        elseif ($estado.Fps -eq $r.Fps) { 'Recomendado para tu PC. Si no te convence, cámbialo con las flechas.' }
        else { "Para tu PC se recomiendan $($r.Fps) FPS." }
}

function Show-Resultado([string]$Texto, [string]$Color = '#EEF1F6') {
    $ui.Texto.Text = $Texto
    $ui.Texto.Foreground = $Color
    $ui.Resultado.Visibility = 'Visible'
    $ui.Resultado.UpdateLayout()
    $ui.Resultado.BringIntoView()
}

function Set-Juego([string]$Exe) {
    $estado.Exe = $Exe
    $ui.Ruta.Text = if ($Exe) { Split-Path $Exe } else { "No lo encontré. Pulsa «Cambiar» y elige $ExeJuego." }
    Update-Extras
}

function Set-Equipo($Equipo) {
    $estado.Equipo = $Equipo
    $estado.Rec = Get-Recomendacion $Equipo
    $g = $Equipo.Gpu
    $nombre = if ($g) { $g.Nombre } else { 'no reconocida' }
    if ($g -and -not $g.Integrada) { $nombre += " ($([math]::Round($g.VramGB)) GB)" }
    $ui.Specs.Text = "Procesador: $($Equipo.Cpu)`nGráfica: $nombre`nMemoria: $($Equipo.RamGB) GB`nPantalla: $($Equipo.Ancho) x $($Equipo.Alto) a $($Equipo.Hz) Hz"
    $ui.Nivel.Text = "Nivel $($estado.Rec.NivelTexto.ToLower())"

    $avisos = @()
    if (-not $g) { $avisos += 'No reconozco una gráfica NVIDIA, AMD o Intel, así que no puedo configurar el juego.' }
    elseif ($g.Marca -eq 'AMD') { $avisos += 'Con AMD, el límite de FPS se pone a mano. Al aplicar te doy los pasos.' }
    if ($Equipo.SinCargar) { $avisos += 'Estás usando la batería. Conecta el cargador para jugar más fluido.' }
    if ($Equipo.ModoJuego -eq $false) { $avisos += 'El Modo de juego de Windows está apagado. Puedes activarlo en Configuración → Juegos.' }
    $ui.Aviso.Text = $avisos -join "`n"
    $ui.Aviso.Visibility = if ($avisos) { 'Visible' } else { 'Collapsed' }

    $ui.Res.ItemsSource = @(Get-Resoluciones $Equipo)
    $ui.Res.SelectedItem = $ui.Res.ItemsSource | Where-Object { $_.Texto -eq $estado.Rec.Resolucion.Texto } | Select-Object -First 1
    Set-Fps $estado.Rec.Fps
    Update-Extras
}

function Get-PasosAmd([int]$Fps) {
@"
Último paso, solo para AMD:
1. Abre AMD Software y entra en Juegos.
2. Si no aparece Matrix DMO, añádelo y elige $ExeJuego.
3. Entra en el juego y activa Radeon Chill.
4. Pon FPS mínimos y máximos en $Fps.
"@
}

$ui.Menos.Add_Click({ Set-Fps ($estado.Fps - 5) })
$ui.Mas.Add_Click({ Set-Fps ($estado.Fps + 5) })
$ui.Ventana.Add_Checked({ Update-Botones })
$ui.Completa.Add_Checked({ Update-Botones })

$ui.Buscar.Add_Click({
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Title = "Elige $ExeJuego"
    $d.Filter = "Matrix DMO ($ExeJuego)|$ExeJuego"
    if ($estado.Exe) { $d.InitialDirectory = Split-Path $estado.Exe }
    if ($d.ShowDialog($ventana)) { Set-Juego $d.FileName; Update-Botones }
})

$ui.Aplicar.Add_Click({
    if (Test-JuegoAbierto $estado.Exe) {
        Show-Resultado 'Cierra el juego y su launcher, y vuelve a pulsar Aplicar.' '#FFC670'
        return
    }
    $ventana.Cursor = 'Wait'
    try {
        $r = $ui.Res.SelectedItem
        $pasos = @(Invoke-Aplicar $estado.Equipo $estado.Exe $r.Ancho $r.Alto ([bool]$ui.Completa.IsChecked) $estado.Fps ([bool]$ui.Nitidez.IsChecked) ([bool]$ui.Energia.IsChecked) ([bool]$ui.VSync.IsChecked))
        $lineas = foreach ($p in $pasos) {
            $marca = switch ($p.Estado) { 'ok' { '✔' } 'manual' { '➜' } default { '✖' } }
            "$marca $($p.Nombre): $($p.Detalle)"
        }
        $t = $lineas -join "`n"
        if ($pasos.Estado -contains 'manual') { $t += "`n`n" + (Get-PasosAmd $estado.Fps) }
        if ($pasos.Estado -contains 'error') { Show-Resultado "$t`n`nAlgo no se pudo aplicar. Lo demás sí quedó guardado." '#FFC670' }
        else { Show-Resultado "$t`n`nListo. Abre el juego desde su launcher." }
    } catch { Show-Resultado "No se pudo aplicar: $($_.Exception.Message)" '#FF8A80' }
    finally { $ventana.Cursor = $null; Update-Botones }
})

$ui.Restaurar.Add_Click({
    try {
        $b = Get-Content -LiteralPath $ArchivoBackup -Raw -Encoding UTF8 | ConvertFrom-Json
        if (Test-JuegoAbierto $b.Exe) { Show-Resultado 'Cierra el juego y su launcher, y vuelve a pulsar Restaurar.' '#FFC670'; return }
        Invoke-Restaurar
        $t = 'Restaurado. Todo está como antes de usar el optimizador.'
        if ($b.Marca -eq 'AMD') { $t += "`nSi activaste Radeon Chill, desactívalo en AMD Software." }
        Show-Resultado $t
        Update-Extras
    } catch { Show-Resultado "No se pudo restaurar: $($_.Exception.Message)" '#FF8A80' }
    Update-Botones
})

Update-Botones
if ($SoloCrear) { return }

$ventana.Add_ContentRendered({
    try { Set-Equipo (Get-Equipo); Set-Juego (Find-Juego) }
    catch { Show-Resultado "No pude leer los datos del equipo: $($_.Exception.Message)" '#FF8A80' }
    Update-Botones
})
[void]$ventana.ShowDialog()
