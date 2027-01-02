import 'package:flutter/material.dart';

/// The calendar used for every date in the app.
///
/// Flutter's own dialog also has a pencil for typing the date. It reads the
/// English form as month/day, so 5/1 became 1 May and 20/1 was refused.
/// People here write day/month, so the day is chosen from the calendar only.
Future<DateTime?> pickDay({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? initialDate,
}) {
  final first = DateUtils.dateOnly(firstDate), last = DateUtils.dateOnly(lastDate);
  var initial = DateUtils.dateOnly(initialDate ?? first);
  // The dialog refuses to open on a day outside its range.
  if (initial.isBefore(first)) initial = first;
  if (initial.isAfter(last)) initial = last;
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
    initialEntryMode: DatePickerEntryMode.calendarOnly,
  );
}
