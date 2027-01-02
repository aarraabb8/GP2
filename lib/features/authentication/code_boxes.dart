import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The six digits of an email code: one real text field, drawn as six boxes.
///
/// Six separate fields lost digits when somebody typed faster than the phone
/// moved to the next field, and a pasted code filled only the first one. The
/// code is read from left to right in Arabic too.
class CodeBoxes extends StatefulWidget {
  const CodeBoxes({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.height,
    required this.gap,
    required this.style,
    required this.fill,
    required this.line,
    required this.activeLine,
    this.radius = 12,
    this.enabled = true,
    this.onChanged,
  });

  static const length = 6;

  final TextEditingController controller;
  final FocusNode focusNode;

  /// Read by screen readers.
  final String label;
  final double height, gap, radius;
  final TextStyle style;
  final Color fill, line, activeLine;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  /// The digits of [text], also from an Arabic keyboard or a pasted sentence.
  static String digitsOf(String text) {
    final out = StringBuffer();
    for (final c in text.runes) {
      out.write(switch (c) {
        >= 0x660 && <= 0x669 => '${c - 0x660}',
        >= 0x6F0 && <= 0x6F9 => '${c - 0x6F0}',
        _ => String.fromCharCode(c),
      });
    }
    final plain = out.toString();
    // "Valid for 10 minutes: 271 828" has another number before the code.
    final code = RegExp(r'(?<!\d)(\d{3})[ -]?(\d{3})(?!\d)').firstMatch(plain);
    if (code != null) return '${code[1]}${code[2]}';
    final all = plain.replaceAll(RegExp(r'\D'), '');
    return all.length > length ? all.substring(0, length) : all;
  }

  /// The code after [before] was changed to [now]. A whole code pasted after
  /// some typed digits replaces them.
  static String next(String before, String now) {
    if (before.isNotEmpty && now.length >= before.length + length && now.startsWith(before)) {
      return digitsOf(now.substring(before.length));
    }
    return digitsOf(now);
  }

  @override
  State<CodeBoxes> createState() => _CodeBoxesState();
}

class _CodeBoxesState extends State<CodeBoxes> {
  /// Typing goes on after the last digit. In a full code it starts again.
  void _placeCaret() {
    final n = widget.controller.text.length;
    widget.controller.selection = n == CodeBoxes.length
        ? TextSelection(baseOffset: 0, extentOffset: n)
        : TextSelection.collapsed(offset: n);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: widget.height,
        child: Stack(children: [
          ListenableBuilder(
            listenable: Listenable.merge([widget.controller, widget.focusNode]),
            builder: (context, _) {
              final text = widget.controller.text;
              final next = text.length.clamp(0, CodeBoxes.length - 1);
              return ExcludeSemantics(
                child: Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    for (var i = 0; i < CodeBoxes.length; i++) ...[
                      if (i > 0) SizedBox(width: widget.gap),
                      Expanded(
                        child: Container(
                          height: widget.height,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: widget.fill,
                            borderRadius: BorderRadius.circular(widget.radius),
                            border: widget.focusNode.hasFocus && i == next
                                ? Border.all(color: widget.activeLine, width: 1.7)
                                : Border.all(color: widget.line),
                          ),
                          child: Text(i < text.length ? text[i] : '', style: widget.style),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          Positioned.fill(
            child: Semantics(
              label: widget.label,
              child: TextSelectionTheme(
                data: const TextSelectionThemeData(selectionColor: Colors.transparent),
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  enabled: widget.enabled,
                  onTap: _placeCaret,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  textDirection: TextDirection.ltr,
                  showCursor: false,
                  maxLines: 1,
                  style: const TextStyle(color: Colors.transparent, fontSize: 16),
                  decoration: const InputDecoration(
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                  ),
                  inputFormatters: [
                    TextInputFormatter.withFunction((before, value) {
                      final digits = CodeBoxes.next(before.text, value.text);
                      return TextEditingValue(text: digits, selection: TextSelection.collapsed(offset: digits.length));
                    }),
                  ],
                  onChanged: widget.onChanged,
                ),
              ),
            ),
          ),
        ]),
      );
}
