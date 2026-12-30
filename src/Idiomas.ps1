# Idiomas. El programa esta escrito en español: cada texto español es la clave de sus traducciones.
# Si falta una traduccion, sale en español. {0}, {1}... son los datos que cambian.
$Idiomas = [ordered]@{
    es = @{ Nombre = 'Español';            Sigla = 'ES'; Cultura = 'es-ES' }
    pt = @{ Nombre = 'Português (Brasil)'; Sigla = 'BR'; Cultura = 'pt-BR' }
    en = @{ Nombre = 'English (US)';       Sigla = 'US'; Cultura = 'en-US' }
    id = @{ Nombre = 'Bahasa Indonesia';   Sigla = 'ID'; Cultura = 'id-ID' }
}

# Un solo objeto para los dos hilos: al cambiar de idioma, cambia en ambos.
# Originales recuerda de que texto español salio cada traduccion, para que el registro quede siempre en español.
$Lengua = [hashtable]::Synchronized(@{ Codigo = 'es'; Originales = [hashtable]::Synchronized((New-Object Collections.Hashtable ([StringComparer]::Ordinal))) })

function T([string]$Es) {
    # T 'Hola {0}' $nombre
    $x = $null
    $t = if ($Lengua.Codigo -ne 'es' -and $Textos.TryGetValue($Es, [ref]$x)) { $x[$Lengua.Codigo] } else { $Es }
    if ($args.Count) {
        $datos = @($args | ForEach-Object { "$_" })
        $t = $t -f $datos
        $Es = $Es -f @($datos | ForEach-Object { Get-Original $_ })
    }
    if ($t -cne $Es) { $Lengua.Originales[$t] = $Es }
    $t
}

function Get-Original([string]$Texto) {
    $o = $Lengua.Originales[$Texto]
    if ($o) { $o } else { $Texto }
}

function Get-ArchivoIdioma { Join-Path $CarpetaDatos 'idioma.txt' }

function Read-Idioma {
    # El que se eligio la ultima vez. Nada si nunca se ha elegido.
    try { $c = [IO.File]::ReadAllText((Get-ArchivoIdioma)).Trim() } catch { return }
    if ($Idiomas.Contains($c)) { $c }
}

function Save-Idioma([string]$Codigo) {
    try {
        New-Item $CarpetaDatos -ItemType Directory -Force | Out-Null
        [IO.File]::WriteAllText((Get-ArchivoIdioma), $Codigo)
    } catch { Write-Registro "[error] No pude guardar el idioma: $(Get-Tecnico $_)" }   # se volvera a preguntar
}

function Get-IdiomaWindows([string]$De = [Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName) {
    # El de Windows, como sugerencia. Si no lo tenemos, ingles.
    if ($Idiomas.Contains($De)) { $De } else { 'en' }
}

# De cuatro en cuatro: español, portugues de Brasil, ingles de EE. UU., indonesio.
$Textos = New-Object 'Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
$lista = @(
    # ---------- Ventana ----------
    'Optimizador de Matrix DMO'
    'Otimizador do Matrix DMO'
    'Matrix DMO Optimizer'
    'Pengoptimal Matrix DMO'

    'Optimizador de'
    'Otimizador do'
    'Optimizer for'
    'Pengoptimal'

    'Versión {0}'
    'Versão {0}'
    'Version {0}'
    'Versi {0}'

    'El optimizador ya está abierto.'
    'O otimizador já está aberto.'
    'The optimizer is already open.'
    'Pengoptimal sudah terbuka.'

    'Idioma'
    'Idioma'
    'Language'
    'Bahasa'

    'Elige tu idioma'
    'Escolha o seu idioma'
    'Choose your language'
    'Pilih bahasamu'

    'Puedes cambiarlo cuando quieras con la tuerca de arriba.'
    'Você pode mudar quando quiser na engrenagem lá em cima.'
    'You can change it anytime with the gear at the top.'
    'Kamu bisa menggantinya kapan saja lewat ikon roda gigi di atas.'

    'Minimizar'
    'Minimizar'
    'Minimize'
    'Minimalkan'

    'Maximizar'
    'Maximizar'
    'Maximize'
    'Maksimalkan'

    'Restaurar tamaño'
    'Restaurar tamanho'
    'Restore size'
    'Pulihkan ukuran'

    'Cerrar'
    'Fechar'
    'Close'
    'Tutup'

    'Buscar actualizaciones'
    'Procurar atualizações'
    'Check for updates'
    'Periksa pembaruan'

    'Ver novedades en GitHub'
    'Ver novidades no GitHub'
    'See what''s new on GitHub'
    'Lihat info terbaru di GitHub'

    # ---------- El equipo ----------
    'Detectando tu PC...'
    'Detectando o seu PC...'
    'Detecting your PC...'
    'Mendeteksi PC-mu...'

    'Tu PC: nivel básico'
    'Seu PC: nível básico'
    'Your PC: basic tier'
    'PC-mu: tingkat dasar'

    'Tu PC: nivel medio'
    'Seu PC: nível médio'
    'Your PC: mid tier'
    'PC-mu: tingkat menengah'

    'Tu PC: nivel alto'
    'Seu PC: nível alto'
    'Your PC: high tier'
    'PC-mu: tingkat tinggi'

    'Procesador'
    'Processador'
    'Processor'
    'Prosesor'

    'Gráfica'
    'Placa de vídeo'
    'Graphics card'
    'Kartu grafis'

    'Memoria'
    'Memória'
    'Memory'
    'Memori'

    'Pantalla'
    'Tela'
    'Display'
    'Layar'

    '{0} x {1} a {2} Hz'
    '{0} x {1} a {2} Hz'
    '{0} x {1} at {2} Hz'
    '{0} x {1}, {2} Hz'

    'No reconocida'
    'Não reconhecida'
    'Not recognized'
    'Tidak dikenali'

    'Carpeta del juego'
    'Pasta do jogo'
    'Game folder'
    'Folder game'

    'Buscando...'
    'Procurando...'
    'Searching...'
    'Mencari...'

    'Cambiar carpeta'
    'Mudar pasta'
    'Change folder'
    'Ganti folder'

    'No lo encontré. Pulsa «Cambiar carpeta» y elige {0}.'
    'Não encontrei. Clique em "Mudar pasta" e escolha {0}.'
    'I couldn''t find it. Click "Change folder" and pick {0}.'
    'Tidak ketemu. Klik "Ganti folder" lalu pilih {0}.'

    'Archivos basura del juego'
    'Arquivos inúteis do jogo'
    'Game junk files'
    'File sampah game'

    'Nada que limpiar'
    'Nada para limpar'
    'Nothing to clean'
    'Tidak ada yang perlu dibersihkan'

    'Informes que el juego guarda en «crashs» cuando falla. No hacen falta para jugar.'
    'Relatórios que o jogo salva em "crashs" quando trava. Não são necessários para jogar.'
    'Reports the game saves in "crashs" when it crashes. You don''t need them to play.'
    'Laporan yang disimpan game di "crashs" saat error. Tidak dibutuhkan untuk bermain.'

    'Limpiar archivos basura'
    'Limpar arquivos inúteis'
    'Clean junk files'
    'Bersihkan file sampah'

    'No reconozco una gráfica NVIDIA, AMD o Intel, así que no puedo configurar el juego.'
    'Não reconheço uma placa de vídeo NVIDIA, AMD ou Intel, então não consigo configurar o jogo.'
    'I don''t see an NVIDIA, AMD or Intel graphics card, so I can''t set up the game.'
    'Tidak ada kartu grafis NVIDIA, AMD, atau Intel yang dikenali, jadi game tidak bisa diatur.'

    'Con AMD, el límite de FPS se pone a mano. Al aplicar te doy los pasos.'
    'Na AMD, o limite de FPS é definido manualmente. Ao aplicar, mostro os passos.'
    'On AMD, you set the FPS limit by hand. I''ll show you the steps when you apply.'
    'Di AMD, batas FPS diatur manual. Langkahnya muncul setelah kamu menerapkan.'

    'Estás usando la batería. Conecta el cargador para jugar más fluido.'
    'Você está usando a bateria. Conecte o carregador para jogar com mais fluidez.'
    'You''re on battery. Plug in the charger for smoother gameplay.'
    'Kamu memakai baterai. Colokkan charger supaya game lebih lancar.'

    # ---------- Ajustes ----------
    '¿Cómo quieres jugar?'
    'Como você quer jogar?'
    'How do you want to play?'
    'Mau main dengan cara apa?'

    'Ventana'
    'Janela'
    'Windowed'
    'Jendela'

    'Pantalla completa'
    'Tela cheia'
    'Fullscreen'
    'Layar penuh'

    'Perfil'
    'Perfil'
    'Profile'
    'Profil'

    'Ahorro'
    'Economia'
    'Saver'
    'Hemat'

    'Menos calor y ruido'
    'Menos calor e ruído'
    'Less heat and noise'
    'Lebih adem dan senyap'

    'Equilibrado'
    'Equilibrado'
    'Balanced'
    'Seimbang'

    'Recomendado'
    'Recomendado'
    'Recommended'
    'Disarankan'

    'Calidad'
    'Qualidade'
    'Quality'
    'Kualitas'

    'Exige más al PC'
    'Exige mais do PC'
    'Harder on your PC'
    'Lebih berat untuk PC'

    'Resolución'
    'Resolução'
    'Resolution'
    'Resolusi'

    'Límite de FPS'
    'Limite de FPS'
    'FPS limit'
    'Batas FPS'

    'Bajar FPS'
    'Diminuir FPS'
    'Lower FPS'
    'Turunkan FPS'

    'Subir FPS'
    'Aumentar FPS'
    'Raise FPS'
    'Naikkan FPS'

    'Tu pantalla muestra {0} FPS como máximo: subir más solo gasta recursos.'
    'Sua tela mostra no máximo {0} FPS: aumentar mais só gasta recursos.'
    'Your display shows {0} FPS at most: going higher just wastes power.'
    'Layarmu hanya menampilkan maksimal {0} FPS: lebih dari itu cuma boros daya.'

    'Ajuste a tu medida.'
    'Ajuste do seu jeito.'
    'Your own custom setup.'
    'Setelan buatanmu sendiri.'

    'Si no llega a esos FPS o notas tirones, vuelve a Equilibrado.'
    'Se não chegar a esses FPS ou der travadas, volte para Equilibrado.'
    'If it can''t reach that FPS or it stutters, go back to Balanced.'
    'Kalau FPS-nya tidak tercapai atau patah-patah, kembali ke Seimbang.'

    'Puedes afinar la resolución y los FPS a tu gusto.'
    'Você pode ajustar a resolução e os FPS como quiser.'
    'You can fine-tune the resolution and FPS to your liking.'
    'Resolusi dan FPS bisa kamu sesuaikan sesukamu.'

    'Opciones extra'
    'Opções extras'
    'Extra options'
    'Opsi tambahan'

    'Modo de juego de Windows'
    'Modo de Jogo do Windows'
    'Windows Game Mode'
    'Mode Game Windows'

    'Da prioridad al juego frente a otros programas. Vale para todos tus juegos.'
    'Dá prioridade ao jogo sobre outros programas. Vale para todos os seus jogos.'
    'Gives the game priority over other programs. Applies to all your games.'
    'Mengutamakan game dibanding program lain. Berlaku untuk semua game-mu.'

    'Está apagado en tu PC. Actívalo: da prioridad al juego. Vale para todos tus juegos.'
    'Está desligado no seu PC. Ative: dá prioridade ao jogo. Vale para todos os seus jogos.'
    'It''s off on your PC. Turn it on: it gives the game priority. Applies to all your games.'
    'Sedang mati di PC-mu. Aktifkan supaya game diutamakan. Berlaku untuk semua game-mu.'

    'Se apagará al pulsar Aplicar. Vale para todos tus juegos.'
    'Será desligado ao clicar em Aplicar. Vale para todos os seus jogos.'
    'It will turn off when you click Apply. Applies to all your games.'
    'Akan dimatikan saat kamu klik Terapkan. Berlaku untuk semua game-mu.'

    'Imagen más nítida'
    'Imagem mais nítida'
    'Sharper image'
    'Gambar lebih tajam'

    'Evita que Windows, al {0} %, emborrone el juego. Sus textos pueden salir más pequeños.'
    'Evita que o Windows, em {0}%, embace o jogo. Os textos do jogo podem ficar menores.'
    'Stops Windows, at {0}% scaling, from blurring the game. Its text may look smaller.'
    'Mencegah Windows, pada skala {0}%, membuat game buram. Teks game bisa jadi lebih kecil.'

    'Máximo rendimiento de la gráfica'
    'Desempenho máximo da placa de vídeo'
    'Maximum graphics performance'
    'Performa grafis maksimal'

    'Solo si notas tirones. Gasta y calienta más.'
    'Só se o jogo der travadas. Gasta e esquenta mais.'
    'Only if you notice stutter. Uses more power and runs hotter.'
    'Hanya kalau patah-patah. Lebih boros dan lebih panas.'

    'VSync, evita la imagen cortada'
    'VSync, evita a imagem cortada'
    'VSync, prevents screen tearing'
    'VSync, mencegah gambar terpotong'

    'Solo en pantalla completa. En ventana no hace falta.'
    'Só em tela cheia. Em janela não precisa.'
    'Fullscreen only. Not needed in windowed mode.'
    'Hanya untuk layar penuh. Tidak perlu di mode jendela.'

    # ---------- Botones ----------
    'Aplicar'
    'Aplicar'
    'Apply'
    'Terapkan'

    'Detectando...'
    'Detectando...'
    'Detecting...'
    'Mendeteksi...'

    'Elige la carpeta del juego'
    'Escolha a pasta do jogo'
    'Choose the game folder'
    'Pilih folder game'

    'Elige ventana o pantalla completa'
    'Escolha janela ou tela cheia'
    'Choose windowed or fullscreen'
    'Pilih jendela atau layar penuh'

    'Ver los pasos de AMD'
    'Ver os passos da AMD'
    'See the AMD steps'
    'Lihat langkah AMD'

    'Cambios aplicados'
    'Alterações aplicadas'
    'Changes applied'
    'Perubahan diterapkan'

    'Restaurar'
    'Restaurar'
    'Restore'
    'Pulihkan'

    'Vuelve a la configuración que tenías antes de usar el optimizador'
    'Volta à configuração que você tinha antes de usar o otimizador'
    'Goes back to the settings you had before using the optimizer'
    'Kembali ke setelan sebelum kamu memakai pengoptimal'

    'Dejar de fábrica'
    'Padrão de fábrica'
    'Factory reset'
    'Setelan pabrik'

    'Deja el juego como recién instalado'
    'Deixa o jogo como recém-instalado'
    'Leaves the game as if freshly installed'
    'Membuat game seperti baru dipasang'

    'Ver registro'
    'Ver registro'
    'View log'
    'Lihat log'

    'Abre el archivo con todo lo que hizo el programa, para enviarlo si algo falla'
    'Abre o arquivo com tudo o que o programa fez, para enviar se algo falhar'
    'Opens the file with everything the program did, to send if something fails'
    'Membuka file berisi semua yang dilakukan program, untuk dikirim kalau ada masalah'

    'Abrir Matrix DMO'
    'Abrir Matrix DMO'
    'Open Matrix DMO'
    'Buka Matrix DMO'

    'Juego abierto'
    'Jogo aberto'
    'Game is open'
    'Game terbuka'

    'Buscar launcher'
    'Buscar launcher'
    'Find launcher'
    'Cari launcher'

    'Abriendo...'
    'Abrindo...'
    'Opening...'
    'Membuka...'

    'Cancelar'
    'Cancelar'
    'Cancel'
    'Batal'

    # ---------- Consola ----------
    'consola'
    'console'
    'console'
    'konsol'

    'en espera'
    'em espera'
    'standing by'
    'siaga'

    'aviso'
    'aviso'
    'notice'
    'pemberitahuan'

    'detenido'
    'parado'
    'stopped'
    'berhenti'

    'trabajando'
    'trabalhando'
    'working'
    'bekerja'

    'listo'
    'pronto'
    'done'
    'selesai'

    'revisa esto'
    'confira isto'
    'check this'
    'cek ini'

    'esperando tu respuesta'
    'aguardando sua resposta'
    'waiting for your answer'
    'menunggu jawabanmu'

    'aplicar'
    'aplicar'
    'apply'
    'terapkan'

    'restaurar'
    'restaurar'
    'restore'
    'pulihkan'

    'registro'
    'registro'
    'log'
    'log'

    'pasos de AMD'
    'passos da AMD'
    'AMD steps'
    'langkah AMD'

    'dejar de fábrica'
    'padrão de fábrica'
    'factory reset'
    'setelan pabrik'

    'limpiar archivos basura'
    'limpar arquivos inúteis'
    'clean junk files'
    'bersihkan file sampah'

    'juego abierto'
    'jogo aberto'
    'game is open'
    'game terbuka'

    'launcher abierto'
    'launcher aberto'
    'launcher is open'
    'launcher terbuka'

    'Pulsa «Cambiar carpeta» y elige el juego.'
    'Clique em "Mudar pasta" e escolha o jogo.'
    'Click "Change folder" and choose the game.'
    'Klik "Ganti folder" lalu pilih game-nya.'

    'Elige tus ajustes y pulsa Aplicar.'
    'Escolha seus ajustes e clique em Aplicar.'
    'Choose your settings and click Apply.'
    'Pilih setelanmu lalu klik Terapkan.'

    'Tus ajustes ya están aplicados. Solo falta abrir el juego.'
    'Seus ajustes já estão aplicados. Só falta abrir o jogo.'
    'Your settings are already applied. Just open the game.'
    'Setelanmu sudah diterapkan. Tinggal buka game-nya.'

    'Tus ajustes ya están aplicados. A jugar.'
    'Seus ajustes já estão aplicados. Bom jogo!'
    'Your settings are already applied. Have fun!'
    'Setelanmu sudah diterapkan. Selamat bermain!'

    'Algo cambió tus ajustes fuera del programa. Pulsa Aplicar para volver a ponerlos.'
    'Algo mudou seus ajustes fora do programa. Clique em Aplicar para colocá-los de volta.'
    'Something changed your settings outside this program. Click Apply to set them again.'
    'Ada yang mengubah setelanmu di luar program ini. Klik Terapkan untuk memasangnya lagi.'

    'Ya está cerrado. Pulsa Aplicar para hacer los cambios.'
    'Já está fechado. Clique em Aplicar para fazer as alterações.'
    'It''s closed now. Click Apply to make the changes.'
    'Sudah tertutup. Klik Terapkan untuk melakukan perubahan.'

    'El juego está abierto'
    'O jogo está aberto'
    'The game is open'
    'Game sedang terbuka'

    'El launcher está abierto'
    'O launcher está aberto'
    'The launcher is open'
    'Launcher sedang terbuka'

    'Cierra el juego, por favor, para poder aplicar los cambios.'
    'Feche o jogo, por favor, para poder aplicar as alterações.'
    'Please close the game so the changes can be applied.'
    'Tolong tutup game-nya supaya perubahan bisa diterapkan.'

    'Cierra el launcher, por favor, para poder aplicar los cambios.'
    'Feche o launcher, por favor, para poder aplicar as alterações.'
    'Please close the launcher so the changes can be applied.'
    'Tolong tutup launcher-nya supaya perubahan bisa diterapkan.'

    'El juego solo lee estos ajustes al arrancar: con él abierto no harían efecto.'
    'O jogo só lê esses ajustes ao iniciar: com ele aberto, não fariam efeito.'
    'The game only reads these settings at startup: they won''t work while it''s open.'
    'Game hanya membaca setelan ini saat dimulai: kalau sedang terbuka, tidak akan berpengaruh.'

    'El launcher guarda estas mismas opciones y podría deshacer los cambios.'
    'O launcher salva essas mesmas opções e poderia desfazer as alterações.'
    'The launcher saves these same options and could undo the changes.'
    'Launcher menyimpan opsi yang sama dan bisa membatalkan perubahan.'

    'Cuando lo cierres, pulsa «{0}» otra vez.'
    'Quando fechar, clique em "{0}" de novo.'
    'Once it''s closed, click "{0}" again.'
    'Setelah ditutup, klik "{0}" lagi.'

    'Aplicando los cambios...'
    'Aplicando as alterações...'
    'Applying the changes...'
    'Menerapkan perubahan...'

    'No se pudo aplicar'
    'Não foi possível aplicar'
    'Couldn''t apply'
    'Gagal menerapkan'

    'Algo no se pudo aplicar'
    'Algo não pôde ser aplicado'
    'Something couldn''t be applied'
    'Ada yang gagal diterapkan'

    'Lo demás sí quedó guardado y comprobado.'
    'O resto ficou salvo e conferido.'
    'Everything else was saved and checked.'
    'Sisanya sudah tersimpan dan diperiksa.'

    'Falta un paso a mano'
    'Falta um passo manual'
    'One manual step left'
    'Tinggal satu langkah manual'

    'Listo para jugar'
    'Pronto para jogar'
    'Ready to play'
    'Siap bermain'

    'Volví a leer los {0} cambios: todos quedaron guardados.'
    'Li de novo as {0} alterações: todas ficaram salvas.'
    'I read all {0} changes back: every one was saved.'
    '{0} perubahan sudah dibaca ulang: semuanya tersimpan.'

    'Todo quedó anotado. Si no se arregla, pulsa «Ver registro» y envíalo.'
    'Tudo ficou anotado. Se não resolver, clique em "Ver registro" e envie o arquivo.'
    'Everything was logged. If it still fails, click "View log" and send the file.'
    'Semuanya sudah dicatat. Kalau masih gagal, klik "Lihat log" lalu kirim filenya.'

    'Quedó anotado. Si no se arregla, pulsa «Ver registro» y envíalo.'
    'Ficou anotado. Se não resolver, clique em "Ver registro" e envie o arquivo.'
    'It was logged. If it still fails, click "View log" and send the file.'
    'Sudah dicatat. Kalau masih gagal, klik "Lihat log" lalu kirim filenya.'

    'No se pudo restaurar'
    'Não foi possível restaurar'
    'Couldn''t restore'
    'Gagal memulihkan'

    'Restaurando lo que tenías...'
    'Restaurando o que você tinha...'
    'Restoring what you had...'
    'Memulihkan setelan lamamu...'

    'Algo no se pudo restaurar'
    'Algo não pôde ser restaurado'
    'Something couldn''t be restored'
    'Ada yang gagal dipulihkan'

    'Pulsa Restaurar para intentarlo otra vez.'
    'Clique em Restaurar para tentar de novo.'
    'Click Restore to try again.'
    'Klik Pulihkan untuk mencoba lagi.'

    'Restaurado'
    'Restaurado'
    'Restored'
    'Sudah dipulihkan'

    'Todo está como antes de usar el optimizador.'
    'Tudo está como antes de usar o otimizador.'
    'Everything is back to how it was before the optimizer.'
    'Semuanya kembali seperti sebelum memakai pengoptimal.'

    '¿Dejar el juego como recién instalado?'
    'Deixar o jogo como recém-instalado?'
    'Reset the game to a fresh install?'
    'Jadikan game seperti baru dipasang?'

    'Imagen: 1024 x 768 en pantalla completa'
    'Imagem: 1024 x 768 em tela cheia'
    'Image: 1024 x 768 fullscreen'
    'Gambar: 1024 x 768 layar penuh'

    'Gráfica: la que elija Windows'
    'Placa de vídeo: a que o Windows escolher'
    'Graphics card: whichever Windows picks'
    'Kartu grafis: sesuai pilihan Windows'

    'Sin límite de FPS y sin opciones extra'
    'Sem limite de FPS e sem opções extras'
    'No FPS limit and no extra options'
    'Tanpa batas FPS dan tanpa opsi tambahan'

    'No borra tu cuenta ni las opciones de dentro del juego.'
    'Não apaga sua conta nem as opções de dentro do jogo.'
    'It doesn''t delete your account or your in-game options.'
    'Akun dan opsi di dalam game tidak dihapus.'

    'Si te arrepientes, pulsa Restaurar: vuelve a lo que tenías antes de usar el optimizador.'
    'Se mudar de ideia, clique em Restaurar: volta ao que você tinha antes de usar o otimizador.'
    'If you change your mind, click Restore: it brings back what you had before the optimizer.'
    'Kalau berubah pikiran, klik Pulihkan: kembali ke setelan sebelum memakai pengoptimal.'

    'Sí, dejar de fábrica'
    'Sim, redefinir'
    'Yes, reset it'
    'Ya, reset'

    'Dejando el juego de fábrica...'
    'Voltando o jogo ao padrão de fábrica...'
    'Resetting the game to factory settings...'
    'Mengembalikan game ke setelan pabrik...'

    'No se pudo dejar de fábrica'
    'Não foi possível voltar ao padrão de fábrica'
    'Couldn''t do the factory reset'
    'Gagal mengembalikan ke setelan pabrik'

    'Algo no se pudo cambiar'
    'Algo não pôde ser alterado'
    'Something couldn''t be changed'
    'Ada yang gagal diubah'

    'Lo demás sí quedó de fábrica.'
    'O resto voltou ao padrão de fábrica.'
    'Everything else is back to factory settings.'
    'Sisanya sudah kembali ke setelan pabrik.'

    'El juego está de fábrica'
    'O jogo está no padrão de fábrica'
    'The game is back to factory settings'
    'Game sudah kembali ke setelan pabrik'

    'Todavía no hay registro'
    'Ainda não há registro'
    'There''s no log yet'
    'Belum ada log'

    'Aparecerá cuando apliques algún cambio.'
    'Ele aparece quando você aplicar alguma alteração.'
    'It will appear once you apply a change.'
    'Log muncul setelah kamu menerapkan perubahan.'

    'Registro abierto'
    'Registro aberto'
    'Log opened'
    'Log dibuka'

    '> Abrí la carpeta del registro'
    '> Abri a pasta do registro'
    '> I opened the log folder'
    '> Folder log sudah dibuka'

    'Si algo falla, envía «registro.txt» a quien te ayude: dice qué cambió, qué falló y por qué.'
    'Se algo falhar, envie "registro.txt" a quem estiver ajudando você: ele diz o que mudou, o que falhou e por quê.'
    'If something fails, send "registro.txt" to whoever is helping you: it says what changed, what failed and why.'
    'Kalau ada masalah, kirim "registro.txt" ke orang yang membantumu: isinya apa yang berubah, apa yang gagal, dan alasannya.'

    'Lleva los datos de tu PC, como la gráfica. No lleva tu cuenta ni tu contraseña del juego.'
    'Contém dados do seu PC, como a placa de vídeo. Não contém sua conta nem sua senha do jogo.'
    'It includes your PC details, like the graphics card. It doesn''t include your game account or password.'
    'Isinya data PC-mu, seperti kartu grafis. Akun dan kata sandi game-mu tidak ada di situ.'

    '¿Limpiar los archivos basura?'
    'Limpar os arquivos inúteis?'
    'Clean the junk files?'
    'Bersihkan file sampah?'

    'Se borrarán {0} archivos de «crashs»: {1}.'
    'Serão apagados {0} arquivos de "crashs": {1}.'
    '{0} files will be deleted from "crashs": {1}.'
    '{0} file di "crashs" akan dihapus: {1}.'

    'Son informes que el juego guarda cuando falla. No hacen falta para jugar y no se borra nada más.'
    'São relatórios que o jogo salva quando trava. Não são necessários para jogar, e nada mais é apagado.'
    'They''re reports the game saves when it crashes. You don''t need them to play, and nothing else is deleted.'
    'Ini laporan yang disimpan game saat error. Tidak dibutuhkan untuk bermain, dan tidak ada lagi yang dihapus.'

    'Si el equipo del juego te pidió alguno, envíaselo antes.'
    'Se a equipe do jogo pediu algum, envie antes.'
    'If the game team asked you for one, send it first.'
    'Kalau tim game memintanya, kirim dulu sebelum dihapus.'

    'Esto no se puede deshacer, tampoco con Restaurar.'
    'Isto não pode ser desfeito, nem com Restaurar.'
    'This can''t be undone, not even with Restore.'
    'Ini tidak bisa dibatalkan, bahkan dengan Pulihkan.'

    'Sí, limpiar'
    'Sim, limpar'
    'Yes, clean'
    'Ya, bersihkan'

    'Limpiando la carpeta crashs...'
    'Limpando a pasta crashs...'
    'Cleaning the crashs folder...'
    'Membersihkan folder crashs...'

    'No se pudo limpiar'
    'Não foi possível limpar'
    'Couldn''t clean'
    'Gagal membersihkan'

    'Quedaron archivos sin borrar'
    'Alguns arquivos não foram apagados'
    'Some files weren''t deleted'
    'Ada file yang belum terhapus'

    'Reinicia el PC e inténtalo otra vez.'
    'Reinicie o PC e tente de novo.'
    'Restart your PC and try again.'
    'Restart PC lalu coba lagi.'

    'Carpeta limpia'
    'Pasta limpa'
    'Folder cleaned'
    'Folder sudah bersih'

    'El juego creará informes nuevos si vuelve a fallar.'
    'O jogo vai criar novos relatórios se travar de novo.'
    'The game will create new reports if it crashes again.'
    'Game akan membuat laporan baru kalau error lagi.'

    'No pude leer los datos del equipo'
    'Não consegui ler os dados do PC'
    'I couldn''t read your PC details'
    'Data PC tidak bisa dibaca'

    # ---------- Launcher ----------
    'Elige el launcher de Matrix DMO'
    'Escolha o launcher do Matrix DMO'
    'Choose the Matrix DMO launcher'
    'Pilih launcher Matrix DMO'

    'Programas'
    'Programas'
    'Programs'
    'Program'

    'Elige {0}'
    'Escolha {0}'
    'Choose {0}'
    'Pilih {0}'

    'Ese es el juego, no el launcher'
    'Esse é o jogo, não o launcher'
    'That''s the game, not the launcher'
    'Itu game-nya, bukan launcher'

    'Elige el programa con el que abres Matrix DMO normalmente.'
    'Escolha o programa com que você abre o Matrix DMO normalmente.'
    'Choose the program you normally use to open Matrix DMO.'
    'Pilih program yang biasa kamu pakai untuk membuka Matrix DMO.'

    'Launcher guardado'
    'Launcher salvo'
    'Launcher saved'
    'Launcher tersimpan'

    'Pulsa Abrir Matrix DMO cuando quieras jugar.'
    'Clique em Abrir Matrix DMO quando quiser jogar.'
    'Click Open Matrix DMO whenever you want to play.'
    'Klik Buka Matrix DMO kapan pun kamu mau main.'

    'Abriendo Matrix DMO'
    'Abrindo o Matrix DMO'
    'Opening Matrix DMO'
    'Membuka Matrix DMO'

    '> Abriendo Matrix DMO...'
    '> Abrindo o Matrix DMO...'
    '> Opening Matrix DMO...'
    '> Membuka Matrix DMO...'

    'Esta ventana se queda abierta. Puedes minimizarla.'
    'Esta janela fica aberta. Você pode minimizá-la.'
    'This window stays open. You can minimize it.'
    'Jendela ini tetap terbuka. Kamu bisa meminimalkannya.'

    # ---------- AMD ----------
    "Último paso, solo para AMD:`n1. Abre AMD Software y entra en Juegos.`n2. Si no aparece Matrix DMO, añádelo y elige {0}.`n3. Entra en el juego y activa Radeon Chill.`n4. Pon FPS mínimos y máximos en {1}."
    "Último passo, só para AMD:`n1. Abra o AMD Software e entre em Jogos.`n2. Se o Matrix DMO não aparecer, adicione e escolha {0}.`n3. Entre no jogo e ative o Radeon Chill.`n4. Coloque o FPS mínimo e o máximo em {1}."
    "Last step, AMD only:`n1. Open AMD Software and go to Gaming.`n2. If Matrix DMO isn't listed, add it and choose {0}.`n3. Select the game and turn on Radeon Chill.`n4. Set both minimum and maximum FPS to {1}."
    "Langkah terakhir, khusus AMD:`n1. Buka AMD Software lalu masuk ke Gaming.`n2. Kalau Matrix DMO tidak ada, tambahkan dan pilih {0}.`n3. Pilih game-nya lalu aktifkan Radeon Chill.`n4. Atur FPS minimum dan maksimum ke {1}."

    'En AMD se pone a mano: mira los pasos para {0} FPS'
    'Na AMD é manual: veja os passos para {0} FPS'
    'On AMD it''s manual: see the steps for {0} FPS'
    'Di AMD diatur manual: lihat langkah untuk {0} FPS'

    'No puedo ponerlo yo: AMD solo deja a los programas limitar todos los juegos a la vez.'
    'Não consigo fazer isso por você: a AMD só deixa os programas limitarem todos os jogos de uma vez.'
    'I can''t set it for you: AMD only lets programs limit all games at once.'
    'Tidak bisa otomatis: AMD hanya mengizinkan program membatasi semua game sekaligus.'

    'Si activaste Radeon Chill, desactívalo en AMD Software'
    'Se você ativou o Radeon Chill, desative no AMD Software'
    'If you turned on Radeon Chill, turn it off in AMD Software'
    'Kalau Radeon Chill kamu aktifkan, matikan di AMD Software'

    # ---------- Pasos ----------
    'Imagen'
    'Imagem'
    'Image'
    'Gambar'

    'Imagen nítida'
    'Imagem nítida'
    'Sharp image'
    'Gambar tajam'

    'Modo de juego'
    'Modo de Jogo'
    'Game Mode'
    'Mode Game'

    'Máximo rendimiento'
    'Desempenho máx.'
    'Max performance'
    'Performa maks.'

    'Extras de NVIDIA'
    'Extras da NVIDIA'
    'NVIDIA extras'
    'Ekstra NVIDIA'

    '{0} en pantalla completa'
    '{0} em tela cheia'
    '{0} fullscreen'
    '{0} layar penuh'

    '{0} en ventana'
    '{0} em janela'
    '{0} windowed'
    '{0} jendela'

    'sin configurar'
    'sem configurar'
    'not set'
    'belum diatur'

    'sin límite'
    'sem limite'
    'no limit'
    'tanpa batas'

    'Sin límite'
    'Sem limite'
    'No limit'
    'Tanpa batas'

    'la más potente'
    'a mais potente'
    'the most powerful one'
    'yang paling kuat'

    'la de ahorro'
    'a de economia'
    'the power-saving one'
    'yang hemat daya'

    'la que elija Windows'
    'a que o Windows escolher'
    'whichever Windows picks'
    'sesuai pilihan Windows'

    'La que elija Windows'
    'A que o Windows escolher'
    'Whichever Windows picks'
    'Sesuai pilihan Windows'

    '{0} FPS, solo en Matrix DMO'
    '{0} FPS, só no Matrix DMO'
    '{0} FPS, only in Matrix DMO'
    '{0} FPS, hanya di Matrix DMO'

    'Ya estaba así. Comprobado {0}.'
    'Já estava assim. Conferido {0}.'
    'It was already like this. Checked {0}.'
    'Memang sudah begitu. Sudah dicek {0}.'

    'Antes: {0}. Comprobado {1}.'
    'Antes: {0}. Conferido {1}.'
    'Before: {0}. Checked {1}.'
    'Sebelumnya: {0}. Sudah dicek {1}.'

    'en el archivo del juego'
    'no arquivo do jogo'
    'in the game file'
    'di file game'

    'en Windows'
    'no Windows'
    'in Windows'
    'di Windows'

    'en el controlador de {0}'
    'no driver da {0}'
    'in the {0} driver'
    'di driver {0}'

    'Windows ya no estira el juego'
    'O Windows não estica mais o jogo'
    'Windows no longer stretches the game'
    'Windows tidak lagi meregangkan game'

    'Comprobado en las opciones de compatibilidad de Windows.'
    'Conferido nas opções de compatibilidade do Windows.'
    'Checked in the Windows compatibility options.'
    'Sudah dicek di opsi kompatibilitas Windows.'

    'Sin marcar'
    'Desmarcado'
    'Not selected'
    'Tidak dipilih'

    'Windows amplía tu pantalla al {0} %: márcala si ves el juego borroso.'
    'O Windows amplia sua tela em {0}%: marque se o jogo ficar embaçado.'
    'Windows scales your display to {0}%: select it if the game looks blurry.'
    'Windows memperbesar layarmu ke {0}%: pilih ini kalau game terlihat buram.'

    'No hace falta'
    'Não precisa'
    'Not needed'
    'Tidak perlu'

    'Windows no amplía tu pantalla, así que no emborrona el juego.'
    'O Windows não amplia sua tela, então não embaça o jogo.'
    'Windows isn''t scaling your display, so it doesn''t blur the game.'
    'Windows tidak memperbesar layarmu, jadi game tidak buram.'

    'Activado'
    'Ativado'
    'On'
    'Aktif'

    'Desactivado'
    'Desativado'
    'Off'
    'Nonaktif'

    'desactivado'
    'desativado'
    'off'
    'nonaktif'

    'Activado para todos tus juegos'
    'Ativado para todos os seus jogos'
    'On for all your games'
    'Aktif untuk semua game-mu'

    'Desactivado para todos tus juegos'
    'Desativado para todos os seus jogos'
    'Off for all your games'
    'Nonaktif untuk semua game-mu'

    'No disponibles'
    'Indisponíveis'
    'Not available'
    'Tidak tersedia'

    'Máximo rendimiento y VSync solo los puedo cambiar en gráficas NVIDIA. La tuya es {0}.'
    'Só consigo mudar o desempenho máximo e o VSync em placas NVIDIA. A sua é {0}.'
    'I can only change max performance and VSync on NVIDIA cards. Yours is {0}.'
    'Performa maksimal dan VSync hanya bisa diubah di kartu NVIDIA. Punyamu {0}.'

    'Activado, solo en Matrix DMO'
    'Ativado, só no Matrix DMO'
    'On, only in Matrix DMO'
    'Aktif, hanya di Matrix DMO'

    'Márcalo solo si notas tirones: gasta y calienta más.'
    'Marque só se der travadas: gasta e esquenta mais.'
    'Select it only if you notice stutter: it uses more power and runs hotter.'
    'Pilih hanya kalau patah-patah: lebih boros dan lebih panas.'

    'No se aplica en ventana'
    'Não se aplica em janela'
    'Doesn''t apply in windowed mode'
    'Tidak berlaku di mode jendela'

    'Ahí Windows ya evita la imagen cortada. Solo sirve en pantalla completa.'
    'Nesse modo o Windows já evita a imagem cortada. Só serve em tela cheia.'
    'Windows already prevents tearing there. It only helps in fullscreen.'
    'Di mode itu Windows sudah mencegah gambar terpotong. Hanya berguna di layar penuh.'

    'Márcalo si juegas en pantalla completa y ves la imagen cortada.'
    'Marque se você joga em tela cheia e vê a imagem cortada.'
    'Select it if you play in fullscreen and see screen tearing.'
    'Pilih kalau kamu main di layar penuh dan gambarnya terpotong.'

    'Quitadas'
    'Removidas'
    'Removed'
    'Dihapus'

    'Comprobado: no queda ninguna puesta en el juego.'
    'Conferido: não ficou nenhuma ativa no jogo.'
    'Checked: none are left on the game.'
    'Sudah dicek: tidak ada yang tersisa di game.'

    'Como lo tenías'
    'Como você tinha'
    'As you had it'
    'Seperti semula'

    'Como la tenías'
    'Como você tinha'
    'As you had it'
    'Seperti semula'

    'Como las tenías'
    'Como você tinha'
    'As you had them'
    'Seperti semula'

    'lo que tenías'
    'o que você tinha'
    'what you had'
    'setelan lamamu'

    '{0}. Comprobado en Windows.'
    '{0}. Conferido no Windows.'
    '{0}. Checked in Windows.'
    '{0}. Sudah dicek di Windows.'

    'Ahora: {0}. Comprobado {1}.'
    'Agora: {0}. Conferido {1}.'
    'Now: {0}. Checked {1}.'
    'Sekarang: {0}. Sudah dicek {1}.'

    'Comprobadas una a una.'
    'Conferidas uma a uma.'
    'Checked one by one.'
    'Sudah dicek satu per satu.'

    'Archivos borrados'
    'Apagados'
    'Files deleted'
    'File dihapus'

    'Espacio liberado'
    'Espaço liberado'
    'Space freed'
    'Ruang kosong'

    'Sin borrar'
    'Não apagados'
    'Not deleted'
    'Belum terhapus'

    # ---------- Fallos ----------
    'Cierra el optimizador y abre Optimizador.cmd con clic derecho, «Ejecutar como administrador».'
    'Feche o otimizador e abra Optimizador.cmd com o botão direito, "Executar como administrador".'
    'Close the optimizer, then right-click Optimizador.cmd and choose "Run as administrator".'
    'Tutup pengoptimal, lalu klik kanan Optimizador.cmd dan pilih "Run as administrator".'

    'Windows no dio permiso. {0} Si sigue igual, mira si el antivirus lo bloquea.'
    'O Windows não deu permissão. {0} Se continuar, veja se o antivírus está bloqueando.'
    'Windows denied permission. {0} If it still fails, check whether your antivirus is blocking it.'
    'Windows tidak memberi izin. {0} Kalau masih gagal, cek apakah antivirus memblokirnya.'

    '{0} pide permisos de administrador. {1}'
    'A {0} pede permissão de administrador. {1}'
    '{0} requires administrator permission. {1}'
    '{0} meminta izin administrator. {1}'

    'Ya no encuentro la carpeta del juego. Pulsa «Cambiar carpeta» y elígela otra vez.'
    'Não encontro mais a pasta do jogo. Clique em "Mudar pasta" e escolha de novo.'
    'I can''t find the game folder anymore. Click "Change folder" and choose it again.'
    'Folder game tidak ditemukan lagi. Klik "Ganti folder" lalu pilih ulang.'

    'Otro programa está usando el archivo. Cierra el juego y el launcher, e inténtalo otra vez.'
    'Outro programa está usando o arquivo. Feche o jogo e o launcher e tente de novo.'
    'Another program is using the file. Close the game and the launcher, then try again.'
    'File sedang dipakai program lain. Tutup game dan launcher, lalu coba lagi.'

    'No queda espacio en el disco. Libera un poco e inténtalo otra vez.'
    'Não há espaço no disco. Libere um pouco e tente de novo.'
    'The disk is full. Free up some space and try again.'
    'Disk penuh. Kosongkan sedikit ruang lalu coba lagi.'

    'No encuentro el controlador de tu gráfica. Instálalo o actualízalo, reinicia el PC e inténtalo otra vez.'
    'Não encontro o driver da sua placa de vídeo. Instale ou atualize, reinicie o PC e tente de novo.'
    'I can''t find your graphics driver. Install or update it, restart your PC and try again.'
    'Driver kartu grafismu tidak ditemukan. Pasang atau perbarui, restart PC, lalu coba lagi.'

    'El controlador de {0} no lo aceptó. Reinicia el PC; si sigue igual, actualiza el controlador. {1}'
    'O driver da {0} não aceitou. Reinicie o PC; se continuar, atualize o driver. {1}'
    'The {0} driver didn''t accept it. Restart your PC; if it still fails, update the driver. {1}'
    'Driver {0} menolaknya. Restart PC; kalau masih gagal, perbarui driver-nya. {1}'

    'VideoSettings.ini está marcado como «Solo lectura». Está en la carpeta UserData del juego: clic derecho, Propiedades, y quita esa marca.'
    'VideoSettings.ini está marcado como "Somente leitura". Fica na pasta UserData do jogo: botão direito, Propriedades, e desmarque essa opção.'
    'VideoSettings.ini is marked "Read-only". It''s in the game''s UserData folder: right-click, Properties, and clear that box.'
    'VideoSettings.ini ditandai "Read-only". Letaknya di folder UserData game: klik kanan, Properties, lalu hapus centangnya.'

    'Esta gráfica Intel no permite limitar FPS por juego'
    'Esta placa Intel não permite limitar os FPS por jogo'
    'This Intel graphics card can''t limit FPS per game'
    'Kartu grafis Intel ini tidak bisa membatasi FPS per game'

    'El controlador no guardó el límite (leído: {0})'
    'O driver não salvou o limite (lido: {0})'
    'The driver didn''t save the limit (read back: {0})'
    'Driver tidak menyimpan batasnya (terbaca: {0})'

    'Lo cambié, pero al comprobarlo no se quedó guardado (ahora pone: {0}). Otro programa pudo impedirlo, como el antivirus.'
    'Mudei, mas ao conferir não ficou salvo (agora está: {0}). Outro programa pode ter impedido, como o antivírus.'
    'I changed it, but when I checked, it wasn''t saved (it now says: {0}). Another program may have blocked it, such as your antivirus.'
    'Sudah diubah, tapi saat dicek tidak tersimpan (sekarang: {0}). Mungkin dicegah program lain, misalnya antivirus.'

    'nada'
    'nada'
    'nothing'
    'kosong'

    'No hay nada que restaurar.'
    'Não há nada para restaurar.'
    'There''s nothing to restore.'
    'Tidak ada yang perlu dipulihkan.'

    'No se pudo leer la pantalla'
    'Não foi possível ler a tela'
    'Couldn''t read the display'
    'Layar tidak bisa dibaca'

    # ---------- Actualizar ----------
    'Instalando la {0}...'
    'Instalando a {0}...'
    'Installing {0}...'
    'Memasang {0}...'

    'Actualizar a la {0}'
    'Atualizar para a {0}'
    'Update to {0}'
    'Perbarui ke {0}'

    'Hay una versión nueva. Tus ajustes del juego se conservan.'
    'Há uma versão nova. Seus ajustes do jogo são mantidos.'
    'There''s a new version. Your game settings are kept.'
    'Ada versi baru. Setelan game-mu tetap aman.'

    'Ya tienes la última versión.'
    'Você já tem a última versão.'
    'You already have the latest version.'
    'Kamu sudah memakai versi terbaru.'

    'No pude conectar con GitHub. Revisa tu internet.'
    'Não consegui conectar ao GitHub. Verifique sua internet.'
    'I couldn''t connect to GitHub. Check your internet.'
    'Tidak bisa terhubung ke GitHub. Periksa internetmu.'

    'GitHub no devolvió ninguna versión.'
    'O GitHub não retornou nenhuma versão.'
    'GitHub didn''t return any version.'
    'GitHub tidak mengembalikan versi apa pun.'

    'La descarga está incompleta: falta {0}.'
    'O download está incompleto: falta {0}.'
    'The download is incomplete: {0} is missing.'
    'Unduhan tidak lengkap: {0} tidak ada.'

    'La descarga está dañada: {0}.'
    'O download está corrompido: {0}.'
    'The download is damaged: {0}.'
    'Unduhan rusak: {0}.'

    'La descarga no corresponde a la versión {0}.'
    'O download não corresponde à versão {0}.'
    'The download doesn''t match version {0}.'
    'Unduhan tidak cocok dengan versi {0}.'

    'La descarga está dañada. Inténtalo otra vez.'
    'O download está corrompido. Tente de novo.'
    'The download is damaged. Try again.'
    'Unduhan rusak. Coba lagi.'

    'La descarga está vacía.'
    'O download está vazio.'
    'The download is empty.'
    'Unduhan kosong.'

    'No pude cambiar los archivos, así que sigues con la versión que tenías. Mueve la carpeta al Escritorio e inténtalo otra vez.'
    'Não consegui trocar os arquivos, então você continua com a versão que tinha. Mova a pasta para a Área de Trabalho e tente de novo.'
    'I couldn''t replace the files, so you still have your old version. Move the folder to your Desktop and try again.'
    'File tidak bisa diganti, jadi kamu masih memakai versi lama. Pindahkan foldernya ke Desktop lalu coba lagi.'
)
for ($i = 0; $i -lt $lista.Count; $i += 4) { $Textos.Add($lista[$i], @{ pt = $lista[$i + 1]; en = $lista[$i + 2]; id = $lista[$i + 3] }) }
