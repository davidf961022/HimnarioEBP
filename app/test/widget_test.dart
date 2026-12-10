import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:himnario_ebp/data/song.dart';

void main() {
  late Hymnal hymnal;

  setUpAll(() {
    final data = jsonDecode(
      File('assets/data/himnario.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    hymnal = Hymnal(
      (data['songs'] as List)
          .map((s) => Song.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
    final en = jsonDecode(
      File('assets/data/himnario_en.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    hymnal.applyEnglish(en['songs'] as Map<String, dynamic>);
  });

  test('todos los cantos tienen título en inglés', () {
    expect(
      hymnal.songs.where((s) => s.titleEn == null).map((s) => s.id),
      isEmpty,
    );
  });

  test('traducción de la alabanza 1 alineada línea por línea', () {
    final s = hymnal.byId('a1')!;
    expect(s.hasTranslation, isTrue);
    for (final st in s.stanzas) {
      expect(st.en!.length, st.lines.length);
    }
    expect(hymnal.search('beautiful').map((x) => x.id), contains('a1'));
  });

  test('todas las letras están traducidas y alineadas', () {
    final conLetra = hymnal.songs.where((s) => s.hasLyrics);
    expect(conLetra.where((s) => !s.hasTranslation).map((s) => s.id), isEmpty);
    for (final s in conLetra) {
      for (final st in s.stanzas) {
        expect(st.en!.length, st.lines.length, reason: s.id);
      }
    }
    // Sin letra en el PDF: no hay traducción que mostrar.
    expect(hymnal.byId('a476')!.hasTranslation, isFalse);
  });

  test('carga alabanzas y estribillos', () {
    expect(hymnal.alabanzas.length, greaterThan(600));
    expect(hymnal.estribillos, isNotEmpty);
  });

  test('alabanza 1 tiene letra y audio', () {
    final s = hymnal.byId('a1')!;
    expect(s.title, startsWith('He aquí'));
    expect(s.hasAudio, isTrue);
    expect(s.stanzas.any((x) => x.isChorus), isTrue);
  });

  test('alabanzas sin audio no traen archivo', () {
    expect(hymnal.byId('a35')!.hasAudio, isFalse);
  });

  test('cada audio declarado existe en el asset pack', () {
    final dir = Directory('android/audio_pack/src/main/assets/audio');
    final files = dir.listSync().map((f) => f.uri.pathSegments.last).toSet();
    final missing = hymnal.songs
        .where((s) => s.hasAudio && !files.contains(s.audioFile))
        .map((s) => s.id)
        .toList();
    expect(missing, isEmpty);
  });

  test('búsqueda por número y por texto sin acentos', () {
    expect(hymnal.search('104').first.id, 'a104');
    expect(hymnal.search('porque el vive').map((s) => s.id), contains('a104'));
  });
}
