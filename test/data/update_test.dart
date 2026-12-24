import 'package:flutter_test/flutter_test.dart';
import 'package:helper7/data/update.dart';

import '../fakes.dart';

void main() {
  test('lit la version et l’adresse de l’APK', () {
    final r = parseRelease(releaseJson(12))!;
    expect(r.build, 12);
    expect(r.version, '1.0.12');
    expect(r.apk.path, endsWith('.apk'));
  });

  test('refuse une réponse vide, illisible ou un APK venu d’ailleurs', () {
    for (final s in [
      '',
      '{}',
      '[]',
      '{"tag_name":"v2","assets":[]}',
      '{"tag_name":"v1.0.9","assets":[]}',
      releaseJson(9, repo: 'autre/7Helper'),
    ]) {
      expect(parseRelease(s), isNull, reason: s);
    }
  });

  test('compare des nombres, pas du texte', () async {
    final u = Updater(FakeUpdates(releaseJson(10)), build: 9);
    await u.check();
    expect(u.state, UpdateState.available);
  });

  test('une version plus ancienne n’est jamais proposée', () async {
    final u = Updater(FakeUpdates(releaseJson(3)), build: 9);
    await u.check();
    expect(u.state, UpdateState.upToDate);
  });

  test('hors réseau : l’app le dit au lieu de se croire à jour', () async {
    final u = Updater(FakeUpdates()..failCheck = true, build: 9);
    await u.check();
    expect(u.state, UpdateState.checkFailed);
  });
}
