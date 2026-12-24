import 'package:flutter_test/flutter_test.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/main.dart';
import 'package:helper7/screens/duel.dart';
import 'package:helper7/screens/group.dart';
import 'package:helper7/screens/history.dart';
import 'package:helper7/screens/result.dart';
import 'package:helper7/screens/score.dart';
import 'package:helper7/screens/setup.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes.dart';

void size(WidgetTester t, double w, double h) {
  t.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(w, h);
  addTearDown(t.view.reset);
}

Game seven() => Game(
  id: 'x',
  kind: GameKind.wonders,
  playedAt: DateTime(2026, 12),
  expansions: {...Expansion.of(GameKind.wonders)},
  players: [
    for (var i = 0; i < 7; i++)
      PlayerSheet(
        name: 'Prénom très long $i',
        wonder: Wonder.values[i],
        values: {for (final c in Category.values) c: 7 + i},
        symbols: [3, 2, i],
      ),
  ],
);

void main() {
  testWidgets('compter une partie à 3 avec Leaders, puis la retrouver', (
    t,
  ) async {
    size(t, 390, 844);
    final store = await phone(FakeServer());
    await t.pumpWidget(HelperApp(store));
    await t.pumpAndSettle();
    await t.tap(find.text('Compter une partie'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Leaders'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.text('Leaders'));
    await t.pumpAndSettle();
    await t.tap(find.text('Compter les points'));
    await t.pumpAndSettle();

    expect(find.text('Conflits militaires'), findsOneWidget);
    await t.tap(
      find.bySemanticsLabel('Conflits militaires, Joueur 1, ajouter 1'),
    );
    await t.pump();
    // Saisie au clavier en touchant la valeur.
    await t.tap(
      find.bySemanticsLabel(RegExp('^Conflits militaires, Joueur 2 : 0')),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '18');
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    expect(find.text('18 au total'), findsOneWidget);
    expect(store.draft, isNotNull);

    while (find.text('Voir le résultat').evaluate().isEmpty) {
      await t.tap(find.textContaining('Continuer'));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Voir le résultat'));
    await t.pumpAndSettle();
    expect(find.text('Joueur 2 l’emporte'), findsOneWidget);
    expect(find.text('17 points devant Joueur 1'), findsOneWidget);
    await t.tap(find.text('Enregistrer la partie'));
    await t.pumpAndSettle();

    expect(store.draft, isNull);
    expect(store.games.single.expansions, {Expansion.leaders});
    expect(store.lastExpansions(GameKind.wonders), {Expansion.leaders});
    await t.tap(find.text('Joueur 2 l’emporte'));
    await t.pumpAndSettle();
    expect(find.text('Parties jouées'), findsOneWidget);
  });

  testWidgets('duel : le pion au bout de la piste termine la partie', (
    t,
  ) async {
    size(t, 390, 844);
    final store = await phone(FakeServer());
    final g = sample('d');
    await t.pumpWidget(MaterialApp(home: DuelScreen(store, g)));
    for (var i = 0; i < 12; i++) {
      await t.tap(find.bySemanticsLabel('Avancer le pion pour Alex'));
      await t.pump();
    }
    expect(find.text('Victoire militaire de Alex'), findsOneWidget);
    expect(outcomeOf(g).winners, [1]);
  });

  testWidgets('mauvais code expliqué, bon code accepté', (t) async {
    size(t, 390, 844);
    final store = await phone(FakeServer());
    await t.pumpWidget(MaterialApp(home: GroupScreen(store)));
    await t.enterText(find.byType(TextField), 'faux');
    await t.tap(find.text('Rejoindre le groupe'));
    await t.pumpAndSettle();
    expect(find.textContaining('ne correspond à aucun groupe'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'bon');
    await t.tap(find.text('Rejoindre le groupe'));
    await t.pumpAndSettle();
    expect(find.textContaining('Pickles, Alex et Ju'), findsOneWidget);
  });

  for (final (w, h, scale) in [
    (320.0, 568.0, 1.0),
    (390.0, 844.0, 1.5),
    (360.0, 640.0, 1.3),
  ]) {
    testWidgets('aucun débordement à $w x $h, texte x$scale', (t) async {
      size(t, w, h);
      final store = await phone(FakeServer());
      await store.save(seven());
      final d = Game(
        id: 'y',
        kind: GameKind.duel,
        playedAt: DateTime(2026),
        expansions: {...Expansion.of(GameKind.duel)},
        players: [
          PlayerSheet(name: 'Prénom très long'),
          PlayerSheet(name: 'Autre prénom long'),
        ],
      );
      final science = seven().categories.indexOf(Category.science);
      for (final screen in <Widget>[
        SetupScreen(store, GameKind.wonders),
        SetupScreen(store, GameKind.duel),
        ScoreScreen(store, seven()),
        ScoreScreen(store, seven(), initial: science),
        DuelScreen(store, d),
        ResultScreen(store, seven(), saved: false),
        ResultScreen(store, d, saved: true),
        HistoryScreen(store),
        GroupScreen(store),
      ]) {
        await t.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: Size(w, h),
              textScaler: TextScaler.linear(scale),
            ),
            child: MaterialApp(
              key: UniqueKey(),
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(w, h),
                  textScaler: TextScaler.linear(scale),
                ),
                child: screen,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: '${screen.runtimeType}');
      }
      await t.pumpWidget(HelperApp(store));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
