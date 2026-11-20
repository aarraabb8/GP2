import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../discover/widgets/discover_widgets.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/trip_actions.dart';
import '../models/experience_data.dart';

/// Opens the experience sheet. "Add to my trip" uses the existing local
/// trip-plan store (no booking or payment is made).
Future<void> showExperienceSheet(BuildContext context, ExperienceData e) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final c = sheetContext.js;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(JsRadius.lg),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: placePhoto(e.image),
                ),
              ),
              const SizedBox(height: 14),
              JsLabel(e.badge.toUpperCase(),
                  role: JsText.caps, color: c.textAccent),
              const SizedBox(height: 4),
              JsLabel(e.title, role: JsText.h2),
              const SizedBox(height: 4),
              JsLabel('${e.region} · ${e.meta} · ★ ${e.rating}',
                  role: JsText.bodyM, color: c.textSecondary),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: JsLabel('JOD ${e.pricePerPerson} per person',
                        role: JsText.title),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  await addToTripWithFeedback(
                    context,
                    kind: TripItemKind.activity,
                    title: e.title,
                    pricePerPerson: e.pricePerPerson,
                    detail: '${e.region} · ${e.meta}',
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('Add to my trip'),
              ),
              const SizedBox(height: 6),
              JsLabel(
                'Saved on this device · nothing is booked or paid',
                role: JsText.bodyS,
                color: c.textSecondary,
                align: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// One row of the alternating ("ablaq") experience list.
class ExperienceRow extends StatelessWidget {
  const ExperienceRow({
    super.key,
    required this.experience,
    required this.index,
    this.compact = false,
    this.titleOverride,
    this.metaOverride,
    this.priceOverride,
  });

  final ExperienceData experience;
  final int index;
  final bool compact;
  final String? titleOverride;
  final String? metaOverride;
  final String? priceOverride;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final e = experience;
    final thumb = compact ? 56.0 : 92.0;
    return Material(
      color: index.isOdd ? c.ablaqLight : c.surface,
      child: InkWell(
        onTap: () => showExperienceSheet(context, e),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
              compact ? 12 : 10, compact ? 12 : 10, 14, compact ? 12 : 10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(compact ? 6 : 8),
                child: SizedBox.square(
                  dimension: thumb,
                  child: placePhoto(e.image),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!compact) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.oliveTint,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: JsLabel(e.badge,
                            role: JsText.labelM, color: c.textBrand),
                      ),
                      const SizedBox(height: 4),
                    ],
                    JsLabel(titleOverride ?? e.title,
                        role: JsText.labelL, maxLines: 2),
                    const SizedBox(height: 2),
                    JsLabel(
                      metaOverride ??
                          (compact
                              ? '${e.region} · ${e.meta} · ${e.rating} ★'
                              : '${e.region} · ${e.meta}'),
                      role: JsText.bodyS,
                      color: c.textSecondary,
                      maxLines: 1,
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: JsLabel('JOD ${e.pricePerPerson} pp',
                                role: JsText.labelL),
                          ),
                          Icon(Icons.star, size: 14, color: c.accent),
                          const SizedBox(width: 3),
                          JsLabel(e.rating, role: JsText.labelM),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (compact) ...[
                const SizedBox(width: 8),
                JsLabel(priceOverride ?? 'JOD ${e.pricePerPerson}',
                    role: JsText.labelL),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
