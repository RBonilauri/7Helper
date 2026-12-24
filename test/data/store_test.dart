import 'package:flutter_test/flutter_test.dart';
import 'package:helper7/data/remote.dart';
import 'package:helper7/data/store.dart';
import 'package:helper7/domain/categories.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'une partie passe d’un téléphone à l’autre, puis sa suppression',
    () async {
      final server = FakeServer();
      final a = await phone(server);
      final b = await phone(server);
      await a.join(' bon ');
      await b.join('BON');
      await a.save(sample('g1'));
      await a.sync();
      await b.sync();
      expect(b.games.single.id, 'g1');
      expect(b.members, ['Pickles', 'Alex', 'Ju']);

      await b.delete('g1');
      await b.sync();
      await a.sync();
      expect(a.games, isEmpty);
    },
  );

  test('hors réseau, la partie attend puis part', () async {
    final server = FakeServer();
    final a = await phone(server);
    await a.join('BON');
    await a.sync();
    server.down = true;
    await a.save(sample('g1'));
    await a.sync();
    expect(a.syncState, SyncState.offline);
    expect(a.pending, 1);
    server.down = false;
    await a.sync();
    expect(a.pending, 0);
    expect(server.rows.keys, ['g1']);
  });

  test('réponse perdue après l’envoi : ni doublon ni perte', () async {
    final server = FakeServer();
    final a = await phone(server);
    await a.join('BON');
    await a.sync();
    server.loseReply = true;
    await a.save(sample('g1'));
    await a.sync();
    await a.sync();
    expect(a.games.length, 1);
    expect(a.pending, 0);
    expect(server.rows.length, 1);
  });

  test('une correction faite pendant l’envoi n’est pas perdue', () async {
    final server = FakeServer();
    final a = await phone(server);
    await a.join('BON');
    await a.sync();
    server.during = () => a.save(sample('g1', civil: 99));
    await a.save(sample('g1'));
    await a.sync();
    await a.sync();
    expect(a.games.single.players.first[Category.civil], 99);
    final sent = server.rows['g1']!.$1.payload!;
    expect(
      (((sent['players'] as List).first as Map)['values'] as Map)['civil'],
      99,
    );
  });

  test('plus de 50 parties en attente partent toutes', () async {
    final server = FakeServer();
    final a = await phone(server);
    for (var i = 0; i < 120; i++) {
      await a.save(sample('g$i'));
    }
    await a.join('BON');
    await a.sync();
    expect(server.rows.length, 120);
    expect(a.pending, 0);
  });

  test('mauvais code : rien ne change', () async {
    final a = await phone(FakeServer());
    await a.save(sample('g1'));
    await expectLater(a.join('FAUX'), throwsA(isA<WrongCode>()));
    expect(a.code, isNull);
    expect(a.games.length, 1);
  });

  test('parties et saisie en cours retrouvées après fermeture', () async {
    final a = await phone(FakeServer());
    await a.save(sample('g1'));
    a.saveDraft(sample('g2'));
    await Future<void>.delayed(Duration.zero);
    final again = Store(await SharedPreferences.getInstance(), FakeServer());
    expect(again.games.single.id, 'g1');
    expect(again.draft!.id, 'g2');
    await again.save(again.draft!);
    expect(again.draft, isNull);
  });

  test('données illisibles mises de côté, l’app s’ouvre', () async {
    final a = await phone(FakeServer(), saved: {'state': '{casse'});
    expect(a.games, isEmpty);
    expect(
      (await SharedPreferences.getInstance()).getString('state_backup'),
      '{casse',
    );
  });
}
