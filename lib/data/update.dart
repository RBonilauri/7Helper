import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

/// Fixés par la compilation sur GitHub. 0 pour une compilation locale.
const installedBuild = int.fromEnvironment('BUILD_NUMBER');

const _repo = 'RBonilauri/7Helper';

class Release {
  const new({required this.build, required this.apk});
  final int build;
  final Uri apk;

  String get version => '1.0.$build';
}

/// Lit la réponse GitHub `releases/latest`. L'étiquette `v1.0.N` porte le
/// numéro de compilation. Renvoie `null` s'il manque l'étiquette ou l'APK.
Release? parseRelease(String source) {
  final Object? j;
  try {
    j = jsonDecode(source);
  } on FormatException {
    return null;
  }
  if (j is! Map<String, dynamic>) return null;
  final tag = RegExp(r'^v1\.0\.(\d+)$').firstMatch('${j['tag_name']}');
  final assets = j['assets'];
  if (tag == null || assets is! List) return null;
  for (final a in assets.whereType<Map<String, dynamic>>()) {
    final url = '${a['browser_download_url']}';
    // Seul un APK de notre propre dépôt est accepté.
    if (url.startsWith('https://github.com/$_repo/releases/download/') &&
        url.endsWith('.apk')) {
      return Release(build: int.parse(tag.group(1)!), apk: Uri.parse(url));
    }
  }
  return null;
}

abstract interface class UpdateSource {
  Future<String> latest();
  Future<void> install(Release release, ValueChanged<double> onProgress);

  /// Ferme l'app une fois l'installeur ouvert.
  Future<void> leave();
  Future<void> openInBrowser(Release release);
}

class GitHubUpdateSource implements UpdateSource {
  const new();

  static const _app = MethodChannel('com.septhelper.app/task');

  @override
  Future<String> latest() async {
    final res = await http
        .get(
          Uri.parse('https://api.github.com/repos/$_repo/releases/latest'),
          headers: {'Accept': 'application/vnd.github+json'},
        )
        .timeout(const Duration(seconds: 10));
    // 404 : aucune version publiée pour l'instant.
    if (res.statusCode == 404) return '{}';
    if (res.statusCode != 200) {
      throw http.ClientException('Réponse ${res.statusCode}');
    }
    return res.body;
  }

  @override
  Future<void> install(Release release, ValueChanged<double> onProgress) async {
    final client = http.Client();
    final file = File('${Directory.systemTemp.path}/7helper.apk');
    try {
      final res = await client
          .send(http.Request('GET', release.apk))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw http.ClientException('Réponse ${res.statusCode}');
      }
      final total = res.contentLength ?? 0;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in res.stream.timeout(
          const Duration(seconds: 30),
        )) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) onProgress(received / total);
        }
      } finally {
        await sink.close();
      }
      if (total > 0 && received != total) {
        throw const HttpException('Téléchargement incomplet');
      }
    } finally {
      client.close();
    }
    final opened = await OpenFilex.open(
      file.path,
      type: 'application/vnd.android.package-archive',
    );
    if (opened.type != ResultType.done) throw StateError(opened.message);
  }

  @override
  Future<void> leave() => _app.invokeMethod<void>('close');

  @override
  Future<void> openInBrowser(Release release) async {
    await launchUrl(release.apk, mode: LaunchMode.externalApplication);
  }
}

enum UpdateState {
  unknown,
  checking,
  upToDate,
  available,
  downloading,
  installing,
  checkFailed,
  installFailed,
}

class Updater extends ChangeNotifier {
  new(this._source, {this.build = installedBuild});

  final UpdateSource _source;
  final int build;

  UpdateState state = UpdateState.unknown;
  Release? release;
  double progress = 0;

  String get installed => build == 0 ? 'de développement' : '1.0.$build';
  bool get hasUpdate => release != null;

  Future<void> check() async {
    if (state == UpdateState.checking || state == UpdateState.downloading) {
      return;
    }
    _set(UpdateState.checking);
    try {
      final r = parseRelease(await _source.latest());
      release = r != null && r.build > build ? r : null;
      _set(release == null ? UpdateState.upToDate : UpdateState.available);
    } on Object catch (e) {
      debugPrint('Vérification impossible : $e');
      _set(UpdateState.checkFailed);
    }
  }

  Future<void> install() async {
    final r = release;
    if (r == null || state == UpdateState.downloading) return;
    progress = 0;
    _set(UpdateState.downloading);
    try {
      await _source.install(r, (p) {
        // Un rafraîchissement par centième suffit.
        if (p - progress >= .01 || p >= 1) {
          progress = p;
          notifyListeners();
        }
      });
    } on Object catch (e) {
      debugPrint('Installation impossible : $e');
      return _set(UpdateState.installFailed);
    }
    _set(UpdateState.installing);
    try {
      // Sinon Android garde l'ancienne fenêtre à côté de la nouvelle.
      await _source.leave();
    } on Object catch (e) {
      debugPrint('Fermeture impossible : $e');
    }
  }

  Future<void> openInBrowser() async {
    if (release != null) await _source.openInBrowser(release!);
  }

  void _set(UpdateState s) {
    state = s;
    notifyListeners();
  }
}
