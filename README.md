<div align="center">

<img src="docs/portada.png" alt="Optimizador de Matrix DMO: más fluido, sin gastar de más" width="100%">

<br><br>

[![Versión](https://img.shields.io/github/v/release/LakituDev/optimizador-matrix-dmo?style=for-the-badge&label=versi%C3%B3n&labelColor=14171F&color=FFA62B)](https://github.com/LakituDev/optimizador-matrix-dmo/releases/latest)
[![Descargas](https://img.shields.io/github/downloads/LakituDev/optimizador-matrix-dmo/total?style=for-the-badge&label=descargas&labelColor=14171F&color=6FE3F5)](https://github.com/LakituDev/optimizador-matrix-dmo/releases)
![Windows 10 y 11](https://img.shields.io/badge/windows-10%20%7C%2011-6FE3F5?style=for-the-badge&labelColor=14171F)
![NVIDIA, AMD e Intel](https://img.shields.io/badge/gr%C3%A1ficas-NVIDIA%20%7C%20AMD%20%7C%20Intel-7BD88F?style=for-the-badge&labelColor=14171F)

**Detecta tu PC y configura Matrix DMO para que vaya fluido sin gastar de más.**

🌐 Español · Português · English · Bahasa Indonesia

### [⬇️ Descargar el optimizador](https://github.com/LakituDev/optimizador-matrix-dmo/releases/latest/download/Optimizador-Matrix-DMO.zip)

[Cómo usarlo](#cómo-usarlo) · [Perfiles](#perfiles) · [Opciones extra](#opciones-extra) · [Compatibilidad](#compatibilidad) · [Ayuda](#si-algo-falla)

<br>

<img src="docs/programa.png" alt="Ventana del optimizador con los cambios aplicados" width="720">

</div>

## Qué hace

| Función | Para qué te sirve |
|:---|:---|
| 🖥️ **Se adapta a tu PC** | Mira tu procesador, memoria, gráfica y pantalla, y te recomienda resolución y FPS. |
| ✅ **Comprueba cada cambio** | Lo vuelve a leer después de aplicarlo. Si algo no quedó guardado, te dice por qué. |
| 💾 **Recuerda tus ajustes** | Al abrirlo ves lo último que aplicaste. Si algo lo cambió por fuera, te avisa. |
| ↩️ **Se puede deshacer** | **Restaurar** vuelve a lo que tenías antes de usarlo. |
| 🧹 **Limpia archivos basura** | Borra los informes que el juego acumula cuando falla. Pueden ocupar muchos GB. |
| 🔄 **Se actualiza con un botón** | Pulsa **Buscar actualizaciones** y el mismo botón instala la versión nueva. |

## Cómo usarlo

1. **[Descarga el ZIP](https://github.com/LakituDev/optimizador-matrix-dmo/releases/latest/download/Optimizador-Matrix-DMO.zip)** y extráelo completo.
2. **Cierra el juego y su launcher.**
3. **Abre `Optimizador.cmd`** y elige tu idioma.
4. **Elige** ventana o pantalla completa, y un perfil. Si quieres, ajusta la resolución y los FPS.
5. **Pulsa Aplicar** y después **Abrir Matrix DMO**. ¡A jugar!

> [!NOTE]
> Si Windows muestra un aviso al abrirlo, pulsa **Más información → Ejecutar de todas formas**. Aparece porque el archivo viene de internet y no está firmado.

> [!TIP]
> Guarda la carpeta en un sitio como `C:\Juegos`. Algunos antivirus, como Avast, vigilan el Escritorio y Documentos.

### ¿No te gusta cómo queda?

Cambia los FPS y aplica otra vez, o usa uno de estos botones con el juego y el launcher cerrados:

| Botón | Qué hace |
|---|---|
| **Restaurar** | Vuelve a lo que tenías antes de usar el optimizador. |
| **Dejar de fábrica** | Deja el juego como recién instalado: 1024 x 768 en pantalla completa, sin límite de FPS y sin opciones extra. No borra tu cuenta ni las opciones de dentro del juego. **Restaurar** también lo deshace. |

## Perfiles

Tu nivel lo marca el componente más flojo entre procesador, memoria y gráfica.

| Nivel de tu PC | 🍃 Ahorro | ⭐ Equilibrado | 🚀 Calidad |
|:---|:---:|:---:|:---:|
| **Básico** | **30 FPS**<br>hasta 800 de alto | **45 FPS**<br>hasta 900 de alto | **60 FPS**<br>hasta 1080 de alto |
| **Medio** | **45 FPS**<br>hasta 1080 de alto | **60 FPS**<br>hasta 1440 de alto | **80 FPS**<br>nativa |
| **Alto** | **60 FPS**<br>hasta 1440 de alto | **80 FPS**<br>nativa | **120 FPS**<br>nativa |

Equilibrado es el recomendado. Ningún perfil supera los Hz de tu pantalla, y Ahorro siempre queda por debajo de Equilibrado. Si dos salen iguales en tu PC, solo se muestra uno.

## Opciones extra

Cada una aparece solo si sirve en tu PC.

| Opción | Cuándo usarla |
|---|---|
| 🎮 **Modo de juego de Windows** | Conviene tenerlo activado. Da prioridad al juego frente a otros programas. Vale para todos tus juegos. |
| 🔍 **Imagen más nítida** | Si Windows amplía tu pantalla (125 %, 150 %...). Evita que estire la ventana del juego. |
| ⚡ **Máximo rendimiento** (NVIDIA) | Solo si notas tirones. Gasta y calienta más. |
| 📺 **VSync** (NVIDIA) | Solo en pantalla completa, si ves la imagen cortada al moverte. |

## Compatibilidad

| | NVIDIA | Intel | AMD |
|:---|:---:|:---:|:---:|
| Resolución y modo de pantalla | ✅ | ✅ | ✅ |
| Usar la gráfica más potente | ✅ | ✅ | ✅ |
| Límite de FPS solo para el juego | ✅ | ✅ \* | ✋ A mano |

\* Algunas gráficas Intel antiguas no lo permiten. En ese caso, el programa te avisa.

En AMD el límite se pone a mano, con los pasos en pantalla: su herramienta para programas solo permite un límite para todos los juegos a la vez.

## Si algo falla

<details>
<summary><b>No encuentra el juego</b></summary>
<br>

Pulsa **Cambiar carpeta** y elige `Jogadores.exe`.
</details>

<details>
<summary><b>El botón dice «Buscar launcher»</b></summary>
<br>

No lo encontró solo. Púlsalo y elige el programa con el que abres el juego. Se acuerda para la próxima vez.
</details>

<details>
<summary><b>Mi antivirus avisa de que protegió un archivo</b></summary>
<br>

Algunos, como Avast, vigilan el Escritorio y Documentos. Mueve la carpeta del optimizador a otro sitio, como `C:\Juegos`, y ábrelo desde ahí.
</details>

<details>
<summary><b>Pide permisos de administrador</b></summary>
<br>

Haz clic derecho en `Optimizador.cmd` y elige **Ejecutar como administrador**.
</details>

<details>
<summary><b>El juego sigue con tirones</b></summary>
<br>

Baja 10 o 15 FPS. Dentro del juego, reduce primero los efectos de otros jugadores y luego las sombras.
</details>

<details>
<summary><b>Es otra cosa</b></summary>
<br>

Pulsa **Ver registro** y envía `registro.txt` a quien te ayude. Dice qué cambió, qué falló y por qué, junto con los datos de tu PC: Windows, procesador, gráfica y su controlador, pantalla y carpeta del juego.

No lleva tu cuenta ni tu contraseña del juego, y el nombre de usuario de Windows se oculta. No se envía solo a ningún sitio. Siempre se escribe en español.
</details>

## Qué toca en tu PC

<details>
<summary><b>Qué cambia</b></summary>
<br>

- **Imagen:** ancho, alto y pantalla completa en `UserData\VideoSettings.ini`, el archivo donde el launcher guarda esas mismas opciones.
- **Gráfica:** la preferencia de Windows para `Jogadores.exe`.
- **Límite de FPS:** el de `Jogadores.exe` en el controlador de NVIDIA o Intel.
- **Opciones extra, si las marcas:** el escalado de Windows (el de Propiedades → Compatibilidad) y los ajustes de energía y VSync de NVIDIA, solo para `Jogadores.exe`.
- **Modo de juego de Windows**, si cambias su interruptor. Es el único ajuste que afecta a todo el PC.
</details>

<details>
<summary><b>Qué guarda y dónde</b></summary>
<br>

En `%LOCALAPPDATA%\MatrixDMO-Optimizador` están el registro, la copia de lo que tenías, tus últimos ajustes y tu idioma. En la carpeta del juego no deja nada suyo.

**No borres esa carpeta**: sin ella, **Restaurar** no sabe a qué volver. Puedes mover el optimizador o descargarlo otra vez sin perder nada. Si vienes de la 0.6.1 o la 0.6.2, al abrirlo trae solo lo que había en `logs`.
</details>

<details>
<summary><b>Qué borra «Limpiar archivos basura»</b></summary>
<br>

Los informes `.dmp`, `.log` y `.txt` de la carpeta `crashs` del juego, después de que lo confirmes. No hacen falta para jugar.

Es lo único que **Restaurar** no puede deshacer. Si el equipo del juego te pidió un informe, envíaselo antes de limpiar.
</details>

> [!IMPORTANT]
> No modifica el ejecutable, no lee la memoria del juego y no queda funcionando después de cerrarlo. Solo se conecta a internet cuando pulsas **Buscar actualizaciones**. Aun así, las reglas las pone cada servidor: si tienes dudas, pregunta a un GM.

---

<div align="center">

**Colaboradores**

Widay · Claude (IA de Anthropic)

<sub>Proyecto de fans, en pruebas y sin relación con los creadores del juego.</sub>

</div>
