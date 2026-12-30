# Optimizador de Matrix DMO

**Versión 0.6.3** (en pruebas)

Detecta tu PC y configura **Matrix DMO** para que vaya fluido sin gastar de más. Funciona en Windows 10 y 11 con gráficas NVIDIA, AMD e Intel.

Español · Português (Brasil) · English (US) · Bahasa Indonesia

## Cómo usarlo

1. **[Descarga el optimizador](https://github.com/LakituDev/optimizador-matrix-dmo/releases/latest/download/Optimizador-Matrix-DMO.zip)** y extrae el ZIP completo.
2. Cierra el juego y su launcher. Si se te olvida, la consola te lo pide.
3. Abre `Optimizador.cmd`. Si Windows muestra un aviso, pulsa **Más información → Ejecutar de todas formas**. Aparece porque el archivo viene de internet y no está firmado.
4. La primera vez, elige tu idioma. Para cambiarlo después, pulsa la tuerca de arriba a la derecha.
5. Elige **Ventana** o **Pantalla completa**.
6. Elige un perfil: **Ahorro**, **Equilibrado** o **Calidad**. Si quieres, cambia la resolución o los FPS a tu gusto.
7. Pulsa **Aplicar**. Cuando todo está puesto, el botón pasa a **Cambios aplicados** y solo queda abrir el juego; si cambias algún ajuste, podrás aplicar otra vez. La próxima vez que abras el programa verás lo último que aplicaste; si algo lo cambió por fuera, te avisa. La consola de abajo vuelve a leer cada cambio para confirmar que quedó guardado. Si algo falla o no se aplica en tu PC, te dice por qué. Al terminar, pulsa **Abrir Matrix DMO**: el optimizador se queda abierto.

Para tener la última versión, pulsa **Buscar actualizaciones** dentro del programa. Si hay una nueva, el mismo botón la instala.

¿No te gusta cómo queda? Cambia los FPS y aplica otra vez, o elige una de estas dos opciones:

- **Restaurar** vuelve a lo que tenías antes de usar el optimizador.
- **Dejar de fábrica** pone el juego como recién instalado: 1024 x 768 en pantalla completa, sin límite de FPS y sin opciones extra. No borra tu cuenta ni las opciones de dentro del juego. **Restaurar** también lo deshace.

Para cualquiera de las dos, cierra antes el juego y su launcher.

## Limpiar archivos basura

Cuando el juego falla o se queda colgado, guarda un informe en su carpeta `crashs`. Con el tiempo puede ocupar muchos GB. El programa te dice cuánto pesa y, si pulsas **Limpiar archivos basura** y confirmas, borra los informes (`.dmp`, `.log` y `.txt`) de esa carpeta. No hacen falta para jugar.

Es lo único que **Restaurar** no puede deshacer. Si el equipo del juego te pidió un informe, envíaselo antes de limpiar.

## Qué recomienda

Manda el componente más flojo entre procesador, memoria y gráfica.

| Nivel de tu PC | Ahorro | Equilibrado (recomendado) | Calidad |
|---|---|---|---|
| Básico | 30 FPS, hasta 800 píxeles de alto | 45 FPS, hasta 900 | 60 FPS, hasta 1080 |
| Medio | 45 FPS, hasta 1080 | 60 FPS, hasta 1440 | 80 FPS, la nativa de tu pantalla |
| Alto | 60 FPS, hasta 1440 | 80 FPS, la nativa | 120 FPS, la nativa |

Los perfiles nunca superan los Hz de tu pantalla, y Ahorro siempre queda por debajo de Equilibrado. Si dos salen iguales en tu PC, solo se muestra uno.

## Opciones extra

Cada una aparece solo si sirve en tu PC.

| Opción | Cuándo usarla |
|---|---|
| Modo de juego de Windows | Conviene tenerlo activado. Da prioridad al juego frente a otros programas. Vale para todos tus juegos, no solo para Matrix DMO. |
| Imagen más nítida | Si Windows amplía la pantalla (125 %, 150 %...). Evita que estire la ventana del juego, que así puede verse más nítida. |
| Máximo rendimiento de la gráfica (NVIDIA) | Solo si notas tirones. Gasta y calienta más. |
| VSync (NVIDIA) | Solo en pantalla completa, si ves la imagen cortada al moverte. |

## Qué funciona en cada gráfica

| | NVIDIA | Intel | AMD |
|---|---|---|---|
| Resolución y modo de pantalla | Automático | Automático | Automático |
| Usar la gráfica más potente | Automático | Automático | Automático |
| Límite de FPS solo para el juego | Automático | Automático* | A mano, con pasos en pantalla |

\* Algunas gráficas Intel antiguas no lo permiten. En ese caso, el programa te avisa.

En AMD es a mano porque su herramienta para programas solo permite un límite para todos los juegos a la vez.

## Qué cambia en tu PC

- `UserData\VideoSettings.ini` del juego: ancho, alto y pantalla completa. Es el archivo donde el launcher guarda esas mismas opciones.
- La preferencia de gráfica de Windows para `Jogadores.exe`.
- El límite de FPS de `Jogadores.exe` en el controlador de NVIDIA o Intel.
- Si marcas opciones extra: el escalado de Windows (la misma opción de Propiedades → Compatibilidad) y los ajustes de energía y VSync de NVIDIA, solo para `Jogadores.exe`.
- El Modo de juego de Windows, si cambias su interruptor. Es el único ajuste que afecta a todo el PC.

Antes del primer cambio guarda una copia en tu PC. **Restaurar** la usa para dejarlo todo como estaba, salvo los archivos basura que hayas limpiado.

En `%LOCALAPPDATA%\MatrixDMO-Optimizador` está todo lo que guarda el programa: el registro, la copia, tus últimos ajustes y tu idioma. En la carpeta del juego no deja nada suyo. **No borres esa carpeta**: sin ella, **Restaurar** no sabe a qué volver. Puedes mover el optimizador o descargarlo otra vez sin perder nada. Si vienes de la 0.6.1 o la 0.6.2, al abrirlo trae solo lo que había en `logs`.

No modifica el ejecutable, no lee la memoria del juego, solo se conecta a internet cuando pulsas **Buscar actualizaciones** (a este repositorio de GitHub) y no queda funcionando después de cerrarlo. Aun así, las reglas las pone cada servidor: si tienes dudas, pregunta a un GM.

## Si algo falla

Pulsa **Ver registro** y envía `registro.txt` a quien te ayude. Ahí queda anotado cada cambio, si se comprobó, qué falló y por qué, junto con los datos de tu PC (Windows, procesador, gráfica y su controlador, pantalla y carpeta del juego). No lleva tu cuenta ni tu contraseña del juego, y el nombre de usuario de Windows se oculta. El archivo está en `%LOCALAPPDATA%\MatrixDMO-Optimizador` y no se envía solo a ningún sitio. Siempre se escribe en español, aunque uses el programa en otro idioma.

- **No encuentra el juego:** pulsa **Cambiar carpeta** y elige `Jogadores.exe`.
- **El botón dice «Buscar launcher»:** no lo encontró solo. Púlsalo y elige el programa con el que abres el juego. Se acuerda para la próxima vez.
- **Tu antivirus avisa de que protegió un archivo:** algunos, como Avast, vigilan el Escritorio y Documentos. Mueve la carpeta del optimizador a otro sitio, como `C:\Juegos`, y ábrelo desde ahí.
- **Pide permisos de administrador:** clic derecho en `Optimizador.cmd` → **Ejecutar como administrador**.
- **Sigue con tirones:** baja 10 o 15 FPS. Dentro del juego, reduce primero los efectos de otros jugadores y luego las sombras.

Proyecto de fans, sin relación con los creadores del juego.

## Colaboradores

- **Widay**
- **Claude** (IA de Anthropic)
