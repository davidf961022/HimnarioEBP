import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Favoritos, recientes y tamaño de letra, guardados en el teléfono.
class Library extends ChangeNotifier {
  Library(this._prefs)
    : _favorites = (_prefs.getStringList(_kFav) ?? []).toSet(),
      _recents = _prefs.getStringList(_kRecent) ?? [],
      _fontSize = _prefs.getDouble(_kFont) ?? 20,
      _lang = _prefs.getString(_kLang) ?? _deviceLang(),
      _lyrics =
          LyricsMode.values.asNameMap()[_prefs.getString(_kLyrics)] ??
          LyricsMode.spanish;

  static const _kFav = 'favorites';
  static const _kRecent = 'recents';
  static const _kFont = 'lyricsFontSize';
  static const _kLang = 'appLanguage';
  static const _kLyrics = 'lyricsMode';
  static const minFont = 15.0;
  static const maxFont = 34.0;

  final SharedPreferences _prefs;
  final Set<String> _favorites;
  final List<String> _recents;
  double _fontSize;
  String _lang;
  LyricsMode _lyrics;

  static String _deviceLang() =>
      PlatformDispatcher.instance.locale.languageCode == 'en' ? 'en' : 'es';

  static Future<Library> load() async =>
      Library(await SharedPreferences.getInstance());

  bool isFavorite(String id) => _favorites.contains(id);
  Set<String> get favorites => _favorites;
  List<String> get recents => List.unmodifiable(_recents);
  double get fontSize => _fontSize;

  /// Idioma de la interfaz: 'es' o 'en'.
  String get lang => _lang;

  /// Idioma en que se muestra la letra.
  LyricsMode get lyricsMode => _lyrics;

  void setLang(String lang) {
    if (lang == _lang) return;
    _lang = lang;
    _prefs.setString(_kLang, lang);
    notifyListeners();
  }

  void setLyricsMode(LyricsMode mode) {
    if (mode == _lyrics) return;
    _lyrics = mode;
    _prefs.setString(_kLyrics, mode.name);
    notifyListeners();
  }

  void toggleFavorite(String id) {
    _favorites.contains(id) ? _favorites.remove(id) : _favorites.add(id);
    _prefs.setStringList(_kFav, _favorites.toList());
    notifyListeners();
  }

  void markOpened(String id) {
    _recents
      ..remove(id)
      ..insert(0, id);
    if (_recents.length > 12) _recents.removeRange(12, _recents.length);
    _prefs.setStringList(_kRecent, _recents);
    notifyListeners();
  }

  void changeFont(double delta) {
    _fontSize = (_fontSize + delta).clamp(minFont, maxFont);
    _prefs.setDouble(_kFont, _fontSize);
    notifyListeners();
  }
}

/// Cómo mostrar la letra: original en español, traducción al inglés o ambas (línea por línea).
enum LyricsMode { spanish, english, both }
