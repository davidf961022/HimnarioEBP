import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/song.dart';
import '../state/library.dart';
import 'mini_player.dart';
import 'settings_screen.dart';
import 'song_screen.dart';
import '../l10n/strings.dart';
import 'theme.dart';
import 'widgets.dart';

void openSong(BuildContext context, Song song) {
  context.read<Library>().markOpened(song.id);
  Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => SongScreen(song: song)));
}

/// Pantalla principal con barra inferior (Inicio, Buscar, Favoritos) y mini reproductor.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBlobs(
              colors: const [
                AppColors.accent,
                Color(0xFF2E5A7A),
                Color(0xFF4E3E7E),
              ],
              opacity: 0.22,
              child: IndexedStack(
                index: _tab,
                children: [
                  const HomeTab(),
                  SearchTab(active: _tab == 1),
                  const FavoritesTab(),
                ],
              ),
            ),
          ),
          // Degradado detrás de la hora y la batería para que la lista no se encime.
          const StatusBarScrim(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          ClipRect(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xD10D0E12),
                  border: Border(top: BorderSide(color: Color(0x0FFFFFFF))),
                ),
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    backgroundColor: Colors.transparent,
                    indicatorColor: AppColors.surfaceHi,
                    labelTextStyle: WidgetStateProperty.resolveWith(
                      (s) => jakarta(
                        11,
                        700,
                        color: s.contains(WidgetState.selected)
                            ? AppColors.text
                            : AppColors.textFaint,
                      ),
                    ),
                    iconTheme: WidgetStateProperty.resolveWith(
                      (s) => IconThemeData(
                        color: s.contains(WidgetState.selected)
                            ? AppColors.text
                            : AppColors.textFaint,
                      ),
                    ),
                  ),
                  child: NavigationBar(
                    height: 64,
                    selectedIndex: _tab,
                    onDestinationSelected: (i) => setState(() => _tab = i),
                    destinations: [
                      NavigationDestination(
                        icon: const Icon(Icons.home_outlined),
                        selectedIcon: const Icon(Icons.home_rounded),
                        label: t.home,
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.search_rounded),
                        label: t.search,
                      ),
                      NavigationDestination(
                        icon: const Icon(Icons.favorite_border_rounded),
                        selectedIcon: const Icon(Icons.favorite_rounded),
                        label: t.favorites,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Inicio ─────────────────────────────

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  SongKind _kind = SongKind.alabanza;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final hymnal = context.read<Hymnal>();
    final recents = context.select<Library, List<String>>((l) => l.recents);
    final list = _kind == SongKind.alabanza
        ? hymnal.alabanzas
        : hymnal.estribillos;
    final recentSongs = recents
        .map(hymnal.byId)
        .whereType<Song>()
        .take(6)
        .toList();
    final withAudio = list.where((s) => s.hasAudio).length;

    return ScrollToTop(
      controller: _scroll,
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverSafeArea(
            bottom: false,
            sliver: SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/logo_white.png',
                        height: 44,
                        semanticLabel: t.logoLabel,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.church,
                              style: jakarta(12, 500, color: AppColors.textDim),
                            ),
                            Text('El Buen Pastor', style: jakarta(16, 800)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: t.settings,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        ),
                        icon: const Icon(
                          Icons.translate_rounded,
                          color: AppColors.textDim,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    t.greeting(DateTime.now().hour),
                    style: jakarta(28, 800, letterSpacing: -0.6),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t.hymnalName,
                    style: jakarta(14, 500, color: AppColors.textDim),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _Chip(
                        label: '${t.alabanzas} · ${hymnal.alabanzas.length}',
                        selected: _kind == SongKind.alabanza,
                        onTap: () => setState(() => _kind = SongKind.alabanza),
                      ),
                      const SizedBox(width: 8),
                      _Chip(
                        label:
                            '${t.estribillos} · ${hymnal.estribillos.length}',
                        selected: _kind == SongKind.estribillo,
                        onTap: () =>
                            setState(() => _kind = SongKind.estribillo),
                      ),
                    ],
                  ),
                  if (recentSongs.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(t.recents, style: jakarta(18, 800)),
                    const SizedBox(height: 10),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.9,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final s in recentSongs) _RecentCard(song: s),
                      ],
                    ),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          _kind == SongKind.alabanza
                              ? t.allAlabanzas
                              : t.estribillos,
                          style: jakarta(18, 800),
                        ),
                      ),
                      Text(
                        t.withAudio(withAudio),
                        style: jakarta(12, 600, color: AppColors.textDim),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 0, 8, 160),
            sliver: SliverList.builder(
              itemCount: list.length,
              itemBuilder: (context, i) => SongTile(
                song: list[i],
                onTap: () => openSong(context, list[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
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
          color: selected ? AppColors.accent : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              label,
              style: jakarta(
                14,
                700,
                color: selected ? AppColors.onAccent : AppColors.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openSong(context, song),
        child: Row(
          children: [
            CoverArt(song: song, size: 56, radius: 0),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                song.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: jakarta(13, 700, height: 1.25),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Buscar ─────────────────────────────

class SearchTab extends StatefulWidget {
  const SearchTab({super.key, required this.active});

  final bool active;

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  String _q = '';

  @override
  void didUpdateWidget(covariant SearchTab old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _focus.requestFocus();
    if (!widget.active && old.active) _focus.unfocus();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final hymnal = context.read<Hymnal>();
    final results = _q.trim().isEmpty ? <Song>[] : hymnal.search(_q);
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Text(t.search, style: jakarta(28, 800, letterSpacing: -0.6)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              onChanged: (v) => setState(() => _q = v),
              textInputAction: TextInputAction.search,
              style: jakarta(16, 600),
              cursorColor: AppColors.accent,
              decoration: InputDecoration(
                hintText: t.searchHint,
                hintStyle: jakarta(15, 500, color: AppColors.textDim),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textDim,
                ),
                suffixIcon: _q.isEmpty
                    ? null
                    : IconButton(
                        tooltip: t.clear,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textDim,
                        ),
                        onPressed: () => setState(() {
                          _controller.clear();
                          _q = '';
                        }),
                      ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _q.trim().isEmpty
                ? _Hint(icon: Icons.music_note_rounded, text: t.searchEmpty)
                : results.isEmpty
                ? _Hint(icon: Icons.search_off_rounded, text: t.noResults(_q))
                : ScrollToTop(
                    controller: _scroll,
                    child: ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 4, 8, 160),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: results.length,
                      itemBuilder: (context, i) => SongTile(
                        song: results[i],
                        onTap: () => openSong(context, results[i]),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.textFaint),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: jakarta(14, 500, color: AppColors.textDim, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Favoritos ─────────────────────────────

class FavoritesTab extends StatefulWidget {
  const FavoritesTab({super.key});

  @override
  State<FavoritesTab> createState() => _FavoritesTabState();
}

class _FavoritesTabState extends State<FavoritesTab> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final hymnal = context.read<Hymnal>();
    context.watch<Library>();
    final favs = hymnal.songs
        .where((s) => context.read<Library>().isFavorite(s.id))
        .toList();
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(
              t.favorites,
              style: jakarta(28, 800, letterSpacing: -0.6),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              t.saved(favs.length),
              style: jakarta(13, 500, color: AppColors.textDim),
            ),
          ),
          Expanded(
            child: favs.isEmpty
                ? _Hint(
                    icon: Icons.favorite_border_rounded,
                    text: t.favoritesEmpty,
                  )
                : ScrollToTop(
                    controller: _scroll,
                    child: ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 0, 8, 160),
                      itemCount: favs.length,
                      itemBuilder: (context, i) => SongTile(
                        song: favs[i],
                        onTap: () => openSong(context, favs[i]),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
