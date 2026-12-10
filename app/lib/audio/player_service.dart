import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../data/song.dart';
import '../l10n/strings.dart';

/// Reproduce los audios incluidos en la app.
///
/// * Android: los audios viajan en el asset pack `audio_pack` (instalado junto con la app),
///   que Android expone como assets nativos: `file:///android_asset/audio/a001.m4a`
///   (no se usa `asset:///` porque just_audio lo trata como asset de Flutter).
/// * iOS: los audios son un recurso del bundle (carpeta `audio`), se leen como archivo.
class PlayerService extends ChangeNotifier {
  PlayerService(this.hymnal) {
    _subs.add(_player.sequenceStateStream.listen((_) => notifyListeners()));
    _subs.add(_player.playerStateStream.listen((_) => notifyListeners()));
  }

  static const _bundleChannel = MethodChannel('ebp/bundle');

  final Hymnal hymnal;
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription> _subs = [];
  String? _iosBundlePath;

  /// Idioma de la interfaz ('es' / 'en'), para el texto de la notificación.
  String lang = 'es';

  static Future<void> initBackground() => JustAudioBackground.init(
    androidNotificationChannelId: 'com.elbuenpastor.himnario.audio',
    androidNotificationChannelName: 'Himnario EBP',
    androidNotificationOngoing: true,
  );

  Future<void> init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    if (Platform.isIOS) {
      _iosBundlePath = await _bundleChannel.invokeMethod<String>(
        'resourcePath',
      );
    }
  }

  AudioPlayer get player => _player;
  bool get playing => _player.playing;
  Stream<Duration> get positionStream => _player.positionStream;
  Duration? get duration => _player.duration;

  Song? get current {
    final tag = _player.sequenceState.currentSource?.tag;
    return tag is MediaItem ? hymnal.byId(tag.id) : null;
  }

  bool isCurrent(Song s) => current?.id == s.id;
  bool isPlayingSong(Song s) => isCurrent(s) && playing;

  Uri _uriFor(String file) {
    if (Platform.isIOS) return Uri.file('$_iosBundlePath/audio/$file');
    return Uri.parse('file:///android_asset/audio/$file');
  }

  AudioSource _sourceFor(Song s) => AudioSource.uri(
    _uriFor(s.audioFile!),
    tag: MediaItem(
      id: s.id,
      title: s.title,
      album: S.forLang(lang).kind(s),
      artist: 'El Buen Pastor',
    ),
  );

  /// Reproduce [song] con la sección completa (alabanzas o estribillos con audio) como cola,
  /// para que "siguiente" y "anterior" funcionen como en un álbum.
  Future<void> play(Song song) async {
    if (!song.hasAudio) return;
    if (isCurrent(song)) {
      if (!playing) await _player.play();
      return;
    }
    final queue = (song.isEstribillo ? hymnal.estribillos : hymnal.alabanzas)
        .where((s) => s.hasAudio)
        .toList();
    final index = queue.indexWhere((s) => s.id == song.id);
    try {
      await _player.setAudioSources(
        queue.map(_sourceFor).toList(),
        initialIndex: index,
        preload: true,
      );
      await _player.play();
    } on PlayerException catch (e) {
      debugPrint('No se pudo reproducir ${song.id}: ${e.message}');
    }
  }

  Future<void> toggle() => playing ? _player.pause() : _player.play();
  Future<void> next() =>
      _player.hasNext ? _player.seekToNext() : Future.value();
  Future<void> previous() async {
    if (_player.position > const Duration(seconds: 3) || !_player.hasPrevious) {
      await _player.seek(Duration.zero);
    } else {
      await _player.seekToPrevious();
    }
  }

  Future<void> seek(Duration d) => _player.seek(d);

  bool get shuffle => _player.shuffleModeEnabled;
  LoopMode get loopMode => _player.loopMode;

  Future<void> toggleShuffle() async {
    final on = !shuffle;
    if (on) await _player.shuffle();
    await _player.setShuffleModeEnabled(on);
    notifyListeners();
  }

  Future<void> cycleLoop() async {
    const order = [LoopMode.off, LoopMode.all, LoopMode.one];
    await _player.setLoopMode(
      order[(order.indexOf(loopMode) + 1) % order.length],
    );
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
