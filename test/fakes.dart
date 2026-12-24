import 'package:helper7/data/remote.dart';
import 'package:helper7/data/store.dart';
import 'package:helper7/data/update.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reproduit la fonction helper7_sync en mémoire.
class FakeServer implements Remote {
  final Map<String, (RemoteRow, int)> rows = {};
  int clock = 0;
  bool down = false;
  bool loseReply = false;

  /// Lancé pendant l'échange, pour simuler une saisie au même moment.
  Future<void> Function()? during;

  @override
  Future<SyncReply> sync({
    required String code,
    required List<RemoteRow> push,
    String? since,
  }) async {
    if (down) throw Exception('hors réseau');
    if (code != 'BON') throw WrongCode();
    for (final r in push) {
      rows[r.id] = (r, ++clock);
    }
    final hook = during;
    during = null;
    await hook?.call();
    if (loseReply) {
      loseReply = false;
      throw Exception('coupure');
    }
    final from = since == null ? -1 : int.parse(since);
    return SyncReply(
      cursor: '$clock',
      members: ['Pickles', 'Alex', 'Ju'],
      rows: [
        for (final (r, t) in rows.values)
          if (t > from && !(since == null && r.deleted)) r,
      ],
    );
  }
}

Future<Store> phone(
  Remote server, {
  Map<String, Object> saved = const {},
}) async {
  SharedPreferences.setMockInitialValues(saved);
  return Store(await SharedPreferences.getInstance(), server);
}

Game sample(String id, {int civil = 10}) => Game(
  id: id,
  kind: GameKind.duel,
  playedAt: DateTime(2026, 12, 24),
  players: [
    PlayerSheet(name: 'Pickles', values: {Category.civil: civil}),
    PlayerSheet(name: 'Alex'),
  ],
);

String releaseJson(int build, {String repo = 'RBonilauri/7Helper'}) =>
    '{"tag_name":"v1.0.$build","assets":[{"browser_download_url":"https://github.com/$repo/releases/download/v1.0.$build/7Helper-1.0.$build.apk"}]}';

class FakeUpdates implements UpdateSource {
  new([this.json = '{}']);
  String json;
  bool failCheck = false;
  bool failInstall = false;
  final List<String> calls = [];

  @override
  Future<String> latest() async =>
      failCheck ? throw Exception('hors réseau') : json;

  @override
  Future<void> install(
    Release release,
    void Function(double) onProgress,
  ) async {
    calls.add('installe ${release.version}');
    onProgress(.5);
    if (failInstall) throw Exception('coupure');
    onProgress(1);
  }

  @override
  Future<void> leave() async => calls.add('ferme');

  @override
  Future<void> openInBrowser(Release release) async => calls.add('navigateur');
}

Updater updater([FakeUpdates? source]) =>
    Updater(source ?? FakeUpdates(), build: 5);
