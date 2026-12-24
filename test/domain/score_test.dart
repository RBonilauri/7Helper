import 'package:flutter_test/flutter_test.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/score.dart';

Game wonders(
  List<Map<Category, int>> values, {
  Set<Expansion> ext = const {},
  List<List<int>>? symbols,
}) => Game(
  id: '1',
  kind: GameKind.wonders,
  playedAt: DateTime(2026, 12, 24),
  expansions: {...ext},
  players: [
    for (final (i, v) in values.indexed)
      PlayerSheet(name: 'J$i', values: {...v}, symbols: symbols?[i]),
  ],
);

Game duel(
  Map<Category, int> a,
  Map<Category, int> b, {
  int conflict = 0,
  Set<Expansion> ext = const {},
}) => Game(
  id: '2',
  kind: GameKind.duel,
  playedAt: DateTime(2026, 12, 24),
  conflict: conflict,
  expansions: {...ext},
  players: [
    PlayerSheet(name: 'A', values: {...a}),
    PlayerSheet(name: 'B', values: {...b}),
  ],
);

void main() {
  group('7 Wonders', () {
    test('sciences : carrés plus 7 par trio', () {
      expect(sciencePoints([0, 0, 0]), 0);
      expect(sciencePoints([1, 1, 1]), 10);
      expect(sciencePoints([3, 2, 0]), 13);
      expect(sciencePoints([3, 2, 2]), 31);
      expect(sciencePoints([2, 2, 2]), 26);
    });

    test('trésor : un point par lot complet de 3 pièces', () {
      final g = wonders([
        {Category.treasury: 2},
        {Category.treasury: 3},
        {Category.treasury: 11},
      ]);
      expect(
        [for (var i = 0; i < 3; i++) pointsFor(g, i, Category.treasury)],
        [0, 1, 3],
      );
    });

    test('les défaites militaires retirent des points', () {
      final g = wonders([
        {Category.military: -6, Category.civil: 4},
        {},
        {},
      ]);
      expect(totalFor(g, 0), -2);
    });

    test('chaque extension ajoute seulement ses lignes', () {
      expect(Category.forGame(GameKind.wonders, {}).length, 7);
      final all = Category.forGame(GameKind.wonders, {
        ...Expansion.of(GameKind.wonders),
      });
      expect(all, [
        Category.wonder,
        Category.treasury,
        Category.military,
        Category.civil,
        Category.trade,
        Category.science,
        Category.guild,
        Category.cities,
        Category.leaders,
        Category.naval,
        Category.islands,
        Category.edifice,
      ]);
      expect(
        Category.forGame(GameKind.wonders, {Expansion.leaders}),
        contains(Category.leaders),
      );
      expect(
        Category.forGame(GameKind.wonders, {Expansion.leaders}),
        isNot(contains(Category.cities)),
      );
    });

    test(
      'les dettes se retirent du trésor, seulement avec Cities ou Edifice',
      () {
        final v = {Category.treasury: 7, Category.debts: 3};
        for (final e in [Expansion.cities, Expansion.edifice]) {
          expect(
            pointsFor(wonders([v, {}, {}], ext: {e}), 0, Category.treasury),
            -1,
          );
        }
        expect(pointsFor(wonders([v, {}, {}]), 0, Category.treasury), 2);
      },
    );

    test('dettes déduites, points d’une extension décochée ignorés', () {
      final v = {Category.civil: 10, Category.debts: 3, Category.cities: 5};
      expect(totalFor(wonders([v, {}, {}], ext: {Expansion.cities}), 0), 12);
      expect(totalFor(wonders([v, {}, {}]), 0), 10);
    });

    test('égalité tranchée par les pièces, même celles qui ne donnent pas de point', () {
      final g = wonders([
        {Category.civil: 10, Category.treasury: 1},
        {Category.civil: 10, Category.treasury: 2},
        {},
      ]);
      expect(outcomeOf(g).winners, [1]);
      expect(outcomeOf(g).tieBreak, isTrue);
      expect(ranking(g), [1, 0, 2]);
    });

    test('égalité parfaite : victoire partagée', () {
      final g = wonders([
        {Category.civil: 10},
        {Category.civil: 10},
        {},
      ]);
      expect(outcomeOf(g).winners, [0, 1]);
      expect(headline(g), 'Égalité entre J0 et J1');
    });
  });

  group('Duel', () {
    test('piste militaire : 0, 2, 5 et 10 points', () {
      expect(
        [for (var d = 0; d <= 8; d++) conflictPoints(d)],
        [0, 2, 2, 5, 5, 5, 10, 10, 10],
      );
      final g = duel({}, {}, conflict: -4);
      expect(totalFor(g, 0), 0);
      expect(totalFor(g, 1), 5);
    });

    test('capitale prise : victoire malgré les points', () {
      final o = outcomeOf(duel({}, {Category.civil: 50}, conflict: 9));
      expect(o.winners, [0]);
      expect(o.supremacy, Supremacy.military);
    });

    test('suprématie scientifique ou politique', () {
      final g = duel({Category.civil: 50}, {})
        ..suddenWin = Supremacy.politics
        ..suddenWinner = 1;
      expect(outcomeOf(g).winners, [1]);
      expect(subline(g), 'Suprématie politique');
    });

    test(
      'Panthéon : 5, 12 ou 21 points de Temples, à la place des Guildes',
      () {
        for (final (n, pts) in [(0, 0), (1, 5), (2, 12), (3, 21)]) {
          expect(
            totalFor(
              duel({Category.temples: n}, {}, ext: {Expansion.pantheon}),
              0,
            ),
            pts,
          );
        }
        expect(
          Category.forGame(GameKind.duel, {Expansion.pantheon}),
          isNot(contains(Category.guild)),
        );
      },
    );

    test('égalité : cartes bleues, puis partage', () {
      expect(
        outcomeOf(duel({Category.civil: 5}, {Category.science: 5})).winners,
        [0],
      );
      expect(
        outcomeOf(duel({Category.civil: 5}, {Category.civil: 5})).winners,
        [0, 1],
      );
    });
  });

  test('une partie survit à l’enregistrement', () {
    final g =
        duel(
            {Category.civil: 5, Category.treasury: 8},
            {Category.senate: 4},
            conflict: -3,
            ext: {Expansion.agora},
          )
          ..suddenWin = Supremacy.science
          ..suddenWinner = 0
          ..note = 'Belle revanche';
    g.players.first.symbols[1] = 2;
    expect(g.copy().toJson(), g.toJson());
  });

  test('une donnée inconnue d’une version plus récente est ignorée', () {
    final j = wonders([
      {Category.civil: 5},
      {},
      {},
    ]).toJson();
    ((j['players'] as List).first as Map)['values'] = {'civil': 5, 'future': 9};
    j['expansions'] = ['babel'];
    expect(totalFor(Game.fromJson(j), 0), 5);
  });
}
