import 'package:helper7/data/remote.dart';
import 'package:helper7/data/store.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/theme.dart';
import 'package:helper7/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

class GroupScreen extends StatefulWidget {
  const new(this.store, {super.key});
  final Store store;

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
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
                      Text('Groupe', style: display.copyWith(fontSize: 34)),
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
