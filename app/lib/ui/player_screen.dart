import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../audio/player_service.dart';
import '../data/song.dart';
import 'song_screen.dart';
import '../l10n/strings.dart';
import 'theme.dart';
import 'widgets.dart';

void openPlayer(BuildContext context) {
  Navigator.of(context).push(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, _, _) => const PlayerScreen(),
      transitionsBuilder: (_, a, _, child) => SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  );
}

/// Reproductor a pantalla completa con fondo animado del color del canto.
class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final player = context.watch<PlayerService>();
    final song = player.current;
    if (song == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => Navigator.of(context).maybePop(),
      );
      return const Scaffold();
    }
    final cover = AppColors.coverFor(song);

    return Scaffold(
      body: GestureDetector(
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) > 600) Navigator.of(context).maybePop();
        },
        child: AnimatedBlobs(
          base: mix(cover, AppColors.bg, 0.45),
          colors: [
            mix(cover, Colors.white, 0.15),
            mix(cover, AppColors.accent, 0.3),
            mix(cover, Colors.white, 0.05),
          ],
          opacity: 0.85,
          running: player.playing,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                final art = (c.maxWidth - 48).clamp(200.0, 420.0);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: t.closePlayer,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 32,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                t.playingFrom,
                                style: jakarta(
                                  11,
                                  600,
                                  letterSpacing: 0.8,
                                  color: const Color(0xFFD5D3CC),
                                ),
                              ),
                              Text(t.section(song), style: jakarta(13, 800)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Center(
                      child: _BreathingArt(
                        song: song,
                        size: art,
                        playing: player.playing,
                      ),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                song.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: jakarta(22, 800, height: 1.2),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                t.kind(song),
                                style: jakarta(
                                  14,
                                  500,
                                  color: const Color(0xFFD5D3CC),
                                ),
                              ),
                            ],
                          ),
                        ),
                        FavoriteButton(song: song, size: 26),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _ProgressBar(player: player),
                    const SizedBox(height: 6),
                    _Controls(player: player),
                    const SizedBox(height: 22),
                    _LyricsCard(song: song),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _BreathingArt extends StatefulWidget {
  const _BreathingArt({
    required this.song,
    required this.size,
    required this.playing,
  });

  final Song song;
  final double size;
  final bool playing;

  @override
  State<_BreathingArt> createState() => _BreathingArtState();
}

class _BreathingArtState extends State<_BreathingArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2500),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _BreathingArt old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.playing && !_c.isAnimating) _c.repeat(reverse: true);
    if (!widget.playing && _c.isAnimating) {
      _c.animateTo(0, duration: const Duration(milliseconds: 400));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final s = widget.song;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.scale(
        scale: still ? 1 : 0.97 + 0.03 * Curves.easeInOut.transform(_c.value),
        child: child,
      ),
      child: Hero(
        tag: 'cover',
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: AppColors.coverFor(s),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: Color(0x73000000),
                blurRadius: 60,
                offset: Offset(0, 24),
              ),
            ],
          ),
          child: Stack(
            children: [
              Center(
                child: FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      s.isEstribillo ? 'E${s.numberLabel}' : s.numberLabel,
                      style: jakarta(
                        widget.size * 0.38,
                        800,
                        letterSpacing: -4,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 18,
                bottom: 16,
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/logo_white.png',
                      height: 26,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 8),
                    Text('El Buen Pastor', style: jakarta(12, 700)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.player});

  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snap) {
        final total = player.duration ?? Duration.zero;
        final pos = snap.data ?? Duration.zero;
        final max = total.inMilliseconds.toDouble();
        return Column(
          children: [
            SizedBox(
              height: 24,
              child: Slider(
                value: max > 0
                    ? pos.inMilliseconds.clamp(0, max).toDouble()
                    : 0,
                max: max > 0 ? max : 1,
                onChanged: max > 0
                    ? (v) => player.seek(Duration(milliseconds: v.round()))
                    : null,
                semanticFormatterCallback: (v) =>
                    formatDuration(Duration(milliseconds: v.round())),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatDuration(pos),
                    style: jakarta(12, 600, color: const Color(0xFFD5D3CC)),
                  ),
                  Text(
                    formatDuration(total),
                    style: jakarta(12, 600, color: const Color(0xFFD5D3CC)),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.player});

  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final loop = player.loopMode;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: player.shuffle ? t.shuffleOff : t.shuffleOn,
          onPressed: player.toggleShuffle,
          icon: Icon(
            Icons.shuffle_rounded,
            color: player.shuffle ? AppColors.accent : AppColors.text,
          ),
        ),
        IconButton(
          tooltip: t.previous,
          iconSize: 40,
          onPressed: player.previous,
          icon: const Icon(Icons.skip_previous_rounded),
        ),
        PlayPauseButton(
          playing: player.playing,
          onPressed: player.toggle,
          size: 72,
          background: AppColors.text,
          foreground: AppColors.bg,
        ),
        IconButton(
          tooltip: t.next,
          iconSize: 40,
          onPressed: player.next,
          icon: const Icon(Icons.skip_next_rounded),
        ),
        IconButton(
          tooltip: switch (loop) {
            LoopMode.off => t.repeatAll,
            LoopMode.all => t.repeatOne,
            LoopMode.one => t.repeatOff,
          },
          onPressed: player.cycleLoop,
          icon: Icon(
            loop == LoopMode.one
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            color: loop == LoopMode.off ? AppColors.text : AppColors.accent,
          ),
        ),
      ],
    );
  }
}

class _LyricsCard extends StatelessWidget {
  const _LyricsCard({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final preview = song.hasLyrics
        ? song.stanzas.first.lines.take(4).join('\n')
        : t.noLyricsShort;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0x47000000),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(t.lyrics, style: jakarta(15, 800))),
              if (song.hasLyrics)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.text,
                    foregroundColor: AppColors.bg,
                    textStyle: jakarta(13, 800),
                    minimumSize: const Size(0, 40),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => SongScreen(song: song)),
                  ),
                  child: Text(t.seeAll),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            preview,
            style: jakarta(
              song.hasLyrics ? 20 : 15,
              song.hasLyrics ? 800 : 500,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
