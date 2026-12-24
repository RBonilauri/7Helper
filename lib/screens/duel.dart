import 'package:helper7/data/store.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/screens/result.dart';
import 'package:helper7/theme.dart';
import 'package:helper7/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

class DuelScreen extends StatefulWidget {
  const new(this.store, this.game, {super.key});
  final Store store;
  final Game game;

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  Game get g => widget.game;

  void _change(VoidCallback f) {
    setState(f);
    widget.store.saveDraft(g);
  }

  void _push(int d) => _change(
    () => g.conflict = (g.conflict + d).clamp(-Game.capital, Game.capital),
  );

  @override
  Widget build(BuildContext context) {
    final o = outcomeOf(g);
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final rows = g.categories.where((c) => c != Category.military).toList();
    return Theme(
      data: buildTheme(night: true),
      child: Builder(
        builder: (context) => Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context),
              if (!typing) _track(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  children: [
                    for (final c in rows) _row(c),
                    const SizedBox(height: 10),
                    Text(
                      'Victoire immédiate',
                      textAlign: TextAlign.center,
                      style: display.copyWith(fontSize: 22),
                    ),
                    _sudden(
                      Supremacy.science,
                      '6 symboles\ndifférents',
                      const Color(0xFF7FC08C),
                    ),
                    if (g.expansions.contains(Expansion.agora))
                      _sudden(
                        Supremacy.politics,
                        '6 Chambres\ncontrôlées',
                        const Color(0xFFB9B2F0),
                      ),
                  ],
                ),
              ),
              if (!typing)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                    child: FilledButton(
                      onPressed: () => openResult(context, widget.store, g),
                      child: Text(
                        o.supremacy == null
                            ? 'Voir le résultat'
                            : 'Victoire ${o.supremacy!.label} de ${g.players[o.winners.first].name}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    Widget side(int i) => Expanded(
      child: Container(
        color: i == 0 ? C.red : C.blue,
        padding: EdgeInsets.fromLTRB(
          i == 0 ? 20 : 40,
          top + 46,
          i == 0 ? 40 : 20,
          10,
        ),
        child: Column(
          crossAxisAlignment: i == 0
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
          children: [
            Text(
              g.players[i].name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: strong.copyWith(fontSize: 19, height: 1.1),
            ),
            FittedBox(
              child: Text(
                signed(totalFor(g, i)),
                style: display.copyWith(fontSize: 54, height: 1),
              ),
            ),
          ],
        ),
      ),
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [side(0), side(1)],
          ),
        ),
        Positioned(
          bottom: 14,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFE9D9A8),
              shape: BoxShape.circle,
              border: Border.all(color: C.night, width: 7),
            ),
            child: const Center(
              child: GlyphIcon(Glyph.swords, color: C.night, size: 30),
            ),
          ),
        ),
        Positioned(left: 4, top: top, child: const BackArrow()),
        Positioned(right: 4, top: top, child: QuitButton(widget.store, g.id)),
      ],
    );
  }

  Widget _track() {
    final m = g.conflict.abs();
    final who = g.players[g.conflict > 0 ? 0 : 1].name;
    final text = switch (m) {
      0 => 'Conflit à l’équilibre',
      Game.capital => 'Capitale prise : $who gagne',
      _ => 'Avantage militaire : $who +${conflictPoints(m)}',
    };
    Widget arrow({required bool left}) => Semantics(
      button: true,
      label: 'Avancer le pion pour ${g.players[left ? 1 : 0].name}',
      excludeSemantics: true,
      child: Material(
        color: left ? C.blue : C.red,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          onTap: () => _push(left ? -1 : 1),
          child: SizedBox.square(
            dimension: 48,
            child: Icon(
              left ? Icons.arrow_back : Icons.arrow_forward,
              color: C.moon,
            ),
          ),
        ),
      ),
    );
    Color cell(int n) {
      final k = n.abs();
      if (n == g.conflict) return const Color(0xFFF0C45C);
      if (k == 0) return const Color(0xFFE9D9A8);
      final i = k <= 2 ? 0 : (k <= 5 ? 1 : 2);
      return n < 0
          ? const [Color(0xFFE39A84), Color(0xFFC4583F), C.red][i]
          : const [Color(0xFF8FBDEB), Color(0xFF4C8ACB), C.blue][i];
    }

    return Container(
      color: C.deep,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        children: [
          Row(
            children: [
              arrow(left: true),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      for (var n = -Game.capital; n <= Game.capital; n++)
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            height: n == g.conflict
                                ? 48
                                : (n.abs() == Game.capital ? 36 : 24),
                            decoration: BoxDecoration(
                              color: cell(n),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              arrow(left: false),
            ],
          ),
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(text, textAlign: TextAlign.center, style: strong),
          ),
        ],
      ),
    );
  }

  Widget _row(Category c) {
    Widget side(int i) => ScoreStepper(
      key: ValueKey('${c.name}-$i'),
      label:
          '${c == Category.treasury ? 'Pièces' : c.label}, ${g.players[i].name}',
      value: g.players[i][c],
      min: c.min,
      max: c.max,
      size: 44,
      valueWidth: 38,
      fontSize: 21,
      fill: i == 0 ? C.red : C.blue,
      line: i == 0 ? C.redLine : C.blueLine,
      onChanged: (v) => _change(() => g.players[i].values[c] = v),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          side(0),
          Expanded(
            child: Column(
              children: [
                GlyphIcon(
                  c.glyph,
                  color: HSLColor.fromColor(c.color)
                      .withLightness(.72)
                      .toColor(),
                ),
                Text(
                  switch (c) {
                    Category.treasury => 'Pièces',
                    Category.wonder => 'Merveilles',
                    _ => c.short,
                  },
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          side(1),
        ],
      ),
    );
  }

  Widget _sudden(Supremacy s, String label, Color color) {
    Widget side(int i) => Expanded(
      child: Choice(
        label: g.players[i].name,
        radio: true,
        color: color,
        selected: g.suddenWin == s && g.suddenWinner == i,
        onTap: () => _change(() {
          final on = g.suddenWin == s && g.suddenWinner == i;
          g
            ..suddenWin = on ? null : s
            ..suddenWinner = on ? null : i;
        }),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          side(0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          ),
          side(1),
        ],
      ),
    );
  }
}
