import 'package:helper7/data/store.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/screens/result.dart';
import 'package:helper7/theme.dart';
import 'package:helper7/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

class ScoreScreen extends StatefulWidget {
  const new(this.store, this.game, {this.initial = 0, super.key});
  final Store store;
  final Game game;
  final int initial;

  @override
  State<ScoreScreen> createState() => _ScoreScreenState();
}

class _ScoreScreenState extends State<ScoreScreen> {
  late int _i = widget.initial;
  late final List<GlobalKey> _tabs = [
    for (final _ in g.categories) GlobalKey(),
  ];

  Game get g => widget.game;

  void _go(int i) {
    setState(() => _i = i);
    final tab = _tabs[i].currentContext;
    if (tab != null) {
      Scrollable.ensureVisible(
        tab,
        alignment: .5,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
      );
    }
  }

  void _change(VoidCallback f) {
    setState(f);
    widget.store.saveDraft(g);
  }

  @override
  Widget build(BuildContext context) {
    final cats = g.categories;
    final c = cats[_i];
    final last = _i == cats.length - 1;
    return Theme(
      data: buildTheme(night: false),
      child: Builder(
        builder: (context) => Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const BackArrow(),
                    Expanded(
                      child: Text(
                        'Partie à ${g.players.length} cités',
                        style: strong.copyWith(fontSize: 18),
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 66,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final fit = (box.maxWidth - 32 + 4) / cats.length - 4;
                      final w = fit < 46 ? 50.0 : fit;
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (final (k, t) in cats.indexed) ...[
                              if (k > 0) const SizedBox(width: 4),
                              Semantics(
                                key: _tabs[k],
                                button: true,
                                selected: k == _i,
                                label: t.label,
                                child: Material(
                                  color: t.color,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                  child: InkWell(
                                    onTap: () => _go(k),
                                    child: SizedBox(
                                      width: w,
                                      height: k == _i ? 64 : 48,
                                      child: Center(
                                        child: GlyphIcon(
                                          t.glyph,
                                          color: C.cream,
                                          size: 26,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  color: c.color,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.label,
                        style: display.copyWith(fontSize: 32, color: C.cream),
                      ),
                      const SizedBox(height: 4),
                      Text(c.hint, style: const TextStyle(color: C.cream)),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    children: [
                      for (var p = 0; p < g.players.length; p++) _row(c, p),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: FilledButton(
                    onPressed: last
                        ? () => openResult(context, widget.store, g)
                        : () => _go(_i + 1),
                    child: Text(
                      last
                          ? 'Voir le résultat'
                          : 'Continuer : ${cats[_i + 1].label.toLowerCase()}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(Category c, int i) {
    final p = g.players[i];
    final science = c == Category.science;
    final points = pointsFor(g, i, c);
    final prefix = c == Category.treasury || c == Category.debts
        ? '${signed(points)} ici, '
        : '';
    final total = '${signed(totalFor(g, i))} au total';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: C.paper,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GlyphIcon(p.wonder?.glyph ?? Glyph.city, color: C.clay, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: strong.copyWith(fontSize: 19),
                    ),
                    Text('$prefix$total', style: const TextStyle(fontSize: 15)),
                  ],
                ),
              ),
              if (science)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text('$points', style: display.copyWith(fontSize: 32)),
                )
              else
                ScoreStepper(
                  key: ValueKey('${c.name}-$i'),
                  label: '${c.label}, ${p.name}',
                  value: p[c],
                  min: c.min,
                  max: c.max,
                  onChanged: (v) => _change(() => p.values[c] = v),
                ),
            ],
          ),
          if (science) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                for (final (k, s) in const [
                  ('compas', Glyph.compass),
                  ('tablettes', Glyph.tablet),
                  ('rouages', Glyph.gear),
                ].indexed) ...[
                  if (k > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _Symbol(
                      label: '${s.$1}, ${p.name}',
                      glyph: s.$2,
                      value: p.symbols[k],
                      onChanged: (v) => _change(() => p.symbols[k] = v),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Symbol extends StatelessWidget {
  const new({
    required this.label,
    required this.glyph,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final Glyph glyph;
  final int value;
  final ValueChanged<int> onChanged;

  Widget _button(String symbol, String semantic, VoidCallback? onTap) =>
      Expanded(
        child: Semantics(
          button: true,
          label: semantic,
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 50,
              child: Center(
                child: Text(
                  symbol,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 26,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFDCE3C0),
    borderRadius: BorderRadius.circular(4),
    child: Row(
      children: [
        _button(
          '−',
          '$label, retirer 1',
          value > 0 ? () => onChanged(value - 1) : null,
        ),
        Column(
          children: [
            GlyphIcon(glyph, color: const Color(0xFF23602F), size: 20),
            Text(
              '$value',
              textScaler: TextScaler.noScaling,
              semanticsLabel: '$label : $value',
              style: strong.copyWith(fontSize: 19, height: 1.1),
            ),
          ],
        ),
        _button(
          '+',
          '$label, ajouter 1',
          value < 20 ? () => onChanged(value + 1) : null,
        ),
      ],
    ),
  );
}
