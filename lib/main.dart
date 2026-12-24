import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:helper7/config.dart';
import 'package:helper7/data/remote.dart';
import 'package:helper7/data/store.dart';
import 'package:helper7/data/update.dart';
import 'package:helper7/screens/home.dart';
import 'package:helper7/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final f in ['Marcellus', 'AlegreyaSans']) {
      yield LicenseEntryWithLineBreaks([
        f,
      ], await rootBundle.loadString('assets/fonts/OFL-$f.txt'));
    }
  });
  final store = Store(
    await SharedPreferences.getInstance(),
    SupabaseRemote(url: supabaseUrl, key: supabaseKey),
  );
  runApp(HelperApp(store, Updater(const GitHubUpdateSource())));
}

class HelperApp extends StatefulWidget {
  const new(this.store, this.updater, {super.key});
  final Store store;
  final Updater updater;

  @override
  State<HelperApp> createState() => _HelperAppState();
}

class _HelperAppState extends State<HelperApp> {
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onResume: () => unawaited(widget.store.sync()),
    );
    unawaited(widget.store.sync());
    unawaited(widget.updater.check());
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '7Helper',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(night: false),
    home: HomeScreen(widget.store, widget.updater),
  );
}
