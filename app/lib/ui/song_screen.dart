import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../audio/player_service.dart';
import '../data/song.dart';
import '../state/library.dart';
import 'mini_player.dart';
import '../l10n/strings.dart';
import 'theme.dart';
import 'widgets.dart';

/// Letra del canto. El botón de reproducir y el mini reproductor solo aparecen si hay audio.
class SongScreen extends StatefulWidget {
  const SongScreen({super.key, required this.song});

  final Song song;

  @override
  State<SongScreen> createState() => _SongScreenState();
}

class _SongScreenState extends State<SongScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final song = widget.song;
    final font = context.select<Library, double>((l) => l.fontSize);
    final player = context.watch<PlayerService>();
    final cover = AppColors.coverFor(song);
    final playingThis = player.isPlayingSong(song);
    final mode = context.select<Library, LyricsMode>((l) => l.lyricsMode);
    // Sin traducción se muestra el español, aunque se haya elegido inglés.
    final shown = song.hasTranslation ? mode : LyricsMode.spanish;

    return Scaffold(
      body: AnimatedBlobs(
        colors: [
          cover,
          mix(cover, AppColors.accent, 0.25),
          mix(cover, AppColors.bg, 0.3),
        ],
        opacity: 0.45,
        child: ScrollToTop(
          controller: _scroll,
          threshold: 500,
          child: CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverAppBar(
                pinned: true,
                scrolledUnderElevation: 0,
                surfaceTintColor: Colors.transparent,
                // Transparente arriba; se oscurece al pasar la letra por debajo.
                backgroundColor: WidgetStateColor.resolveWith(
                  (s) => s.contains(WidgetState.scrolledUnder)
                      ? AppColors.bg
                      : Colors.transparent,
                ),
                leading: IconButton(
                  tooltip: t.back,
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                centerTitle: true,
                title: Text(
                  t.kind(song),
                  style: jakarta(14, 700, color: const Color(0xFFC9C9D1)),
                ),
                actions: [
                  if (song.hasLyrics)
                    PopupMenuButton<LyricsMode>(
                      tooltip: t.lyricsLanguage,
                      initialValue: mode,
                      color: AppColors.surface,
                      icon: const Icon(Icons.translate_rounded, size: 22),
                      onSelected: context.read<Library>().setLyricsMode,
                      itemBuilder: (_) => [
                        for (final m in LyricsMode.values)
                          CheckedPopupMenuItem(
                            value: m,
                            checked: m == mode,
                            child: Text(
                              t.lyricsMode(m),
                              style: jakarta(15, 600),
                            ),
                          ),
                      ],
                    ),
                  IconButton(
                    tooltip: t.smallerText,
                    onPressed: font <= Library.minFont
                        ? null
                        : () => context.read<Library>().changeFont(-2),
                    icon: Text('A−', style: jakarta(14, 800)),
                  ),
                  IconButton(
                    tooltip: t.biggerText,
                    onPressed: font >= Library.maxFont
                        ? null
                        : () => context.read<Library>().changeFont(2),
                    icon: Text('A+', style: jakarta(19, 800)),
                  ),
                ],
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                sliver: SliverList.list(
                  children: [
                    CoverArt(song: song, size: 76, radius: 14, showEq: false),
                    const SizedBox(height: 16),
                    Text(
                      song.title,
                      style: jakarta(
                        28,
                        800,
                        height: 1.15,
                        letterSpacing: -0.6,
                      ),
                    ),
                    if (mode != LyricsMode.spanish && song.titleEn != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        song.titleEn!,
                        style: jakarta(
                          17,
                          500,
                          color: AppColors.translation,
                        ).copyWith(fontStyle: FontStyle.italic),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          song.hasAudio
                              ? Icons.headphones_rounded
                              : Icons.notes_rounded,
                          size: 16,
                          color: AppColors.textDim,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            song.hasAudio ? t.hasAudioLabel : t.lyricsOnly,
                            style: jakarta(13, 600, color: AppColors.textDim),
                          ),
                        ),
                        FavoriteButton(song: song, size: 24),
                        if (song.hasAudio) ...[
                          const SizedBox(width: 6),
                          PlayPauseButton(
                            playing: playingThis,
                            onPressed: () => playingThis
                                ? player.toggle()
                                : player.play(song),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 22),
                  ],
                ),
              ),
              if (song.hasLyrics &&
                  mode != LyricsMode.spanish &&
                  !song.hasTranslation)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
                    child: _Note(
                      icon: Icons.translate_rounded,
                      text: t.noTranslationYet,
                    ),
                  ),
                ),
              if (song.hasLyrics)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                  sliver: SliverList.separated(
                    itemCount: song.stanzas.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 22),
                    itemBuilder: (context, i) => _StanzaView(
                      stanza: song.stanzas[i],
                      fontSize: font,
                      mode: shown,
                    ),
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.chorusBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        t.noLyrics,
                        style: jakarta(
                          14,
                          500,
                          color: AppColors.textDim,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              if (shown != LyricsMode.spanish)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
                    child: _Note(
                      icon: Icons.info_outline_rounded,
                      text: t.translationNote,
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 140)),
            ],
          ),
        ),
      ),
      // Sin audio, sin reproductor.
      bottomNavigationBar: song.hasAudio
          ? const SafeArea(top: false, child: MiniPlayer())
          : null,
    );
  }
}

class _StanzaView extends StatelessWidget {
  const _StanzaView({
    required this.stanza,
    required this.fontSize,
    required this.mode,
  });

  final Stanza stanza;
  final double fontSize;
  final LyricsMode mode;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final chorus = stanza.isChorus;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          chorus ? t.chorus : t.verse(stanza.label),
          style: jakarta(
            12,
            800,
            letterSpacing: 1,
            color: chorus ? AppColors.accent : AppColors.textFaint,
          ),
        ),
        const SizedBox(height: 8),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 180),
          style: jakarta(
            fontSize,
            700,
            height: 1.45,
            color: chorus ? const Color(0xFFFFF6E2) : AppColors.text,
          ),
          child: switch (mode) {
            LyricsMode.spanish => Text(stanza.text),
            LyricsMode.english => Text(stanza.en!.join('\n')),
            LyricsMode.both => _Bilingual(stanza: stanza, fontSize: fontSize),
          },
        ),
      ],
    );
    if (!chorus) return body;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.chorusBg.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: body,
    );
  }
}

/// Cada línea en español con su traducción al inglés debajo, más pequeña y en cursiva.
class _Bilingual extends StatelessWidget {
  const _Bilingual({required this.stanza, required this.fontSize});

  final Stanza stanza;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final enStyle = jakarta(
      fontSize * 0.78,
      500,
      height: 1.35,
      color: AppColors.translation,
    ).copyWith(fontStyle: FontStyle.italic);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < stanza.lines.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stanza.lines[i]),
                Text(stanza.en![i], style: enStyle),
              ],
            ),
          ),
      ],
    );
  }
}

/// Aviso discreto (traducción pendiente, nota de traducción).
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textDim),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: jakarta(12.5, 500, color: AppColors.textDim, height: 1.45),
          ),
        ),
      ],
    );
  }
}
