import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../discover/screens/place_details_screen.dart';
import '../../discover/widgets/discover_widgets.dart';
import '../../trips/data/trip_plan_store.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/screens/trip_details_screen.dart';
import '../models/planner_request.dart';

/// AI Trip Planner · your plan (Figma K2).
///
/// The draft comes from [draftPlan] on the device — the AI service is not
/// connected yet, and the screen says so. "Save to My Trips" stores a real
/// local trip plan through [TripPlanStore].
class AiPlanScreen extends StatefulWidget {
  const AiPlanScreen({super.key, required this.request});

  final PlannerRequest request;

  @override
  State<AiPlanScreen> createState() => _AiPlanScreenState();
}

class _AiPlanScreenState extends State<AiPlanScreen> {
  late List<List<PlanStop>> days = draftPlan(widget.request);
  int day = 0;
  bool saving = false;

  int get _perPerson =>
      days.expand((d) => d).fold(0, (sum, s) => sum + s.price);

  void _regenerateDay() {
    setState(() {
      days[day] = [...days[day].skip(1), days[day].first];
    });
  }

  Future<void> _save() async {
    setState(() => saving = true);
    final navigator = Navigator.of(context);
    final store = TripPlanStore.instance;
    final first = days.first.first.place;
    final created = await store.createPlan(
      title: '${widget.request.days}-day Jordan plan',
      region: first.region,
      image: first.image,
    );
    await store.update(created.copyWith(
      date: widget.request.dates.start,
      people: widget.request.travellers,
    ));
    for (var d = 0; d < days.length; d++) {
      for (final s in days[d]) {
        await store.addItem(
          kind: TripItemKind.activity,
          title: s.place.name,
          pricePerPerson: s.price,
          detail: 'Day ${d + 1} · ${s.time}',
        );
      }
    }
    if (!mounted) return;
    setState(() => saving = false);
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => TripDetailsScreen(planId: created.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final r = widget.request;
    final m = MaterialLocalizations.of(context);
    final withinBudget = _perPerson <= r.budget.end;

    Widget pill(IconData icon, String text, {Color? bg, Color? fg}) =>
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 12, 6),
          decoration: BoxDecoration(
            color: bg ?? c.surface,
            borderRadius: BorderRadius.circular(JsRadius.md),
            border: bg == null ? Border.all(color: c.border) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg ?? c.textBrand),
              const SizedBox(width: 6),
              JsLabel(text, role: JsText.labelM, color: fg),
            ],
          ),
        );

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: 'Your ${r.days}-day plan'),
      bottomNavigationBar: JsCtaBar(
        children: [
          ElevatedButton(
            onPressed: saving ? null : _save,
            child: saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save to My Trips'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              pill(Icons.calendar_today_outlined,
                  '${m.formatShortMonthDay(r.dates.start)}–${m.formatShortMonthDay(r.dates.end)}'),
              pill(Icons.place_outlined,
                  '${days.expand((d) => d).length} stops'),
              pill(Icons.account_balance_wallet_outlined,
                  '≈ JOD $_perPerson pp'),
              pill(
                withinBudget ? Icons.check : Icons.warning_amber_outlined,
                withinBudget ? 'Within budget' : 'Over budget',
                bg: withinBudget ? c.successBg : c.warningBg,
                fg: withinBudget ? c.success : c.warning,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.surfaceAlt,
              borderRadius: BorderRadius.circular(JsRadius.lg),
            ),
            child: Row(
              children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: Material(
                      color: i == day ? c.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(JsRadius.md),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(JsRadius.md),
                        onTap: () => setState(() => day = i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              JsLabel('Day ${i + 1}',
                                  role: JsText.labelL,
                                  color: i == day ? c.textOnBrand : null),
                              JsLabel(
                                days[i].first.place.region.split(',').first,
                                role: JsText.bodyS,
                                maxLines: 1,
                                color: i == day
                                    ? c.textOnBrand
                                    : c.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          JsKicker('DAY ${day + 1} · '
              '${m.formatMediumDate(r.dates.start.add(Duration(days: day))).toUpperCase()}'),
          const SizedBox(height: 10),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(JsRadius.lg),
              border: Border.all(color: c.border),
            ),
            child: Column(
              children: [
                for (var i = 0; i < days[day].length; i++)
                  _StopRow(stop: days[day][i], alt: i.isOdd),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.warningBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: c.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: JsLabel(
                    'Draft built on this device from JordanSide places that '
                    'match your interests. The AI planning service is not '
                    'connected yet; opening hours and prices are checked '
                    'when you book each stop.',
                    role: JsText.bodyS,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _regenerateDay,
            icon: const Icon(Icons.autorenew, size: 18),
            label: const Text('Reshuffle day'),
          ),
        ],
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({required this.stop, required this.alt});

  final PlanStop stop;
  final bool alt;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: alt ? c.ablaqLight : c.surface,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => PlaceDetailsScreen(place: stop.place),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: JsLabel(stop.time,
                    role: JsText.labelL, color: c.textBrand),
              ),
              const SizedBox(width: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox.square(
                  dimension: 48,
                  child: placePhoto(stop.place.image),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    JsLabel(stop.place.name, role: JsText.labelL, maxLines: 1),
                    JsLabel(
                      '${stop.place.region} · '
                      '${stop.price == 0 ? 'Free' : 'JOD ${stop.price}'}',
                      role: JsText.bodyS,
                      color: c.textSecondary,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
