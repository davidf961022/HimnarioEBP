import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/song.dart';
import '../state/library.dart';

/// Textos de la interfaz en español e inglés.
///
/// Uso: `final t = S.of(context);` y luego `t.home`, `t.kind(song)`, etc.
/// El widget se reconstruye solo cuando cambia el idioma.
class S {
  const S._(this.isEn);

  final bool isEn;

  static const es = S._(false);
  static const en = S._(true);

  static S of(BuildContext context) =>
      context.select<Library, String>((l) => l.lang) == 'en' ? en : es;

  /// Para usar fuera de widgets (p. ej. la notificación del reproductor).
  static S forLang(String lang) => lang == 'en' ? en : es;

  String _(String es, String en) => isEn ? en : es;

  // Navegación
  String get home => _('Inicio', 'Home');
  String get search => _('Buscar', 'Search');
  String get favorites => _('Favoritos', 'Favorites');
  String get settings => _('Idioma y ajustes', 'Language & settings');
  String get back => _('Volver', 'Back');

  // Inicio
  String greeting(int hour) => hour < 12
      ? _('Buenos días', 'Good morning')
      : (hour < 19
            ? _('Buenas tardes', 'Good afternoon')
            : _('Buenas noches', 'Good evening'));
  String get church => _('Iglesia del Dios Vivo', 'Church of the Living God');
  String get churchName => 'El Buen Pastor';
  String get logoLabel => _('Escudo El Buen Pastor', 'El Buen Pastor emblem');
  String get hymnalName =>
      _('Himnario · Cantar de Cantares', 'Hymnal · Song of Songs');
  String get alabanzas => _('Alabanzas', 'Hymns');
  String get estribillos => _('Estribillos', 'Refrains');
  String get recents => _('Recientes', 'Recent');
  String get allAlabanzas => _('Todas las alabanzas', 'All hymns');
  String withAudio(int n) => _('$n con audio', '$n with audio');

  // Canto
  String kind(Song s) => s.isEstribillo
      ? _('Estribillo', 'Refrain')
      : _('Alabanza ${s.numberLabel}', 'Hymn ${s.numberLabel}');
  String section(Song s) => s.isEstribillo ? estribillos : alabanzas;
  String status(Song s) {
    if (s.hasAudio && s.hasLyrics) return _('Letra y audio', 'Lyrics & audio');
    if (s.hasAudio) return _('Solo audio', 'Audio only');
    return _('Solo letra', 'Lyrics only');
  }

  String get hasAudioLabel => _('Con audio', 'With audio');
  String get lyricsOnly => _('Solo letra', 'Lyrics only');
  String verse(String label) => _('ESTROFA $label', 'VERSE $label');
  String get chorus => _('CORO', 'CHORUS');
  String get noLyrics => _(
    'La letra de este canto todavía no está en el himnario digital. '
        'Puedes escuchar el audio con el botón de reproducir.',
    'The lyrics for this song are not in the digital hymnal yet. '
        'You can listen to the audio with the play button.',
  );
  String get noLyricsShort => _(
    'Este canto aún no tiene la letra en el himnario digital.',
    'This song has no lyrics in the digital hymnal yet.',
  );
  String get smallerText => _('Letra más pequeña', 'Smaller text');
  String get biggerText => _('Letra más grande', 'Bigger text');
  String get lyricsLanguage => _('Idioma de la letra', 'Lyrics language');
  String get noTranslationYet => _(
    'Este canto todavía no tiene traducción al inglés. Se muestra en español.',
    'This song has no English translation yet. Showing the Spanish lyrics.',
  );
  String get translationNote => _(
    'Traducción al inglés para entender el canto, no para cantarse. Borrador pendiente de revisión.',
    'English translation to help understand the song, not for singing. Draft pending review.',
  );

  // Modos de letra
  String lyricsMode(LyricsMode m) => switch (m) {
    LyricsMode.spanish => _('Español', 'Spanish'),
    LyricsMode.english => _('Inglés', 'English'),
    LyricsMode.both => _('Ambos', 'Both'),
  };

  // Favoritos / búsqueda
  String get addFavorite => _('Agregar a favoritos', 'Add to favorites');
  String get removeFavorite =>
      _('Quitar de favoritos', 'Remove from favorites');
  String saved(int n) =>
      _('$n cantos guardados', n == 1 ? '1 song saved' : '$n songs saved');
  String get favoritesEmpty => _(
    'Toca el corazón de un canto\npara guardarlo aquí.',
    'Tap the heart on a song\nto save it here.',
  );
  String get searchHint =>
      _('Número, título o una frase…', 'Number, title or a phrase…');
  String get clear => _('Borrar', 'Clear');
  String get searchEmpty => _(
    'Escribe el número de la alabanza\no parte de la letra.',
    'Type the hymn number\nor part of the lyrics.',
  );
  String noResults(String q) =>
      _('No encontramos nada con "$q".', 'Nothing found for "$q".');

  // Reproductor
  String get play => _('Reproducir', 'Play');
  String get pause => _('Pausar', 'Pause');
  String get closePlayer => _('Cerrar reproductor', 'Close player');
  String get playingFrom => _('REPRODUCIENDO DESDE', 'PLAYING FROM');
  String get shuffleOn => _('Aleatorio', 'Shuffle');
  String get shuffleOff => _('Desactivar aleatorio', 'Turn off shuffle');
  String get previous => _('Anterior', 'Previous');
  String get next => _('Siguiente', 'Next');
  String get repeatAll => _('Repetir todo', 'Repeat all');
  String get repeatOne => _('Repetir este canto', 'Repeat this song');
  String get repeatOff => _('No repetir', "Don't repeat");
  String get lyrics => _('Letra', 'Lyrics');
  String get seeAll => _('Ver completa', 'See all');

  // Botón "Arriba"
  String get toTop => _('Arriba', 'Top');
  String get toTopLabel => _('Volver al inicio', 'Back to top');

  // Ajustes
  String get appLanguage => _('IDIOMA DE LA APP', 'APP LANGUAGE');
  String get lyricsSection => _('LETRA DE LOS CANTOS', 'SONG LYRICS');
  String get lyricsHelp => _(
    'La traducción al inglés sirve para entender el canto. Se sigue cantando en español, con el mismo audio.',
    'The English translation helps you understand the song. It is still sung in Spanish, with the same audio.',
  );
  String translatedCount(int n, int total) => _(
    '$n de $total cantos ya tienen la letra traducida.',
    '$n of $total songs already have translated lyrics.',
  );
  String get textSize => _('TAMAÑO DE LA LETRA', 'TEXT SIZE');
}
