import 'package:flutter/material.dart';

import '../theme/js_colors.dart';
import '../theme/js_typography.dart';
import 'js_components.dart';

/// Shown wherever a map would appear while map functionality is deferred.
///
/// This is deliberately not a map: no tiles, no pins, no fake geography.
class MapsComingSoon extends StatelessWidget {
  const MapsComingSoon({super.key, this.actionLabel, this.onAction, this.compact = false});

  final String? actionLabel;
  final VoidCallback? onAction;

  /// Card layout for use inside a list; otherwise fills and centres.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 56 : 80,
          height: compact ? 56 : 80,
          decoration: BoxDecoration(color: c.oliveTint, shape: BoxShape.circle),
          child: Icon(Icons.map_outlined, size: compact ? 28 : 38, color: c.textBrand),
        ),
        SizedBox(height: compact ? 12 : 20),
        JsLabel(
          context.tr('Maps are coming soon', 'الخرائط قادمة قريباً'),
          role: compact ? JsText.title : JsText.h2,
          align: TextAlign.center,
        ),
        const SizedBox(height: 8),
        JsLabel(
          context.tr(
            'Interactive and offline maps will be available in a future update.',
            'ستتوفر الخرائط التفاعلية والخرائط دون إنترنت في تحديث قادم.',
          ),
          role: JsText.bodyM,
          color: c.textSecondary,
          align: TextAlign.center,
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ],
    );
    if (compact) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(JsRadius.xl),
          border: Border.all(color: c.border),
        ),
        child: content,
      );
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: content),
      ),
    );
  }
}
