import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../audio/player_service.dart';
import '../data/song.dart';
import '../state/library.dart';
import '../l10n/strings.dart';
import 'theme.dart';

/// Portada de color con el número grande (o ecualizador si está sonando).
class CoverArt extends StatelessWidget {
  const CoverArt({
    super.key,
    required this.song,
    this.size = 48,
    this.radius = 8,
    this.showEq = true,
  });

  final Song song;
  final double size;
  final double radius;
  final bool showEq;

  @override
  Widget build(BuildContext context) {
    final playing =
        showEq &&
        context.select<PlayerService, bool>((p) => p.isPlayingSong(song));
    final label = song.isEstribillo ? 'E${song.numberLabel}' : song.numberLabel;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.coverFor(song),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: playing
          ? Equalizer(height: size * 0.34)
          : Text(
              label,
              maxLines: 1,
              style: jakarta(
                size * (label.length > 3 ? 0.27 : 0.32),
                800,
                letterSpacing: -0.5,
              ),
            ),
    );
  }
}

/// Tres barritas animadas, como en las apps de música.
class Equalizer extends StatefulWidget {
  const Equalizer({super.key, this.height = 16, this.color = AppColors.text});

  final double height;
  final Color color;

  @override
  State<Equalizer> createState() => _EqualizerState();
}

class _EqualizerState extends State<Equalizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(3, (i) {
          final t = still
              ? 0.6
              : (math.sin((_c.value + i * 0.28) * 2 * math.pi) + 1) / 2;
          return Container(
            width: 3,
            height: widget.height * (0.25 + 0.75 * t),
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }
}

/// Manchas de color difuminadas que se mueven despacio detrás del contenido.
class AnimatedBlobs extends StatefulWidget {
  const AnimatedBlobs({
    super.key,
    required this.colors,
    this.base = AppColors.bg,
    this.opacity = 0.5,
    this.running = true,
    this.child,
  });

  final List<Color> colors;
  final Color base;
  final double opacity;
  final bool running;
  final Widget? child;

  @override
  State<AnimatedBlobs> createState() => _AnimatedBlobsState();
}

class _AnimatedBlobsState extends State<AnimatedBlobs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  );

  @override
  void initState() {
    super.initState();
    if (widget.running) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant AnimatedBlobs old) {
    super.didUpdateWidget(old);
    if (widget.running && !_c.isAnimating) _c.repeat();
    if (!widget.running && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 800),
            color: widget.base,
          ),
        ),
        Positioned.fill(
          child: RepaintBoundary(
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: 70,
                sigmaY: 70,
                tileMode: TileMode.decal,
              ),
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => CustomPaint(
                  painter: _BlobPainter(
                    still ? 0.15 : _c.value,
                    widget.colors,
                    widget.opacity,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.child != null) Positioned.fill(child: widget.child!),
      ],
    );
  }
}

class _BlobPainter extends CustomPainter {
  _BlobPainter(this.t, this.colors, this.opacity);

  final double t;
  final List<Color> colors;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final a = t * 2 * math.pi;
    final w = size.width, h = size.height;
    final blobs = [
      (
        Offset(
          w * 0.15 + math.sin(a) * w * 0.18,
          h * 0.12 + math.cos(a) * h * 0.08,
        ),
        w * 0.55,
      ),
      (
        Offset(
          w * 0.9 + math.cos(a * 2) * w * 0.15,
          h * 0.42 + math.sin(a) * h * 0.1,
        ),
        w * 0.48,
      ),
      (
        Offset(
          w * 0.35 + math.sin(a * 3) * w * 0.12,
          h * 0.95 + math.cos(a * 2) * h * 0.05,
        ),
        w * 0.45,
      ),
    ];
    for (var i = 0; i < blobs.length; i++) {
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(
          alpha: opacity * (i == 2 ? 0.8 : 1),
        );
      canvas.drawCircle(blobs[i].$1, blobs[i].$2, paint);
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      old.t != t || old.opacity != opacity || old.colors != colors;
}

/// Corazón para marcar favoritos.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.song, this.size = 22});

  final Song song;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final fav = context.select<Library, bool>((l) => l.isFavorite(song.id));
    return IconButton(
      tooltip: fav ? t.removeFavorite : t.addFavorite,
      onPressed: () => context.read<Library>().toggleFavorite(song.id),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
        child: Icon(
          fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          key: ValueKey(fav),
          size: size,
          color: fav ? AppColors.accent : AppColors.textDim,
        ),
      ),
    );
  }
}

/// Fila de la lista de cantos.
class SongTile extends StatelessWidget {
  const SongTile({super.key, required this.song, required this.onTap});

  final Song song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final current = context.select<PlayerService, bool>(
      (p) => p.isCurrent(song),
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 0, 6),
        child: Row(
          children: [
            CoverArt(song: song),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: jakarta(
                      15,
                      700,
                      color: current ? AppColors.accent : AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (song.hasAudio) ...[
                        const Icon(
                          Icons.headphones_rounded,
                          size: 13,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Flexible(
                        child: Text(
                          _subtitle(t, song),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: jakarta(12, 500, color: AppColors.textDim),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            FavoriteButton(song: song, size: 20),
          ],
        ),
      ),
    );
  }

  /// En inglés muestra el título traducido (si existe); en español, si tiene letra/audio.
  static String _subtitle(S t, Song s) =>
      t.isEn && s.titleEn != null ? s.titleEn! : t.status(s);
}

/// Botón circular de reproducir/pausar.
class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({
    super.key,
    required this.playing,
    required this.onPressed,
    this.size = 56,
    this.background = AppColors.accent,
    this.foreground = AppColors.onAccent,
  });

  final bool playing;
  final VoidCallback onPressed;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    return Semantics(
      button: true,
      label: playing ? t.pause : t.play,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                key: ValueKey(playing),
                color: foreground,
                size: size * 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String formatDuration(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

/// Envuelve una lista y muestra un botón flotante "Arriba" (con efecto pop) cuando
/// el usuario ya bajó un buen tramo. Al tocarlo vuelve suavemente al inicio.
///
/// Respeta el espacio de la barra inferior y del mini reproductor (padding inferior
/// del MediaQuery cuando el Scaffold usa `extendBody`).
class ScrollToTop extends StatefulWidget {
  const ScrollToTop({
    super.key,
    required this.controller,
    required this.child,
    this.threshold = 700,
  });

  final ScrollController controller;
  final Widget child;

  /// Píxeles desplazados a partir de los cuales aparece el botón.
  final double threshold;

  @override
  State<ScrollToTop> createState() => _ScrollToTopState();
}

class _ScrollToTopState extends State<ScrollToTop> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant ScrollToTop old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onScroll);
      widget.controller.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    final c = widget.controller;
    final show = c.hasClients && c.offset > widget.threshold;
    if (show != _visible) setState(() => _visible = show);
  }

  Future<void> _goTop() async {
    final c = widget.controller;
    if (!c.hasClients) return;
    // Para listas muy largas, salta cerca del inicio y termina con animación.
    final far = c.offset > 6000;
    if (far) c.jumpTo(1200);
    await c.animateTo(
      0,
      duration: Duration(milliseconds: far ? 450 : 600),
      curve: Curves.easeOutCubic,
    );
    // La lista puede corregir su posición al medir filas nuevas: asegura el tope exacto.
    if (c.hasClients && c.offset != 0) {
      await c.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        widget.child,
        Positioned(
          right: 16,
          bottom: bottom + 16,
          child: IgnorePointer(
            ignoring: !_visible,
            child: AnimatedScale(
              scale: _visible ? 1 : 0.4,
              duration: Duration(milliseconds: reduce ? 0 : 320),
              curve: _visible ? Curves.elasticOut : Curves.easeIn,
              child: AnimatedOpacity(
                opacity: _visible ? 1 : 0,
                duration: Duration(milliseconds: reduce ? 0 : 180),
                child: Semantics(
                  button: true,
                  label: t.toTopLabel,
                  child: Material(
                    color: AppColors.accent,
                    shape: const StadiumBorder(),
                    elevation: 6,
                    shadowColor: Colors.black54,
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: _goTop,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 18, 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.arrow_upward_rounded,
                              size: 20,
                              color: AppColors.onAccent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              t.toTop,
                              style: jakarta(
                                14,
                                800,
                                color: AppColors.onAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Degradado oscuro detrás de la barra de estado del sistema (hora, batería),
/// para que el contenido que pasa por debajo no se encime con los íconos.
class StatusBarScrim extends StatelessWidget {
  const StatusBarScrim({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    if (top == 0) return const SizedBox.shrink();
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: top + 28,
      child: const IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.55, 1],
              colors: [Color(0xF20D0E12), Color(0xCC0D0E12), Color(0x000D0E12)],
            ),
          ),
        ),
      ),
    );
  }
}
