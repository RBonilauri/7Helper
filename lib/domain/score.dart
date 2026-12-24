import 'dart:math';

import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';

/// Carré de chaque symbole, plus 7 points par trio de symboles différents.
int sciencePoints(List<int> s) =>
    s[0] * s[0] + s[1] * s[1] + s[2] * s[2] + 7 * s.reduce(min);

/// Points de la piste militaire de Duel selon la distance au centre.
int conflictPoints(int distance) => switch (distance) {
  0 => 0,
  <= 2 => 2,
  <= 5 => 5,
  _ => 10,
};

int pointsFor(Game g, int player, Category c) {
  final p = g.players[player];
  return switch (c) {
    // Dettes comprises : elles se saisissent sur la même page.
    Category.treasury => p[c] ~/ 3 - (g.hasDebts ? p[Category.debts] : 0),
    Category.temples => const [0, 5, 12, 21][p[c].clamp(0, 3)],
    Category.science when g.kind == GameKind.wonders => sciencePoints(
      p.symbols,
    ),
    Category.military when g.kind == GameKind.duel =>
      (g.conflict > 0) == (player == 0) ? conflictPoints(g.conflict.abs()) : 0,
    _ => p[c],
  };
}

int totalFor(Game g, int player) =>
    g.categories.fold(0, (sum, c) => sum + pointsFor(g, player, c));

class Outcome {
  const new({required this.winners, this.supremacy, this.tieBreak = false});

  /// Plusieurs indices quand la victoire est partagée.
  final List<int> winners;
  final Supremacy? supremacy;
  final bool tieBreak;
}

Outcome outcomeOf(Game g) {
  if (g.kind == GameKind.duel) {
    if (g.conflict.abs() == Game.capital) {
      return Outcome(
        winners: [if (g.conflict > 0) 0 else 1],
        supremacy: Supremacy.military,
      );
    }
    if (g.suddenWin != null && g.suddenWinner != null) {
      return Outcome(winners: [g.suddenWinner!], supremacy: g.suddenWin);
    }
  }
  final all = List.generate(g.players.length, (i) => i);
  final top = _best(all, (i) => totalFor(g, i));
  if (top.length == 1) return Outcome(winners: top);
  // Égalité : les pièces à 7 Wonders, les bâtiments civils à Duel.
  final key = g.kind == GameKind.duel ? Category.civil : Category.treasury;
  final broken = _best(top, (i) => g.players[i][key]);
  return Outcome(winners: broken, tieBreak: broken.length < top.length);
}

List<int> _best(List<int> from, int Function(int) score) {
  final best = from.map(score).reduce(max);
  return from.where((i) => score(i) == best).toList();
}

/// Joueurs du premier au dernier, vainqueurs en tête.
List<int> ranking(Game g) {
  final w = outcomeOf(g).winners;
  final totals = [for (var i = 0; i < g.players.length; i++) totalFor(g, i)];
  int rank(int i) => w.contains(i) ? 0 : 1;
  return List.generate(g.players.length, (i) => i)..sort((a, b) {
    var r = rank(a).compareTo(rank(b));
    if (r == 0) r = totals[b].compareTo(totals[a]);
    if (r == 0) {
      r = g.players[b][Category.treasury].compareTo(
        g.players[a][Category.treasury],
      );
    }
    return r != 0 ? r : a.compareTo(b);
  });
}

String joinNames(Iterable<String> names) {
  final l = names.toList();
  if (l.length < 2) return l.join();
  return '${l.sublist(0, l.length - 1).join(', ')} et ${l.last}';
}

String headline(Game g) {
  final o = outcomeOf(g);
  final names = joinNames(o.winners.map((i) => g.players[i].name));
  if (o.winners.length > 1) return 'Égalité entre $names';
  return g.kind == GameKind.duel ? '$names gagne le duel' : '$names l’emporte';
}

String subline(Game g) {
  final o = outcomeOf(g);
  if (o.supremacy != null) return 'Suprématie ${o.supremacy!.label}';
  if (o.winners.length > 1) return 'Victoire partagée';
  final r = ranking(g);
  final other = g.players[r[1]].name;
  if (o.tieBreak) {
    return g.kind == GameKind.duel
        ? 'À égalité, départagés par les cartes bleues'
        : 'À égalité, départagés par les pièces';
  }
  final gap = totalFor(g, r[0]) - totalFor(g, r[1]);
  return '$gap ${gap > 1 ? 'points' : 'point'} devant $other';
}
