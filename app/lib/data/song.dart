import 'dart:convert';

import 'package:flutter/services.dart';

enum SongKind { alabanza, estribillo }

class Stanza {
  Stanza({required this.isChorus, required this.label, required this.lines});

  final bool isChorus;
  final String label;
  final List<String> lines;

  /// Traducción al inglés, línea por línea (misma cantidad de líneas), o `null`.
  List<String>? en;

  String get text => lines.join('\n');

  factory Stanza.fromJson(Map<String, dynamic> j) => Stanza(
    isChorus: j['type'] == 'chorus',
    label: j['label'] as String,
    lines: (j['lines'] as List).cast<String>(),
  );
}

class Song {
  Song({
    required this.id,
    required this.kind,
    required this.number,
    required this.suffix,
    required this.title,
    required this.audioFile,
    required this.stanzas,
  });

  final String id;
  final SongKind kind;
  final int number;
  final String suffix;
  final String title;

  /// Nombre del archivo de audio (p. ej. `a001.m4a`) o `null` si este canto no tiene audio.
  final String? audioFile;
  final List<Stanza> stanzas;

  /// Título en inglés (borrador de traducción) o `null`.
  String? titleEn;

  /// Hay traducción al inglés de toda la letra.
  bool get hasTranslation =>
      stanzas.isNotEmpty && stanzas.every((s) => s.en != null);

  bool get hasAudio => audioFile != null;
  bool get hasLyrics => stanzas.isNotEmpty;
  bool get isEstribillo => kind == SongKind.estribillo;

  /// "1", "315A"…
  String get numberLabel => '$number${suffix.toUpperCase()}';

  /// Texto normalizado para buscar sin acentos ni mayúsculas.
  late final String searchKey = normalize(
    '$numberLabel $title ${titleEn ?? ''} ${stanzas.take(1).map((s) => s.text).join(' ')}',
  );

  factory Song.fromJson(Map<String, dynamic> j) => Song(
    id: j['id'] as String,
    kind: j['kind'] == 'estribillo' ? SongKind.estribillo : SongKind.alabanza,
    number: j['n'] as int,
    suffix: (j['suffix'] as String?) ?? '',
    title: j['title'] as String,
    audioFile: j['audio'] as String?,
    stanzas: (j['stanzas'] as List)
        .map((s) => Stanza.fromJson(s as Map<String, dynamic>))
        .toList(),
  );
}

String normalize(String s) {
  const from = 'áéíóúüñÁÉÍÓÚÜÑ';
  const to = 'aeiouunAEIOUUN';
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    final i = from.indexOf(c);
    b.write(i >= 0 ? to[i].toLowerCase() : c);
  }
  return b.toString();
}

class Hymnal {
  Hymnal(this.songs)
    : alabanzas = songs.where((s) => !s.isEstribillo).toList(),
      estribillos = songs.where((s) => s.isEstribillo).toList(),
      _byId = {for (final s in songs) s.id: s};

  final List<Song> songs;
  final List<Song> alabanzas;
  final List<Song> estribillos;
  final Map<String, Song> _byId;

  Song? byId(String id) => _byId[id];

  static Future<Hymnal> load() async {
    final raw = await rootBundle.loadString('assets/data/himnario.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final hymnal = Hymnal(
      (data['songs'] as List)
          .map((s) => Song.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
    await hymnal._loadEnglish();
    return hymnal;
  }

  /// Aplica las traducciones de `himnario_en.json` (generado por tools/build_en.py).
  /// Solo se usan las estrofas cuya cantidad de líneas coincide con el español.
  Future<void> _loadEnglish() async {
    final Map<String, dynamic> en;
    try {
      en =
          (jsonDecode(
                await rootBundle.loadString('assets/data/himnario_en.json'),
              ) as Map<String, dynamic>)['songs']
              as Map<String, dynamic>;
    } catch (_) {
      return; // Sin archivo de traducciones: la app funciona solo en español.
    }
    applyEnglish(en);
  }

  /// Aplica el mapa `songs` de himnario_en.json a los cantos.
  void applyEnglish(Map<String, dynamic> en) {
    en.forEach((id, value) {
      final song = _byId[id];
      if (song == null) return;
      final entry = value as Map<String, dynamic>;
      song.titleEn = entry['title'] as String?;
      final stanzas = (entry['stanzas'] as List?)
          ?.map((s) => (s as List).cast<String>())
          .toList();
      if (stanzas == null || stanzas.length != song.stanzas.length) return;
      for (var i = 0; i < stanzas.length; i++) {
        if (stanzas[i].length == song.stanzas[i].lines.length) {
          song.stanzas[i].en = stanzas[i];
        }
      }
    });
  }

  /// Busca por número exacto ("23", "315a") o por texto en título y primera estrofa.
  List<Song> search(String query, {SongKind? kind}) {
    final pool = kind == null
        ? songs
        : (kind == SongKind.estribillo ? estribillos : alabanzas);
    final q = normalize(query.trim());
    if (q.isEmpty) return pool;
    final byNumber = pool.where((s) => normalize(s.numberLabel) == q).toList();
    final byText = pool
        .where((s) => !byNumber.contains(s) && s.searchKey.contains(q))
        .toList();
    byText.sort((a, b) {
      final ta = normalize(a.title).contains(q) ? 0 : 1;
      final tb = normalize(b.title).contains(q) ? 0 : 1;
      return ta != tb ? ta - tb : a.number - b.number;
    });
    return [...byNumber, ...byText];
  }
}
