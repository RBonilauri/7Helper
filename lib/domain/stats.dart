import 'dart:math';

import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/score.dart';

/// « raf » et « Raf  » sont la même personne.
String playerKey(String name) => name.trim().toLowerCase();

/// Nombre de parties à partir duquel un style de jeu a un sens.
const minGamesForStyle = 3;

class StatsFilter {
  const new({
    required this.kind,
    this.baseOnly = false,
    this.expansion,
    this.hidden = const {},
  });

  final GameKind kind;
  final bool baseOnly;
  final Expansion? expansion;

  /// Clés des joueurs masqués. Leurs points servent encore de comparaison
  /// pour les autres, mais ils n'ont ni record ni ligne.
  final Set<String> hidden;

  bool accepts(Game g) =>
      g.kind == kind &&
      (!baseOnly || g.expansions.isEmpty) &&
      (expansion == null || g.expansions.contains(expansion));

  bool shows(String name) => !hidden.contains(playerKey(name));
}

/// Parties jouées et gagnées, avec le total des points comptés.
class Tally {
  int games = 0;
  int wins = 0;
  int _scored = 0;
  int _points = 0;

  double? get average => _scored == 0 ? null : _points / _scored;
  double get rate => games == 0 ? 0 : wins / games;

  void add({required bool won, int? points}) {
    games++;
    if (won) wins++;
    if (points != null) {
      _scored++;
      _points += points;
    }
  }
}

/// Un maximum et toutes les fois où il a été atteint.
class Best {
  int? points;
  final List<(Game, int)> holders = [];

  void offer(int value, Game g, int player) {
    if (points != null && value < points!) return;
    if (points == null || value > points!) holders.clear();
    points = value;
    holders.add((g, player));
  }

  /// La première partie où le record a été atteint.
  Game get game => holders.first.$1;
  String get names =>
      joinNames({for (final (g, p) in holders) g.players[p].name});
}

class PlayerStats {
  new(this.key, this.name);
  final String key;
  String name;

  final Tally all = Tally();
  final Best best = Best();
  final Map<Category, Best> bestBy = {};
  final Map<Wonder, Tally> wonders = {};

  /// `null` : le jeu de base, sans extension.
  final Map<Expansion?, Tally> expansions = {};
  final Map<Supremacy, int> supremacies = {};

  final Map<Category, List<int>> _own = {};
  final Map<Category, List<double>> _gaps = {};

  /// Parties allées jusqu'au décompte.
  int get scored => best.points == null ? 0 : all._scored;

  double average(Category c) => _mean(_own[c]!);

  /// Écart moyen avec les autres joueurs de la même table.
  List<(Category, double)> get style =>
      [for (final e in _gaps.entries) (e.key, _mean(e.value))]
        ..sort((a, b) => b.$2.compareTo(a.$2));

  bool get hasStyle => scored >= minGamesForStyle;

  /// Catégories vues assez souvent pour en tirer un trait : une extension
  /// jouée une seule fois ne donne pas de titre.
  List<(Category, double)> get _known => [
    for (final e in style)
      if (_gaps[e.$1]!.length >= minGamesForStyle) e,
  ];

  /// Point fort, s'il dépasse les autres d'au moins un point en moyenne.
  (Category, double)? get strength {
    final s = _known;
    return s.isNotEmpty && s.first.$2 >= 1 ? s.first : null;
  }

  (Category, double)? get weakness {
    final s = _known;
    return s.isNotEmpty && s.last.$2 <= -1 ? s.last : null;
  }

  String get title => !hasStyle
      ? 'Style à découvrir'
      : switch (strength?.$1) {
          null => 'Force tranquille',
          Category.military => 'Foudre de guerre',
          Category.naval => 'Terreur des mers',
          Category.treasury || Category.debts => 'Coffre-fort sur pattes',
          Category.wonder => 'Âme bâtisseuse',
          Category.civil => 'Fierté de la cité',
          Category.trade => 'Bosse du commerce',
          Category.guild => 'Tête de guilde',
          Category.leaders => 'Charisme antique',
          Category.cities => 'Main de l’ombre',
          Category.islands => 'Appel du large',
          Category.edifice => 'Esprit de chantier',
          Category.science => 'Cerveau de la table',
          Category.progress => 'Esprit d’avant-garde',
          Category.divinities => 'Faveur des dieux',
          Category.temples => 'Voix du temple',
          Category.senate => 'Pilier du Sénat',
        };

  /// Plateau le plus souvent gagnant, départagé par le taux de victoire.
  Wonder? get favourite {
    final won = wonders.entries.where((e) => e.value.wins > 0).toList()
      ..sort(_byWins);
    return won.isEmpty ? null : won.first.key;
  }
}

int _byWins(MapEntry<Object?, Tally> a, MapEntry<Object?, Tally> b) {
  var r = b.value.wins.compareTo(a.value.wins);
  if (r == 0) r = b.value.rate.compareTo(a.value.rate);
  return r != 0 ? r : (b.value.average ?? 0).compareTo(a.value.average ?? 0);
}

List<MapEntry<K, Tally>> ranked<K>(Map<K, Tally> m) =>
    m.entries.toList()..sort(_byWins);

double _mean(List<num> l) => l.fold<num>(0, (a, b) => a + b) / l.length;

class Stats {
  new(Iterable<Game> all, StatsFilter filter) {
    final list = all.where(filter.accepts).toList()
      ..sort((a, b) => a.playedAt.compareTo(b.playedAt));
    games = list.length;
    final people = <String, PlayerStats>{};
    for (final g in list) {
      final o = outcomeOf(g);
      // Une suprématie arrête la partie : ses points ne se comparent pas.
      final scored = o.supremacy == null;
      if (!scored) sudden++;
      final totals = [
        for (var i = 0; i < g.players.length; i++) totalFor(g, i),
      ];
      _gap(g, o, totals, filter);
      for (var i = 0; i < g.players.length; i++) {
        final sheet = g.players[i];
        if (!filter.shows(sheet.name)) continue;
        final won = o.winners.contains(i);
        final points = scored ? totals[i] : null;
        final p = people.putIfAbsent(
          playerKey(sheet.name),
          () => PlayerStats(playerKey(sheet.name), sheet.name),
        )..name = sheet.name.trim();
        void add(Tally t) => t.add(won: won, points: points);
        add(p.all);
        if (sheet.wonder != null) {
          add(p.wonders.putIfAbsent(sheet.wonder!, Tally.new));
          add(wonders.putIfAbsent(sheet.wonder!, Tally.new));
        }
        for (final e in <Expansion?>[
          if (g.expansions.isEmpty) null,
          ...g.expansions,
        ]) {
          add(p.expansions.putIfAbsent(e, Tally.new));
        }
        if (won && !scored) {
          p.supremacies.update(o.supremacy!, (n) => n + 1, ifAbsent: () => 1);
        }
        if (!scored) continue;
        best.offer(totals[i], g, i);
        p.best.offer(totals[i], g, i);
        for (final c in g.categories) {
          final v = pointsFor(g, i, c);
          if (v > 0) {
            bestBy.putIfAbsent(c, Best.new).offer(v, g, i);
            p.bestBy.putIfAbsent(c, Best.new).offer(v, g, i);
          }
          p._own.putIfAbsent(c, () => []).add(v);
          final others = [
            for (var j = 0; j < g.players.length; j++)
              if (j != i) pointsFor(g, j, c),
          ];
          p._gaps.putIfAbsent(c, () => []).add(v - _mean(others));
        }
      }
    }
    players = people.values.toList()
      ..sort((a, b) {
        var r = b.all.wins.compareTo(a.all.wins);
        if (r == 0) r = b.all.rate.compareTo(a.all.rate);
        if (r == 0) r = (b.all.average ?? 0).compareTo(a.all.average ?? 0);
        return r != 0 ? r : a.key.compareTo(b.key);
      });
  }

  late final int games;

  /// Duels gagnés avant le décompte.
  int sudden = 0;
  late final List<PlayerStats> players;
  final Best best = Best();
  final Map<Category, Best> bestBy = {};
  final Map<Wonder, Tally> wonders = {};

  /// Écart entre premier et deuxième : le plus grand et le plus petit.
  (Game, int)? widest;
  (Game, int)? tightest;

  void _gap(Game g, Outcome o, List<int> totals, StatsFilter f) {
    if (o.supremacy != null ||
        !o.winners.any((i) => f.shows(g.players[i].name))) {
      return;
    }
    final sorted = [...totals]..sort((a, b) => b.compareTo(a));
    final gap = max(0, sorted[0] - sorted[1]);
    if (widest == null || gap > widest!.$2) widest = (g, gap);
    if (tightest == null || gap < tightest!.$2) tightest = (g, gap);
  }
}
