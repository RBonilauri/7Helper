import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:helper7/data/store.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/screens/duel.dart';
import 'package:helper7/screens/score.dart';
import 'package:helper7/theme.dart';
import 'package:helper7/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

class SetupScreen extends StatefulWidget {
  const new(this.store, this.kind, {super.key});
  final Store store;
  final GameKind kind;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final Set<Expansion> _ext = widget.store.lastExpansions(widget.kind);
  late final List<PlayerSheet> _all;
  late int _count = _duel ? 2 : widget.store.members.length.clamp(3, 7);

  bool get _duel => widget.kind == GameKind.duel;
  List<PlayerSheet> get _players => _all.sublist(0, _count);

  @override
  void initState() {
    super.initState();
    final names = widget.store.members;
    _all = List.generate(
      7,
      (i) => PlayerSheet(
        name: i < names.length ? names[i] : 'Joueur ${i + 1}',
        wonder: _duel ? null : Wonder.values[i],
      ),
    );
  }

  List<Wonder> get _wonders => Wonder.values
      .where((w) => w.expansion == null || _ext.contains(w.expansion))
      .toList();

  void _toggle(Expansion e) => setState(() {
    _ext.contains(e) ? _ext.remove(e) : _ext.add(e);
    // Une merveille d'une extension décochée redevient à choisir.
    for (final p in _all) {
      if (p.wonder?.expansion == e && !_ext.contains(e)) {
        p.wonder = _wonders.firstWhere((w) => !_all.any((q) => q.wonder == w));
      }
    }
  });

  /// Un plateau différent pour chacun, parmi ceux des extensions cochées.
  void _draw() => setState(() {
    final boards = _wonders..shuffle();
    for (final (i, p) in _all.indexed) {
      p.wonder = boards[i];
    }
  });

  Future<void> _edit(int i) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PlayerSheet(
        player: _all[i],
        names: widget.store.knownNames,
        taken: [
          for (var j = 0; j < _count; j++)
            if (j != i) _all[j].name,
        ],
        wonders: _duel ? const [] : _wonders,
        onName: (name) => setState(() {
          // Choisir un prénom déjà placé échange les deux joueurs.
          for (final q in _all) {
            if (q != _all[i] && q.name == name) q.name = _all[i].name;
          }
          _all[i].name = name;
        }),
        onWonder: (w) => setState(() {
          for (final q in _all) {
            if (q != _all[i] && q.wonder == w) q.wonder = _all[i].wonder;
          }
          _all[i].wonder = w;
        }),
      ),
    );
  }

  void _start() {
    final g = widget.store.start(
      widget.kind,
      [for (final p in _players) PlayerSheet(name: p.name, wonder: p.wonder)],
      {..._ext},
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            _duel ? DuelScreen(widget.store, g) : ScoreScreen(widget.store, g),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Theme(
      data: buildTheme(night: _duel),
      child: Builder(
        builder: (context) => Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: _duel ? C.night : C.sun,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: SvgPicture.asset(
                        _duel ? 'assets/svg/lune.svg' : 'assets/svg/dunes.svg',
                        fit: BoxFit.cover,
                        alignment: Alignment.bottomCenter,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(4, top + 4, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const BackArrow(),
                          Padding(
                            padding: const EdgeInsets.only(left: 12, top: 4),
                            child: Text(
                              'Qui a\njoué ?',
                              style: display.copyWith(fontSize: 34),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (!_duel) ...[
                      Row(
                        children: [
                          for (var n = 3; n <= 7; n++) ...[
                            if (n > 3) const SizedBox(width: 6),
                            Expanded(
                              child: Semantics(
                                label: '$n joueurs',
                                child: Choice(
                                  label: '$n',
                                  radio: true,
                                  selected: n == _count,
                                  onTap: () => setState(() => _count = n),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    for (var i = 0; i < _count; i++)
                      _PlayerRow(
                        player: _all[i],
                        duel: _duel,
                        first: i == 0,
                        onTap: () => _edit(i),
                      ),
                    if (!_duel)
                      OutlinedButton.icon(
                        onPressed: _draw,
                        icon: const Icon(Icons.casino_outlined),
                        label: const Text('Tirer les plateaux au sort'),
                      ),
                    const SizedBox(height: 20),
                    Text('Extensions', style: display.copyWith(fontSize: 24)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final e in Expansion.of(widget.kind))
                          Choice(
                            label: e.label,
                            selected: _ext.contains(e),
                            onTap: () => _toggle(e),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: FilledButton(
                    onPressed: _start,
                    child: const Text('Compter les points'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const new({
    required this.player,
    required this.duel,
    required this.first,
    required this.onTap,
  });
  final PlayerSheet player;
  final bool duel;
  final bool first;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: duel ? (first ? C.red : C.blue) : C.paper,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              GlyphIcon(
                player.wonder?.glyph ?? (first ? Glyph.steps : Glyph.temple),
                color: duel ? C.moon : C.clay,
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(player.name, style: strong.copyWith(fontSize: 20)),
                    if (player.wonder != null) Text(player.wonder!.label),
                  ],
                ),
              ),
              const Icon(Icons.edit_outlined, semanticLabel: 'Modifier'),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PlayerSheet extends StatefulWidget {
  const new({
    required this.player,
    required this.names,
    required this.taken,
    required this.wonders,
    required this.onName,
    required this.onWonder,
  });
  final PlayerSheet player;
  final List<String> names;
  final List<String> taken;
  final List<Wonder> wonders;
  final ValueChanged<String> onName;
  final ValueChanged<Wonder> onWonder;

  @override
  State<_PlayerSheet> createState() => _PlayerSheetState();
}

class _PlayerSheetState extends State<_PlayerSheet> {
  late final _name = TextEditingController(text: widget.player.name);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final n = _name.text.trim();
    if (n.isEmpty) return setState(() => _error = 'Écris un prénom');
    if (widget.taken.contains(n) && n != widget.player.name) {
      return setState(() => _error = '$n joue déjà');
    }
    if (n != widget.player.name) widget.onName(n);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              maxLength: 20,
              textCapitalization: TextCapitalization.words,
              style: strong.copyWith(fontSize: 20),
              decoration: InputDecoration(
                labelText: 'Prénom',
                errorText: _error,
                counterText: '',
              ),
              onSubmitted: (_) => _done(),
            ),
            if (widget.names.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final n in widget.names.take(12))
                    Choice(
                      label: n,
                      radio: true,
                      selected: n == widget.player.name,
                      onTap: () {
                        widget.onName(n);
                        setState(() => _name.text = n);
                      },
                    ),
                ],
              ),
            ],
            if (widget.wonders.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text('Merveille', style: display.copyWith(fontSize: 24)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final w in widget.wonders)
                    Choice(
                      label: w.label,
                      radio: true,
                      color: Theme.of(context).colorScheme.primary,
                      selected: w == widget.player.wonder,
                      onTap: () {
                        widget.onWonder(w);
                        setState(() {});
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(onPressed: _done, child: const Text('Valider')),
          ],
        ),
      ),
    ),
  );
}
