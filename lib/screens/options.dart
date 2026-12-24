import 'package:helper7/data/remote.dart';
import 'package:helper7/data/store.dart';
import 'package:helper7/data/update.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/theme.dart';
import 'package:helper7/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

class OptionsScreen extends StatefulWidget {
  const new(this.store, this.updater, {super.key});
  final Store store;
  final Updater updater;

  @override
  State<OptionsScreen> createState() => _OptionsScreenState();
}

class _OptionsScreenState extends State<OptionsScreen> {
  final _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (Store.cleanCode(_code.text).isEmpty) {
      return setState(() => _error = 'Entre le code du groupe');
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await widget.store.join(_code.text);
    } on WrongCode {
      error = 'Ce code ne correspond à aucun groupe. Vérifie les lettres et les chiffres.';
    } on Object {
      error = 'Connexion impossible. Vérifie le réseau, puis réessaie.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  Future<void> _leave() async {
    final n = widget.store.pending;
    final ok = await confirm(
      context,
      title: 'Quitter le groupe ?',
      body: n > 0
          ? '$n ${n > 1 ? 'parties ne sont pas encore envoyées' : 'partie n’est pas encore envoyée'}. Les parties restent sur ce téléphone.'
          : 'Les parties restent sur ce téléphone, mais ne seront plus partagées.',
      action: 'Quitter',
    );
    if (ok) await widget.store.leave();
  }

  String get _status {
    final n = widget.store.pending;
    return switch (widget.store.syncState) {
      SyncState.running => 'Synchronisation en cours',
      SyncState.offline =>
        n == 0
            ? 'Hors réseau. Les nouveautés arriveront au retour du réseau.'
            : 'Hors réseau. $n ${n > 1 ? 'parties partiront' : 'partie partira'} au retour du réseau.',
      SyncState.wrongCode => 'Le code du groupe a changé. Quitte le groupe, puis entre le nouveau code.',
      _ => 'Toutes les parties sont à jour',
    };
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: buildTheme(night: true),
    child: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final s = widget.store;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BackArrow(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Options', style: display.copyWith(fontSize: 34)),
                      const SizedBox(height: 20),
                      Text(
                        'Mise à jour',
                        style: display.copyWith(fontSize: 24),
                      ),
                      const SizedBox(height: 8),
                      UpdateSection(widget.updater),
                      const SizedBox(height: 32),
                      Text('Groupe', style: display.copyWith(fontSize: 24)),
                      const SizedBox(height: 12),
                      if (s.code == null) ...[
                        const Text(
                          'Entre le code du groupe pour partager les parties entre vos téléphones. Sans code, elles restent sur celui-ci.',
                          style: TextStyle(fontSize: 18),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _code,
                          autocorrect: false,
                          enableSuggestions: false,
                          textCapitalization: TextCapitalization.characters,
                          style: strong.copyWith(
                            fontSize: 22,
                            letterSpacing: 2,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Code du groupe',
                            errorText: _error,
                            errorMaxLines: 3,
                          ),
                          onSubmitted: (_) => _join(),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _busy ? null : _join,
                          child: Text(
                            _busy ? 'Connexion' : 'Rejoindre le groupe',
                          ),
                        ),
                      ] else ...[
                        Text(
                          'Tu partages les parties avec ${joinNames(s.members)}.',
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _status,
                          style: strong.copyWith(fontSize: 18, color: C.gold),
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: s.syncState == SyncState.running
                              ? null
                              : s.sync,
                          child: const Text('Synchroniser'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _leave,
                          child: const Text('Quitter le groupe'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class UpdateSection extends StatelessWidget {
  const new(this.updater, {super.key});
  final Updater updater;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: updater,
    builder: (context, _) {
      final u = updater;
      final target = 'La version ${u.release?.version} est disponible.';
      final message = switch (u.state) {
        UpdateState.unknown || UpdateState.checking => 'Vérification en cours',
        UpdateState.upToDate => '7Helper est à jour.',
        UpdateState.available => target,
        UpdateState.downloading =>
          'Téléchargement : ${(u.progress * 100).floor()} %',
        UpdateState.installing =>
          'Confirme l’installation dans la fenêtre d’Android.',
        UpdateState.checkFailed =>
          'Vérification impossible. Vérifie le réseau, puis réessaie.',
        UpdateState.installFailed => 'La mise à jour n’a pas abouti. Réessaie, ou passe par le navigateur.',
      };
      final busy =
          u.state == UpdateState.checking || u.state == UpdateState.downloading;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Version installée : ${u.installed}',
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: strong.copyWith(fontSize: 18, color: C.gold),
            ),
          ),
          const SizedBox(height: 14),
          if (u.state == UpdateState.downloading)
            LinearProgressIndicator(
              value: u.progress > 0 ? u.progress : null,
              minHeight: 8,
              color: C.gold,
              backgroundColor: C.deep,
            )
          else if (u.hasUpdate)
            FilledButton(
              onPressed: busy ? null : u.install,
              child: const Text('Mettre à jour'),
            )
          else
            FilledButton(
              onPressed: busy ? null : u.check,
              child: const Text('Rechercher une mise à jour'),
            ),
          if (u.state == UpdateState.installFailed) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: u.openInBrowser,
              child: const Text('Télécharger avec le navigateur'),
            ),
          ],
        ],
      );
    },
  );
}
