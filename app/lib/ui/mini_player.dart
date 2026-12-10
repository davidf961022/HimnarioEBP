import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../audio/player_service.dart';
import 'player_screen.dart';
import '../l10n/strings.dart';
import 'theme.dart';
import 'widgets.dart';

/// Barra compacta con el canto que suena. No aparece si no hay nada cargado.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final player = context.watch<PlayerService>();
    final song = player.current;
    // Column(min) evita que la barra se estire cuando el Scaffold le da todo el alto
    // (como pasa en bottomNavigationBar).
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: song == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                  child: Material(
                    color: AppColors.coverFor(song),
                    borderRadius: BorderRadius.circular(10),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => openPlayer(context),
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
                            child: Row(
                              children: [
                                Hero(
                                  tag: 'cover',
                                  child: CoverArt(
                                    song: song,
                                    size: 42,
                                    radius: 6,
                                    showEq: false,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        song.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: jakarta(14, 700),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          if (player.playing) ...[
                                            const Equalizer(
                                              height: 11,
                                              color: Color(0xFFD5D3CC),
                                            ),
                                            const SizedBox(width: 6),
                                          ],
                                          Text(
                                            t.kind(song),
                                            style: jakarta(
                                              12,
                                              500,
                                              color: const Color(0xFFE2E0DA),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: player.playing ? t.pause : t.play,
                                  onPressed: player.toggle,
                                  icon: Icon(
                                    player.playing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 28,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: 8,
                            right: 8,
                            bottom: 0,
                            child: StreamBuilder<Duration>(
                              stream: player.positionStream,
                              builder: (context, snap) {
                                final total =
                                    player.duration?.inMilliseconds ?? 0;
                                final pos = snap.data?.inMilliseconds ?? 0;
                                return LinearProgressIndicator(
                                  value: total > 0
                                      ? (pos / total).clamp(0.0, 1.0)
                                      : 0,
                                  minHeight: 2,
                                  backgroundColor: const Color(0x33FFFFFF),
                                  color: AppColors.text,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
