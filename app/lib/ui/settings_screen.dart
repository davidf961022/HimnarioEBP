import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/song.dart';
import '../l10n/strings.dart';
import '../state/library.dart';
import 'theme.dart';
import 'widgets.dart';

/// Idioma de la app, idioma de la letra y tamaño de letra.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final lib = context.watch<Library>();
    final hymnal = context.read<Hymnal>();
    final withLyrics = hymnal.songs.where((s) => s.hasLyrics).length;
    final translated = hymnal.songs.where((s) => s.hasTranslation).length;

    return Scaffold(
      body: AnimatedBlobs(
        colors: const [AppColors.accent, Color(0xFF2E5A7A), Color(0xFF4E3E7E)],
        opacity: 0.18,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: Colors.transparent,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                tooltip: t.back,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: Text(t.settings, style: jakarta(18, 800)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              sliver: SliverList.list(
                children: [
                  _Header(t.appLanguage),
                  Row(
                    children: [
                      Expanded(
                        child: _Choice(
                          label: 'Español',
                          selected: lib.lang == 'es',
                          onTap: () => lib.setLang('es'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Choice(
                          label: 'English',
                          selected: lib.lang == 'en',
                          onTap: () => lib.setLang('en'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  _Header(t.lyricsSection),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        for (final m in LyricsMode.values)
                          Expanded(
                            child: _Segment(
                              label: t.lyricsMode(m),
                              selected: lib.lyricsMode == m,
                              onTap: () => lib.setLyricsMode(m),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    t.lyricsHelp,
                    style: jakarta(
                      13,
                      500,
                      color: AppColors.textDim,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.translatedCount(translated, withLyrics),
                    style: jakarta(
                      13,
                      700,
                      color: AppColors.translation,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 28),
                  _Header(t.textSize),
                  Container(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              tooltip: t.smallerText,
                              onPressed: lib.fontSize <= Library.minFont
                                  ? null
                                  : () => lib.changeFont(-2),
                              icon: Text('A−', style: jakarta(15, 800)),
                            ),
                            Expanded(
                              child: Text(
                                '${lib.fontSize.round()}',
                                textAlign: TextAlign.center,
                                style: jakarta(
                                  14,
                                  700,
                                  color: AppColors.textDim,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: t.biggerText,
                              onPressed: lib.fontSize >= Library.maxFont
                                  ? null
                                  : () => lib.changeFont(2),
                              icon: Text('A+', style: jakarta(20, 800)),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: jakarta(lib.fontSize, 700, height: 1.4),
                            child: const Text(
                              'He aquí que tu eres hermoso',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: jakarta(12, 800, letterSpacing: 1.1, color: AppColors.textDim),
      ),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? const Color(0xFF2A2418) : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? AppColors.accent : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  const Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(label, style: jakarta(15, selected ? 800 : 700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: SizedBox(
            height: 42,
            child: Center(
              child: Text(
                label,
                style: jakarta(
                  14,
                  selected ? 800 : 700,
                  color: selected ? AppColors.onAccent : AppColors.textDim,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
