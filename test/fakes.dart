import 'package:helper7/data/remote.dart';
import 'package:helper7/data/store.dart';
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
