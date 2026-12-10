import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'audio/player_service.dart';
import 'data/song.dart';
import 'state/library.dart';
import 'ui/home.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PlayerService.initBackground();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.bg,
    ),
  );
  final results = await Future.wait([Hymnal.load(), Library.load()]);
  final hymnal = results[0] as Hymnal;
  final library = results[1] as Library;
  final player = PlayerService(hymnal)..lang = library.lang;
  library.addListener(() => player.lang = library.lang);
  await player.init();
  runApp(HimnarioApp(hymnal: hymnal, library: library, player: player));
}

class HimnarioApp extends StatelessWidget {
  const HimnarioApp({
    super.key,
    required this.hymnal,
    required this.library,
    required this.player,
  });

  final Hymnal hymnal;
  final Library library;
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: hymnal),
        ChangeNotifierProvider.value(value: library),
        ChangeNotifierProvider.value(value: player),
      ],
      child: MaterialApp(
        title: 'Himnario El Buen Pastor',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeShell(),
      ),
    );
  }
}
