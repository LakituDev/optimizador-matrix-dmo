# Ventana del optimizador. La logica esta en Nucleo.ps1.
param([switch]$SoloCrear)   # crea la ventana sin mostrarla (para pruebas)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
# La consola esta oculta: un fallo al arrancar debe verse.
trap { [void][Windows.MessageBox]::Show("$_", 'Optimizador de Matrix DMO'); exit 1 }
. (Join-Path $PSScriptRoot 'Nucleo.ps1')

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Optimizador de Matrix DMO" Width="900" Height="792" MinWidth="780" MinHeight="420"
        WindowStartupLocation="CenterScreen" Background="#14171F" Foreground="#EEF1F6"
        FontFamily="Segoe UI" FontSize="14" TextOptions.TextFormattingMode="Display" UseLayoutRounding="True">
  <Window.Resources>
    <Style TargetType="TextBlock" x:Key="Titulo">
      <Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Margin" Value="0,0,0,8"/>
    </Style>
    <Style TargetType="TextBlock" x:Key="Nota">
      <Setter Property="Foreground" Value="#A3ADBE"/><Setter Property="FontSize" Value="12.5"/><Setter Property="TextWrapping" Value="Wrap"/>
    </Style>
    <Style TargetType="TextBlock" x:Key="Icono">
      <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/><Setter Property="FontSize" Value="17"/><Setter Property="Foreground" Value="#FFA62B"/>
      <Setter Property="Width" Value="30"/><Setter Property="VerticalAlignment" Value="Top"/><Setter Property="Margin" Value="0,2,0,0"/>
    </Style>

    <!-- Botones, modos y perfiles comparten forma; cambia el color -->
    <ControlTemplate x:Key="Plantilla" TargetType="ButtonBase">
      <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
              BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6" Padding="{TemplateBinding Padding}">
        <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/>
      </Border>
      <ControlTemplate.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger>
        <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#EEF1F6"/></Trigger>
        <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
      </ControlTemplate.Triggers>
    </ControlTemplate>
    <Style TargetType="ButtonBase" x:Key="Boton">
      <Setter Property="Template" Value="{StaticResource Plantilla}"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Background" Value="#262D3B"/><Setter Property="Foreground" Value="#EEF1F6"/>
      <Setter Property="BorderBrush" Value="#3A4356"/><Setter Property="BorderThickness" Value="1"/><Setter Property="Padding" Value="16,10"/>
      <Setter Property="HorizontalContentAlignment" Value="Center"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
    </Style>
    <Style TargetType="Button" x:Key="Principal" BasedOn="{StaticResource Boton}">
      <Setter Property="Background" Value="#FFA62B"/><Setter Property="BorderBrush" Value="#FFA62B"/>
      <Setter Property="Foreground" Value="#14171F"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="FontSize" Value="15"/>
    </Style>
    <Style TargetType="Button" x:Key="Enlace" BasedOn="{StaticResource Boton}">
      <Setter Property="Background" Value="Transparent"/><Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="Foreground" Value="#FFC670"/><Setter Property="Padding" Value="4,2"/><Setter Property="FontSize" Value="12.5"/>
      <Setter Property="HorizontalAlignment" Value="Left"/><Setter Property="Margin" Value="-4,0,0,0"/>
    </Style>
    <Style TargetType="RadioButton" x:Key="Eleccion" BasedOn="{StaticResource Boton}">
      <Setter Property="Background" Value="#1D222D"/><Setter Property="BorderBrush" Value="#2E3545"/><Setter Property="BorderThickness" Value="2"/>
      <Style.Triggers>
        <Trigger Property="IsChecked" Value="True">
          <Setter Property="Background" Value="#3B2C14"/><Setter Property="BorderBrush" Value="#FFA62B"/>
        </Trigger>
      </Style.Triggers>
    </Style>

    <!-- Barra de desplazamiento fina y oscura -->
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/><Setter Property="MinWidth" Value="8"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb>
                <Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="#566078" CornerRadius="3" Margin="2,0,0,0"/></ControlTemplate></Thumb.Template></Thumb>
              </Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Interruptor -->
    <Style TargetType="CheckBox" x:Key="Interruptor">
      <Setter Property="Foreground" Value="#EEF1F6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,14"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <DockPanel Background="Transparent">
              <Border x:Name="via" DockPanel.Dock="Right" Width="42" Height="24" CornerRadius="12" Background="#2E3545" BorderBrush="#566078" BorderThickness="1" VerticalAlignment="Center" Margin="16,0,0,0">
                <Ellipse x:Name="bola" Width="14" Height="14" Fill="#A3ADBE" HorizontalAlignment="Left" Margin="4,0,4,0"/>
              </Border>
              <ContentPresenter/>
            </DockPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="via" Property="Background" Value="#FFA62B"/><Setter TargetName="via" Property="BorderBrush" Value="#FFA62B"/>
                <Setter TargetName="bola" Property="Fill" Value="#14171F"/><Setter TargetName="bola" Property="HorizontalAlignment" Value="Right"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="via" Property="BorderBrush" Value="#EEF1F6"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Lista desplegable -->
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="#EEF1F6"/><Setter Property="Padding" Value="12,8"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBoxItem">
            <Border x:Name="b" Background="Transparent" Padding="{TemplateBinding Padding}"><ContentPresenter/></Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="b" Property="Background" Value="#3A4356"/></Trigger>
              <Trigger Property="IsSelected" Value="True"><Setter Property="Foreground" Value="#FFC670"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBox" x:Key="Lista">
      <Setter Property="Foreground" Value="#EEF1F6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBox">
            <Grid>
              <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border x:Name="t" Background="#262D3B" BorderBrush="#3A4356" BorderThickness="1" CornerRadius="6">
                      <TextBlock Text="&#xE70D;" FontFamily="Segoe MDL2 Assets" FontSize="11" Foreground="#A3ADBE" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,14,0"/>
                    </Border>
                    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="t" Property="BorderBrush" Value="#566078"/></Trigger></ControlTemplate.Triggers>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <ContentPresenter IsHitTestVisible="False" Margin="14,0,34,0" VerticalAlignment="Center" Content="{TemplateBinding SelectionBoxItem}"
                                ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" ContentTemplateSelector="{TemplateBinding ItemTemplateSelector}"/>
              <Border x:Name="foco" IsHitTestVisible="False" CornerRadius="6" BorderThickness="1" BorderBrush="Transparent"/>
              <Popup x:Name="PART_Popup" IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True" Focusable="False">
                <Border Background="#262D3B" BorderBrush="#566078" BorderThickness="1" CornerRadius="6" Padding="0,4" Margin="0,4,0,0"
                        MinWidth="{TemplateBinding ActualWidth}" MaxHeight="{TemplateBinding MaxDropDownHeight}">
                  <ScrollViewer VerticalScrollBarVisibility="Auto"><ItemsPresenter/></ScrollViewer>
                </Border>
              </Popup>
            </Grid>
            <ControlTemplate.Triggers><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="foco" Property="BorderBrush" Value="#EEF1F6"/></Trigger></ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid x:Name="Raiz" Background="#14171F">
    <Grid.ColumnDefinitions><ColumnDefinition Width="280"/><ColumnDefinition/></Grid.ColumnDefinitions>

    <!-- Izquierda: el equipo -->
    <Border Background="#1A1E28" Padding="22,22,20,16">
      <DockPanel>
        <StackPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
          <TextBlock x:Name="AvisoVersion" Style="{StaticResource Nota}" Margin="0,0,0,8" Visibility="Collapsed"/>
          <Button x:Name="Actualizar" Content="Buscar actualizaciones" Style="{StaticResource Boton}"/>
          <Button x:Name="Novedades" Content="Ver novedades en GitHub" Style="{StaticResource Enlace}" Margin="-4,6,0,0"/>
        </StackPanel>
        <ScrollViewer VerticalScrollBarVisibility="Auto" Focusable="False">
          <StackPanel>
            <TextBlock Text="Optimizador de" FontSize="15" Foreground="#A3ADBE"/>
            <TextBlock Text="Matrix DMO" FontSize="23" FontWeight="SemiBold"/>
            <Border Background="#FFA62B" CornerRadius="4" Padding="8,3" HorizontalAlignment="Left" Margin="0,8,0,22">
              <TextBlock x:Name="Version" Foreground="#14171F" FontWeight="SemiBold"/>
            </Border>

            <TextBlock x:Name="Nivel" Text="Detectando tu PC..." FontWeight="SemiBold" Margin="0,0,0,8"/>
            <UniformGrid Columns="3" Height="6" Margin="0,0,0,18">
              <Border x:Name="N1" CornerRadius="3" Background="#2E3545" Margin="0,0,3,0"/>
              <Border x:Name="N2" CornerRadius="3" Background="#2E3545" Margin="2,0,2,0"/>
              <Border x:Name="N3" CornerRadius="3" Background="#2E3545" Margin="3,0,0,0"/>
            </UniformGrid>

            <DockPanel Margin="0,0,0,14"><TextBlock Text="&#xE950;" Style="{StaticResource Icono}"/>
              <StackPanel><TextBlock Text="Procesador" Style="{StaticResource Nota}"/><TextBlock x:Name="Cpu" Text="-" TextWrapping="Wrap"/></StackPanel></DockPanel>
            <DockPanel Margin="0,0,0,14"><TextBlock Text="&#xE7FC;" Style="{StaticResource Icono}"/>
              <StackPanel><TextBlock Text="Gráfica" Style="{StaticResource Nota}"/><TextBlock x:Name="Gpu" Text="-" TextWrapping="Wrap"/></StackPanel></DockPanel>
            <DockPanel Margin="0,0,0,14"><TextBlock Text="&#xE7F1;" Style="{StaticResource Icono}"/>
              <StackPanel><TextBlock Text="Memoria" Style="{StaticResource Nota}"/><TextBlock x:Name="Ram" Text="-"/></StackPanel></DockPanel>
            <DockPanel Margin="0,0,0,14"><TextBlock Text="&#xE7F4;" Style="{StaticResource Icono}"/>
              <StackPanel><TextBlock Text="Pantalla" Style="{StaticResource Nota}"/><TextBlock x:Name="Pant" Text="-" TextWrapping="Wrap"/></StackPanel></DockPanel>
            <DockPanel Margin="0,0,0,14"><TextBlock Text="&#xE838;" Style="{StaticResource Icono}"/>
              <StackPanel><TextBlock Text="Carpeta del juego" Style="{StaticResource Nota}"/>
                <TextBlock x:Name="Ruta" Text="Buscando..." TextWrapping="Wrap" MaxHeight="58" TextTrimming="CharacterEllipsis"/>
                <Button x:Name="Buscar" Content="Cambiar carpeta" Style="{StaticResource Enlace}" Margin="-4,2,0,0"/></StackPanel></DockPanel>
            <DockPanel x:Name="Basura" Margin="0,0,0,14" Visibility="Collapsed"><TextBlock Text="&#xE74D;" Style="{StaticResource Icono}"/>
              <StackPanel><TextBlock Text="Archivos basura del juego" Style="{StaticResource Nota}"/><TextBlock x:Name="BasuraPeso"/>
                <TextBlock x:Name="BasuraNota" Style="{StaticResource Nota}" FontSize="11.5"/>
                <Button x:Name="Limpiar" Content="Limpiar archivos basura" Style="{StaticResource Enlace}" Margin="-4,2,0,0"/></StackPanel></DockPanel>
            <TextBlock x:Name="Aviso" Style="{StaticResource Nota}" Foreground="#FFC670" Visibility="Collapsed"/>
          </StackPanel>
        </ScrollViewer>
      </DockPanel>
    </Border>

    <!-- Derecha: ajustes -->
    <DockPanel x:Name="Ajustes" Grid.Column="1">
      <Border DockPanel.Dock="Bottom" Padding="26,14,26,12" BorderBrush="#262D3B" BorderThickness="0,1,0,0">
        <StackPanel>
          <DockPanel>
            <Button x:Name="Restaurar" DockPanel.Dock="Left" Content="Restaurar" Style="{StaticResource Boton}" Margin="0,0,10,0" ToolTip="Vuelve a la configuración que tenías antes de usar el optimizador"/>
            <Button x:Name="Aplicar" Content="Aplicar" Style="{StaticResource Principal}"/>
          </DockPanel>
          <Button x:Name="Fabrica" Content="Dejar de fábrica" Style="{StaticResource Enlace}" Margin="-4,6,0,0" ToolTip="Deja el juego como recién instalado"/>
        </StackPanel>
      </Border>
      <ScrollViewer VerticalScrollBarVisibility="Auto" Focusable="False">
        <StackPanel Margin="26,22,26,8">
          <TextBlock Text="¿Cómo quieres jugar?" Style="{StaticResource Titulo}"/>
          <UniformGrid Columns="2" Margin="-4,0,-4,20">
            <RadioButton x:Name="Ventana" Content="Ventana" GroupName="m" Style="{StaticResource Eleccion}" Margin="4,0"/>
            <RadioButton x:Name="Completa" Content="Pantalla completa" GroupName="m" Style="{StaticResource Eleccion}" Margin="4,0"/>
          </UniformGrid>

          <TextBlock Text="Perfil" Style="{StaticResource Titulo}"/>
          <UniformGrid Rows="1" Margin="-4,0,-4,20">
            <RadioButton x:Name="Ahorro" GroupName="p" Style="{StaticResource Eleccion}" HorizontalContentAlignment="Left" Margin="4,0">
              <StackPanel><TextBlock Text="Ahorro" Foreground="#A3ADBE"/><TextBlock x:Name="AhorroFps" FontSize="20" FontWeight="SemiBold"/>
                <TextBlock x:Name="AhorroRes" Style="{StaticResource Nota}"/><TextBlock Text="Menos calor y ruido" Style="{StaticResource Nota}"/></StackPanel>
            </RadioButton>
            <RadioButton x:Name="Equilibrado" GroupName="p" Style="{StaticResource Eleccion}" HorizontalContentAlignment="Left" Margin="4,0">
              <StackPanel><TextBlock Text="Equilibrado" Foreground="#A3ADBE"/><TextBlock x:Name="EquilibradoFps" FontSize="20" FontWeight="SemiBold"/>
                <TextBlock x:Name="EquilibradoRes" Style="{StaticResource Nota}"/><TextBlock Text="Recomendado" Style="{StaticResource Nota}" Foreground="#FFC670"/></StackPanel>
            </RadioButton>
            <RadioButton x:Name="Calidad" GroupName="p" Style="{StaticResource Eleccion}" HorizontalContentAlignment="Left" Margin="4,0">
              <StackPanel><TextBlock Text="Calidad" Foreground="#A3ADBE"/><TextBlock x:Name="CalidadFps" FontSize="20" FontWeight="SemiBold"/>
                <TextBlock x:Name="CalidadRes" Style="{StaticResource Nota}"/><TextBlock Text="Exige más al PC" Style="{StaticResource Nota}"/></StackPanel>
            </RadioButton>
          </UniformGrid>

          <UniformGrid Columns="2" Margin="-4,0,-4,0">
            <StackPanel Margin="4,0">
              <TextBlock Text="Resolución" Style="{StaticResource Titulo}"/>
              <ComboBox x:Name="Res" Height="42" DisplayMemberPath="Texto" Style="{StaticResource Lista}" AutomationProperties.Name="Resolución"/>
            </StackPanel>
            <StackPanel Margin="4,0">
              <TextBlock Text="Límite de FPS" Style="{StaticResource Titulo}"/>
              <DockPanel Height="42">
                <RepeatButton x:Name="Menos" DockPanel.Dock="Left" Content="◀" Width="48" Padding="0" Style="{StaticResource Boton}" AutomationProperties.Name="Bajar FPS"/>
                <RepeatButton x:Name="Mas" DockPanel.Dock="Right" Content="▶" Width="48" Padding="0" Style="{StaticResource Boton}" AutomationProperties.Name="Subir FPS"/>
                <TextBlock x:Name="Fps" FontSize="22" FontWeight="SemiBold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
              </DockPanel>
            </StackPanel>
          </UniformGrid>
          <TextBlock x:Name="Consejo" Style="{StaticResource Nota}" Margin="0,8,0,20"/>

          <StackPanel x:Name="Extras" Visibility="Collapsed">
            <TextBlock Text="Opciones extra" Style="{StaticResource Titulo}"/>
            <CheckBox x:Name="ModoJuego" Style="{StaticResource Interruptor}" AutomationProperties.Name="Modo de juego de Windows">
              <StackPanel><TextBlock Text="Modo de juego de Windows"/><TextBlock x:Name="NotaModoJuego" Style="{StaticResource Nota}"/></StackPanel>
            </CheckBox>
            <CheckBox x:Name="Nitidez" Style="{StaticResource Interruptor}" AutomationProperties.Name="Imagen más nítida">
              <StackPanel><TextBlock Text="Imagen más nítida"/><TextBlock x:Name="NotaNitidez" Style="{StaticResource Nota}"/></StackPanel>
            </CheckBox>
            <CheckBox x:Name="Energia" Style="{StaticResource Interruptor}" AutomationProperties.Name="Máximo rendimiento de la gráfica">
              <StackPanel><TextBlock Text="Máximo rendimiento de la gráfica"/><TextBlock Style="{StaticResource Nota}" Text="Solo si notas tirones. Gasta y calienta más."/></StackPanel>
            </CheckBox>
            <CheckBox x:Name="VSync" Style="{StaticResource Interruptor}" AutomationProperties.Name="VSync">
              <StackPanel><TextBlock Text="VSync, evita la imagen cortada"/><TextBlock Style="{StaticResource Nota}" Text="Solo en pantalla completa. En ventana no hace falta."/></StackPanel>
            </CheckBox>
          </StackPanel>
        </StackPanel>
      </ScrollViewer>
    </DockPanel>

    <!-- Derecha: resultado, en lugar de los ajustes -->
    <DockPanel x:Name="Resultado" Grid.Column="1" Visibility="Collapsed">
      <Border DockPanel.Dock="Bottom" Padding="26,14,26,18" BorderBrush="#262D3B" BorderThickness="0,1,0,0">
        <DockPanel>
          <Button x:Name="Volver" DockPanel.Dock="Left" Content="Volver a los ajustes" Style="{StaticResource Boton}"/>
          <Grid>
            <Button x:Name="Jugar" Content="Abrir Matrix DMO" Style="{StaticResource Principal}" Margin="10,0,0,0"/>
            <Button x:Name="Confirmar" Style="{StaticResource Principal}" Margin="10,0,0,0" Visibility="Collapsed"/>
          </Grid>
        </DockPanel>
      </Border>
      <ScrollViewer VerticalScrollBarVisibility="Auto" Focusable="False">
        <StackPanel Margin="26,22,26,16">
          <TextBlock x:Name="Cabecera" FontSize="23" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,0,0,14"/>
          <TextBlock x:Name="Texto" TextWrapping="Wrap" LineHeight="25"/>
        </StackPanel>
      </ScrollViewer>
    </DockPanel>
  </Grid>
</Window>
'@

$ventana = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xaml))
$area = [Windows.SystemParameters]::WorkArea
$ventana.Height = [math]::Min($ventana.Height, $area.Height)
$ventana.Width = [math]::Min($ventana.Width, $area.Width)
$ventana.Add_SourceInitialized({ [MatrixDmo.Titulo]::Oscuro((New-Object Windows.Interop.WindowInteropHelper $ventana).Handle) })

$ui = @{}
foreach ($n in $xaml.SelectNodes('//*[@*[local-name()="Name"]]')) {
    $id = $n.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($id) { $ui[$id] = $ventana.FindName($id) }   # las piezas internas de las plantillas quedan en $null
}
$ui.Version.Text = "Versión $Version"
$ventana.Title = "Optimizador de Matrix DMO $Version"
$estado = @{ Equipo = $null; Rec = $null; Exe = $null; Fps = 60; Perfiles = @(); Ocupado = $false; Nueva = $null; AlConfirmar = $null }

function Update-Botones {
    $modo = $ui.Ventana.IsChecked -or $ui.Completa.IsChecked
    $ui.Aplicar.IsEnabled = [bool]($estado.Equipo -and $estado.Equipo.Gpu -and $estado.Exe -and $modo)
    $ui.Aplicar.Content = if (-not $estado.Equipo) { 'Detectando...' } elseif (-not $estado.Exe) { 'Elige la carpeta del juego' }
                          elseif (-not $modo) { 'Elige ventana o pantalla completa' } else { 'Aplicar' }
    $ui.Restaurar.IsEnabled = Test-Path -LiteralPath $ArchivoBackup
    $ui.Fabrica.IsEnabled = [bool]($estado.Equipo -and $estado.Exe)
    $ui.VSync.IsEnabled = [bool]$ui.Completa.IsChecked
}

function Update-NotaModoJuego {
    $si = $ui.ModoJuego.IsChecked
    $ui.NotaModoJuego.Text = if ($si) { 'Da prioridad al juego frente a otros programas. Vale para todos tus juegos.' }
        elseif ((Get-ModoJuego) -eq 0) { 'Está apagado en tu PC. Actívalo para dar prioridad al juego. Vale para todos tus juegos.' }
        else { 'Se apagará al pulsar Aplicar. Vale para todos tus juegos.' }
    $ui.NotaModoJuego.Foreground = if ($si) { '#A3ADBE' } else { '#FFC670' }
}

function Update-Extras {
    # Muestra solo lo que sirve en este PC, marcado segun lo que ya este puesto.
    $e = $estado.Equipo
    if (-not $e) { return }
    $escala = $e.Escala -gt 100
    $nvidia = $e.Gpu -and $e.Gpu.Marca -eq 'NVIDIA'
    $ui.Nitidez.Visibility = if ($escala) { 'Visible' } else { 'Collapsed' }
    $ui.Energia.Visibility = $ui.VSync.Visibility = if ($nvidia) { 'Visible' } else { 'Collapsed' }
    $ui.Extras.Visibility = 'Visible'
    $ui.ModoJuego.IsChecked = (Get-ModoJuego) -ne 0
    Update-NotaModoJuego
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

function Update-Perfil {
    # Marca el perfil que coincide con lo elegido; si no coincide ninguno, es una mezcla propia.
    if (-not $estado.Rec) { return }
    $estado.Ocupado = $true
    $actual = $estado.Perfiles | Where-Object { $_.Fps -eq $estado.Fps -and $_.Resolucion.Texto -eq $ui.Res.SelectedItem.Texto } | Select-Object -First 1
    foreach ($n in $Perfiles.Keys) { $ui[$n].IsChecked = [bool]($actual -and $actual.Nombre -eq $n) }
    $estado.Ocupado = $false
    $ui.Consejo.Text = if ($estado.Fps -gt $estado.Equipo.Hz) { "Tu pantalla muestra $($estado.Equipo.Hz) FPS como máximo: subir más solo gasta recursos." }
        elseif (-not $actual) { 'Ajuste a tu medida.' }
        elseif ($actual.Nombre -eq 'Calidad') { 'Si no llega a esos FPS o notas tirones, vuelve a Equilibrado.' }
        else { 'Puedes afinar la resolución y los FPS a tu gusto.' }
}

function Set-Fps([int]$Valor) {
    $estado.Fps = [math]::Max($FpsMin, [math]::Min($FpsMax, $Valor))
    $ui.Fps.Text = "$($estado.Fps)"
    Update-Perfil
}

function Set-Resolucion([string]$Texto) {
    $r = $ui.Res.ItemsSource | Where-Object { $_.Texto -eq $Texto } | Select-Object -First 1
    if ($r) { $ui.Res.SelectedItem = $r }
}

function Set-Perfil([string]$Nombre) {
    if ($estado.Ocupado) { return }
    $p = $estado.Perfiles | Where-Object { $_.Nombre -eq $Nombre }
    if (-not $p) { return }
    $estado.Ocupado = $true
    Set-Resolucion $p.Resolucion.Texto
    Set-Fps $p.Fps
}

function Show-Ajustes { $ui.Resultado.Visibility = 'Collapsed'; $ui.Ajustes.Visibility = 'Visible' }

function Show-Resultado([string]$Cabecera, [string]$Texto, [string]$Color = '#EEF1F6', [switch]$Jugar, [string]$Confirmar, [scriptblock]$AlConfirmar) {
    $ui.Cabecera.Text = $Cabecera
    $ui.Cabecera.Foreground = $Color
    $ui.Texto.Text = $Texto
    $ui.Jugar.Visibility = if ($Jugar -and (Test-Path -LiteralPath (Get-RutaLauncher))) { 'Visible' } else { 'Collapsed' }
    $ui.Confirmar.Content = $Confirmar
    $estado.AlConfirmar = $AlConfirmar
    $ui.Confirmar.Visibility = if ($Confirmar) { 'Visible' } else { 'Collapsed' }
    $ui.Volver.Content = if ($Confirmar) { 'Cancelar' } else { 'Volver a los ajustes' }
    $ui.Ajustes.Visibility = 'Collapsed'
    $ui.Resultado.Visibility = 'Visible'
    [void]$ui.Volver.Focus()
}

function Update-Basura {
    $b = try { Get-Basura $estado.Exe } catch { $null }
    $ui.Basura.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    if (-not $b) { return }
    $ui.BasuraPeso.Text = if ($b.Total) { Format-Peso $b.Bytes } else { 'Nada que limpiar' }
    $ui.BasuraNota.Text = 'Informes que el juego guarda en «crashs» cuando falla. No hacen falta para jugar.'
    $ui.Limpiar.Visibility = if ($b.Total) { 'Visible' } else { 'Collapsed' }
}

function Get-RutaLauncher { if ($estado.Exe) { Join-Path (Split-Path $estado.Exe) 'Launcher.exe' } else { 'no-existe' } }

function Set-Juego([string]$Exe) {
    $estado.Exe = $Exe
    # Solo las dos ultimas carpetas; la ruta completa sale al pasar el raton.
    $ui.Ruta.Text = if ($Exe) { ((Split-Path $Exe) -split '\\' | Select-Object -Last 2) -join '\' } else { "No lo encontré. Pulsa «Cambiar carpeta» y elige $ExeJuego." }
    $ui.Ruta.ToolTip = if ($Exe) { Split-Path $Exe } else { $null }
    Update-Extras
    Update-Basura
    if (-not $estado.Equipo) { return }
    $a = try { Get-Aplicado $estado.Equipo $Exe } catch { $null }
    if (-not $a) { return }
    if ($a.Completa) { $ui.Completa.IsChecked = $true } else { $ui.Ventana.IsChecked = $true }
    Set-Resolucion $a.Texto
    if ($a.Fps -gt 0) { Set-Fps $a.Fps }
}

function Set-Equipo($Equipo) {
    $estado.Equipo = $Equipo
    $estado.Rec = Get-Recomendacion $Equipo
    $g = $Equipo.Gpu
    $nombre = if ($g) { $g.Nombre } else { 'No reconocida' }
    if ($g -and -not $g.Integrada) { $nombre += " ($([math]::Round($g.VramGB)) GB)" }
    $ui.Cpu.Text = $Equipo.Cpu
    $ui.Gpu.Text = $nombre
    $ui.Ram.Text = "$($Equipo.RamGB) GB"
    $ui.Pant.Text = "$($Equipo.Ancho) x $($Equipo.Alto) a $($Equipo.Hz) Hz"
    $ui.Nivel.Text = "Tu PC: nivel $($estado.Rec.NivelTexto.ToLower())"
    1..3 | ForEach-Object { $ui["N$_"].Background = if ($_ -le $estado.Rec.Nivel) { '#FFA62B' } else { '#2E3545' } }

    $avisos = @()
    if (-not $g) { $avisos += 'No reconozco una gráfica NVIDIA, AMD o Intel, así que no puedo configurar el juego.' }
    elseif ($g.Marca -eq 'AMD') { $avisos += 'Con AMD, el límite de FPS se pone a mano. Al aplicar te doy los pasos.' }
    if ($Equipo.SinCargar) { $avisos += 'Estás usando la batería. Conecta el cargador para jugar más fluido.' }
    $ui.Aviso.Text = $avisos -join "`n`n"
    $ui.Aviso.Visibility = if ($avisos) { 'Visible' } else { 'Collapsed' }

    # Un perfil que sale igual que otro sobra: se conserva Equilibrado.
    $eq = Get-Perfil $Equipo 'Equilibrado'
    $estado.Perfiles = @($eq) + @('Ahorro', 'Calidad' | ForEach-Object { Get-Perfil $Equipo $_ } |
        Where-Object { $_.Fps -ne $eq.Fps -or $_.Resolucion.Texto -ne $eq.Resolucion.Texto })
    foreach ($n in $Perfiles.Keys) {
        $p = $estado.Perfiles | Where-Object { $_.Nombre -eq $n }
        $ui[$n].Visibility = if ($p) { 'Visible' } else { 'Collapsed' }
        if ($p) { $ui["${n}Fps"].Text = "$($p.Fps) FPS"; $ui["${n}Res"].Text = $p.Resolucion.Texto }
    }

    $estado.Ocupado = $true
    $ui.Res.ItemsSource = @(Get-Resoluciones $Equipo)
    Set-Resolucion $estado.Rec.Resolucion.Texto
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
$ui.Res.Add_SelectionChanged({ if (-not $estado.Ocupado) { Update-Perfil } })
$ui.Ahorro.Add_Checked({ Set-Perfil 'Ahorro' })
$ui.Equilibrado.Add_Checked({ Set-Perfil 'Equilibrado' })
$ui.Calidad.Add_Checked({ Set-Perfil 'Calidad' })
$ui.Ventana.Add_Checked({ Update-Botones })
$ui.Completa.Add_Checked({ Update-Botones })
$ui.Volver.Add_Click({ Update-NotaModoJuego; Show-Ajustes })
$ui.ModoJuego.Add_Click({ Update-NotaModoJuego })
$ui.Novedades.Add_Click({ Start-Process "$Repo/releases/latest" })

function Show-Version([string]$Texto, [string]$Color = '#A3ADBE') {
    $ui.AvisoVersion.Text = $Texto
    $ui.AvisoVersion.Foreground = $Color
    $ui.AvisoVersion.Visibility = 'Visible'
    $ventana.Dispatcher.Invoke([Action]{ }, 'ApplicationIdle')   # se pinta antes de esperar a la red
}

function Restart-Programa {
    Start-Process (Join-Path (Split-Path $PSScriptRoot) 'Optimizador.cmd')
    $ventana.Close()
}

$ui.Actualizar.Add_Click({
    # Primer clic: buscar. Si hay una version nueva, el segundo la instala.
    $ventana.Cursor = 'Wait'
    $ui.Actualizar.IsEnabled = $false
    try {
        if ($estado.Nueva) {
            Show-Version "Instalando la $($estado.Nueva)..."
            Install-Version $estado.Nueva (Split-Path $PSScriptRoot)
            Restart-Programa
            return
        }
        Show-Version 'Buscando...'
        $ultima = Get-UltimaVersion
        if ($ultima -gt [version]$Version) {
            $estado.Nueva = $ultima
            $ui.Actualizar.Content = "Actualizar a la $ultima"
            $ui.Actualizar.Style = $ventana.FindResource('Principal')
            Show-Version "Hay una versión nueva. Tus ajustes del juego se conservan." '#FFC670'
        }
        else { Show-Version 'Ya tienes la última versión.' }
    }
    catch {
        $motivo = if ($_.Exception.GetBaseException() -is [Net.WebException]) { 'No pude conectar con GitHub. Revisa tu internet.' } else { $_.Exception.Message }
        Show-Version $motivo '#FF8A80'
    }
    finally { $ventana.Cursor = $null; $ui.Actualizar.IsEnabled = $true }
})

function Start-Juego { Start-Process explorer.exe "`"$(Get-RutaLauncher)`"" }   # igual que con doble clic

$ui.Jugar.Add_Click({
    Start-Juego
    Show-Resultado 'Abriendo Matrix DMO' "Esta ventana se queda abierta. Puedes minimizarla mientras juegas.`n`nPara restaurar o cambiar algo, cierra antes el juego y su launcher."
})

$ui.Buscar.Add_Click({
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Title = "Elige $ExeJuego"
    $d.Filter = "Matrix DMO ($ExeJuego)|$ExeJuego"
    if ($estado.Exe) { $d.InitialDirectory = Split-Path $estado.Exe }
    if ($d.ShowDialog($ventana)) { Set-Juego $d.FileName; Update-Botones }
})

function Format-Pasos($Pasos) {
    $lineas = foreach ($p in $Pasos) {
        $marca = switch ($p.Estado) { 'ok' { '✔' } 'manual' { '➜' } default { '✖' } }
        "$marca  $($p.Nombre): $($p.Detalle)"
    }
    $lineas -join "`n"
}

$ui.Aplicar.Add_Click({
    if (Test-JuegoAbierto $estado.Exe) {
        Show-Resultado 'El juego está abierto' 'Cierra el juego y su launcher, vuelve a los ajustes y pulsa Aplicar otra vez.' '#FFC670'
        return
    }
    $ventana.Cursor = 'Wait'
    try {
        $r = $ui.Res.SelectedItem
        $pasos = @(Invoke-Aplicar $estado.Equipo $estado.Exe $r.Ancho $r.Alto ([bool]$ui.Completa.IsChecked) $estado.Fps ([bool]$ui.Nitidez.IsChecked) ([bool]$ui.Energia.IsChecked) ([bool]$ui.VSync.IsChecked) ([bool]$ui.ModoJuego.IsChecked))
        $t = Format-Pasos $pasos
        if ($pasos.Estado -contains 'manual') { $t += "`n`n" + (Get-PasosAmd $estado.Fps) }
        if ($pasos.Estado -contains 'error') { Show-Resultado 'Algo no se pudo aplicar' "$t`n`nLo demás sí quedó guardado." '#FFC670' }
        elseif ($pasos.Estado -contains 'manual') { Show-Resultado 'Falta un paso a mano' $t '#FFC670' -Jugar }
        else { Show-Resultado 'Listo para jugar' $t -Jugar }
    } catch { Show-Resultado 'No se pudo aplicar' $_.Exception.Message '#FF8A80' }
    finally { $ventana.Cursor = $null; Update-Botones }
})

$ui.Restaurar.Add_Click({
    try {
        $b = Get-Content -LiteralPath $ArchivoBackup -Raw -Encoding UTF8 | ConvertFrom-Json
        if (Test-JuegoAbierto $b.Exe) { Show-Resultado 'El juego está abierto' 'Cierra el juego y su launcher, vuelve a los ajustes y pulsa Restaurar otra vez.' '#FFC670'; return }
        Invoke-Restaurar
        $t = 'Todo está como antes de usar el optimizador.'
        if ($b.Marca -eq 'AMD') { $t += "`n`nSi activaste Radeon Chill, desactívalo en AMD Software." }
        Update-Extras
        Show-Resultado 'Restaurado' $t
    } catch { Show-Resultado 'No se pudo restaurar' $_.Exception.Message '#FF8A80' }
    Update-Botones
})

$ui.Fabrica.Add_Click({
    Show-Resultado '¿Dejar el juego como recién instalado?' @"
Matrix DMO quedará con su configuración original:
•  Imagen: 1024 x 768 en pantalla completa
•  Gráfica: la que elija Windows
•  Sin límite de FPS y sin opciones extra

No borra tu cuenta ni las opciones de dentro del juego.

Si te arrepientes, pulsa Restaurar: vuelve a lo que tenías antes de usar el optimizador.
"@ -Confirmar 'Sí, dejar de fábrica' -AlConfirmar { Invoke-ClicFabrica }
})

$ui.Confirmar.Add_Click({ if ($estado.AlConfirmar) { & $estado.AlConfirmar } })

function Invoke-ClicFabrica {
    if (Test-JuegoAbierto $estado.Exe) {
        Show-Resultado 'El juego está abierto' 'Cierra el juego y su launcher, vuelve a los ajustes y pulsa Dejar de fábrica otra vez.' '#FFC670'
        return
    }
    $ventana.Cursor = 'Wait'
    try {
        $pasos = @(Invoke-Fabrica $estado.Equipo $estado.Exe)
        $t = Format-Pasos $pasos
        Update-Extras
        if ($pasos.Estado -contains 'error') { Show-Resultado 'Algo no se pudo cambiar' "$t`n`nLo demás sí quedó de fábrica." '#FFC670' }
        else { Show-Resultado 'El juego está de fábrica' $t -Jugar }
    } catch { Show-Resultado 'No se pudo dejar de fábrica' $_.Exception.Message '#FF8A80' }
    finally { $ventana.Cursor = $null; Update-Botones }
}

$ui.Limpiar.Add_Click({
    Update-Basura
    $b = Get-Basura $estado.Exe
    if (-not $b -or -not $b.Total) { return }
    Show-Resultado '¿Limpiar los archivos basura?' @"
Se borrarán $($b.Total) archivos de la carpeta «crashs» del juego y liberarás $(Format-Peso $b.Bytes).

Son informes que el juego guarda cuando falla o se queda colgado. No hacen falta para jugar y no se borra nada más.

Si el equipo del juego te pidió alguno para revisar un fallo, envíaselo antes.

Esto no se puede deshacer, tampoco con Restaurar.
"@ -Confirmar 'Sí, limpiar' -AlConfirmar { Invoke-ClicLimpiar }
})

function Invoke-ClicLimpiar {
    if (Test-JuegoAbierto $estado.Exe) {
        Show-Resultado 'El juego está abierto' 'Cierra el juego y su launcher, y pulsa Limpiar archivos basura otra vez.' '#FFC670'
        return
    }
    $ventana.Cursor = 'Wait'
    try {
        $r = Clear-Basura $estado.Exe
        $t = "Borré $($r.Borrados) archivos y liberaste $(Format-Peso $r.Bytes)."
        if ($r.Fallos) { Show-Resultado 'Quedaron archivos sin borrar' "$t`n`nNo pude borrar $($r.Fallos). Reinicia el PC e inténtalo otra vez." '#FFC670' }
        else { Show-Resultado 'Carpeta limpia' "$t`n`nEl juego creará informes nuevos si vuelve a fallar. Puedes limpiarlos aquí cuando quieras." }
    } catch { Show-Resultado 'No se pudo limpiar' $_.Exception.Message '#FF8A80' }
    finally { $ventana.Cursor = $null; Update-Basura }
}

# La ventana se queda abierta mientras se juega: al volver a ella, el peso puede haber cambiado.
$ventana.Add_Activated({ Update-Basura })

Update-Botones
if ($SoloCrear) { return }

$ventana.Add_ContentRendered({
    try { Set-Equipo (Get-Equipo); Set-Juego (Find-Juego) }
    catch { Show-Resultado 'No pude leer los datos del equipo' $_.Exception.Message '#FF8A80' }
    Update-Botones
})
[void]$ventana.ShowDialog()
