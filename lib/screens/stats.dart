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
  final Map<Expansion, bool> _ext = {};
  final Set<String> _hidden = {};
  bool _open = false;

  StatsFilter get _filter =>
      StatsFilter(kind: _kind, expansions: {..._ext}, hidden: {..._hidden});

  String get _summary => _hidden.isEmpty
      ? 'Choisir les joueurs'
      : '${plural(_hidden.length, 'joueur')} masqué${_hidden.length > 1 ? 's' : ''}';

  /// Peu importe, puis avec, puis sans.
  void _cycle(Expansion e) => setState(() {
    switch (_ext[e]) {
      case null:
        _ext[e] = true;
      case true:
        _ext[e] = false;
      case false:
        _ext.remove(e);
    }
  });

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
                            _ext.clear();
                          }),
                        ),
                    ],
                  ),
                  ..._expansionFilter(),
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

  List<Widget> _expansionFilter() {
    final list = Expansion.of(_kind);
    final base = list.every((e) => _ext[e] == false);
    return [
      const SizedBox(height: 16),
      const Text(
        'Extensions : touche pour avec, sans, ou peu importe',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          Choice(
            label: 'Jeu de base',
            radio: true,
            selected: base,
            onTap: () => setState(() {
              _ext.clear();
              if (!base) _ext.addAll({for (final e in list) e: false});
            }),
          ),
          for (final e in list)
            Choice(
              label: switch (_ext[e]) {
                null => e.label,
                true => 'Avec ${e.label}',
                false => 'Sans ${e.label}',
              },
              radio: true,
              selected: !base && _ext[e] != null,
              color: _ext[e] == false && !base ? C.clay : null,
              onTap: () => _cycle(e),
            ),
        ],
      ),
    ];
  }

  List<Widget> _filters() {
    final names = <String, String>{};
    for (final n in widget.store.knownNames) {
      names.putIfAbsent(playerKey(n), () => n);
    }
    return [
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
      if (s.coins.points != null)
        _Record(
          label: 'Plus de pièces en fin de partie',
          value: '${s.coins.points}',
          who: s.coins.names,
          onTap: () => _openGame(s.coins.game),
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
      const _Title('Victoires par plateau'),
      for (final e in ranked(s.wonders))
        _TallyRow(glyph: e.key.glyph, label: e.key.label, tally: e.value),
    ],
    if (s.presence.isNotEmpty) ...[
      const _Title('Apparition des plateaux'),
      const Text(
        'Part des parties où le plateau était sur la table. Ceux d’une extension ne comptent que les parties avec elle.',
        style: TextStyle(fontSize: 16),
      ),
      const SizedBox(height: 8),
      for (final e in byRate(s.presence)) _PresenceRow(e.key, e.value),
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
          final p = _of(filter);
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

  PlayerStats? _of(StatsFilter? f) => f == null
      ? null
      : Stats(
          store.games,
          f,
        ).players.where((p) => p.key == playerId).firstOrNull;

  /// Ce qui lui réussit, avec puis sans Armada.
  List<Widget> _maritime() => [
    const _Title('Ce qui lui réussit'),
    for (final present in [true, false])
      if (filter.only(Expansion.armada, present: present) case final f?)
        _BestSetup(present ? 'Avec Armada' : 'Sans Armada', _of(f)),
  ];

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
      if (filter.kind == GameKind.wonders) ..._maritime(),
      if (p.setups.isNotEmpty) ...[
        const _Title('Ses configurations'),
        for (final e in ranked(p.setups).take(8))
          _TallyRow(
            glyph: e.key.$1.glyph,
            label: '${e.key.$1.label}, ${e.key.$2}',
            tally: e.value,
          ),
      ],
      if (p.focus.isNotEmpty) ...[
        const _Title('Selon sa catégorie forte'),
        const Text(
          'La catégorie qui a le plus creusé l’écart avec les autres.',
          style: TextStyle(fontSize: 16),
        ),
        for (final e in ranked(p.focus))
          _TallyRow(
            glyph: e.key.glyph,
            label: e.key.label,
            tally: e.value,
            color: _tint(e.key, night: night),
          ),
      ],
      if (p.bestBy.isNotEmpty) ...[
        const _Title('Ses records'),
        if (p.coins.points != null)
          _Record(
            label: 'Pièces en fin de partie',
            value: '${p.coins.points}',
            who: frenchDate(p.coins.game.playedAt),
            onTap: () => open(p.coins.game),
          ),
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
        const _Title('Plateaux reçus'),
        const Text(
          'Part de ses parties avec ce plateau.',
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 8),
        for (final e in byRate(p.presence)) _PresenceRow(e.key, e.value),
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
  const new({
    required this.label,
    required this.tally,
    this.glyph,
    this.color = C.clay,
  });
  final Color color;
  final String label;
  final Tally tally;
  final Glyph? glyph;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        if (glyph != null) ...[
          GlyphIcon(glyph!, color: color, size: 28),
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

/// Meilleur plateau, meilleure configuration et meilleure catégorie d'un
/// joueur dans un groupe de parties.
class _BestSetup extends StatelessWidget {
  const new(this.title, this.stats);
  final String title;
  final PlayerStats? stats;

  @override
  Widget build(BuildContext context) {
    final p = stats;
    (String, Tally)? top<K>(Map<K, Tally> m, String Function(K) name) {
      final won = ranked(m).where((e) => e.value.wins > 0).firstOrNull;
      return won == null ? null : (name(won.key), won.value);
    }

    final lines = p == null
        ? const <(String, (String, Tally)?)>[]
        : [
            ('Plateau', top(p.wonders, (w) => w.label)),
            (
              'Plateau et extensions',
              top(p.setups, (s) => '${s.$1.label}, ${s.$2}'),
            ),
            ('Catégorie forte', top(p.focus, (c) => c.label)),
          ];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      width: double.infinity,
      decoration: BoxDecoration(
        color: C.paper,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: display.copyWith(fontSize: 21)),
          Text(
            p == null ? 'Aucune partie pour l’instant.' : winsOf(p.all),
            style: const TextStyle(fontSize: 16),
          ),
          if (p != null && p.all.wins > 0)
            for (final (label, best) in lines)
              if (best != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: const TextStyle(fontSize: 15)),
                      Text(best.$1, style: strong.copyWith(fontSize: 18)),
                      Text(
                        winsOf(best.$2),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
        ],
      ),
    );
  }
}

class _PresenceRow extends StatelessWidget {
  const new(this.wonder, this.presence);
  final Wonder wonder;
  final Presence presence;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color!;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            GlyphIcon(wonder.glyph, color: C.clay, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(wonder.label, style: strong.copyWith(fontSize: 18)),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    color: color.withValues(alpha: .15),
                    alignment: Alignment.centerLeft,
                    height: 8,
                    child: FractionallySizedBox(
                      widthFactor: presence.rate,
                      child: Container(height: 8, color: C.clay),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    presence.seen == 0
                        ? 'jamais en ${plural(presence.possible, 'partie')}'
                        : '${presence.seen} fois sur ${presence.possible}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 76,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  percent(presence.rate),
                  style: display.copyWith(fontSize: 24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
