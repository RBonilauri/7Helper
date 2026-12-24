import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:helper7/domain/categories.dart';
import 'package:helper7/theme.dart';
import 'package:material_ui/material_ui.dart';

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
    this.valueWidth = 56,
    this.fontSize = 32,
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

  Future<void> _type(BuildContext context) async {
    final n = await showDialog<int>(
      context: context,
      builder: (_) =>
          _NumberDialog(label: label, value: value, min: min, max: max),
    );
    if (n != null) onChanged(n);
  }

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
      Semantics(
        button: true,
        label: '$label : ${signed(value)}. Toucher pour saisir.',
        excludeSemantics: true,
        child: InkWell(
          onTap: () => _type(context),
          child: SizedBox(
            width: valueWidth,
            height: size,
            child: Center(
              child: FittedBox(
                child: Text(
                  signed(value),
                  style: display.copyWith(
                    fontSize: fontSize,
                    fontFeatures: const [FontFeature.liningFigures()],
                  ),
                ),
              ),
            ),
          ),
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

class _NumberDialog extends StatefulWidget {
  const new({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
  });
  final String label;
  final int value;
  final int min;
  final int max;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final _text = TextEditingController(text: '${widget.value}');
  String? _error;

  @override
  void initState() {
    super.initState();
    _text.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _text.text.length,
    );
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final n = int.tryParse(_text.text.trim());
    if (n == null || n < widget.min || n > widget.max) {
      setState(
        () => _error = 'Entre un nombre de ${widget.min} à ${widget.max}',
      );
    } else {
      Navigator.pop(context, n);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.label),
    content: TextField(
      controller: _text,
      autofocus: true,
      style: display.copyWith(fontSize: 32),
      textAlign: TextAlign.center,
      keyboardType: TextInputType.numberWithOptions(signed: widget.min < 0),
      decoration: InputDecoration(errorText: _error),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Valider')),
    ],
  );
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
