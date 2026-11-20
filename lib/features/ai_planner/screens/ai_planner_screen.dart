import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/heritage.dart';
import '../../../core/widgets/js_components.dart';
import '../models/planner_request.dart';
import 'ai_plan_screen.dart';

/// AI Trip Planner · setup (Figma K1).
class AiPlannerScreen extends StatefulWidget {
  const AiPlannerScreen({super.key});

  @override
  State<AiPlannerScreen> createState() => _AiPlannerScreenState();
}

class _AiPlannerScreenState extends State<AiPlannerScreen> {
  late DateTimeRange dates;
  int travellers = 2;
  final Set<String> interests = {'Heritage', 'Local food'};
  TripPace pace = TripPace.balanced;
  RangeValues budget = const RangeValues(300, 500);
  final notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    final start = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 7));
    dates = DateTimeRange(start: start, end: start.add(const Duration(days: 3)));
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDateRange: dates,
    );
    if (picked != null && mounted) setState(() => dates = picked);
  }

  String _dateLabel(BuildContext context) {
    final m = MaterialLocalizations.of(context);
    final days = dates.duration.inDays + 1;
    return '${m.formatShortMonthDay(dates.start)} – '
        '${m.formatShortMonthDay(dates.end)} · $days ${days == 1 ? 'day' : 'days'}';
  }

  void _generate() {
    final request = PlannerRequest(
      dates: dates,
      travellers: travellers,
      interests: Set.of(interests),
      pace: pace,
      budget: budget,
      notes: notes.text.trim(),
    );
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => AiPlanScreen(request: request)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    Widget label(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: JsLabel(t, role: JsText.labelM, color: c.textSecondary),
        );
    BoxDecoration box() => BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(JsRadius.lg),
          border: Border.all(color: c.border),
        );

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: context.tr('AI Trip Planner', 'خطّط رحلتي بالذكاء الاصطناعي'),
      ),
      bottomNavigationBar: JsCtaBar(
        children: [
          ElevatedButton.icon(
            onPressed: interests.isEmpty ? null : _generate,
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('Generate my plan'),
          ),
          const SizedBox(height: 8),
          JsLabel(
            interests.isEmpty
                ? 'Pick at least one interest'
                : 'Nothing is booked until you confirm',
            role: JsText.bodyS,
            color: c.textSecondary,
            align: TextAlign.center,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          AstrolabeRing(
            size: 52,
            color: c.accent,
            pointer: false,
            child: Icon(Icons.auto_awesome, size: 24, color: c.accent),
          ),
          const SizedBox(height: 8),
          const JsLabel('Tell us a little.\nWe draft the days.',
              role: JsText.h1),
          const SizedBox(height: 6),
          JsLabel(
            'Four quick answers. You can change anything in the plan afterwards.',
            role: JsText.bodyM,
            color: c.textSecondary,
          ),
          const SizedBox(height: 18),
          label('When'),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _pickDates,
              borderRadius: BorderRadius.circular(JsRadius.lg),
              child: Ink(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: box(),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_outlined,
                        size: 20, color: c.textSecondary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: JsLabel(_dateLabel(context), role: JsText.bodyL),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
            decoration: box(),
            child: Row(
              children: [
                Icon(Icons.groups_outlined, size: 20, color: c.textSecondary),
                const SizedBox(width: 10),
                const Expanded(
                  child: JsLabel('Travellers', role: JsText.bodyL),
                ),
                IconButton(
                  tooltip: 'Fewer travellers',
                  onPressed: travellers > 1
                      ? () => setState(() => travellers--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                SizedBox(
                  width: 24,
                  child: JsLabel('$travellers',
                      role: JsText.title, align: TextAlign.center),
                ),
                IconButton(
                  tooltip: 'More travellers',
                  onPressed: travellers < 12
                      ? () => setState(() => travellers++)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          label('Interests'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in plannerInterests.keys)
                JsChip(
                  label: i,
                  selected: interests.contains(i),
                  onTap: () => setState(() {
                    interests.contains(i)
                        ? interests.remove(i)
                        : interests.add(i);
                  }),
                ),
            ],
          ),
          const SizedBox(height: 18),
          label('Pace'),
          SegmentedButton<TripPace>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: TripPace.relaxed, label: Text('Relaxed')),
              ButtonSegment(value: TripPace.balanced, label: Text('Balanced')),
              ButtonSegment(value: TripPace.packed, label: Text('Packed')),
            ],
            selected: {pace},
            onSelectionChanged: (s) => setState(() => pace = s.first),
          ),
          const SizedBox(height: 18),
          label('Budget per person · '
              'JOD ${budget.start.round()} – ${budget.end.round()}'),
          RangeSlider(
            values: budget,
            min: 50,
            max: 1500,
            divisions: 29,
            labels: RangeLabels(
              'JOD ${budget.start.round()}',
              'JOD ${budget.end.round()}',
            ),
            onChanged: (v) => setState(() => budget = v),
          ),
          const SizedBox(height: 10),
          label('Anything else? (optional)'),
          TextField(
            controller: notes,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'Quiet places, family-run food…',
              prefixIcon: Icon(Icons.chat_bubble_outline),
            ),
          ),
        ],
      ),
    );
  }
}
