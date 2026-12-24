import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:helper7/data/remote.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

enum SyncState { off, idle, running, offline, wrongCode }

/// Tout est lu et écrit sur le téléphone. Le serveur ne sert qu'à échanger les
/// parties entre membres du groupe : l'app marche donc entièrement hors réseau.
class Store extends ChangeNotifier {
  new(this._prefs, this._remote) {
    _load();
  }

  static const _batch = 50;

  final SharedPreferences _prefs;
  final Remote _remote;

  final Map<String, Game> _games = {};

  /// Parties à envoyer, avec un numéro qui change à chaque écriture : une
  /// partie modifiée pendant l'envoi reste ainsi à envoyer.
  final Map<String, int> _dirty = {};
  int _revision = 0;

  Game? draft;
  String? code;
  List<String> members = [];
  String? _cursor;
  SyncState syncState = SyncState.off;
  bool _again = false;
  Future<void>? _running;

  List<Game> get games =>
      _games.values.toList()..sort((a, b) => b.playedAt.compareTo(a.playedAt));
  int get pending => _dirty.length;

  void _load() {
    try {
      final raw = _prefs.getString('state');
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        for (final g in (j['games'] as List).cast<Map<String, dynamic>>()) {
          final game = Game.fromJson(g);
          _games[game.id] = game;
        }
        for (final id in (j['dirty'] as List).cast<String>()) {
          _dirty[id] = ++_revision;
        }
        code = j['code'] as String?;
        members = ((j['members'] as List?) ?? const []).cast<String>().toList();
        _cursor = j['cursor'] as String?;
      }
      final d = _prefs.getString('draft');
      if (d != null) {
        draft = Game.fromJson(jsonDecode(d) as Map<String, dynamic>);
      }
    } on Object catch (e, s) {
      // Données illisibles : on les met de côté au lieu de les écraser.
      debugPrint('Lecture impossible : $e\n$s');
      final raw = _prefs.getString('state');
      if (raw != null) unawaited(_prefs.setString('state_backup', raw));
    }
    if (code != null) syncState = SyncState.idle;
  }

  Future<void> _persist() async {
    await _prefs.setString(
      'state',
      jsonEncode({
        'games': [for (final g in _games.values) g.toJson()],
        'dirty': _dirty.keys.toList(),
        'code': code,
        'members': members,
        'cursor': _cursor,
      }),
    );
  }

  // Parties

  Game start(
    GameKind kind,
    List<PlayerSheet> players,
    Set<Expansion> expansions,
  ) {
    final g = Game(
      id: const Uuid().v4(),
      kind: kind,
      playedAt: DateTime.now(),
      players: players,
      expansions: expansions,
    );
    saveDraft(g);
    return g;
  }

  void saveDraft(Game? g) {
    draft = g;
    unawaited(
      g == null
          ? _prefs.remove('draft')
          : _prefs.setString('draft', jsonEncode(g.toJson())),
    );
    notifyListeners();
  }

  Future<void> save(Game g) async {
    _games[g.id] = g.copy();
    _dirty[g.id] = ++_revision;
    if (draft?.id == g.id) saveDraft(null);
    await _persist();
    notifyListeners();
    unawaited(sync());
  }

  Future<void> delete(String id) async {
    _games.remove(id);
    _dirty[id] = ++_revision;
    await _persist();
    notifyListeners();
    unawaited(sync());
  }

  /// Prénoms proposés : le groupe, puis les joueurs déjà vus.
  List<String> get knownNames => {
    ...members,
    for (final g in games) ...g.players.map((p) => p.name),
  }.toList();

  Set<Expansion> lastExpansions(GameKind kind) {
    for (final g in games) {
      if (g.kind == kind) return {...g.expansions};
    }
    return {};
  }

  // Partage

  static String cleanCode(String raw) =>
      raw.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  /// Rejoint un groupe. Lève [WrongCode] si le code est inconnu. Les parties
  /// déjà sur le téléphone sont envoyées au groupe.
  Future<void> join(String raw) async {
    final c = cleanCode(raw);
    final reply = await _remote.sync(code: c, push: const []);
    code = c;
    for (final id in _games.keys) {
      _dirty[id] = ++_revision;
    }
    _apply(reply);
    syncState = SyncState.idle;
    await _persist();
    notifyListeners();
    unawaited(sync());
  }

  Future<void> leave() async {
    code = null;
    members = [];
    _cursor = null;
    syncState = SyncState.off;
    await _persist();
    notifyListeners();
  }

  Future<void> sync() {
    if (code == null) return Future.value();
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _syncAll().whenComplete(() => _running = null);
  }

  Future<void> _syncAll() async {
    syncState = SyncState.running;
    notifyListeners();
    try {
      do {
        _again = false;
        final current = code;
        if (current == null) return;
        final sent = Map.fromEntries(_dirty.entries.take(_batch));
        final reply = await _remote.sync(
          code: current,
          since: _cursor,
          push: [
            for (final id in sent.keys)
              RemoteRow(
                id: id,
                deleted: !_games.containsKey(id),
                payload: _games[id]?.toJson(),
              ),
          ],
        );
        if (code != current) return;
        sent.forEach((id, rev) {
          if (_dirty[id] == rev) _dirty.remove(id);
        });
        _apply(reply);
        await _persist();
        if (sent.length == _batch && _dirty.isNotEmpty) _again = true;
      } while (_again);
      syncState = SyncState.idle;
    } on WrongCode {
      syncState = SyncState.wrongCode;
    } on Object catch (e) {
      debugPrint('Synchro reportée : $e');
      syncState = SyncState.offline;
    } finally {
      if (code == null) syncState = SyncState.off;
      notifyListeners();
    }
  }

  void _apply(SyncReply reply) {
    for (final row in reply.rows) {
      if (_dirty.containsKey(row.id)) continue;
      if (row.deleted) {
        _games.remove(row.id);
        continue;
      }
      try {
        _games[row.id] = Game.fromJson(row.payload!);
      } on Object catch (e) {
        debugPrint('Partie ignorée ${row.id} : $e');
      }
    }
    members = reply.members;
    _cursor = reply.cursor;
  }
}
