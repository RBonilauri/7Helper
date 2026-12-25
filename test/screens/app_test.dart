import 'package:flutter_test/flutter_test.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/domain/stats.dart';
import 'package:helper7/main.dart';
import 'package:helper7/screens/duel.dart';
import 'package:helper7/screens/history.dart';
import 'package:helper7/screens/options.dart';
import 'package:helper7/screens/result.dart';
import 'package:helper7/screens/score.dart';
import 'package:helper7/screens/setup.dart';
import 'package:helper7/screens/stats.dart';
import 'package:helper7/widgets/common.dart';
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
    await t.pumpWidget(HelperApp(store, updater()));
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

    expect(find.text('Merveille'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Merveille, Joueur 1, ajouter 1'));
    await t.pump();
    // Saisie au clavier dans le champ du deuxième joueur.
    await t.enterText(find.byType(TextField).at(1), '18');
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
    await t.enterText(find.byType(TextField), 'Première avec Leaders');
    await t.tap(find.text('Enregistrer'));
    await t.pumpAndSettle();
    expect(store.games.single.note, 'Première avec Leaders');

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

  testWidgets('champ : vide vaut 0, limites tenues, plus et moins suivent', (
    t,
  ) async {
    size(t, 390, 844);
    final g = seven();
    await t.pumpWidget(
      MaterialApp(home: ScoreScreen(await phone(FakeServer()), g)),
    );
    final field = find.byType(TextField).first;
    int value() => g.players.first[Category.wonder];
    await t.enterText(field, '');
    await t.pump();
    expect(value(), 0);
    await t.enterText(field, '999');
    await t.pump();
    expect(value(), 199);
    await t.enterText(field, '12');
    await t.pump();
    await t.tap(
      find.bySemanticsLabel('Merveille, Prénom très long 0, retirer 1'),
    );
    await t.pump();
    expect(value(), 11);
    expect(t.widget<TextField>(field).controller!.text, '11');
  });

  testWidgets('quitter une partie demande confirmation', (t) async {
    size(t, 390, 844);
    final store = await phone(FakeServer());
    await store.save(sample('ancienne'));
    store.saveDraft(sample('en cours'));
    await t.pumpWidget(HelperApp(store, updater()));
    await t.pumpAndSettle();
    await t.tap(find.text('Reprendre : Duel'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Quitter la partie'));
    await t.pumpAndSettle();
    await t.tap(find.text('Annuler'));
    await t.pumpAndSettle();
    expect(store.draft, isNotNull);
    await t.tap(find.byTooltip('Quitter la partie'));
    await t.pumpAndSettle();
    await t.tap(find.text('Quitter'));
    await t.pumpAndSettle();
    expect(store.draft, isNull);
    expect(store.games.single.id, 'ancienne');
    expect(find.text('Compter un duel'), findsOneWidget);
  });

  testWidgets(
    'clavier ouvert sur un petit écran : les champs restent visibles',
    (t) async {
      size(t, 360, 640);
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      final store = await phone(FakeServer());
      final d = sample('d')..expansions.addAll(Expansion.of(GameKind.duel));
      for (final s in [
        ScoreScreen(store, seven(), initial: 1),
        ScoreScreen(store, seven(), initial: 5),
        DuelScreen(store, d),
      ]) {
        await t.pumpWidget(MaterialApp(key: UniqueKey(), home: s));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(t.getRect(find.byType(TextField).first).bottom, lessThan(360));
      }
    },
  );

  testWidgets('parties jouées : 7 Wonders par défaut, puis Duel, puis toutes', (
    t,
  ) async {
    size(t, 800, 1200);
    final store = await phone(FakeServer());
    await store.save(seven());
    await store.save(sample('duel'));
    await t.pumpWidget(MaterialApp(home: HistoryScreen(store)));
    await t.pumpAndSettle();
    final wonders = find.textContaining('l’emporte');
    final duel = find.textContaining('gagne le duel');
    final x = [
      for (final l in ['7 Wonders', 'Duel', 'Toutes'])
        t.getTopLeft(find.text(l)).dx,
    ];
    expect(x, [...x]..sort());
    expect((wonders.evaluate().length, duel.evaluate().length), (1, 0));
    await t.tap(find.text('Duel'));
    await t.pumpAndSettle();
    expect((wonders.evaluate().length, duel.evaluate().length), (0, 1));
    await t.tap(find.text('Toutes'));
    await t.pumpAndSettle();
    expect((wonders.evaluate().length, duel.evaluate().length), (1, 1));
  });

  testWidgets('détail d’une partie : heure, extensions et plateaux', (t) async {
    size(t, 800, 2400);
    final store = await phone(FakeServer());
    final g = Game(
      id: 'h',
      kind: GameKind.wonders,
      playedAt: DateTime(2026, 12, 24, 15, 5),
      expansions: {Expansion.armada, Expansion.leaders},
      players: [
        PlayerSheet(name: 'Raf', wonder: Wonder.syracuse),
        PlayerSheet(name: 'Alex', wonder: Wonder.gizeh),
        PlayerSheet(name: 'Ju', wonder: Wonder.rhodes),
      ],
    );
    // Relue depuis l'enregistrement, comme après la fermeture de l'app.
    await t.pumpWidget(
      MaterialApp(home: ResultScreen(store, g.copy(), saved: true)),
    );
    await t.pumpAndSettle();
    for (final s in [
      '24 décembre 2026 à 15 h 05',
      'Leaders',
      'Armada',
      'Syracuse',
      'Gizeh',
      'Rhodes',
    ]) {
      expect(find.text(s), findsWidgets, reason: s);
    }
    expect(find.text('Cities'), findsNothing);
    await t.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: ResultScreen(store, sample('d'), saved: true),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Jeu de base, sans extension'), findsOneWidget);
    expect(find.text('Plateaux'), findsNothing);
  });

  testWidgets('statistiques : filtre par joueur, profil et record ouvrent', (
    t,
  ) async {
    size(t, 800, 3000);
    final store = await phone(FakeServer());
    await store.save(seven());
    await t.pumpWidget(HelperApp(store, updater()));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Statistiques'));
    await t.pumpAndSettle();
    expect(find.text('Meilleur score'), findsOneWidget);
    expect(find.text('Prénom très long 6'), findsWidgets);
    await t.tap(find.text('Choisir les joueurs'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(Choice, 'Prénom très long 6'));
    await t.pumpAndSettle();
    // Il ne reste que la case décochée et les titres de parties qu'il a gagnées.
    expect(find.text('1 joueur masqué'), findsOneWidget);
    expect(find.text('Prénom très long 6'), findsOneWidget);
    await t.tap(find.text('Jeu de base'));
    await t.pumpAndSettle();
    expect(
      find.text('Aucune partie enregistrée avec ces choix.'),
      findsOneWidget,
    );
    await t.tap(find.text('Jeu de base'));
    await t.pumpAndSettle();
    // Peu importe, avec, sans, puis peu importe.
    await t.tap(find.widgetWithText(Choice, 'Armada'));
    await t.pumpAndSettle();
    expect(find.text('Meilleur score'), findsOneWidget);
    await t.tap(find.widgetWithText(Choice, 'Avec Armada'));
    await t.pumpAndSettle();
    expect(
      find.text('Aucune partie enregistrée avec ces choix.'),
      findsOneWidget,
    );
    await t.tap(find.widgetWithText(Choice, 'Sans Armada'));
    await t.pumpAndSettle();
    await t.tap(find.text('Prénom très long 0').last);
    await t.pumpAndSettle();
    expect(find.text('Style à découvrir'), findsOneWidget);
    expect(
      find.text('Encore 2 parties pour connaître son style.'),
      findsOneWidget,
    );
    await t.tap(find.text('record'));
    await t.pumpAndSettle();
    expect(find.text('Plateaux'), findsOneWidget);
  });

  testWidgets('tirage au sort : des plateaux différents, puis gardés', (
    t,
  ) async {
    size(t, 800, 1600);
    final store = await phone(FakeServer());
    await t.pumpWidget(MaterialApp(home: SetupScreen(store, GameKind.wonders)));
    await t.pumpAndSettle();
    final seen = <Wonder>{};
    for (var i = 0; i < 40; i++) {
      await t.tap(find.text('Tirer les plateaux au sort'));
      await t.pump();
    }
    await t.pumpAndSettle();
    await t.tap(find.text('Compter les points'));
    await t.pumpAndSettle();
    for (final p in store.draft!.players) {
      expect(p.wonder!.expansion, isNull);
      expect(seen.add(p.wonder!), isTrue);
    }
    expect(seen.length, 3);
  });

  testWidgets('record battu annoncé avant l’enregistrement seulement', (
    t,
  ) async {
    size(t, 800, 2400);
    final store = await phone(FakeServer());
    await store.save(sample('avant'));
    final g = sample('apres', civil: 25);
    await t.pumpWidget(MaterialApp(home: ResultScreen(store, g, saved: false)));
    await t.pumpAndSettle();
    expect(find.text('Records battus'), findsOneWidget);
    expect(find.text('Raf, meilleur score : 25'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(key: UniqueKey(), home: ResultScreen(store, g, saved: true)),
    );
    await t.pumpAndSettle();
    expect(find.text('Records battus'), findsNothing);
  });

  testWidgets('mauvais code expliqué, bon code accepté', (t) async {
    size(t, 390, 844);
    final store = await phone(FakeServer());
    await t.pumpWidget(MaterialApp(home: OptionsScreen(store, updater())));
    await t.enterText(find.byType(TextField), 'faux');
    await t.tap(find.text('Rejoindre le groupe'));
    await t.pumpAndSettle();
    expect(find.textContaining('ne correspond à aucun groupe'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'bon');
    await t.tap(find.text('Rejoindre le groupe'));
    await t.pumpAndSettle();
    expect(find.textContaining('Raf, Alex et Ju'), findsOneWidget);
  });

  testWidgets(
    'une nouvelle version est signalée puis installée depuis les options',
    (t) async {
      size(t, 390, 844);
      final source = FakeUpdates(releaseJson(6))..failInstall = true;
      await t.pumpWidget(HelperApp(await phone(FakeServer()), updater(source)));
      await t.pumpAndSettle();
      await t.tap(find.text('Nouvelle version 1.0.6 disponible'));
      await t.pumpAndSettle();
      expect(find.text('Version installée : 1.0.5'), findsOneWidget);
      await t.tap(find.text('Mettre à jour'));
      await t.pumpAndSettle();
      await t.tap(find.text('Télécharger avec le navigateur'));
      source.failInstall = false;
      await t.tap(find.text('Mettre à jour'));
      await t.pumpAndSettle();
      expect(source.calls, [
        'installe 1.0.6',
        'navigateur',
        'installe 1.0.6',
        'ferme',
      ]);
    },
  );

  testWidgets('sans nouvelle version, rien ne s’affiche à l’accueil', (
    t,
  ) async {
    size(t, 390, 844);
    await t.pumpWidget(
      HelperApp(
        await phone(FakeServer()),
        updater(FakeUpdates(releaseJson(5))),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('Nouvelle version'), findsNothing);
    await t.tap(find.byTooltip('Options'));
    await t.pumpAndSettle();
    expect(find.text('7Helper est à jour.'), findsOneWidget);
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
        ScoreScreen(store, seven(), initial: 1),
        DuelScreen(store, d),
        ResultScreen(store, seven(), saved: false),
        ResultScreen(store, d, saved: true),
        HistoryScreen(store),
        StatsScreen(store),
        PlayerScreen(
          store,
          const StatsFilter(kind: GameKind.wonders),
          playerKey('Prénom très long 0'),
        ),
        OptionsScreen(store, updater()),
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
      await t.pumpWidget(HelperApp(store, updater()));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
