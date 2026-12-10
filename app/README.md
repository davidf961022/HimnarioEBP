# Himnario El Buen Pastor

App Flutter (Android + iOS) con las alabanzas y estribillos del himnario *Cantar de Cantares*:
letra de cada canto y, cuando existe, su audio. Si un canto no tiene audio, no aparece reproductor.

## Estructura

```
lib/
  data/song.dart            modelos (Song, Stanza) y búsqueda
  state/library.dart        favoritos, recientes y tamaño de letra (shared_preferences)
  audio/player_service.dart reproducción (just_audio + controles en pantalla de bloqueo)
  ui/                       pantallas: inicio, buscar, favoritos, letra, reproductor
assets/data/himnario.json   letras + qué audio tiene cada canto (generado)
android/audio_pack/         asset pack de Google Play con los audios (.m4a)
tool/make_icons.py          genera ícono y splash desde ../logos
../tools/                   scripts que generan los datos desde el PDF y los mp3
```

## Regenerar letras y audios

Requiere Python con `pymupdf`, `imageio-ffmpeg` y `pillow`. Desde `c:\himnarioEBP`:

```bash
python tools/extract_lyrics.py AlabanzasEBPAudios/00Himnario.pdf tools/letras_pdf.json
python tools/build_data.py tools/letras_pdf.json AlabanzasEBPAudios app/assets/data/himnario.json \
       --audio-out app/android/audio_pack/src/main/assets/audio --kbps 32
```

- `build_data.py` empareja audio y letra **por título**, porque en varios tramos la numeración del PDF
  está desfasada (p. ej. el PDF dice 56 donde el audio dice 59 "Me ama Jesús"). Se usa el número de los audios.
- Los casos dudosos quedan en `tools/reporte_emparejado.txt`.
- Un audio ya convertido no se vuelve a convertir; para cambiar la calidad, borra la carpeta de salida.

Íconos y splash: `python tool/make_icons.py ../logos assets/images`, luego
`dart run flutter_launcher_icons` y `dart run flutter_native_splash:create`.

## Audios y tamaño de la app

Los audios suman ~25 horas; en AAC mono a 32 kbps ocupan ~356 MB.

- **Android / Google Play:** el paquete base no puede pasar de 200 MB, así que los audios van en el
  asset pack `audio_pack` (tipo *install-time*: se descarga con la app). Android los expone como assets
  nativos y la app los lee como `file:///android_asset/audio/a001.m4a`.
  - `flutter run` (debug/profile) mete los audios directo en el APK para poder probar.
  - APK release para instalar a mano: `flutter build apk --release -PaudioEnApk`.
  - Para la tienda: `flutter build appbundle --release`.
- **iOS:** la carpeta `android/audio_pack/src/main/assets/audio` está agregada al target Runner de Xcode
  como recurso (carpeta `audio` dentro del bundle). Dart pide la ruta del bundle por el canal `ebp/bundle`.

## Inglés (interfaz y traducción de letras)

- La interfaz está en español e inglés: `lib/l10n/strings.dart`. El idioma se elige en el botón de traducir del inicio (por defecto, el idioma del teléfono).
- Cada canto puede mostrar la letra en **Español**, **Inglés** o **Ambos** (línea por línea). Si un canto aún no está traducido, se muestra en español con un aviso.
- Las traducciones son un **borrador** para entender el canto, no para cantarse; conviene que alguien bilingüe de la iglesia las revise.

Archivos en `tools/traducciones/`:

| Archivo | Contenido |
|---|---|
| `titulos_en.tsv` | Título en inglés de los 661 cantos |
| `letras_es_001-025.txt` | Letra original (para traducir) |
| `letras_en_001-025.txt` | Traducción, con las mismas estrofas y líneas |

Para agregar un bloque nuevo:

```
python tools/build_en.py --dump 26 60      # crea letras_es_026-060.txt
# traducir a letras_en_026-060.txt (mismas líneas por estrofa)
python tools/build_en.py                   # valida y genera assets/data/himnario_en.json
```

`build_en.py` avisa si alguna estrofa no tiene las mismas líneas que el español; esos cantos se quedan en español.

## Antes de publicar

- Android: crear una llave de firma y configurar `signingConfig` de release (hoy firma con la de debug).
- iOS: abrir `ios/Runner.xcworkspace` en una Mac, elegir el equipo de firma y compilar.
- Revisar `applicationId` / bundle id: `com.elbuenpastor.himnario_ebp`.

## Pruebas

`flutter test` comprueba que los datos carguen, que cada audio declarado exista y la búsqueda.
