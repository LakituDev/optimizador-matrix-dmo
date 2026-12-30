# Ventana del optimizador. La logica esta en Nucleo.ps1.
param([switch]$SoloCrear)   # crea la ventana sin mostrarla (para pruebas)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
# La consola esta oculta: un fallo al arrancar debe verse.
trap {
    if (Get-Command Write-Registro -ErrorAction SilentlyContinue) { Write-Registro "[error] El programa se cerró: $(Get-Tecnico $_)" }
    [void][Windows.MessageBox]::Show("$_", 'Matrix DMO'); exit 1
}
. (Join-Path $PSScriptRoot 'Nucleo.ps1')

# ---------- Una sola ventana ----------

# El candado lo tiene la primera que se abre, y ahi apunta cual es su ventana. Si el programa se cierra
# o falla, Windows lo suelta solo.
$Candado = @{ Nombre = 'Local\LakituDev.OptimizadorMatrixDMO'; Llave = $null; Nota = $null }

function Lock-Programa {
    # $true si no habia otro abierto.
    $nuevo = $false
    try { $llave = New-Object Threading.Mutex $false, $Candado.Nombre, ([ref]$nuevo) }
    catch { if ($_.Exception.GetBaseException() -is [UnauthorizedAccessException]) { return $false }; throw }   # el otro va como administrador
    if (-not $nuevo) { $llave.Dispose(); return $false }
    $Candado.Llave = $llave
    $Candado.Nota = [IO.MemoryMappedFiles.MemoryMappedFile]::CreateOrOpen("$($Candado.Nombre).ventana", 8)
    $true
}

function Unlock-Programa {
    foreach ($x in 'Nota', 'Llave') { if ($Candado[$x]) { $Candado[$x].Dispose(); $Candado[$x] = $null } }
}

function Set-VentanaAbierta([IntPtr]$Ventana) {
    if (-not $Candado.Nota) { return }
    $v = $Candado.Nota.CreateViewAccessor(); $v.Write(0, $Ventana.ToInt64()); $v.Dispose()
}

function Show-Abierta {
    # Trae al frente la que ya estaba. Si aun se esta abriendo, no hace falta: saldra sola.
    try {
        $n = [IO.MemoryMappedFiles.MemoryMappedFile]::OpenExisting("$($Candado.Nombre).ventana")
        $v = $n.CreateViewAccessor(); $h = $v.ReadInt64(0); $v.Dispose(); $n.Dispose()
        if ($h) { [void][MatrixDmo.Titulo]::Traer([IntPtr]$h) }
    }
    catch {
        $c = Read-Idioma
        $Lengua.Codigo = if ($c) { $c } else { Get-IdiomaWindows }
        [void][Windows.MessageBox]::Show((T 'El optimizador ya está abierto.'), 'Matrix DMO')
    }
}

if (-not $SoloCrear -and -not (Lock-Programa)) {
    Write-Registro 'Ya estaba abierto: no se abre otra ventana'
    Show-Abierta
    exit 0
}
if (-not $SoloCrear) { Initialize-Datos }

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Optimizador de Matrix DMO" Width="960" Height="985" MinWidth="780" MinHeight="540"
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
      <Grid>
        <Border x:Name="luz" Background="#FFA62B" CornerRadius="6" Visibility="Collapsed"><Border.Effect><DropShadowEffect Color="#FFA62B" BlurRadius="14" ShadowDepth="0" Opacity="0.55"/></Border.Effect></Border>
        <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6" Padding="{TemplateBinding Padding}">
          <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/>
        </Border>
      </Grid>
      <ControlTemplate.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger>
        <Trigger Property="ToggleButton.IsChecked" Value="True"><Setter TargetName="luz" Property="Visibility" Value="Visible"/><Setter TargetName="b" Property="Opacity" Value="1"/></Trigger>
        <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#EEF1F6"/></Trigger>
        <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
        <!-- El principal, bloqueado, se ve gris y no naranja apagado; asi su texto se sigue leyendo -->
        <MultiTrigger><MultiTrigger.Conditions><Condition Property="IsEnabled" Value="False"/><Condition Property="Tag" Value="principal"/></MultiTrigger.Conditions><Setter TargetName="b" Property="Opacity" Value="1"/></MultiTrigger>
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
      <Setter Property="Tag" Value="principal"/>
      <Style.Triggers><Trigger Property="IsEnabled" Value="False"><Setter Property="Background" Value="#2A303C"/><Setter Property="BorderBrush" Value="#3A4356"/><Setter Property="Foreground" Value="#A3ADBE"/></Trigger></Style.Triggers>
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
      <Setter Property="Foreground" Value="#EEF1F6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,8"/>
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

    <!-- Minimizar, maximizar y cerrar: marco con las esquinas cortadas que se enciende en su color -->
    <Style TargetType="Button" x:Key="Mando">
      <Setter Property="Width" Value="46"/><Setter Property="Height" Value="26"/><Setter Property="Margin" Value="0,0,6,0"/>
      <Setter Property="Foreground" Value="#6FE3F5"/><Setter Property="Focusable" Value="False"/>
      <Setter Property="WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid Background="Transparent">
              <Canvas><Path x:Name="luz" Data="M9,1 H45 V17 L37,25 H1 V9 Z" Stroke="{TemplateBinding Foreground}" StrokeThickness="3" Opacity="0"><Path.Effect><BlurEffect Radius="8"/></Path.Effect></Path></Canvas>
              <Path Data="M9,1 H45 V17 L37,25 H1 V9 Z" Fill="#101820"/>
              <Path x:Name="fondo" Data="M9,1 H45 V17 L37,25 H1 V9 Z" Fill="{TemplateBinding Foreground}" Opacity="0"/>
              <Path x:Name="marco" Data="M9,1 H45 V17 L37,25 H1 V9 Z" Stroke="{TemplateBinding Foreground}" StrokeThickness="1" Opacity="0.35"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="luz" Property="Opacity" Value="0.8"/><Setter TargetName="marco" Property="Opacity" Value="1"/><Setter TargetName="fondo" Property="Opacity" Value="0.14"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="marco" Property="Opacity" Value="1"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="fondo" Property="Opacity" Value="0.35"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="Path" x:Key="Trazo">
      <Setter Property="Stroke" Value="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"/>
      <Setter Property="StrokeThickness" Value="1.6"/><Setter Property="Width" Value="12"/><Setter Property="Height" Value="12"/>
    </Style>

    <!-- Emblema del programa: arriba a la izquierda y en la barra de tareas -->
    <DrawingImage x:Key="Emblema">
      <DrawingImage.Drawing>
        <DrawingGroup>
          <GeometryDrawing Brush="#080C12" Geometry="M9,1 H31 V23 L23,31 H1 V9 Z"><GeometryDrawing.Pen><Pen Brush="#6FE3F5" Thickness="2"/></GeometryDrawing.Pen></GeometryDrawing>
          <GeometryDrawing Geometry="M8.5,23 V10 L16,18 L23.5,10 V23"><GeometryDrawing.Pen><Pen Brush="#FFA62B" Thickness="3.4"/></GeometryDrawing.Pen></GeometryDrawing>
        </DrawingGroup>
      </DrawingImage.Drawing>
    </DrawingImage>
  </Window.Resources>
  <WindowChrome.WindowChrome><WindowChrome CaptionHeight="38" ResizeBorderThickness="6" GlassFrameThickness="0,0,0,1" CornerRadius="0" UseAeroCaptionButtons="False"/></WindowChrome.WindowChrome>

  <Grid x:Name="Raiz" Background="#14171F">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/></Grid.RowDefinitions>
    <Border Background="#0B0F16" BorderBrush="#28404B" BorderThickness="0,0,0,1" Height="38">
      <DockPanel x:Name="Barra">
        <DockPanel.Style>
          <Style TargetType="DockPanel"><Style.Triggers><DataTrigger Binding="{Binding IsActive, RelativeSource={RelativeSource AncestorType=Window}}" Value="False"><Setter Property="Opacity" Value="0.6"/></DataTrigger></Style.Triggers></Style>
        </DockPanel.Style>
        <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" Margin="0,0,4,0">
          <Button x:Name="Idioma" Style="{StaticResource Mando}" Margin="0,0,16,0" Focusable="True" FocusVisualStyle="{x:Null}" ToolTip="Idioma" AutomationProperties.Name="Idioma">
            <TextBlock Text="&#xE713;" FontFamily="Segoe MDL2 Assets" FontSize="14" RenderTransformOrigin="0.5,0.5"><TextBlock.RenderTransform><RotateTransform x:Name="GiroTuerca"/></TextBlock.RenderTransform></TextBlock>
          </Button>
          <Popup x:Name="MenuIdioma" PlacementTarget="{Binding ElementName=Idioma}" Placement="Bottom" HorizontalOffset="-100" StaysOpen="False" AllowsTransparency="True" PopupAnimation="Fade">
            <Border Background="#080C12" BorderBrush="#6FE3F5" BorderThickness="1" Margin="14,6,14,14" Padding="12,10,12,6">
              <Border.Effect><DropShadowEffect Color="#6FE3F5" BlurRadius="14" ShadowDepth="0" Opacity="0.45"/></Border.Effect>
              <StackPanel x:Name="ListaMenu" Width="216" KeyboardNavigation.DirectionalNavigation="Cycle"><TextBlock Text="Idioma" FontFamily="Consolas" FontSize="12.5" Foreground="#6FE3F5" Margin="2,0,0,8"/></StackPanel>
            </Border>
          </Popup>
          <Button x:Name="Minimizar" Style="{StaticResource Mando}" ToolTip="Minimizar" AutomationProperties.Name="Minimizar"><Path Data="M0,9 H12" Style="{StaticResource Trazo}"/></Button>
          <Button x:Name="Maximizar" Style="{StaticResource Mando}" ToolTip="Maximizar" AutomationProperties.Name="Maximizar"><Path x:Name="TrazoMax" Data="M1,4.5 V1 H4.5 M7.5,1 H11 V4.5 M11,7.5 V11 H7.5 M4.5,11 H1 V7.5" Style="{StaticResource Trazo}"/></Button>
          <Button x:Name="CerrarVentana" Style="{StaticResource Mando}" Foreground="#FF7A85" ToolTip="Cerrar" AutomationProperties.Name="Cerrar"><Path Data="M1,1 L11,11 M11,1 L1,11" Style="{StaticResource Trazo}"/></Button>
        </StackPanel>
        <Image Source="{StaticResource Emblema}" Width="20" Height="20" Margin="14,0,10,0"/>
        <TextBlock Text="Optimizador de Matrix DMO" FontFamily="Consolas" FontSize="13" Foreground="#A3ADBE" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
      </DockPanel>
    </Border>
    <Grid x:Name="Contenido" Grid.Row="1">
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
      <Border DockPanel.Dock="Bottom" Padding="26,12,26,12" BorderBrush="#262D3B" BorderThickness="0,1,0,0">
        <StackPanel>
          <DockPanel>
            <Button x:Name="Restaurar" DockPanel.Dock="Left" Content="Restaurar" Style="{StaticResource Boton}" Margin="0,0,10,0" ToolTip="Vuelve a la configuración que tenías antes de usar el optimizador"/>
            <Grid>
              <Button x:Name="Aplicar" Content="Aplicar" Style="{StaticResource Principal}"/>
              <Border x:Name="Reflejo" IsHitTestVisible="False" ClipToBounds="True" Margin="3" Visibility="Collapsed">
                <Rectangle Width="60" HorizontalAlignment="Left">
                  <Rectangle.Fill><LinearGradientBrush EndPoint="1,0"><GradientStop Color="#00FFFFFF"/><GradientStop Color="#80FFFFFF" Offset="0.5"/><GradientStop Color="#00FFFFFF" Offset="1"/></LinearGradientBrush></Rectangle.Fill>
                  <Rectangle.RenderTransform><TranslateTransform x:Name="ReflejoX" X="-80"/></Rectangle.RenderTransform>
                </Rectangle>
              </Border>
            </Grid>
          </DockPanel>

          <!-- Consola: cuenta aqui mismo lo que hace el programa -->
          <Grid x:Name="Consola" Margin="0,12,0,0">
            <Border Background="#080C12"><Border.Effect><DropShadowEffect x:Name="Halo" Color="#6FE3F5" BlurRadius="18" ShadowDepth="0" Opacity="0"/></Border.Effect></Border>
            <Border x:Name="Marco" Background="#080C12" BorderBrush="#28404B" BorderThickness="1">
              <Grid ClipToBounds="True">
                <Rectangle>
                  <Rectangle.Fill>
                    <DrawingBrush TileMode="Tile" Viewport="0,0,18,18" ViewportUnits="Absolute" Viewbox="0,0,18,18" ViewboxUnits="Absolute">
                      <DrawingBrush.Drawing><GeometryDrawing Brush="#0E6FE3F5" Geometry="M0,0 H18 V1 H1 V18 H0 Z"/></DrawingBrush.Drawing>
                    </DrawingBrush>
                  </Rectangle.Fill>
                </Rectangle>
                <Rectangle x:Name="Rayo" Height="40" VerticalAlignment="Top" Visibility="Collapsed">
                  <Rectangle.Fill><LinearGradientBrush EndPoint="0,1"><GradientStop Color="#006FE3F5"/><GradientStop Color="#286FE3F5" Offset="1"/></LinearGradientBrush></Rectangle.Fill>
                  <Rectangle.RenderTransform><TranslateTransform x:Name="RayoY" Y="-40"/></Rectangle.RenderTransform>
                </Rectangle>
                <Rectangle x:Name="Destello" Fill="#7BD88F" Opacity="0"/>
                <StackPanel>
                  <DockPanel Margin="16,8,16,7">
                    <TextBlock x:Name="Situacion" DockPanel.Dock="Right" FontFamily="Consolas" FontSize="12.5" Foreground="{Binding Stroke, ElementName=Aro}"/>
                    <TextBlock x:Name="Tarea" FontFamily="Consolas" FontSize="12.5" Foreground="#A3ADBE"/>
                  </DockPanel>
                  <UniformGrid x:Name="Segmentos" Rows="1" Height="6" Margin="14,0,14,8"/>
                  <DockPanel x:Name="Cuerpo" Height="194" Margin="14,2,6,10">
                    <StackPanel Width="134" Margin="0,0,14,0">
                      <Grid Width="100" Height="100" Margin="0,0,0,8">
                        <Ellipse x:Name="Aro" StrokeThickness="2" StrokeDashArray="11 5 2 5" Opacity="0.7" RenderTransformOrigin="0.5,0.5"><Ellipse.RenderTransform><RotateTransform x:Name="Giro"/></Ellipse.RenderTransform></Ellipse>
                        <Ellipse Margin="10" Stroke="#1B2530" StrokeThickness="6"/>
                        <Ellipse x:Name="Arco" Margin="10" StrokeThickness="6" StrokeDashArray="0 100" RenderTransformOrigin="0.5,0.5" Stroke="{Binding Stroke, ElementName=Aro}"><Ellipse.RenderTransform><RotateTransform Angle="-90"/></Ellipse.RenderTransform></Ellipse>
                        <StackPanel VerticalAlignment="Center">
                          <TextBlock x:Name="Centro" FontFamily="Consolas" FontSize="22" FontWeight="SemiBold" HorizontalAlignment="Center"/>
                          <TextBlock x:Name="Unidad" FontFamily="Consolas" FontSize="12" Foreground="#A3ADBE" HorizontalAlignment="Center"/>
                        </StackPanel>
                      </Grid>
                      <Button x:Name="Jugar" Content="Abrir Matrix DMO" Style="{StaticResource Principal}" FontSize="13" Padding="4,6" Margin="0,0,0,6" Visibility="Collapsed"/>
                      <Button x:Name="Confirmar" Style="{StaticResource Principal}" FontSize="13" Padding="4,6" Margin="0,0,0,6" Visibility="Collapsed"/>
                      <Button x:Name="Volver" Style="{StaticResource Boton}" FontSize="13" Padding="4,5" Visibility="Collapsed"/>
                    </StackPanel>
                    <ScrollViewer x:Name="Rollo" VerticalScrollBarVisibility="Auto" Focusable="False"><StackPanel x:Name="Lineas"/></ScrollViewer>
                  </DockPanel>
                </StackPanel>
              </Grid>
            </Border>
            <Path Data="M1,13 V1 H13" StrokeThickness="2" HorizontalAlignment="Left" VerticalAlignment="Top" IsHitTestVisible="False" Stroke="{Binding Stroke, ElementName=Aro}"/>
            <Path Data="M0,1 H12 V13" StrokeThickness="2" HorizontalAlignment="Right" VerticalAlignment="Top" IsHitTestVisible="False" Stroke="{Binding Stroke, ElementName=Aro}"/>
            <Path Data="M1,0 V12 H13" StrokeThickness="2" HorizontalAlignment="Left" VerticalAlignment="Bottom" IsHitTestVisible="False" Stroke="{Binding Stroke, ElementName=Aro}"/>
            <Path Data="M0,12 H12 V0" StrokeThickness="2" HorizontalAlignment="Right" VerticalAlignment="Bottom" IsHitTestVisible="False" Stroke="{Binding Stroke, ElementName=Aro}"/>
          </Grid>
          <DockPanel Margin="0,6,0,0">
            <Button x:Name="Registro" DockPanel.Dock="Right" Content="Ver registro" Style="{StaticResource Enlace}" Margin="0,0,-4,0" ToolTip="Abre el archivo con todo lo que hizo el programa, para enviarlo si algo falla"/>
            <Button x:Name="Fabrica" Content="Dejar de fábrica" Style="{StaticResource Enlace}" ToolTip="Deja el juego como recién instalado"/>
          </DockPanel>
        </StackPanel>
      </Border>
      <ScrollViewer VerticalScrollBarVisibility="Auto" Focusable="False" Background="Transparent">
        <StackPanel x:Name="Opciones" Margin="26,18,26,2">
          <TextBlock Text="¿Cómo quieres jugar?" Style="{StaticResource Titulo}"/>
          <UniformGrid Columns="2" Margin="-4,0,-4,16">
            <RadioButton x:Name="Ventana" Content="Ventana" GroupName="m" Style="{StaticResource Eleccion}" Margin="4,0"/>
            <RadioButton x:Name="Completa" Content="Pantalla completa" GroupName="m" Style="{StaticResource Eleccion}" Margin="4,0"/>
          </UniformGrid>

          <TextBlock Text="Perfil" Style="{StaticResource Titulo}"/>
          <UniformGrid Rows="1" Margin="-4,0,-4,16">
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
          <TextBlock x:Name="Consejo" Style="{StaticResource Nota}" Margin="0,6,0,14"/>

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
    </Grid>

    <!-- La primera vez: elegir idioma. La barra de la ventana queda libre para moverla o cerrarla -->
    <Grid x:Name="Bienvenida" Grid.Row="1" Background="#E60B0F16" Visibility="Collapsed" KeyboardNavigation.TabNavigation="Cycle" KeyboardNavigation.DirectionalNavigation="Cycle">
      <Grid Width="400" HorizontalAlignment="Center" VerticalAlignment="Center">
        <Border Background="#080C12"><Border.Effect><DropShadowEffect Color="#6FE3F5" BlurRadius="26" ShadowDepth="0" Opacity="0.5"/></Border.Effect></Border>
        <Border Background="#080C12" BorderBrush="#28404B" BorderThickness="1" Padding="30,24,30,22">
          <StackPanel>
            <TextBlock Text="&#xE774;" FontFamily="Segoe MDL2 Assets" FontSize="34" Foreground="#6FE3F5" HorizontalAlignment="Center"/>
            <TextBlock Text="Elige tu idioma" FontSize="21" FontWeight="SemiBold" HorizontalAlignment="Center" Margin="0,12,0,18"/>
            <StackPanel x:Name="ListaBienvenida"/>
            <TextBlock Text="Puedes cambiarlo cuando quieras con la tuerca de arriba." Style="{StaticResource Nota}" TextAlignment="Center" Margin="0,8,0,0"/>
          </StackPanel>
        </Border>
        <Path Data="M1,17 V1 H17" Stroke="#6FE3F5" StrokeThickness="2" HorizontalAlignment="Left" VerticalAlignment="Top"/>
        <Path Data="M0,1 H16 V17" Stroke="#6FE3F5" StrokeThickness="2" HorizontalAlignment="Right" VerticalAlignment="Top"/>
        <Path Data="M1,0 V16 H17" Stroke="#6FE3F5" StrokeThickness="2" HorizontalAlignment="Left" VerticalAlignment="Bottom"/>
        <Path Data="M0,16 H16 V0" Stroke="#6FE3F5" StrokeThickness="2" HorizontalAlignment="Right" VerticalAlignment="Bottom"/>
      </Grid>
    </Grid>
  </Grid>
</Window>
'@

$ventana = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xaml))
$area = [Windows.SystemParameters]::WorkArea
$ventana.Height = [math]::Min($ventana.Height, $area.Height)
$ventana.Width = [math]::Min($ventana.Width, $area.Width)
[MatrixDmo.Titulo]::Separar('LakituDev.OptimizadorMatrixDMO')
$ventana.Add_SourceInitialized({
    $h = (New-Object Windows.Interop.WindowInteropHelper $ventana).Handle
    [MatrixDmo.Titulo]::Oscuro($h)
    Set-VentanaAbierta $h
})
$ventana.Add_Closed({ Unlock-Programa })
$dibujo = New-Object Windows.Media.DrawingVisual
$lienzo = $dibujo.RenderOpen()
$lienzo.DrawImage($ventana.FindResource('Emblema'), (New-Object Windows.Rect 0, 0, 64, 64))
$lienzo.Close()
$icono = New-Object Windows.Media.Imaging.RenderTargetBitmap 64, 64, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
$icono.Render($dibujo)
$ventana.Icon = [Windows.Media.Imaging.BitmapFrame]::Create($icono)

$ui = @{}
foreach ($n in $xaml.SelectNodes('//*[@*[local-name()="Name"]]')) {
    $id = $n.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($id) { $ui[$id] = $ventana.FindName($id) }   # las piezas internas de las plantillas quedan en $null
}
$Luz = New-Object Windows.Media.SolidColorBrush   # el color de la consola: cambia en todas sus piezas a la vez
$ui.Aro.Stroke = $Luz
1..32 | ForEach-Object {
    $s = New-Object Windows.Shapes.Rectangle
    $s.Margin = '1.5,0'; $s.RenderTransform = New-Object Windows.Media.SkewTransform -20, 0
    [void]$ui.Segmentos.Children.Add($s)
}
# Los textos fijos del diseño, para poder cambiarlos de idioma sin volver a crear la ventana.
$Fijos = New-Object Collections.ArrayList
function Find-Fijos($De) {
    foreach ($o in [Windows.LogicalTreeHelper]::GetChildren($De)) {
        if ($o -isnot [Windows.DependencyObject]) { continue }
        foreach ($p in [Windows.Controls.TextBlock]::TextProperty, [Windows.Controls.ContentControl]::ContentProperty, [Windows.FrameworkElement]::ToolTipProperty, [Windows.Automation.AutomationProperties]::NameProperty) {
            $v = $o.ReadLocalValue($p)
            if ($v -is [string] -and $Textos.ContainsKey($v)) { [void]$Fijos.Add(@($o, $p, $v)) }
        }
        Find-Fijos $o
    }
}
Find-Fijos $ventana
$estado = @{ Hecho = $null; Huella = $null; Aplicado = $false; Abierto = $false; AvisoAbierto = $false; Equipo = $null; Rec = $null; Exe = $null; Launcher = $null; Fps = 60; Perfiles = @(); Ocupado = $false; Nueva = $null; AlConfirmar = $null
    Detectando = $false; Trabajando = $false; Cerrar = $false; Reposo = $true; Cuadro = $null; TuercaAbre = $true
    Animar = -not $SoloCrear -and [Windows.SystemParameters]::ClientAreaAnimation }   # respeta "Efectos de animación" de Windows

function Get-Eleccion {
    # Todo lo elegido en una linea, para saber si cambia algo respecto a lo ya aplicado.
    $o = 'Completa', 'Nitidez', 'Energia', 'VSync', 'ModoJuego' | ForEach-Object { [bool]($ui[$_].IsChecked -and ($_ -ne 'VSync' -or $ui.Completa.IsChecked)) }
    "$($estado.Exe)|$($ui.Res.SelectedItem.Texto)|$($estado.Fps)|$($o -join '|')"
}

function Get-Huella {
    # Lo que hay puesto de verdad y se lee al instante: sirve para notar si algo lo cambia por fuera.
    $v = Read-VideoIni (Get-RutaIni $estado.Exe)
    "$($v.Texto)|$($v.Completa)|$(Get-PrefGpu $estado.Exe)|$((Get-Extras '' $estado.Exe).Capas)|$(Get-ModoJuego)"
}

function Set-Hecho([string]$Eleccion) {
    $estado.Hecho = $Eleccion
    $estado.Huella = if ($Eleccion) { try { Get-Huella } catch { $null } }
}

function Set-Opciones([bool]$Si) {
    # Los ajustes se atenuan todos por igual, sin cambiar de forma. El teclado ya esta parado mientras trabaja.
    if ($Si -eq $ui.Opciones.IsHitTestVisible) { return }
    $ui.Opciones.IsHitTestVisible = $Si
    $a = if ($Si) { 1 } else { 0.45 }
    $ui.Opciones.BeginAnimation([Windows.UIElement]::OpacityProperty, $(if ($estado.Animar) { New-Animacion $ui.Opciones.Opacity $a 0.25 }))
    $ui.Opciones.Opacity = $a
}

function Update-Botones {
    $modo = $ui.Ventana.IsChecked -or $ui.Completa.IsChecked
    $ui.Aplicar.IsEnabled = [bool]($estado.Equipo -and $estado.Equipo.Gpu -and $estado.Exe -and $modo)
    $ui.Aplicar.Content = if (-not $estado.Equipo -or $estado.Detectando) { T 'Detectando...' } elseif (-not $estado.Exe) { T 'Elige la carpeta del juego' }
                          elseif (-not $modo) { T 'Elige ventana o pantalla completa' } else { T 'Aplicar' }
    # Ya aplicado: no hay nada que repetir hasta que cambie algun ajuste.
    $antes = $estado.Aplicado
    $estado.Aplicado = [bool]($estado.Hecho -and $ui.Aplicar.IsEnabled -and $estado.Hecho -eq (Get-Eleccion))
    if ($estado.Aplicado) {
        $amd = $estado.Equipo.Gpu.Marca -eq 'AMD'
        $ui.Aplicar.Content = if ($amd) { T 'Ver los pasos de AMD' } else { T 'Cambios aplicados' }
        $ui.Aplicar.IsEnabled = $amd
    }
    if ($antes -ne $estado.Aplicado -and $estado.Reposo -and -not $estado.Trabajando) { Show-Reposo }
    $ui.Restaurar.IsEnabled = Test-Path -LiteralPath $ArchivoBackup
    $ui.Fabrica.IsEnabled = [bool]($estado.Equipo -and $estado.Exe)
    $ui.VSync.IsEnabled = [bool]$ui.Completa.IsChecked
    # Mientras trabaja no se toca nada mas: ni ajustes, ni carpeta, ni actualizar.
    foreach ($b in 'Idioma', 'Buscar', 'Limpiar', 'Actualizar', 'Novedades', 'Registro') { $ui[$b].IsEnabled = -not $estado.Trabajando }
    Set-Opciones (-not $estado.Trabajando)
    if ($estado.Trabajando) { $ui.Aplicar.IsEnabled = $ui.Restaurar.IsEnabled = $ui.Fabrica.IsEnabled = $false }
    $ui.Reflejo.Visibility = if ($ui.Aplicar.IsEnabled) { 'Visible' } else { 'Collapsed' }
}

function Update-NotaModoJuego {
    $si = $ui.ModoJuego.IsChecked
    $ui.NotaModoJuego.Text = if ($si) { T 'Da prioridad al juego frente a otros programas. Vale para todos tus juegos.' }
        elseif ((Get-ModoJuego) -eq 0) { T 'Está apagado en tu PC. Actívalo: da prioridad al juego. Vale para todos tus juegos.' }
        else { T 'Se apagará al pulsar Aplicar. Vale para todos tus juegos.' }
    $ui.NotaModoJuego.Foreground = if ($si) { '#A3ADBE' } else { '#FFC670' }
}

function Update-NotaNitidez { $ui.NotaNitidez.Text = T 'Evita que Windows, al {0} %, emborrone el juego. Sus textos pueden salir más pequeños.' $estado.Equipo.Escala }

function Update-Extras($Leido) {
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
    Update-NotaNitidez
    $ui.Nitidez.IsChecked = $false; $ui.Energia.IsChecked = $false; $ui.VSync.IsChecked = $false
    if (-not $estado.Exe) { return }
    try {
        $x = if ($Leido) { $Leido } else { Get-Extras $(if ($nvidia) { 'NVIDIA' }) $estado.Exe }
        $ui.Nitidez.IsChecked = $escala -and "$($x.Capas)" -match '\bHIGHDPIAWARE\b'
        $ui.Energia.IsChecked = $x.Energia -eq [MatrixDmo.Nvidia]::ENERGIA_MAXIMA
        $ui.VSync.IsChecked = $x.VSync -eq [MatrixDmo.Nvidia]::VSYNC_ACTIVADO
    } catch { Write-Registro "[error] No pude leer las opciones extra: $(Get-Tecnico $_)" }   # se quedan sin marcar
}

function Update-Perfil {
    # Marca el perfil que coincide con lo elegido; si no coincide ninguno, es una mezcla propia.
    if (-not $estado.Rec) { return }
    $estado.Ocupado = $true
    $actual = $estado.Perfiles | Where-Object { $_.Fps -eq $estado.Fps -and $_.Resolucion.Texto -eq $ui.Res.SelectedItem.Texto } | Select-Object -First 1
    foreach ($n in $Perfiles.Keys) { $ui[$n].IsChecked = [bool]($actual -and $actual.Nombre -eq $n) }
    $estado.Ocupado = $false
    $ui.Consejo.Text = if ($estado.Fps -gt $estado.Equipo.Hz) { T 'Tu pantalla muestra {0} FPS como máximo: subir más solo gasta recursos.' $estado.Equipo.Hz }
        elseif (-not $actual) { T 'Ajuste a tu medida.' }
        elseif ($actual.Nombre -eq 'Calidad') { T 'Si no llega a esos FPS o notas tirones, vuelve a Equilibrado.' }
        else { T 'Puedes afinar la resolución y los FPS a tu gusto.' }
    Update-Botones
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

# ---------- Consola ----------

$Tono = @{ Trabajo = '#6FE3F5'; Aviso = '#FFC670'; Bien = '#7BD88F'; Mal = '#FF8A80'; Texto = '#EEF1F6' }
$Apagado = New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString('#1B2530'))

$reloj = New-Object Windows.Threading.DispatcherTimer
$reloj.Add_Tick({ $reloj.Stop(); $estado.Cuadro.Continue = $false })

function Wait-Cuadro([int]$Ms, [switch]$Siempre) {
    # Espera sin congelar la ventana.
    if (-not $Siempre -and (-not $estado.Animar -or $estado.Cerrar)) { return }
    $fuera = $estado.Cuadro
    $estado.Cuadro = New-Object Windows.Threading.DispatcherFrame
    $reloj.Interval = [timespan]::FromMilliseconds($Ms)
    $reloj.Start()
    [Windows.Threading.Dispatcher]::PushFrame($estado.Cuadro)
    # Un clic puede empezar otra espera dentro de esta: al salir hay que soltar tambien la de fuera.
    if ($fuera) { $fuera.Continue = $false }
    $estado.Cuadro = $fuera
}

# El controlador de la grafica tarda casi medio segundo en responder. Los cambios se hacen
# en otro hilo, con su propia copia del nucleo, para que la ventana no se pare mientras tanto.
$motor = [runspacefactory]::CreateRunspace()
$motor.ApartmentState = 'STA'; $motor.ThreadOptions = 'ReuseThread'
$motor.Open()
$carga = [powershell]::Create(); $carga.Runspace = $motor
[void]$carga.AddScript('param($Nucleo, $Comun, $Datos) . $Nucleo; $Lengua = $Comun; Set-CarpetaDatos $Datos').AddArgument((Join-Path $PSScriptRoot 'Nucleo.ps1')).AddArgument($Lengua).AddArgument($CarpetaDatos).BeginInvoke()

function Invoke-Motor([string]$Orden, [object[]]$Datos) {
    # Entrega cada resultado en cuanto sale.
    while ($motor.RunspaceAvailability -ne 'Available') { Wait-Cuadro 15 -Siempre }
    $ps = [powershell]::Create(); $ps.Runspace = $motor
    [void]$ps.AddCommand($Orden)
    foreach ($d in $Datos) { [void]$ps.AddArgument($d) }
    $entra = New-Object Management.Automation.PSDataCollection[psobject]; $entra.Complete()
    $sale = New-Object Management.Automation.PSDataCollection[psobject]
    try {
        $r = $ps.BeginInvoke($entra, $sale)
        do {
            $fin = $r.IsCompleted
            foreach ($x in $sale.ReadAll()) { $x }
            if (-not $fin) { Wait-Cuadro 15 -Siempre }
        } until ($fin)
        try { [void]$ps.EndInvoke($r) }
        catch { if ($_.Exception.InnerException.ErrorRecord) { throw $_.Exception.InnerException.ErrorRecord }; throw }
    } finally { $ps.Dispose() }
}

function New-Animacion([double]$De, [double]$A, [double]$Segundos, [switch]$Siempre) {
    $x = New-Object Windows.Media.Animation.DoubleAnimation $De, $A, ([Windows.Duration][timespan]::FromSeconds($Segundos))
    if ($Siempre) { $x.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever }
    [Windows.Media.Animation.Timeline]::SetDesiredFrameRate($x, 30)
    $x
}

function Update-Efectos {
    $vivo = $estado.Animar -and $ventana.WindowState -ne 'Minimized' -and ($ventana.IsActive -or $estado.Trabajando)
    $giro = $ui.Giro.Angle % 360
    $ui.Giro.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $(if ($vivo) { New-Animacion $giro ($giro + 360) $(if ($estado.Trabajando) { 1.8 } else { 14 }) -Siempre }))
    $ui.Giro.Angle = $giro

    $ui.Rayo.Visibility = if ($vivo -and $estado.Trabajando) { 'Visible' } else { 'Collapsed' }
    $ui.RayoY.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, $(if ($vivo -and $estado.Trabajando) { New-Animacion -40 260 1.4 -Siempre }))

    $luz = $null
    if ($vivo -and -not $estado.Trabajando) {
        # Cruza el boton en un segundo y descansa tres.
        $luz = New-Object Windows.Media.Animation.DoubleAnimationUsingKeyFrames
        foreach ($k in @(0, -80), @(1, 640), @(4, 640)) { [void]$luz.KeyFrames.Add((New-Object Windows.Media.Animation.LinearDoubleKeyFrame $k[1], ([Windows.Media.Animation.KeyTime][timespan]::FromSeconds($k[0])))) }
        $luz.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
        [Windows.Media.Animation.Timeline]::SetDesiredFrameRate($luz, 30)
    }
    $ui.ReflejoX.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $luz)
}

function Set-Tono([string]$Color) {
    $c = [Windows.Media.ColorConverter]::ConvertFromString($Color)
    $a = if ($estado.Animar) { New-Object Windows.Media.Animation.ColorAnimation $c, ([Windows.Duration][timespan]::FromSeconds(0.3)) }
    $Luz.BeginAnimation([Windows.Media.SolidColorBrush]::ColorProperty, $a); $Luz.Color = $c
    $ui.Halo.BeginAnimation([Windows.Media.Effects.DropShadowEffect]::ColorProperty, $a); $ui.Halo.Color = $c
}

function Set-Progreso([double]$P) {
    $n = [math]::Round($P * $ui.Segmentos.Children.Count)
    for ($i = 0; $i -lt $ui.Segmentos.Children.Count; $i++) { $ui.Segmentos.Children[$i].Fill = if ($i -lt $n) { $Luz } else { $Apagado } }
    # El trazo se mide en grosores: la vuelta completa es pi x 74 / 6.
    $ui.Arco.StrokeDashArray = New-Object Windows.Media.DoubleCollection (, [double[]](($P * [math]::PI * 74 / 6), 100))
}

function Set-Centro([string]$Texto, [string]$Unidad) {
    $ui.Centro.Text = $Texto
    $ui.Unidad.Text = $Unidad
    $ui.Unidad.Visibility = if ($Unidad) { 'Visible' } else { 'Collapsed' }
}

function New-Texto([string]$Color, [string]$Texto) {
    $x = New-Object Windows.Controls.TextBlock
    $x.FontFamily = 'Consolas'; $x.FontSize = 12.5; $x.LineHeight = 19; $x.TextWrapping = 'Wrap'
    $x.Foreground = $Color; $x.Text = $Texto
    $x
}

function Get-Revuelto([string]$Texto, [int]$Listas) {
    # Las primeras letras ya se leen; las siguientes salen revueltas.
    $fin = [math]::Min($Texto.Length, $Listas + 5)
    $Texto.Substring(0, [math]::Min($Listas, $Texto.Length)) + -join $(for ($i = $Listas; $i -lt $fin; $i++) { '01<>/#*+=:'[(Get-Random 10)] })
}

function Move-Rollo {
    # Baja poco a poco: de golpe parecia un salto.
    $o = $ui.Rollo.VerticalOffset
    $ui.Rollo.ScrollToVerticalOffset($o + ($ui.Rollo.ScrollableHeight - $o) * 0.35)
}

function Add-Linea([string]$Texto, [string]$Color = $Tono.Texto) {
    $x = New-Texto $Color ''
    [void]$ui.Lineas.Children.Add($x)
    if ($estado.Animar) {
        $salto = [math]::Max(3, $Texto.Length / 12)
        for ($i = 0; $i -lt $Texto.Length; $i += $salto) { $x.Text = Get-Revuelto $Texto $i; Move-Rollo; Wait-Cuadro 16 }
    }
    $x.Text = $Texto
    $ui.Rollo.ScrollToEnd()
}

function Add-Paso($Paso, [double]$De, [double]$A) {
    # El paso ya esta hecho cuando llega aqui: solo se cuenta como salio.
    $signo, $color = switch ($Paso.Estado) { 'ok' { 'OK', $Tono.Bien } 'manual' { '>>', $Tono.Aviso } 'omitido' { '--', '#A3ADBE' } default { '✖', $Tono.Mal } }
    $g = New-Object Windows.Controls.Grid
    foreach ($w in '22', '130', '*') { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = [Windows.GridLength](New-Object Windows.GridLengthConverter).ConvertFromString($w); $g.ColumnDefinitions.Add($c) }
    $piezas = (New-Texto $color $signo), (New-Texto '#A3ADBE' $Paso.Nombre), (New-Texto $(if ($Paso.Estado -eq 'ok') { $Tono.Texto } else { $color }) '')
    for ($i = 0; $i -lt 3; $i++) { [Windows.Controls.Grid]::SetColumn($piezas[$i], $i); [void]$g.Children.Add($piezas[$i]) }
    if ($Paso.Nota) {
        # Debajo, el porque: que habia antes, donde se comprobo o por que no se aplica.
        1..2 | ForEach-Object { $f = New-Object Windows.Controls.RowDefinition; $f.Height = 'Auto'; $g.RowDefinitions.Add($f) }
        $n = New-Texto '#8793A8' $Paso.Nota
        $n.FontSize = 11.5; $n.LineHeight = 16; $n.Margin = '0,0,0,4'
        [Windows.Controls.Grid]::SetRow($n, 1); [Windows.Controls.Grid]::SetColumn($n, 1); [Windows.Controls.Grid]::SetColumnSpan($n, 2)
        [void]$g.Children.Add($n)
    }
    [void]$ui.Lineas.Children.Add($g)
    if ($estado.Animar) {
        for ($k = 1; $k -le 9; $k++) {
            $p = $De + ($A - $De) * $k / 9
            Set-Progreso $p; Set-Centro "$([math]::Round($p * 100))" '%'
            $piezas[2].Text = Get-Revuelto $Paso.Detalle ([int]($Paso.Detalle.Length * $k / 9))
            Move-Rollo
            Wait-Cuadro 24
        }
    }
    $piezas[2].Text = $Paso.Detalle
    Set-Progreso $A; Set-Centro "$([math]::Round($A * 100))" '%'
    $ui.Rollo.ScrollToEnd()
}

function Update-Cuerpo {
    # En pantallas bajas, la consola en reposo se pliega para dejar sitio a los ajustes.
    $ui.Cuerpo.Visibility = if ($estado.Reposo -and -not $estado.Abierto -and -not $estado.Aplicado -and $ventana.ActualHeight -lt 900) { 'Collapsed' } else { 'Visible' }
}

function Reset-Consola([string]$Tarea, [string]$Situacion, [string]$Color, [string]$Centro, [switch]$Reposo) {
    $estado.AlConfirmar = $null
    $estado.AvisoAbierto = $false
    $estado.Reposo = [bool]$Reposo
    $ui.Lineas.Children.Clear()
    foreach ($b in 'Jugar', 'Confirmar', 'Volver') { $ui[$b].Visibility = 'Collapsed' }
    $ui.Tarea.Text = $Tarea
    $ui.Situacion.Text = $Situacion
    $ui.Marco.BorderBrush = if ($Reposo) { '#28404B' } else { $Luz }
    $ui.Halo.Opacity = if ($Reposo) { 0 } else { 0.5 }
    Set-Tono $Color
    Set-Progreso 0
    Set-Centro $Centro
    Update-Cuerpo
}

function Set-Mensaje([string]$Texto) { [Windows.Automation.AutomationProperties]::SetName($ui.Consola, $Texto) }   # para lectores de pantalla

function Update-Jugar {
    # Siempre a la vista, salvo mientras trabaja o espera una respuesta.
    $si = $estado.Exe -and -not $estado.Trabajando -and -not $estado.AlConfirmar
    $ui.Jugar.Visibility = if ($si) { 'Visible' } else { 'Collapsed' }
    if (-not $si) { return }
    $abierto = [bool](Test-JuegoAbierto $estado.Exe $estado.Launcher)
    $ui.Jugar.IsEnabled = -not $abierto
    $ui.Jugar.Content = if ($abierto) { T 'Juego abierto' } elseif ($estado.Launcher) { T 'Abrir Matrix DMO' } else { T 'Buscar launcher' }
}

function Show-Botones([string]$Confirmar) {
    if ($Confirmar) { $ui.Confirmar.Content = $Confirmar; $ui.Confirmar.Visibility = 'Visible' }
    $ui.Volver.Content = if ($Confirmar) { T 'Cancelar' } else { T 'Cerrar' }
    $ui.Volver.Visibility = 'Visible'
    Update-Jugar
    [void]$ui.Volver.Focus()
}

function Get-TextoAbierto {
    # Titulo, que hacer, por que y como resumirlo.
    if ((Get-Abierto $estado.Exe $estado.Launcher) -eq 'launcher') {
        T 'El launcher está abierto'
        T 'Cierra el launcher, por favor, para poder aplicar los cambios.'
        T 'El launcher guarda estas mismas opciones y podría deshacer los cambios.'
        T 'launcher abierto'
    }
    else {
        T 'El juego está abierto'
        T 'Cierra el juego, por favor, para poder aplicar los cambios.'
        T 'El juego solo lee estos ajustes al arrancar: con él abierto no harían efecto.'
        T 'juego abierto'
    }
}

function Update-Abierto {
    # La consola avisa sola cuando se abre o se cierra el juego. No interrumpe un trabajo, una pregunta ni un resultado.
    if (-not $estado.Exe -or $estado.Trabajando -or $estado.AlConfirmar) { return }
    if ($estado.Hecho -and $estado.Huella -ne $(try { Get-Huella } catch { $estado.Huella })) {
        # El launcher o Windows cambiaron algo: se puede volver a aplicar.
        Set-Hecho $null
        Update-Botones
        if ($estado.Reposo) { Show-Reposo (T 'Algo cambió tus ajustes fuera del programa. Pulsa Aplicar para volver a ponerlos.') }
    }
    $a = [bool](Test-JuegoAbierto $estado.Exe $estado.Launcher)
    if ($a -eq $estado.Abierto) { if (-not $espera.IsEnabled) { Update-Jugar }; return }
    $estado.Abierto = $a
    if ($a -and $estado.Reposo) { Show-Reposo }
    elseif (-not $a -and ($estado.Reposo -or $estado.AvisoAbierto)) { Show-Reposo $(if (-not $estado.Aplicado) { T 'Ya está cerrado. Pulsa Aplicar para hacer los cambios.' }) }
    else { Update-Jugar }
}

function Show-Reposo([string]$Mensaje) {
    $estado.Abierto = $estado.Exe -and (Test-JuegoAbierto $estado.Exe $estado.Launcher)
    if ($estado.Abierto -and -not $estado.Aplicado) {
        $titulo, $pide, $porque, $breve = Get-TextoAbierto
        Reset-Consola (T 'consola') $breve $Tono.Aviso '!' -Reposo
        foreach ($l in @("> $titulo", $Tono.Aviso), @($pide, $Tono.Texto), @($porque, '#A3ADBE')) { [void]$ui.Lineas.Children.Add((New-Texto $l[1] $l[0])) }
        Set-Mensaje "$titulo. $pide"
        Update-Jugar
        return
    }
    Reset-Consola (T 'consola') (T 'en espera') $Tono.Trabajo '--' -Reposo
    $t = if (-not $estado.Equipo -or $estado.Detectando) { T 'Detectando tu PC...' } elseif (-not $estado.Exe) { T 'Pulsa «Cambiar carpeta» y elige el juego.' } elseif ($Mensaje) { $Mensaje } elseif ($estado.Aplicado) { if ($estado.Abierto) { T 'Tus ajustes ya están aplicados. A jugar.' } else { T 'Tus ajustes ya están aplicados. Solo falta abrir el juego.' } } else { T 'Elige tus ajustes y pulsa Aplicar.' }
    [void]$ui.Lineas.Children.Add((New-Texto $Tono.Texto "> $t"))
    Set-Mensaje $t
    Update-Jugar
}

function Show-Aviso([string]$Titulo, [string]$Texto, [string]$Color = $Tono.Aviso) {
    Reset-Consola (T 'aviso') (T 'detenido') $Color '!'
    Set-Mensaje $Titulo
    Write-Registro "[aviso] $(Get-Original $Titulo). $(Get-Original $Texto)"
    Add-Linea "> $Titulo" $Color
    Add-Linea $Texto
    Show-Botones
}

function Show-Pregunta([string]$Tarea, [string]$Titulo, [string[]]$Texto, [string]$Aviso, [string]$Confirmar, [scriptblock]$AlConfirmar) {
    Reset-Consola $Tarea (T 'esperando tu respuesta') $Tono.Aviso '?'
    Set-Mensaje $Titulo
    foreach ($l in @("> $Titulo") + $Texto) { [void]$ui.Lineas.Children.Add((New-Texto $(if ($l[0] -eq '>') { $Tono.Aviso } else { $Tono.Texto }) $l)) }
    if ($Aviso) { [void]$ui.Lineas.Children.Add((New-Texto $Tono.Mal $Aviso)) }
    $ui.Rollo.ScrollToTop()
    $estado.AlConfirmar = $AlConfirmar
    Show-Botones $Confirmar
}

function Show-Final([string]$Titulo, [string]$Color = $Tono.Bien, [string[]]$Mas, [int]$Fps) {
    $bien = $Color -eq $Tono.Bien
    Set-Progreso 1
    Set-Tono $Color
    $ui.Situacion.Text = if ($bien) { T 'listo' } else { T 'revisa esto' }
    if ($estado.Animar) { $ui.Destello.Fill = $Color; $ui.Destello.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Animacion 0.35 0 0.7)) }
    if ($bien -and $Fps) {
        if ($estado.Animar) { for ($k = 1; $k -lt 12; $k++) { Set-Centro "$([math]::Round($Fps * $k / 12))" 'FPS'; Wait-Cuadro 24 } }
        Set-Centro "$Fps" 'FPS'
    }
    else { Set-Centro $(if ($bien) { 'OK' } else { '!' }) }
    Set-Mensaje $Titulo
    Write-Registro "Resultado: $(Get-Original $Titulo). $(($Mas | Where-Object { $_ } | ForEach-Object { Get-Original $_ }) -join ' ')"
    Add-Linea "> $Titulo" $Color
    foreach ($l in $Mas) { if ($l) { Add-Linea $l $(if ($l[0] -eq '✖') { $Tono.Mal } else { $Tono.Texto }) } }
    Show-Botones
}

function Get-ResumenFallos($Pasos, [string]$Resto) {
    # Los motivos, juntos al final: quien no suba a leer los pasos tambien los ve.
    foreach ($p in $Pasos) { if ($p.Estado -eq 'error') { T '✖ {0}: {1}' $p.Nombre $p.Detalle } }
    $Resto
    T 'Todo quedó anotado. Si no se arregla, pulsa «Ver registro» y envíalo.'
}

function Invoke-Trabajo([string]$Tarea, [string]$Inicio, [int]$Total, [string]$SiFalla, [scriptblock]$Hacer, [scriptblock]$AlTerminar) {
    # $Hacer entrega cada paso en cuanto lo termina. La consola lo cuenta mientras se hace el siguiente.
    $estado.Trabajando = $true
    Update-Botones
    try {
        Reset-Consola $Tarea (T 'trabajando') $Tono.Trabajo '0'
        Update-Efectos
        Write-Registro "--- $(Get-Original $Inicio)"
        Add-Linea "> $Inicio" $Tono.Trabajo
        $hechos = @()
        & $Hacer | ForEach-Object {
            $n = $hechos.Count
            $hechos += $_
            Write-Registro "[$($_.Estado)] $(Get-Original $_.Nombre): $((@($_.Detalle, $_.Nota, $_.Tecnico) | Where-Object { $_ } | ForEach-Object { Get-Original $_ }) -join ' | ')"
            Add-Paso $_ ([math]::Min(1, $n / $Total)) ([math]::Min(1, ($n + 1) / $Total))
        }
        & $AlTerminar $hechos
    }
    catch {
        Write-Registro "[error] $(Get-Tecnico $_)"
        Show-Final $SiFalla $Tono.Mal (Get-Motivo $_), (T 'Quedó anotado. Si no se arregla, pulsa «Ver registro» y envíalo.')
    }
    finally {
        $estado.Trabajando = $false
        Update-NotaModoJuego
        Update-Botones
        Update-Jugar
        Update-Efectos
        if ($estado.Cerrar) { $ventana.Close() }
    }
}

function Update-Basura {
    $b = try { Get-Basura $estado.Exe } catch { $null }
    $ui.Basura.Visibility = if ($b) { 'Visible' } else { 'Collapsed' }
    if (-not $b) { return }
    $ui.BasuraPeso.Text = if ($b.Total) { Format-Peso $b.Bytes } else { T 'Nada que limpiar' }
    $ui.BasuraNota.Text = T 'Informes que el juego guarda en «crashs» cuando falla. No hacen falta para jugar.'
    $ui.Limpiar.Visibility = if ($b.Total) { 'Visible' } else { 'Collapsed' }
}

function Show-Ruta {
    # Solo las dos ultimas carpetas; la ruta completa sale al pasar el raton.
    $c = if ($estado.Exe) { Split-Path $estado.Exe }
    $ui.Ruta.Text = if ($c) { ($c -split '\\' | Select-Object -Last 2) -join '\' } elseif (-not $estado.Equipo -or $estado.Detectando) { T 'Buscando...' } else { T 'No lo encontré. Pulsa «Cambiar carpeta» y elige {0}.' $ExeJuego }
    $ui.Ruta.ToolTip = $c
}

function Set-Juego([string]$Exe, $Leido, $Aplicado) {
    # $Leido y $Aplicado: lo que ya se leyo en el otro hilo, para no parar la ventana.
    $estado.Exe = $Exe
    Set-Hecho $null
    $estado.Launcher = try { Find-Launcher $Exe } catch { $null }
    if ($estado.Reposo -or $estado.AlConfirmar) { Show-Reposo }   # una pregunta pendiente era sobre la carpeta anterior
    Show-Ruta
    Update-Extras $Leido
    Update-Basura
    if (-not $estado.Equipo) { return }
    $a = if ($Leido) { $Aplicado } else { try { Get-Aplicado $estado.Equipo $Exe } catch { Write-Registro "[error] No pude leer lo aplicado: $(Get-Tecnico $_)"; $null } }
    $g = Read-Ajustes $Exe
    if (-not $a -and -not $g) { return }
    $amd = $estado.Equipo.Gpu.Marca -eq 'AMD'
    $puesto = $null
    if ($a) {
        if ($a.Completa) { $ui.Completa.IsChecked = $true } else { $ui.Ventana.IsChecked = $true }
        Set-Resolucion $a.Texto
        if ($a.Fps -gt 0) { Set-Fps $a.Fps } elseif ($amd -and $g) { Set-Fps $g.Fps }   # en AMD el limite no se puede leer
        # Si al abrir ya esta todo puesto, tampoco hay nada que aplicar.
        if (($a.Fps -eq $estado.Fps -or $amd) -and $ui.Res.SelectedItem.Texto -eq $a.Texto -and (Get-PrefGpu $Exe) -match 'GpuPreference=2') { $puesto = Get-Eleccion }
    }
    if ($g) {
        # Se muestra lo ultimo que se eligio. Solo cuenta como aplicado si es lo que hay puesto de verdad.
        if ($g.Completa) { $ui.Completa.IsChecked = $true } else { $ui.Ventana.IsChecked = $true }
        Set-Resolucion $g.Imagen
        Set-Fps $g.Fps
        foreach ($n in 'Nitidez', 'Energia', 'VSync', 'ModoJuego') { $ui[$n].IsChecked = $g.$n -and $ui[$n].Visibility -eq 'Visible' }
        Update-NotaModoJuego
    }
    $quiero = Get-Eleccion
    if ($puesto -eq $quiero) { Set-Hecho $quiero }
    Update-Botones
    if ($g -and $puesto -ne $quiero) {
        Write-Registro "[aviso] Lo último aplicado no coincide con lo que hay puesto. Último: $quiero. Ahora: $(if ($puesto) { $puesto } else { 'sin aplicar' })"
        if ($estado.Reposo) { Show-Reposo (T 'Algo cambió tus ajustes fuera del programa. Pulsa Aplicar para volver a ponerlos.') }
    }
}

function Show-Equipo {
    $Equipo = $estado.Equipo
    $g = $Equipo.Gpu
    $nombre = if ($g) { $g.Nombre } else { T 'No reconocida' }
    if ($g -and -not $g.Integrada) { $nombre += " ($([math]::Round($g.VramGB)) GB)" }
    $ui.Cpu.Text = $Equipo.Cpu
    $ui.Gpu.Text = $nombre
    $ui.Ram.Text = "$($Equipo.RamGB) GB"
    $ui.Pant.Text = T '{0} x {1} a {2} Hz' $Equipo.Ancho $Equipo.Alto $Equipo.Hz
    $ui.Nivel.Text = T ('Tu PC: nivel básico', 'Tu PC: nivel medio', 'Tu PC: nivel alto')[$estado.Rec.Nivel - 1]
    1..3 | ForEach-Object { $ui["N$_"].Background = if ($_ -le $estado.Rec.Nivel) { '#FFA62B' } else { '#2E3545' } }

    $avisos = @()
    if (-not $g) { $avisos += T 'No reconozco una gráfica NVIDIA, AMD o Intel, así que no puedo configurar el juego.' }
    elseif ($g.Marca -eq 'AMD') { $avisos += T 'Con AMD, el límite de FPS se pone a mano. Al aplicar te doy los pasos.' }
    if ($Equipo.SinCargar) { $avisos += T 'Estás usando la batería. Conecta el cargador para jugar más fluido.' }
    $ui.Aviso.Text = $avisos -join "`n`n"
    $ui.Aviso.Visibility = if ($avisos) { 'Visible' } else { 'Collapsed' }
}

function Set-Equipo($Equipo) {
    $estado.Equipo = $Equipo
    $estado.Rec = Get-Recomendacion $Equipo
    Show-Equipo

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
    T "Último paso, solo para AMD:`n1. Abre AMD Software y entra en Juegos.`n2. Si no aparece Matrix DMO, añádelo y elige {0}.`n3. Entra en el juego y activa Radeon Chill.`n4. Pon FPS mínimos y máximos en {1}." $ExeJuego $Fps
}

$ui.Menos.Add_Click({ Set-Fps ($estado.Fps - 5) })
$ui.Mas.Add_Click({ Set-Fps ($estado.Fps + 5) })
$ui.Res.Add_SelectionChanged({ if (-not $estado.Ocupado) { Update-Perfil } })
$ui.Ahorro.Add_Checked({ Set-Perfil 'Ahorro' })
$ui.Equilibrado.Add_Checked({ Set-Perfil 'Equilibrado' })
$ui.Calidad.Add_Checked({ Set-Perfil 'Calidad' })
$ui.Ventana.Add_Checked({ Update-Botones })
$ui.Completa.Add_Checked({ Update-Botones })
$ui.Volver.Add_Click({ Show-Reposo })
$ui.ModoJuego.Add_Click({ Update-NotaModoJuego })
foreach ($n in 'ModoJuego', 'Nitidez', 'Energia', 'VSync') { $ui[$n].Add_Checked({ Update-Botones }); $ui[$n].Add_Unchecked({ Update-Botones }) }
$ui.Novedades.Add_Click({ Start-Process "$Repo/releases/latest" })

function Show-Version([string]$Texto, [string]$Color = '#A3ADBE') {
    $ui.AvisoVersion.Text = $Texto
    $ui.AvisoVersion.Foreground = $Color
    $ui.AvisoVersion.Visibility = 'Visible'
    $ventana.Dispatcher.Invoke([Action]{ }, 'ApplicationIdle')   # se pinta antes de esperar a la red
}

function Restart-Programa {
    Unlock-Programa   # si no, la nueva creeria que ya hay una abierta
    Start-Process (Join-Path (Split-Path $PSScriptRoot) 'Optimizador.cmd')
    $ventana.Close()
}

$ui.Actualizar.Add_Click({
    # Primer clic: buscar. Si hay una version nueva, el segundo la instala.
    $ventana.Cursor = 'Wait'
    $ui.Actualizar.IsEnabled = $false
    try {
        if ($estado.Nueva) {
            Show-Version (T 'Instalando la {0}...' $estado.Nueva)
            Install-Version $estado.Nueva (Split-Path $PSScriptRoot)
            Write-Registro "Actualizado de la $Version a la $($estado.Nueva)"
            Restart-Programa
            return
        }
        Show-Version (T 'Buscando...')
        $ultima = Get-UltimaVersion
        if ($ultima -gt [version]$Version) {
            $estado.Nueva = $ultima
            $ui.Actualizar.Content = T 'Actualizar a la {0}' $ultima
            $ui.Actualizar.Style = $ventana.FindResource('Principal')
            Show-Version (T 'Hay una versión nueva. Tus ajustes del juego se conservan.') '#FFC670'
        }
        else { Show-Version (T 'Ya tienes la última versión.') }
    }
    catch {
        $motivo = if ($_.Exception.GetBaseException() -is [Net.WebException]) { T 'No pude conectar con GitHub. Revisa tu internet.' } else { T $_.Exception.Message }
        Write-Registro "[error] Al actualizar: $(Get-Original $motivo) | $(Get-Tecnico $_)"
        Show-Version $motivo '#FF8A80'
    }
    finally { $ventana.Cursor = $null; $ui.Actualizar.IsEnabled = $true }
})

function Start-Juego { Start-Process explorer.exe "`"$($estado.Launcher)`"" }   # igual que con doble clic

# El launcher tarda en aparecer: se vuelve a mirar al rato por si no llego a abrirse.
$espera = New-Object Windows.Threading.DispatcherTimer
$espera.Interval = [timespan]::FromSeconds(8)
$espera.Add_Tick({ $espera.Stop(); Update-Jugar })

function Select-Archivo([string]$Titulo, [string]$Filtro, [string]$Carpeta) {
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Title = $Titulo; $d.Filter = $Filtro
    if ($Carpeta) { $d.InitialDirectory = $Carpeta }
    if ($d.ShowDialog($ventana)) { $d.FileName }
}

$ui.Jugar.Add_Click({
    if (-not $estado.Launcher -or -not (Test-Path -LiteralPath $estado.Launcher)) { $estado.Launcher = Find-Launcher $estado.Exe }
    if (-not $estado.Launcher) {
        $r = Select-Archivo (T 'Elige el launcher de Matrix DMO') "$(T 'Programas') (*.exe)|*.exe" (Split-Path $estado.Exe)
        if (-not $r) { return }
        if ((Split-Path $r -Leaf) -eq $ExeJuego) { Show-Aviso (T 'Ese es el juego, no el launcher') (T 'Elige el programa con el que abres Matrix DMO normalmente.'); return }
        Save-Launcher $estado.Exe $r
        $estado.Launcher = $r
        Reset-Consola 'launcher' (T 'listo') $Tono.Bien 'OK'
        Show-Final (T 'Launcher guardado') -Mas (T 'Pulsa Abrir Matrix DMO cuando quieras jugar.')
        return
    }
    Write-Registro "Abrir el juego: $($estado.Launcher)"
    Start-Juego
    $ui.Jugar.IsEnabled = $false
    $ui.Jugar.Content = T 'Abriendo...'
    $espera.Stop(); $espera.Start()
    Set-Mensaje (T 'Abriendo Matrix DMO')
    Add-Linea (T '> Abriendo Matrix DMO...') $Tono.Trabajo
    Add-Linea (T 'Esta ventana se queda abierta. Puedes minimizarla.')
})

$ui.Buscar.Add_Click({
    $r = Select-Archivo (T 'Elige {0}' $ExeJuego) "Matrix DMO ($ExeJuego)|$ExeJuego" $(if ($estado.Exe) { Split-Path $estado.Exe })
    if (-not $r) { return }
    Remove-Item -LiteralPath $ArchivoLauncher -ErrorAction SilentlyContinue   # se busca otra vez el launcher
    Set-Juego $r
    Update-Botones
})

function Test-Libre([string]$Exe, [string]$Boton) {
    if (-not (Test-JuegoAbierto $Exe $estado.Launcher)) { return $true }
    $titulo, $pide, $porque, $null = Get-TextoAbierto
    Show-Aviso $titulo $pide
    Add-Linea $porque '#A3ADBE'
    Add-Linea (T 'Cuando lo cierres, pulsa «{0}» otra vez.' $Boton)
    $estado.Abierto = $estado.AvisoAbierto = $true   # se quita solo al cerrarlo
    $false
}

$ui.Aplicar.Add_Click({
    if ($estado.Trabajando) { return }
    if ($estado.Aplicado) {
        if ($estado.Equipo.Gpu.Marca -eq 'AMD') { Reset-Consola (T 'pasos de AMD') '' $Tono.Aviso '!'; Show-Final (T 'Falta un paso a mano') $Tono.Aviso (Get-PasosAmd $estado.Fps) }
        return
    }
    if (-not (Test-Libre $estado.Exe (T 'Aplicar'))) { return }
    $eleccion, $fps = (Get-Eleccion), $estado.Fps
    Set-Hecho $null
    $r = $ui.Res.SelectedItem
    $completa, $nitidez, $energia, $vsync, $modo = 'Completa', 'Nitidez', 'Energia', 'VSync', 'ModoJuego' | ForEach-Object { [bool]$ui[$_].IsChecked }
    $total = if ($estado.Equipo.Gpu.Marca -eq 'NVIDIA') { 7 } else { 6 }
    Write-Registro "Pedido: $($r.Texto), $(if ($completa) { 'pantalla completa' } else { 'ventana' }), $fps FPS; nítida $nitidez; máximo rendimiento $energia; VSync $vsync; modo de juego $modo"
    Invoke-Trabajo (T 'aplicar') (T 'Aplicando los cambios...') $total (T 'No se pudo aplicar') {
        Invoke-Motor 'Invoke-Aplicar' $estado.Equipo, $estado.Exe, $r.Ancho, $r.Alto, $completa, $fps, $nitidez, $energia, $vsync, $modo
    } {
        param($Pasos)
        if ($Pasos.Estado -notcontains 'error') {
            Set-Hecho $eleccion
            Save-Ajustes ([pscustomobject]@{ Exe = $estado.Exe; Imagen = $r.Texto; Completa = $completa; Fps = $fps; Nitidez = $nitidez; Energia = $energia; VSync = $vsync; ModoJuego = $modo })
        }
        if ($Pasos.Estado -contains 'error') { Show-Final (T 'Algo no se pudo aplicar') $Tono.Aviso (Get-ResumenFallos $Pasos (T 'Lo demás sí quedó guardado y comprobado.')) }
        elseif ($Pasos.Estado -contains 'manual') { Show-Final (T 'Falta un paso a mano') $Tono.Aviso (Get-PasosAmd $fps) }
        else { Show-Final (T 'Listo para jugar') -Mas (T 'Volví a leer los {0} cambios: todos quedaron guardados.' @($Pasos.Estado -eq 'ok').Count) -Fps $fps }
    }
})

$ui.Restaurar.Add_Click({
    if ($estado.Trabajando) { return }
    try { $b = Get-Content -LiteralPath $ArchivoBackup -Raw -Encoding UTF8 | ConvertFrom-Json }
    catch { Show-Aviso (T 'No se pudo restaurar') (T $_.Exception.Message) $Tono.Mal; return }
    if (-not (Test-Libre $b.Exe (T 'Restaurar'))) { return }
    Invoke-Trabajo (T 'restaurar') (T 'Restaurando lo que tenías...') (4 + ($null -ne $b.ModoJuego)) (T 'No se pudo restaurar') { Set-Hecho $null; Invoke-Motor 'Invoke-Restaurar' } {
        param($Pasos)
        Update-Extras (Invoke-Motor 'Get-Extras' $estado.Equipo.Gpu.Marca, $estado.Exe)
        if ($Pasos.Estado -contains 'error') { Show-Final (T 'Algo no se pudo restaurar') $Tono.Aviso (Get-ResumenFallos $Pasos (T 'Pulsa Restaurar para intentarlo otra vez.')) }
        else { Show-Final (T 'Restaurado') -Mas (T 'Todo está como antes de usar el optimizador.') }
    }
})

$ui.Fabrica.Add_Click({
    if ($estado.Trabajando) { return }
    Show-Pregunta (T 'dejar de fábrica') (T '¿Dejar el juego como recién instalado?') @(
        T 'Imagen: 1024 x 768 en pantalla completa'
        T 'Gráfica: la que elija Windows'
        T 'Sin límite de FPS y sin opciones extra'
        T 'No borra tu cuenta ni las opciones de dentro del juego.'
        T 'Si te arrepientes, pulsa Restaurar: vuelve a lo que tenías antes de usar el optimizador.'
    ) -Confirmar (T 'Sí, dejar de fábrica') -AlConfirmar { Invoke-ClicFabrica }
})

$ui.Confirmar.Add_Click({ if ($estado.AlConfirmar -and -not $estado.Trabajando) { & $estado.AlConfirmar } })

function Invoke-ClicFabrica {
    if (-not (Test-Libre $estado.Exe (T 'Dejar de fábrica'))) { return }
    Invoke-Trabajo (T 'dejar de fábrica') (T 'Dejando el juego de fábrica...') 4 (T 'No se pudo dejar de fábrica') { Set-Hecho $null; Invoke-Motor 'Invoke-Fabrica' $estado.Equipo, $estado.Exe } {
        param($Pasos)
        Update-Extras (Invoke-Motor 'Get-Extras' $estado.Equipo.Gpu.Marca, $estado.Exe)
        if ($Pasos.Estado -contains 'error') { Show-Final (T 'Algo no se pudo cambiar') $Tono.Aviso (Get-ResumenFallos $Pasos (T 'Lo demás sí quedó de fábrica.')) }
        else { Show-Final (T 'El juego está de fábrica') }
    }
}

function Open-Registro { Start-Process explorer.exe "/select,`"$(Get-ArchivoRegistro)`"" }

$ui.Registro.Add_Click({
    if ($estado.Trabajando) { return }
    if (-not (Test-Path -LiteralPath (Get-ArchivoRegistro))) { Show-Aviso (T 'Todavía no hay registro') (T 'Aparecerá cuando apliques algún cambio.'); return }
    Open-Registro
    Reset-Consola (T 'registro') (T 'listo') $Tono.Trabajo 'LOG'
    Set-Mensaje (T 'Registro abierto')
    Add-Linea (T '> Abrí la carpeta del registro') $Tono.Trabajo
    Add-Linea (T 'Si algo falla, envía «registro.txt» a quien te ayude: dice qué cambió, qué falló y por qué.')
    Add-Linea (T 'Lleva los datos de tu PC, como la gráfica. No lleva tu cuenta ni tu contraseña del juego.') '#A3ADBE'
    Show-Botones
})

$ui.Limpiar.Add_Click({
    if ($estado.Trabajando) { return }
    Update-Basura
    $b = Get-Basura $estado.Exe
    if (-not $b -or -not $b.Total) { return }
    Show-Pregunta (T 'limpiar archivos basura') (T '¿Limpiar los archivos basura?') @(
        T 'Se borrarán {0} archivos de «crashs»: {1}.' $b.Total (Format-Peso $b.Bytes)
        T 'Son informes que el juego guarda cuando falla. No hacen falta para jugar y no se borra nada más.'
        T 'Si el equipo del juego te pidió alguno, envíaselo antes.'
    ) (T 'Esto no se puede deshacer, tampoco con Restaurar.') (T 'Sí, limpiar') { Invoke-ClicLimpiar }
})

function Invoke-ClicLimpiar {
    if (-not (Test-Libre $estado.Exe (T 'Limpiar archivos basura'))) { return }
    Invoke-Trabajo (T 'limpiar archivos basura') (T 'Limpiando la carpeta crashs...') 2 (T 'No se pudo limpiar') { Invoke-Motor 'Invoke-Limpiar' $estado.Exe } {
        param($Pasos)
        if ($Pasos.Estado -contains 'error') { Show-Final (T 'Quedaron archivos sin borrar') $Tono.Aviso (T 'Reinicia el PC e inténtalo otra vez.') }
        else { Show-Final (T 'Carpeta limpia') -Mas (T 'El juego creará informes nuevos si vuelve a fallar.') }
    }
    Update-Basura
}

function Update-Barra {
    $max = $ventana.WindowState -eq 'Maximized'
    $ui.TrazoMax.Data = [Windows.Media.Geometry]::Parse($(if ($max) { 'M1,4 H8 V11 H1 Z M4,1 H11 V8' } else { 'M1,4.5 V1 H4.5 M7.5,1 H11 V4.5 M11,7.5 V11 H7.5 M4.5,11 H1 V7.5' }))
    $ui.Maximizar.ToolTip = if ($max) { T 'Restaurar tamaño' } else { T 'Maximizar' }
    [Windows.Automation.AutomationProperties]::SetName($ui.Maximizar, $ui.Maximizar.ToolTip)
    # Al maximizar, Windows deja los bordes fuera de la pantalla: se compensan para no cortar nada.
    $ui.Raiz.Margin = if ($max) {
        $s = [MatrixDmo.Titulo]::Sobrante((New-Object Windows.Interop.WindowInteropHelper $ventana).Handle)
        $e = [Windows.PresentationSource]::FromVisual($ventana).CompositionTarget.TransformFromDevice.M11
        New-Object Windows.Thickness ($s[0] * $e), ($s[1] * $e), ($s[2] * $e), ($s[3] * $e)
    } else { New-Object Windows.Thickness 0 }
}
$ui.Minimizar.Add_Click({ $ventana.WindowState = 'Minimized' })
$ui.Maximizar.Add_Click({ $ventana.WindowState = if ($ventana.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' } })
$ui.CerrarVentana.Add_Click({ $ventana.Close() })

# La ventana se queda abierta mientras se juega: al volver a ella, el peso puede haber cambiado.
$ventana.Add_Activated({ Update-Basura; Update-Efectos; Update-Abierto })
# Sin la ventana delante no hay animaciones: no gastan grafica mientras se juega.
$ventana.Add_Deactivated({ Update-Efectos })
$ventana.Add_StateChanged({ Update-Efectos; Update-Barra })
$vigia = New-Object Windows.Threading.DispatcherTimer
$vigia.Interval = [timespan]::FromSeconds(3)
$vigia.Add_Tick({ if ($ventana.WindowState -ne 'Minimized') { Update-Abierto } })
$ventana.Add_SizeChanged({ Update-Cuerpo })
$ventana.Add_PreviewKeyDown({ if ($estado.Trabajando -or (-not $ui.Contenido.IsHitTestVisible -and $ui.Bienvenida.Visibility -ne 'Visible' -and -not $ui.MenuIdioma.IsOpen)) { $_.Handled = $true } })
$ventana.Add_Closing({ if ($estado.Trabajando) { $_.Cancel = $true; $estado.Cerrar = $true } })   # termina los pasos y luego cierra

# ---------- Idioma ----------

function Update-Idioma {
    # Vuelve a escribir todos los textos. No toca lo elegido ni relee nada del controlador.
    foreach ($f in $Fijos) { $f[0].SetValue($f[1], [string](T $f[2])) }
    $ventana.Title = "$(T 'Optimizador de Matrix DMO') $Version"
    $ui.Version.Text = T 'Versión {0}' $Version
    if ($estado.Equipo) { Show-Equipo; Update-NotaNitidez; Update-Perfil }
    Update-NotaModoJuego
    Show-Ruta
    Update-Basura
    Update-Barra
    if ($estado.Nueva) {
        $ui.Actualizar.Content = T 'Actualizar a la {0}' $estado.Nueva
        Show-Version (T 'Hay una versión nueva. Tus ajustes del juego se conservan.') '#FFC670'
    }
    else { $ui.AvisoVersion.Visibility = 'Collapsed' }
    foreach ($b in $BotonesIdioma) {
        $si = $b.Uid -eq $Lengua.Codigo
        $b.BorderBrush = if ($si) { '#FFA62B' } else { '#28404B' }
        $b.Background = if ($si) { '#3B2C14' } else { '#101820' }
    }
    Update-Botones
    Show-Reposo   # el resultado anterior seguiria en el otro idioma
}

function Set-Idioma([string]$Codigo) {
    if ($estado.Trabajando) { return }
    $ui.MenuIdioma.IsOpen = $false
    $ui.Bienvenida.Visibility = 'Collapsed'
    Save-Idioma $Codigo
    if ($Codigo -eq $Lengua.Codigo) { return }
    $Lengua.Codigo = $Codigo
    Write-Registro "Idioma cambiado a $Codigo"
    Update-Idioma
}

$BotonesIdioma = foreach ($lista in $ui.ListaBienvenida, $ui.ListaMenu) {
    foreach ($c in $Idiomas.Keys) {
        $b = New-Object Windows.Controls.Button
        $b.Style = $ventana.FindResource('Boton')
        $b.Uid = $c; $b.HorizontalContentAlignment = 'Left'; $b.Padding = '12,9'; $b.Margin = '0,0,0,6'
        $sigla = New-Object Windows.Controls.TextBlock
        $sigla.Text = $Idiomas[$c].Sigla; $sigla.FontFamily = 'Consolas'; $sigla.Foreground = '#6FE3F5'; $sigla.Width = 34; $sigla.VerticalAlignment = 'Center'
        $nombre = New-Object Windows.Controls.TextBlock
        $nombre.Text = $Idiomas[$c].Nombre
        $p = New-Object Windows.Controls.StackPanel
        $p.Orientation = 'Horizontal'; [void]$p.Children.Add($sigla); [void]$p.Children.Add($nombre)
        $b.Content = $p
        [Windows.Automation.AutomationProperties]::SetName($b, $Idiomas[$c].Nombre)
        $b.Add_Click({ Set-Idioma $this.Uid })
        [void]$lista.Children.Add($b)
        $b
    }
}

# El menu se cierra solo al pulsar fuera; si se pulso en la tuerca, el mismo clic no debe volver a abrirlo.
# Closed llega tarde, cuando acaba de desvanecerse: por eso se mira IsOpen.
$menuCerrado = [Diagnostics.Stopwatch]::StartNew()
[ComponentModel.DependencyPropertyDescriptor]::FromProperty([Windows.Controls.Primitives.Popup]::IsOpenProperty, [Windows.Controls.Primitives.Popup]).AddValueChanged($ui.MenuIdioma, { $menuCerrado.Restart() })
$ui.Idioma.Add_PreviewMouseLeftButtonDown({ $estado.TuercaAbre = -not $ui.MenuIdioma.IsOpen -and $menuCerrado.ElapsedMilliseconds -gt 100 })
$ui.MenuIdioma.Add_Opened({ [void]($BotonesIdioma | Where-Object { $_.Uid -eq $Lengua.Codigo } | Select-Object -Last 1).Focus() })
$ui.ListaMenu.Add_KeyDown({ if ($_.Key -eq 'Escape') { $ui.MenuIdioma.IsOpen = $false; $_.Handled = $true } })
$ui.Idioma.Add_Click({
    if ($ui.Bienvenida.Visibility -ne 'Visible') { $ui.MenuIdioma.IsOpen = $estado.TuercaAbre }
    $estado.TuercaAbre = $true   # con el teclado no hay pulsacion de raton
})
$ui.Idioma.Add_MouseEnter({ if ($estado.Animar) { $ui.GiroTuerca.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, (New-Animacion 0 90 0.35)) } })

function Show-Bienvenida {
    $ui.Bienvenida.Visibility = 'Visible'
    [void]($BotonesIdioma | Where-Object { $_.Uid -eq $Lengua.Codigo } | Select-Object -First 1).Focus()
}

$guardado = if (-not $SoloCrear) { Read-Idioma }
$Lengua.Codigo = if ($guardado) { $guardado } elseif ($SoloCrear) { 'es' } else { Get-IdiomaWindows }
Update-Idioma
if ($SoloCrear) { return }

$ventana.Add_ContentRendered({
    if (-not $guardado) { Show-Bienvenida }
    # Detectar el PC tarda mas de un segundo: tambien va en el otro hilo. Mientras tanto no se puede pulsar nada.
    $ui.Contenido.IsHitTestVisible = $false
    $estado.Detectando = $true
    try {
        Set-Equipo (Invoke-Motor 'Get-Equipo')
        $exe = Invoke-Motor 'Find-Juego'
        $leido = $aplicado = $null
        if ($exe) { try { $leido = Invoke-Motor 'Get-Extras' $estado.Equipo.Gpu.Marca, $exe; $aplicado = Invoke-Motor 'Get-Aplicado' $estado.Equipo, $exe } catch { $leido = $null } }
        $estado.Detectando = $false
        Set-Juego $exe $leido $aplicado
    }
    catch { Write-Registro "[error] $(Get-Tecnico $_)"; Show-Aviso (T 'No pude leer los datos del equipo') (T $_.Exception.Message) $Tono.Mal }
    finally { $estado.Detectando = $false; $ui.Contenido.IsHitTestVisible = $true }
    Update-Botones
    if ($estado.Equipo) { Write-Inicio $estado.Equipo $estado.Exe $estado.Launcher }
    $vigia.Start()
})
[void]$ventana.ShowDialog()
