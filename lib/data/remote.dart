import 'dart:convert';

import 'package:http/http.dart' as http;

class RemoteRow {
  const new({required this.id, required this.deleted, this.payload});
  final String id;
  final bool deleted;
  final Map<String, dynamic>? payload;

  Map<String, dynamic> toJson() => {
    'id': id,
    'deleted': deleted,
    if (payload != null) 'payload': payload,
  };
}

class SyncReply {
  const new({required this.rows, required this.members, required this.cursor});
  final List<RemoteRow> rows;
  final List<String> members;
  final String cursor;
}

class WrongCode implements Exception;

// Une seule méthode, mais remplacée par un faux serveur dans les tests.
abstract interface class Remote {
  Future<SyncReply> sync({
    required String code,
    required List<RemoteRow> push,
    String? since,
  });
}

class SupabaseRemote implements Remote {
  new({required this.url, required this.key, http.Client? client})
    : _client = client ?? http.Client();

  final String url;
  final String key;
  final http.Client _client;

  @override
  Future<SyncReply> sync({
    required String code,
    required List<RemoteRow> push,
    String? since,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$url/rest/v1/rpc/helper7_sync'),
          headers: {'apikey': key, 'Content-Type': 'application/json'},
          body: jsonEncode({
            'p_code': code,
            'p_games': [for (final r in push) r.toJson()],
            'p_since': since,
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw http.ClientException('Réponse ${res.statusCode}');
    }
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (j['error'] == 'code') throw WrongCode();
    return SyncReply(
      cursor: j['cursor'] as String,
      members: (j['members'] as List).cast<String>(),
      rows: [
        for (final r in (j['games'] as List).cast<Map<String, dynamic>>())
          RemoteRow(
            id: r['id'] as String,
            deleted: r['deleted'] as bool,
            payload: r['payload'] as Map<String, dynamic>?,
          ),
      ],
    );
  }
}
