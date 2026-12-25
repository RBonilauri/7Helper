import 'dart:async';
import 'dart:math';

import 'package:helper7/data/store.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/domain/game.dart';
import 'package:helper7/domain/score.dart';
import 'package:helper7/domain/stats.dart';
import 'package:helper7/screens/duel.dart';
import 'package:helper7/screens/score.dart';
import 'package:helper7/theme.dart';
import 'package:helper7/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

void openResult(BuildContext context, Store store, Game g) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => ResultScreen(store, g, saved: false)),
);

/// Chaque cité devient un monument dont les étages sont les points gagnés.
class ResultScreen extends StatelessWidget {
  const new(this.store, this.game, {required this.saved, super.key});
  final Store store;
  final Game game;
  final bool saved;

  bool get _night => game.kind == GameKind.duel;

  Future<void> _save(BuildContext context) async {
    final nav = Navigator.of(context);
    final note = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Theme(
        data: buildTheme(night: _night),
        child: _NoteSheet(initial: game.note),
      ),
    );
    if (note == null) return;
    game.note = note;
    await store.save(game);
    nav.popUntil((r) => r.isFirst);
  }

  Future<void> _delete(BuildContext context) async {
    final nav = Navigator.of(context);
    final ok = await confirm(
      context,
      title: 'Supprimer cette partie ?',
      body: store.code == null
          ? 'Elle sera effacée de ce téléphone.'
          : 'Elle sera effacée pour tout le groupe.',
      action: 'Supprimer',
    );
    if (!ok) return;
    await store.delete(game.id);
    nav.pop();
  }

  Future<void> _edit(BuildContext context) async {
    if (store.draft != null && store.draft!.id != game.id) {
      final ok = await confirm(
        context,
        title: 'Une partie est en cours',
        body: 'Corriger celle-ci effacera les points déjà saisis dans l’autre.',
        action: 'Corriger',
      );
      if (!ok || !context.mounted) return;
    }
    final g = game.copy();
    store.saveDraft(g);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _night ? DuelScreen(store, g) : ScoreScreen(store, g),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = _night ? [0, 1] : ranking(game);
    final fg = _night ? C.moon : C.ink;
    return Theme(
      data: buildTheme(night: _night),
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: _night ? C.deep : C.sand,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    ColoredBox(
                      color: _night ? C.night : C.sun,
                      child: CustomPaint(
                        painter: _Sky(night: _night),
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: MediaQuery.paddingOf(context).top,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const BackArrow(),
                                  const Spacer(),
                                  if (!saved) QuitButton(store, game.id),
                                  if (saved) ...[
                                    IconButton(
                                      tooltip: 'Corriger',
                                      color: fg,
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _edit(context),
                                    ),
                                    IconButton(
                                      tooltip: 'Supprimer',
                                      color: fg,
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => _delete(context),
                                    ),
                                  ],
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: Column(
                                  crossAxisAlignment: _night
                                      ? CrossAxisAlignment.center
                                      : CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      headline(game),
                                      textAlign: _night
                                          ? TextAlign.center
                                          : TextAlign.start,
                                      style: display.copyWith(fontSize: 34),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      subline(game),
                                      style: strong.copyWith(fontSize: 18),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              Monuments(game: game, order: order),
                              ColoredBox(
                                color: _night ? C.deep : C.clay,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    children: [
                                      for (final (k, i) in order.indexed) ...[
                                        if (k > 0)
                                          SizedBox(width: _night ? 60 : 6),
                                        Expanded(
                                          child: Text(
                                            game.players[i].name,
                                            textAlign: !_night
                                                ? TextAlign.center
                                                : (k == 0
                                                      ? TextAlign.start
                                                      : TextAlign.end),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: strong.copyWith(
                                              color: C.cream,
                                              fontSize: order.length > 5
                                                  ? 14
                                                  : 17,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!saved) _Broken(brokenRecords(store.games, game)),
                    if (saved) _Details(game: game, order: order),
                    if (saved && game.note.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Remarque',
                              style: display.copyWith(fontSize: 22),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              game.note,
                              style: const TextStyle(fontSize: 18),
                            ),
                          ],
                        ),
                      ),
                    _Table(game: game, order: order),
                  ],
                ),
              ),
              if (!saved)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: FilledButton(
                      onPressed: () => _save(context),
                      child: Text(
                        _night
                            ? 'Enregistrer le duel'
                            : 'Enregistrer la partie',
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
}

class Monuments extends StatelessWidget {
  const new({
    required this.game,
    required this.order,
    this.height = 280,
    super.key,
  });
  final Game game;
  final List<int> order;
  final double height;

  @override
  Widget build(BuildContext context) {
    final night = game.kind == GameKind.duel;
    // Les civils portent l'édifice, le reste monte dessus.
    final cats = game.categories;
    final stack = [
      Category.civil,
      ...cats.where((c) => c != Category.civil),
    ].reversed.toList();
    int up(int p) => stack.fold(0, (s, c) => s + max(0, pointsFor(game, p, c)));
    final tallest = max(1, order.map(up).reduce(max));
    final unit = height / tallest;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (k, p) in order.indexed) ...[
            if (k > 0) SizedBox(width: night ? 60 : 6),
            Expanded(
              child: _tower(
                p,
                stack.where((c) => pointsFor(game, p, c) > 0).toList(),
                unit,
                night,
                k,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tower(int p, List<Category> tiers, double unit, bool night, int k) {
    final align = night
        ? (k == 0 ? CrossAxisAlignment.start : CrossAxisAlignment.end)
        : CrossAxisAlignment.center;
    return LayoutBuilder(
      builder: (context, box) => Column(
        crossAxisAlignment: align,
        children: [
          FittedBox(
            child: Text(
              signed(totalFor(game, p)),
              style: display.copyWith(
                fontSize: night ? 52 : (order.length > 5 ? 26 : 34),
                height: 1.15,
              ),
            ),
          ),
          for (final (t, c) in tiers.indexed)
            Builder(
              builder: (_) {
                final n = pointsFor(game, p, c);
                final h = n * unit;
                return Container(
                  width: box.maxWidth * (.4 + .6 * (t + 1) / tiers.length),
                  height: h,
                  color: c.color,
                  alignment: Alignment.center,
                  child: h < 16
                      ? null
                      : Text(
                          '$n',
                          textScaler: TextScaler.noScaling,
                          style: strong.copyWith(
                            color: C.cream,
                            fontSize: 15,
                            height: 1,
                          ),
                        ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Quand, avec quelles extensions, et qui jouait quel plateau.
class _Details extends StatelessWidget {
  const new({required this.game, required this.order});
  final Game game;
  final List<int> order;

  @override
  Widget build(BuildContext context) {
    final duel = game.kind == GameKind.duel;
    final title = display.copyWith(fontSize: 22);
    // Dans l'ordre du jeu, pas celui des cases cochées.
    final played = Expansion.of(game.kind).where(game.expansions.contains);
    final boards = [
      for (final i in order)
        if (game.players[i].wonder != null) game.players[i],
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.schedule, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  frenchDateTime(game.playedAt),
                  style: strong.copyWith(fontSize: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Extensions', style: title),
          const SizedBox(height: 8),
          if (played.isEmpty)
            const Text(
              'Jeu de base, sans extension',
              style: TextStyle(fontSize: 18),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in played)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: duel ? C.gold : C.lapis,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      e.label,
                      style: strong.copyWith(
                        fontSize: 18,
                        color: duel ? C.night : C.cream,
                      ),
                    ),
                  ),
              ],
            ),
          if (boards.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Plateaux', style: title),
            const SizedBox(height: 4),
            for (final p in boards)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    GlyphIcon(p.wonder!.glyph, color: C.clay, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(p.name, style: const TextStyle(fontSize: 18)),
                    ),
                    const SizedBox(width: 8),
                    Text(p.wonder!.label, style: strong.copyWith(fontSize: 18)),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const new({required this.game, required this.order});
  final Game game;
  final List<int> order;

  @override
  Widget build(BuildContext context) {
    final winners = outcomeOf(game).winners;
    final cats = game.categories;
    return LayoutBuilder(
      builder: (context, box) {
        const label = 112.0;
        final w = max(
          38,
          (box.maxWidth - 32 - label) / order.length,
        ).toDouble();
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: label),
                  for (final p in order)
                    SizedBox(
                      width: w,
                      child: Text(
                        game.players[p].name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: strong.copyWith(fontSize: 14),
                      ),
                    ),
                ],
              ),
              for (final c in cats)
                SizedBox(
                  height:
                      34 * max(1, MediaQuery.textScalerOf(context).scale(1)),
                  child: Row(
                    children: [
                      SizedBox(
                        width: label,
                        child: Row(
                          children: [
                            Container(
                              width: 14,
                              height: 20,
                              decoration: BoxDecoration(
                                color: c.color,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                c.short,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final p in order)
                        SizedBox(
                          width: w,
                          child: Text(
                            signed(pointsFor(game, p, c)),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: winners.contains(p)
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              fontFeatures: const [FontFeature.liningFigures()],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Sky extends CustomPainter {
  const new({required this.night});
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final c = night
        ? Offset(size.width / 2, size.height * .55)
        : Offset(size.width * .18, size.height * .56);
    canvas
      ..drawCircle(
        c,
        night ? 124 : 190,
        Paint()
          ..color = night ? const Color(0xFF1E3A6B) : const Color(0xFFF6C768),
      )
      ..drawCircle(
        c,
        night ? 56 : 124,
        Paint()
          ..color = night ? const Color(0xFFE9D9A8) : const Color(0xFFFCE3A2),
      );
  }

  @override
  bool shouldRepaint(_Sky old) => old.night != night;
}

class _NoteSheet extends StatefulWidget {
  const new({required this.initial});
  final String initial;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).bottomSheetTheme.backgroundColor!,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Une remarque ?',
                style: display.copyWith(
                  fontSize: 26,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _text,
                minLines: 2,
                maxLines: 5,
                maxLength: 300,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(hintText: 'Facultatif'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => Navigator.pop(context, _text.text.trim()),
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Annonce les records que la partie vient de battre.
class _Broken extends StatelessWidget {
  const new(this.records);
  final List<BrokenRecord> records;

  static const _shown = 5;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) return const SizedBox.shrink();
    final more = records.length - _shown;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.gold,
        borderRadius: BorderRadius.circular(4),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: C.ink, fontSize: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.emoji_events, color: C.ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    records.length > 1 ? 'Records battus' : 'Record battu',
                    style: display.copyWith(fontSize: 24, color: C.ink),
                  ),
                ),
              ],
            ),
            for (final r in records.take(_shown))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.player}, ${r.label} : ${r.value}', style: strong),
                    Text(
                      r.holder == null
                          ? 'Avant : ${r.before}'
                          : 'Avant : ${r.before} par ${r.holder}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            if (more > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Et $more ${more > 1 ? 'autres' : 'autre'}'),
              ),
          ],
        ),
      ),
    );
  }
}
