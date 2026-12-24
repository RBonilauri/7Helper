import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:helper7/data/store.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/theme.dart';
import 'package:material_ui/material_ui.dart';

const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];
String frenchDate(DateTime d) =>
    '${d.day == 1 ? '1er' : d.day} ${_months[d.month - 1]} ${d.year}';

String frenchDateTime(DateTime d) =>
    '${frenchDate(d)} à ${d.hour} h ${'${d.minute}'.padLeft(2, '0')}';

String signed(int n) => n < 0 ? '−${-n}' : '$n';

class GlyphIcon extends StatelessWidget {
  const new(this.glyph, {required this.color, this.size = 24, super.key});
  final Glyph glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill-rule="evenodd" d="${glyph.path}"/></svg>',
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}

class BackArrow extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Retour',
    icon: const Icon(Icons.arrow_back_ios_new),
    color: DefaultTextStyle.of(context).style.color,
    onPressed: () => Navigator.maybePop(context),
  );
}

/// Case à cocher en forme de tuile.
class Choice extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    this.radio = false,
    super.key,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;
  final bool radio;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = color ?? scheme.primary;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: radio,
      checked: selected,
      child: Material(
        color: selected ? accent : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: BorderSide(color: accent, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!radio) ...[
                  Icon(
                    selected ? Icons.check_box : Icons.check_box_outline_blank,
                    size: 22,
                    color: selected ? scheme.onPrimary : scheme.onSurface,
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: strong.copyWith(
                      fontSize: 18,
                      color: selected ? scheme.onPrimary : scheme.onSurface,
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
}

/// Moins, valeur, plus. Toucher la valeur ouvre le clavier ; garder le doigt
/// sur un bouton fait défiler.
class ScoreStepper extends StatelessWidget {
  const new({
    required this.value,
    required this.onChanged,
    required this.label,
    this.min = 0,
    this.max = 199,
    this.fill = C.lapis,
    this.line = C.ink,
    this.size = 48,
    this.valueWidth = 58,
    this.fontSize = 26,
    super.key,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String label;
  final int min;
  final int max;
  final Color fill;
  final Color line;
  final double size;
  final double valueWidth;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Repeat(
        label: '$label, retirer 1',
        symbol: '−',
        size: size,
        line: line,
        enabled: value > min,
        onStep: () => onChanged(value - 1),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: NumberField(
          label: label,
          value: value,
          min: min,
          max: max,
          width: valueWidth,
          height: size,
          fontSize: fontSize,
          onChanged: onChanged,
        ),
      ),
      _Repeat(
        label: '$label, ajouter 1',
        symbol: '+',
        size: size,
        fill: fill,
        enabled: value < max,
        onStep: () => onChanged(value + 1),
      ),
    ],
  );
}

class _Repeat extends StatefulWidget {
  const new({
    required this.label,
    required this.symbol,
    required this.size,
    required this.enabled,
    required this.onStep,
    this.fill,
    this.line,
  });
  final String label;
  final String symbol;
  final double size;
  final bool enabled;
  final VoidCallback onStep;
  final Color? fill;
  final Color? line;

  @override
  State<_Repeat> createState() => _RepeatState();
}

class _RepeatState extends State<_Repeat> {
  Timer? _timer;

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.fill == null
        ? DefaultTextStyle.of(context).style.color!
        : C.cream;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.enabled ? widget.onStep : null,
      child: Opacity(
        opacity: widget.enabled ? 1 : .4,
        child: GestureDetector(
          onLongPressStart: (_) =>
              _timer = Timer.periodic(const Duration(milliseconds: 90), (_) {
                if (widget.enabled) {
                  widget.onStep();
                } else {
                  _stop();
                }
              }),
          onLongPressEnd: (_) => _stop(),
          onLongPressCancel: _stop,
          child: Material(
            color: widget.fill ?? Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: widget.line == null
                  ? BorderSide.none
                  : BorderSide(color: widget.line!, width: 2),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              // « Suivant » sur le clavier saute au champ d'après.
              canRequestFocus: false,
              onTap: widget.enabled
                  ? () {
                      unawaited(HapticFeedback.selectionClick());
                      widget.onStep();
                    }
                  : null,
              child: SizedBox.square(
                dimension: widget.size,
                child: Center(
                  child: Text(
                    widget.symbol,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 26,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Champ qui ouvre le clavier numérique. Le nombre est pris en compte à chaque
/// frappe ; un champ vide vaut 0.
class NumberField extends StatefulWidget {
  const new({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.width,
    required this.height,
    required this.fontSize,
    required this.onChanged,
    super.key,
  });
  final String label;
  final int value;
  final int min;
  final int max;
  final double width;
  final double height;
  final double fontSize;
  final ValueChanged<int> onChanged;

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final _text = TextEditingController(text: '${widget.value}');
  final _focus = FocusNode();

  int get _typed => int.tryParse(_text.text) ?? 0;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _text.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _text.text.length,
        );
      } else {
        // « », « - » ou « 007 » redeviennent un nombre propre.
        _text.text = '${widget.value}';
      }
    });
  }

  @override
  void didUpdateWidget(NumberField old) {
    super.didUpdateWidget(old);
    if (_typed != widget.value) {
      final t = '${widget.value}';
      _text.value = TextEditingValue(
        text: t,
        selection: TextSelection.collapsed(offset: t.length),
      );
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String _) {
    final n = _typed.clamp(widget.min, widget.max);
    if (n != _typed) {
      final t = '$n';
      _text.value = TextEditingValue(
        text: t,
        selection: TextSelection.collapsed(offset: t.length),
      );
    }
    if (n != widget.value) widget.onChanged(n);
  }

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color!;
    OutlineInputBorder border(double width, double alpha) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(4),
      borderSide: BorderSide(
        color: color.withValues(alpha: alpha),
        width: width,
      ),
    );
    return Semantics(
      label: widget.label,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: MediaQuery.withNoTextScaling(
          child: TextField(
            controller: _text,
            focusNode: _focus,
            onChanged: _changed,
            keyboardType: TextInputType.numberWithOptions(
              signed: widget.min < 0,
            ),
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                RegExp(widget.min < 0 ? r'^-?\d{0,3}' : r'^\d{0,3}'),
              ),
            ],
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            expands: true,
            maxLines: null,
            style: strong.copyWith(
              fontSize: widget.fontSize,
              height: 1,
              color: color,
              fontFeatures: const [FontFeature.liningFigures()],
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.zero,
              filled: true,
              fillColor: color.computeLuminance() < .5 ? Colors.white : C.deep,
              enabledBorder: border(1, .45),
              focusedBorder: border(3, 1),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Croix qui abandonne la partie en cours, après confirmation.
class QuitButton extends StatelessWidget {
  const new(this.store, this.gameId, {super.key});
  final Store store;
  final String gameId;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Quitter la partie',
    icon: const Icon(Icons.close),
    color: DefaultTextStyle.of(context).style.color,
    onPressed: () async {
      final nav = Navigator.of(context);
      final saved = store.games.any((g) => g.id == gameId);
      final ok = await confirm(
        context,
        title: 'Quitter la partie ?',
        body: saved
            ? 'Tes corrections seront perdues. La partie déjà enregistrée ne change pas.'
            : 'Les points saisis seront effacés et la partie ne sera pas enregistrée.',
        action: 'Quitter',
      );
      if (!ok) return;
      nav.popUntil((r) => r.isFirst);
      store.saveDraft(null);
    },
  );
}
