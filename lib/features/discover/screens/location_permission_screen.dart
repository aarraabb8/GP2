import 'package:flutter/material.dart';
import '../widgets/discover_widgets.dart';

class LocationPermissionScreen extends StatelessWidget {
  const LocationPermissionScreen({super.key});
  @override Widget build(BuildContext context) => AlertDialog(
    backgroundColor: cream,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    title: const Text('Find places near you', textAlign: TextAlign.center,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: ink)),
    content: const Text('Allow location access', textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12, color: soft)),
    actionsAlignment: MainAxisAlignment.center,
    actions: [Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ElevatedButton(onPressed: () { Navigator.pop(context); showDiscoverPending(context, 'Location access'); },
        style: ElevatedButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white),
        child: const Text('Allow')),
      TextButton(onPressed: () => Navigator.pop(context),
        child: const Text('Not now', style: TextStyle(color: clay))),
    ])],
  );
}
