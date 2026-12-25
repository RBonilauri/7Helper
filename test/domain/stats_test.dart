import 'package:flutter_test/flutter_test.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/stats.dart';

var _n = 0;

Game wonders(
  Map<String, Map<Category, int>> table, {
  Set<Expansion> ext = const {},
  List<Wonder>? boards,
}) => Game(
  id: '${_n++}',
  kind: GameKind.wonders,
  playedAt: DateTime(2026, 1, 1 + _n),
  expansions: {...ext},
  players: [
    for (final (i, e) in table.entries.indexed)
      PlayerSheet(name: e.key, wonder: boards?[i], values: {...e.value}),
  ],
);

const all = StatsFilter(kind: GameKind.wonders);

void main() {
  test('moyenne, taux de victoire et record', () {
    final s = Stats([
      wonders({
        'Raf': {Category.civil: 10},
        'Alex': {Category.civil: 20},
        'Ju': {},
      }),
      wonders({
        'Raf': {Category.civil: 31},
        'Alex': {Category.civil: 5},
        'Ju': {},
      }),
    ], all);
    final raf = s.players.firstWhere((p) => p.key == 'raf');
    expect(
      (raf.all.games, raf.all.wins, raf.all.average, raf.best.points),
      (2, 1, 20.5, 31),
    );
    expect((s.best.points, s.best.names), (31, 'Raf'));
    expect((s.widest!.$2, s.tightest!.$2), (26, 10));
  });

  test(
    'record de catégorie partagé : les deux noms, une seule fois chacun',
    () {
      final v = {Category.military: 18};
      final s = Stats([
        wonders({'Raf': v, 'Alex': v, 'Ju': {}}),
        wonders({'Raf': v, 'Alex': {}, 'Ju': {}}),
      ], all);
      expect(s.bestBy[Category.military]!.names, 'Raf et Alex');
      expect(s.bestBy.containsKey(Category.trade), isFalse);
    },
  );

  test(
    'style : écart avec les autres de la même table, à partir de 3 parties',
    () {
      Game g() => wonders({
        'Raf': {Category.military: 12, Category.civil: 2},
        'Alex': {Category.military: 3, Category.civil: 10},
        'Ju': {Category.military: 1, Category.civil: 6},
      });
      expect(Stats([g(), g()], all).players.first.title, 'Style à découvrir');
      final raf = Stats([
        g(),
        g(),
        g(),
      ], all).players.firstWhere((p) => p.key == 'raf');
      expect(raf.strength, (Category.military, 10.0));
      expect(raf.weakness, (Category.civil, -6.0));
      expect(raf.title, 'Foudre de guerre');
    },
  );

  test(
    'un joueur masqué n’a plus de record mais sert encore de comparaison',
    () {
      final g = wonders({
        'Raf': {Category.civil: 10},
        'Invité': {Category.civil: 40},
        'Ju': {},
      });
      final s = Stats([
        g,
      ], const StatsFilter(kind: GameKind.wonders, hidden: {'invité'}));
      expect(s.best.points, 10);
      expect(s.players.map((p) => p.name), isNot(contains('Invité')));
      expect(
        s.players
            .firstWhere((p) => p.key == 'raf')
            .style
            .firstWhere((e) => e.$1 == Category.civil)
            .$2,
        -10,
      );
    },
  );

  test('filtres : jeu de base, une extension, un seul jeu', () {
    final list = [
      wonders({'Raf': {}, 'Alex': {}, 'Ju': {}}),
      wonders(
        {'Raf': {}, 'Alex': {}, 'Ju': {}},
        ext: {Expansion.leaders, Expansion.cities},
      ),
      Game(
        id: 'd',
        kind: GameKind.duel,
        playedAt: DateTime(2026),
        players: [
          PlayerSheet(name: 'Raf'),
          PlayerSheet(name: 'Ju'),
        ],
      ),
    ];
    expect(Stats(list, all).games, 2);
    expect(
      Stats(
        list,
        const StatsFilter(
          kind: GameKind.wonders,
          expansions: {Expansion.leaders: false, Expansion.cities: false},
        ),
      ).games,
      1,
    );
    expect(
      Stats(
        list,
        const StatsFilter(
          kind: GameKind.wonders,
          expansions: {Expansion.cities: true},
        ),
      ).games,
      1,
    );
    expect(
      Stats(
        list,
        const StatsFilter(
          kind: GameKind.wonders,
          expansions: {Expansion.armada: true},
        ),
      ).games,
      0,
    );
  });

  test('une suprématie compte comme victoire, jamais dans les points', () {
    final d = Game(
      id: 'x',
      kind: GameKind.duel,
      playedAt: DateTime(2026),
      conflict: 9,
      players: [
        PlayerSheet(name: 'Raf', values: {Category.civil: 99}),
        PlayerSheet(name: 'Ju'),
      ],
    );
    final s = Stats([d], const StatsFilter(kind: GameKind.duel));
    expect(s.best.points, isNull);
    expect(s.sudden, 1);
    expect(s.players.first.all.wins, 1);
    expect(s.players.first.all.average, isNull);
    expect(s.players.first.supremacies, {Supremacy.military: 1});
  });

  test('plateau fétiche : le plus de victoires', () {
    const b = [Wonder.gizeh, Wonder.rhodes, Wonder.babylone];
    const c = [Wonder.rhodes, Wonder.gizeh, Wonder.babylone];
    final win = {
      'Raf': {Category.civil: 9},
      'Alex': <Category, int>{},
      'Ju': <Category, int>{},
    };
    final s = Stats([
      wonders(win, boards: b),
      wonders(win, boards: b),
      wonders(win, boards: c),
    ], all);
    expect(s.players.first.favourite, Wonder.gizeh);
    expect(s.wonders[Wonder.rhodes]!.games, 3);
  });

  test('« raf » et « Raf » sont la même personne', () {
    final s = Stats([
      wonders({'raf': {}, 'Alex': {}, 'Ju': {}}),
      wonders({'Raf ': {}, 'Alex': {}, 'Ju': {}}),
    ], all);
    expect(s.players.length, 3);
  });

  test('apparition : un plateau d’extension ne compte que ses parties', () {
    Game g(List<Wonder> b, [Set<Expansion> ext = const {}]) =>
        wonders({'Raf': {}, 'Alex': {}, 'Ju': {}}, ext: ext, boards: b);
    final s = Stats([
      g([Wonder.gizeh, Wonder.rhodes, Wonder.babylone]),
      g([Wonder.gizeh, Wonder.olympie, Wonder.babylone]),
      g([Wonder.byzance, Wonder.gizeh, Wonder.rhodes], {Expansion.cities}),
      g([Wonder.rhodes, Wonder.olympie, Wonder.ephese], {Expansion.cities}),
    ], all);
    (int, int) of(Map<Wonder, Presence> m, Wonder w) =>
        (m[w]!.seen, m[w]!.possible);
    expect(of(s.presence, Wonder.gizeh), (3, 4));
    expect(of(s.presence, Wonder.byzance), (1, 2));
    expect(of(s.presence, Wonder.halicarnasse), (0, 4));
    expect(s.presence.containsKey(Wonder.rome), isFalse);
    final raf = s.players.firstWhere((p) => p.key == 'raf');
    expect(of(raf.presence, Wonder.gizeh), (2, 4));
    expect(byRate(raf.presence).first.key, anyOf(Wonder.gizeh, Wonder.byzance));
  });

  test('configuration gagnante avec et sans Armada', () {
    const b = [Wonder.gizeh, Wonder.rhodes, Wonder.babylone];
    const c = [Wonder.rhodes, Wonder.gizeh, Wonder.babylone];
    final win = {
      'Raf': {Category.military: 9},
      'Alex': <Category, int>{},
      'Ju': <Category, int>{},
    };
    final list = [
      wonders(win, boards: b),
      wonders(win, boards: c, ext: {Expansion.armada, Expansion.cities}),
    ];
    PlayerStats raf({required bool armada}) => Stats(
      list,
      all.only(Expansion.armada, present: armada)!,
    ).players.firstWhere((p) => p.key == 'raf');
    expect(raf(armada: false).favourite, Wonder.gizeh);
    expect(raf(armada: true).favourite, Wonder.rhodes);
    expect(raf(armada: true).setups.keys.single, (
      Wonder.rhodes,
      'Cities et Armada',
    ));
    expect(raf(armada: true).focus[Category.military]!.wins, 1);
    const without = StatsFilter(
      kind: GameKind.wonders,
      expansions: {Expansion.armada: false},
    );
    expect(without.only(Expansion.armada, present: true), isNull);
  });

  test('pièces : le nombre de pièces, pas les points', () {
    final s = Stats([
      wonders({
        'Raf': {Category.treasury: 20},
        'Alex': {Category.treasury: 21},
        'Ju': {},
      }),
    ], all);
    expect((s.coins.points, s.coins.names), (21, 'Alex'));
  });

  test('records battus : comparés aux autres parties, jamais à elle-même', () {
    final old = wonders({
      'Raf': {Category.civil: 10},
      'Alex': {Category.civil: 30, Category.treasury: 6},
      'Ju': {},
    });
    final now = wonders({
      'Raf': {Category.civil: 20},
      'Alex': {Category.treasury: 9},
      'Ju': {Category.civil: 40},
    });
    expect(brokenRecords([], now), isEmpty);
    expect(brokenRecords([now], now), isEmpty);
    expect(
      [
        for (final r in brokenRecords([old, now], now))
          (r.player, r.label, r.value, r.before, r.holder),
      ],
      [
        ('Ju', 'meilleur score', 40, 32, 'Alex'),
        ('Raf', 'record personnel', 20, 10, null),
        ('Alex', 'pièces', 9, 6, 'Alex'),
        ('Ju', 'bâtiments civils', 40, 30, 'Alex'),
      ],
    );
  });
}
