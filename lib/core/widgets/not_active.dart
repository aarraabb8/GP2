import 'package:flutter/material.dart';

import 'js_components.dart';
import 'v5_kit.dart';

/// Services with no server side yet (card payment, rewards, rides, home
/// cooks). The owner wants them visible in the app, so their screens open with
/// sample content, say so at the top, and stop at the last step.
class NotActiveStrip extends StatelessWidget {
  const NotActiveStrip({super.key, this.text});

  /// What is sample here, when the general sentence is not enough.
  final String? text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: JsNotice(
          tone: JsTone.warning,
          icon: Icons.hourglass_empty,
          title: context.tr('Not active yet', 'لسا مش مفعّل'),
          text: text ??
              context.tr('This shows how it will work. What you see is sample content.', 'هاي بتفرجيك كيف رح يشتغل. اللي بتشوفه محتوى تجريبي.'),
        ),
      );
}

/// The last step of a service that is not active: says that nothing happened.
Future<void> showNotActive(BuildContext context, {required String text}) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        icon: const Icon(Icons.hourglass_empty),
        title: Text(ctx.tr('Not active yet', 'لسا مش مفعّل')),
        content: Text(text),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('OK', 'تمام')))],
      ),
    );
