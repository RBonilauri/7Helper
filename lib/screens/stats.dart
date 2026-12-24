import 'package:helper7/data/store.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/domain/stats.dart';
import 'package:helper7/screens/home.dart';
import 'package:helper7/screens/result.dart';
import 'package:helper7/theme.dart';
import 'package:helper7/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

String decimal(double v) => v.abs().toStringAsFixed(1).replaceAll('.', ',');
String withSign(double v) =>
    v.abs() < .05 ? '0' : '${v < 0 ? '−' : '+'}${decimal(v)}';
String percent(double v) => '${(v * 100).round()} %';
String plural(int n, String word) => '$n $word${n > 1 ? 's' : ''}';
String winsOf(Tally t) => '${plural(t.wins, 'victoire')} sur ${t.games}';

/// Une couleur de catégorie lisible sur le fond du jeu.
Color _tint(Category c, {required bool night}) =>
    night ? HSLColor.fromColor(c.color).withLightness(.6).toColor() : c.color;

class StatsScreen extends StatefulWidget {
  const new(this.store, {super.key});
  final Store store;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  GameKind _kind = GameKind.wonders;
  bool _base = false;
  Expansion? _ext;
  final Set<String> _hidden = {};
  bool _open = false;

  StatsFilter get _filter => StatsFilter(
    kind: _kind,
    baseOnly: _base,
    expansion: _ext,
    hidden: {..._hidden},
  );

  String get _summary {
    final parts = [
      if (_base) 'jeu de base' else if (_ext != null) _ext!.label,
      if (_hidden.isNotEmpty)
        '${plural(_hidden.length, 'joueur')} masqué${_hidden.length > 1 ? 's' : ''}',
    ];
    return parts.isEmpty ? 'Filtres' : 'Filtres : ${parts.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final night = _kind == GameKind.duel;
    return Theme(
      data: buildTheme(night: night),
      child: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final stats = Stats(widget.store.games, _filter);
          return Scaffold(
            body: SafeArea(
              bottom: false,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  32 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: BackArrow(),
                  ),
                  Text('Statistiques', style: display.copyWith(fontSize: 34)),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final k in GameKind.values)
                        Choice(
                          label: k.label,
                          radio: true,
                          selected: _kind == k,
                          onTap: () => setState(() {
                            _kind = k;
                            _ext = null;
                            _base = false;
                          }),
                        ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: () => setState(() => _open = !_open),
                      icon: Icon(_open ? Icons.expand_less : Icons.tune),
                      label: Text(_summary),
                    ),
                  ),
                  if (_open) ..._filters(),
                  if (stats.games == 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'Aucune partie enregistrée avec ces choix.',
                        style: TextStyle(fontSize: 18),
                      ),
                    )
                  else
                    ..._body(context, stats, night: night),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _filters() {
    final names = <String, String>{};
    for (final n in widget.store.knownNames) {
      names.putIfAbsent(playerKey(n), () => n);
    }
    return [
      const Text(
        'Extensions',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          Choice(
            label: 'Toutes les parties',
            radio: true,
            selected: !_base && _ext == null,
            onTap: () => setState(() {
              _base = false;
              _ext = null;
            }),
          ),
          Choice(
            label: 'Jeu de base',
            radio: true,
            selected: _base,
            onTap: () => setState(() {
              _base = true;
              _ext = null;
            }),
          ),
          for (final e in Expansion.of(_kind))
            Choice(
              label: e.label,
              radio: true,
              selected: _ext == e,
              onTap: () => setState(() {
                _base = false;
                _ext = e;
              }),
            ),
        ],
      ),
      const SizedBox(height: 14),
      const Text(
        'Joueurs',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in names.entries)
            Choice(
              label: e.value,
              selected: !_hidden.contains(e.key),
              onTap: () => setState(
                () => _hidden.contains(e.key)
                    ? _hidden.remove(e.key)
                    : _hidden.add(e.key),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
    ];
  }

  void _openGame(Game g) =>
      push(context, ResultScreen(widget.store, g, saved: true));

  List<Widget> _body(BuildContext context, Stats s, {required bool night}) => [
    Text(
      '${plural(s.games, 'partie')}${s.sudden > 0 ? ', dont ${s.sudden} par suprématie (sans décompte)' : ''}',
      style: const TextStyle(fontSize: 17),
    ),
    const _Title('Joueurs'),
    for (final p in s.players)
      _Card(
        onTap: () => push(context, PlayerScreen(widget.store, _filter, p.key)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: strong.copyWith(fontSize: 20)),
                  Text(p.title, style: display.copyWith(fontSize: 19)),
                  const SizedBox(height: 2),
                  Text(
                    [
                      winsOf(p.all),
                      if (p.all.average != null)
                        'moyenne ${decimal(p.all.average!)}',
                    ].join(', '),
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(percent(p.all.rate), style: display.copyWith(fontSize: 28)),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    if (s.best.points != null) ...[
      const _Title('Records'),
      _Record(
        label: 'Meilleur score',
        value: '${s.best.points}',
        who: s.best.names,
        onTap: () => _openGame(s.best.game),
      ),
      if (s.widest != null)
        _Record(
          label: 'Plus grand écart',
          value: '${s.widest!.$2}',
          who: headline(s.widest!.$1),
          onTap: () => _openGame(s.widest!.$1),
        ),
      if (s.tightest != null && s.tightest!.$1 != s.widest!.$1)
        _Record(
          label: 'Victoire la plus serrée',
          value: '${s.tightest!.$2}',
          who: headline(s.tightest!.$1),
          onTap: () => _openGame(s.tightest!.$1),
        ),
      const _Title('Records par catégorie'),
      for (final c in Category.forGame(_kind, {
        ...Expansion.of(_kind),
      }).followedBy([if (_kind == GameKind.duel) Category.guild]))
        if (s.bestBy[c] case final Best b)
          _Record(
            label: c.label,
            value: '${b.points}',
            who: b.names,
            category: c,
            night: night,
            onTap: () => _openGame(b.game),
          ),
    ],
    if (s.wonders.isNotEmpty) ...[
      const _Title('Plateaux'),
      for (final e in ranked(s.wonders))
        _TallyRow(glyph: e.key.glyph, label: e.key.label, tally: e.value),
    ],
  ];
}

/// Le profil d'un joueur, avec les mêmes filtres que la page précédente.
class PlayerScreen extends StatelessWidget {
  const new(this.store, this.filter, this.playerId, {super.key});
  final Store store;
  final StatsFilter filter;
  final String playerId;

  @override
  Widget build(BuildContext context) {
    final night = filter.kind == GameKind.duel;
    return Theme(
      data: buildTheme(night: night),
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final p = Stats(
            store.games,
            filter,
          ).players.where((p) => p.key == playerId).firstOrNull;
          return Scaffold(
            body: SafeArea(
              bottom: false,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  32 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: BackArrow(),
                  ),
                  if (p == null)
                    const Text(
                      'Aucune partie avec ces choix.',
                      style: TextStyle(fontSize: 18),
                    )
                  else
                    ..._body(context, p, night: night),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _explain(PlayerStats p) {
    if (!p.hasStyle) {
      final n = minGamesForStyle - p.scored;
      return 'Encore ${plural(n, 'partie')} pour connaître son style.';
    }
    final up = p.strength;
    final down = p.weakness;
    return [
      if (up == null)
        'Aucune catégorie ne se détache : ses points viennent de partout.'
      else
        '${up.$1.label} : ${decimal(up.$2)} points de plus que les autres en moyenne.',
      if (down != null)
        'Point faible : ${down.$1.label.toLowerCase()}, ${decimal(down.$2)} points de moins.',
    ].join('\n');
  }

  List<Widget> _body(
    BuildContext context,
    PlayerStats p, {
    required bool night,
  }) {
    void open(Game g) => push(context, ResultScreen(store, g, saved: true));
    final style = p.style;
    final widest = style.isEmpty
        ? 1.0
        : style.map((e) => e.$2.abs()).reduce((a, b) => a > b ? a : b);
    final fav = p.favourite;
    final sudden = p.supremacies.entries
        .map(
          (e) =>
              '${plural(e.value, 'victoire')} ${e.key.label}${e.value > 1 ? 's' : ''}',
        )
        .join(', ');
    return [
      Text(p.name, style: strong.copyWith(fontSize: 22)),
      Text(p.title, style: display.copyWith(fontSize: 34)),
      const SizedBox(height: 8),
      Text(_explain(p), style: const TextStyle(fontSize: 18)),
      const SizedBox(height: 18),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Figure(percent(p.all.rate), winsOf(p.all)),
          if (p.all.average != null)
            _Figure(decimal(p.all.average!), 'en moyenne'),
          if (p.best.points != null)
            _Figure(
              '${p.best.points}',
              'record',
              onTap: () => open(p.best.game),
            ),
        ],
      ),
      if (sudden.isNotEmpty) ...[
        const SizedBox(height: 10),
        Text('Sans décompte : $sudden.', style: const TextStyle(fontSize: 17)),
      ],
      if (style.isNotEmpty) ...[
        const _Title('Style de jeu'),
        const Text(
          'Moyenne, puis écart avec les autres joueurs des mêmes parties.',
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 8),
        for (final (c, gap) in style)
          _StyleRow(
            category: c,
            average: p.average(c),
            gap: gap,
            share: widest == 0 ? 0 : gap / widest,
            night: night,
          ),
      ],
      if (p.bestBy.isNotEmpty) ...[
        const _Title('Ses records'),
        for (final (c, _) in style)
          if (p.bestBy[c] case final Best b)
            _Record(
              label: c.label,
              value: '${b.points}',
              who: frenchDate(b.game.playedAt),
              category: c,
              night: night,
              onTap: () => open(b.game),
            ),
      ],
      if (p.wonders.isNotEmpty) ...[
        const _Title('Ses plateaux'),
        if (fav != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              'Plateau fétiche : ${fav.label}',
              style: strong.copyWith(fontSize: 18),
            ),
          ),
        for (final e in ranked(p.wonders))
          _TallyRow(glyph: e.key.glyph, label: e.key.label, tally: e.value),
      ],
      const _Title('Selon les extensions'),
      for (final e in ranked(p.expansions))
        _TallyRow(label: e.key?.label ?? 'Jeu de base', tally: e.value),
    ];
  }
}

class _Title extends StatelessWidget {
  const new(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(text, style: display.copyWith(fontSize: 25)),
    ),
  );
}

class _Card extends StatelessWidget {
  const new({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: Theme.brightnessOf(context) == Brightness.dark
          ? const Color(0xFF1E3A6B)
          : C.paper,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          child: child,
        ),
      ),
    ),
  );
}

class _Record extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.who,
    required this.onTap,
    this.category,
    this.night = false,
  });
  final String label;
  final String value;
  final String who;
  final VoidCallback onTap;
  final Category? category;
  final bool night;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(
        children: [
          if (category != null) ...[
            GlyphIcon(
              category!.glyph,
              color: _tint(category!, night: night),
              size: 28,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: strong.copyWith(fontSize: 18)),
                Text(who, style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(value, style: display.copyWith(fontSize: 28)),
          const Icon(Icons.chevron_right, size: 20),
        ],
      ),
    ),
  );
}

class _TallyRow extends StatelessWidget {
  const new({required this.label, required this.tally, this.glyph});
  final String label;
  final Tally tally;
  final Glyph? glyph;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        if (glyph != null) ...[
          GlyphIcon(glyph!, color: C.clay, size: 28),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: strong.copyWith(fontSize: 18)),
              Text(
                [
                  winsOf(tally),
                  if (tally.average != null)
                    'moyenne ${decimal(tally.average!)}',
                ].join(', '),
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
        Text(percent(tally.rate), style: display.copyWith(fontSize: 24)),
      ],
    ),
  );
}

class _Figure extends StatelessWidget {
  const new(this.value, this.label, {this.onTap});
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: FittedBox(
              child: Text(value, style: display.copyWith(fontSize: 38)),
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 16)),
        ],
      ),
    ),
  );
}

/// Barre qui part du centre : à droite au-dessus des autres, à gauche en dessous.
class _StyleRow extends StatelessWidget {
  const new({
    required this.category,
    required this.average,
    required this.gap,
    required this.share,
    required this.night,
  });
  final Category category;
  final double average;
  final double gap;
  final double share;
  final bool night;

  @override
  Widget build(BuildContext context) {
    final line = DefaultTextStyle.of(context).style.color!
        .withValues(alpha: .35);
    final bar = FractionallySizedBox(
      widthFactor: share.abs().clamp(0, 1),
      child: Container(height: 16, color: _tint(category, night: night)),
    );
    return Semantics(
      label:
          '${category.label} : moyenne ${average < 0 ? 'moins ' : ''}${decimal(average)}, écart ${withSign(gap)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            GlyphIcon(
              category.glyph,
              color: _tint(category, night: night),
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 5,
              child: Text(
                category.short,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(
              width: 44,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '${average < 0 ? '−' : ''}${decimal(average)}',
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 7,
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: gap < 0 ? bar : null,
                    ),
                  ),
                  Container(width: 1, height: 24, color: line),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: gap > 0 ? bar : null,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 48,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  withSign(gap),
                  style: strong.copyWith(fontSize: 17),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
