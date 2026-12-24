import 'package:helper7/data/store.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/screens/home.dart';
import 'package:helper7/screens/result.dart';
import 'package:helper7/screens/stats.dart';
import 'package:helper7/theme.dart';
import 'package:helper7/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

/// Victoires par prénom. Une victoire partagée compte pour chacun.
Map<String, int> winsByName(Iterable<Game> games) {
  final wins = <String, int>{};
  for (final g in games) {
    for (final p in g.players) {
      wins.putIfAbsent(p.name, () => 0);
    }
    for (final i in outcomeOf(g).winners) {
      wins.update(g.players[i].name, (n) => n + 1);
    }
  }
  return Map.fromEntries(
    wins.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
  );
}

class HistoryScreen extends StatefulWidget {
  const new(this.store, {super.key});
  final Store store;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // `null` : toutes les parties.
  GameKind? _kind = GameKind.wonders;

  @override
  Widget build(BuildContext context) => Theme(
    data: buildTheme(night: false),
    child: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final games = widget.store.games
            .where((g) => _kind == null || g.kind == _kind)
            .toList();
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: widget.store.sync,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  bottom: 24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: BackArrow(),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                    child: Text(
                      'Parties jouées',
                      style: display.copyWith(fontSize: 34),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final k in [...GameKind.values, null])
                          Choice(
                            label: k?.label ?? 'Toutes',
                            radio: true,
                            selected: _kind == k,
                            onTap: () => setState(() => _kind = k),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (games.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        _kind == GameKind.duel
                            ? 'Aucun duel pour l’instant. Compte un duel depuis l’accueil, il apparaîtra ici.'
                            : 'Aucune partie pour l’instant. Compte une partie depuis l’accueil, elle apparaîtra ici.',
                        style: const TextStyle(fontSize: 18),
                      ),
                    )
                  else ...[
                    _Wins(winsByName(games)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            push(context, StatsScreen(widget.store)),
                        icon: const Icon(Icons.bar_chart),
                        label: const Text('Voir les statistiques'),
                      ),
                    ),
                    for (final g in games)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: _Tile(
                          game: g,
                          onTap: () => push(
                            context,
                            ResultScreen(widget.store, g, saved: true),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _Wins extends StatelessWidget {
  const new(this.wins);
  final Map<String, int> wins;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Victoires', style: display.copyWith(fontSize: 24)),
        const SizedBox(height: 6),
        for (final e in wins.entries.take(6))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    e.key,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text('${e.value}', style: display.copyWith(fontSize: 24)),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const new({required this.game, required this.onTap});
  final Game game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duel = game.kind == GameKind.duel;
    final fg = duel ? C.moon : C.ink;
    final scores = [
      for (final i in ranking(game))
        '${game.players[i].name} ${signed(totalFor(game, i))}',
    ].join(', ');
    return Material(
      color: duel ? C.night : C.paper,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: fg),
            child: Row(
              children: [
                GlyphIcon(
                  duel ? Glyph.swords : Glyph.pyramid,
                  color: duel ? C.gold : C.clay,
                  size: 34,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline(game),
                        style: strong.copyWith(fontSize: 19),
                      ),
                      Text(
                        outcomeOf(game).supremacy == null
                            ? scores
                            : subline(game),
                      ),
                      if (game.note.isNotEmpty)
                        Text(
                          game.note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                      Text(
                        frenchDateTime(game.playedAt),
                        style: const TextStyle(fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
