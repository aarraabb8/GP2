import 'package:flutter/material.dart';
import '../widgets/discover_widgets.dart';
import '../../../core/theme/js_palette.dart';

class LocationPermissionScreen extends StatelessWidget {
  const LocationPermissionScreen({super.key});
  @override Widget build(BuildContext context) => AlertDialog(
    backgroundColor: cream,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    title: Text('Find places near you', textAlign: TextAlign.center,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: ink)),
    content: Text('Allow location access', textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12, color: soft)),
    actionsAlignment: MainAxisAlignment.center,
    actions: [Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // Location services are not part of this build, so "Allow" closes the
      // prompt and says plainly that all places are shown instead.
      ElevatedButton(onPressed: () {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(const SnackBar(content: Text(
          'Location isn\'t used in this version — showing all places in Jordan.')));
      },
        style: ElevatedButton.styleFrom(backgroundColor: ink, foregroundColor: JsPalette.onPrimary),
        child: const Text('Allow')),
      TextButton(onPressed: () => Navigator.pop(context),
        child: Text('Not now', style: TextStyle(color: clay))),
    ])],
  );
}
