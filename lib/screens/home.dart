import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:helper7/data/store.dart';
import 'package:helper7/data/update.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/screens/duel.dart';
import 'package:helper7/screens/history.dart';
import 'package:helper7/screens/options.dart';
import 'package:helper7/screens/score.dart';
import 'package:helper7/screens/setup.dart';
import 'package:helper7/screens/stats.dart';
import 'package:helper7/theme.dart';
import 'package:helper7/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

Future<void> push(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

class HomeScreen extends StatelessWidget {
  const new(this.store, this.updater, {super.key});
  final Store store;
  final Updater updater;

  Future<void> _new(BuildContext context, GameKind kind) async {
    if (store.draft != null) {
      final ok = await confirm(
        context,
        title: 'Une partie est en cours',
        body: 'La remplacer effacera les points déjà saisis.',
        action: 'Remplacer',
      );
      if (!ok || !context.mounted) return;
    }
    await push(context, SetupScreen(store, kind));
  }

  void _resume(BuildContext context) {
    final g = store.draft!.copy();
    unawaited(
      push(
        context,
        g.kind == GameKind.duel ? DuelScreen(store, g) : ScoreScreen(store, g),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, updater]),
    builder: (context, _) {
      final last = store.games.firstOrNull;
      return Theme(
        data: buildTheme(night: true),
        child: Scaffold(
          backgroundColor: C.deep,
          body: Column(
            children: [
              Expanded(
                child: _Panel(
                  art: 'assets/svg/jour.svg',
                  title: '7 Wonders',
                  subtitle: 'De 3 à 7 cités',
                  action: 'Compter une partie',
                  color: C.sun,
                  fg: C.ink,
                  button: C.moon,
                  top: MediaQuery.paddingOf(context).top,
                  onTap: () => _new(context, GameKind.wonders),
                ),
              ),
              Container(height: 8, color: C.gold),
              Expanded(
                child: _Panel(
                  art: 'assets/svg/nuit.svg',
                  title: 'Duel',
                  subtitle: 'Deux cités face à face',
                  action: 'Compter un duel',
                  color: C.night,
                  fg: C.moon,
                  button: C.gold,
                  onTap: () => _new(context, GameKind.duel),
                ),
              ),
              if (updater.hasUpdate)
                Material(
                  color: C.gold,
                  child: InkWell(
                    onTap: () => push(context, OptionsScreen(store, updater)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.system_update, color: C.ink),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Nouvelle version ${updater.release!.version} disponible',
                              style: strong.copyWith(
                                fontSize: 17,
                                color: C.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: store.draft != null
                            ? TextButton.icon(
                                style: TextButton.styleFrom(
                                  alignment: Alignment.centerLeft,
                                ),
                                onPressed: () => _resume(context),
                                icon: const Icon(Icons.play_arrow),
                                label: Text(
                                  'Reprendre : ${store.draft!.kind.label}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              )
                            : TextButton.icon(
                                style: TextButton.styleFrom(
                                  alignment: Alignment.centerLeft,
                                ),
                                onPressed: () =>
                                    push(context, HistoryScreen(store)),
                                icon: const Icon(Icons.history),
                                label: Text(
                                  last == null ? 'Historique' : headline(last),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                      ),
                      if (store.draft != null)
                        QuitButton(store, store.draft!.id),
                      if (store.draft != null)
                        IconButton(
                          tooltip: 'Historique',
                          icon: const Icon(Icons.history),
                          onPressed: () => push(context, HistoryScreen(store)),
                        ),
                      IconButton(
                        tooltip: 'Statistiques',
                        icon: const Icon(Icons.bar_chart),
                        onPressed: () => push(context, StatsScreen(store)),
                      ),
                      IconButton(
                        tooltip: 'Options',
                        icon: Badge(
                          isLabelVisible:
                              updater.hasUpdate ||
                              store.code == null ||
                              store.syncState == SyncState.wrongCode,
                          child: const Icon(Icons.settings),
                        ),
                        onPressed: () =>
                            push(context, OptionsScreen(store, updater)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Panel extends StatelessWidget {
  const new({
    required this.art,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.color,
    required this.fg,
    required this.button,
    required this.onTap,
    this.top = 0,
  });
  final String art;
  final String title;
  final String subtitle;
  final String action;
  final Color color;
  final Color fg;
  final Color button;
  final VoidCallback onTap;
  final double top;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$title, $subtitle. $action',
    excludeSemantics: true,
    child: Material(
      color: color,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            art,
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
          ),
          InkWell(onTap: onTap),
          IgnorePointer(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, top + 20, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: FittedBox(
                      alignment: Alignment.topLeft,
                      fit: BoxFit.scaleDown,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: display.copyWith(fontSize: 44, color: fg),
                          ),
                          Text(
                            subtitle,
                            style: strong.copyWith(fontSize: 18, color: fg),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: button,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      action,
                      style: strong.copyWith(fontSize: 18, color: C.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
