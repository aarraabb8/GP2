import 'package:flutter/widgets.dart';

/// Provider for a photo path that is either a bundled asset or a web address.
/// The server stores both kinds in the same column.
ImageProvider jsImageProvider(String path) =>
    path.startsWith('http://') || path.startsWith('https://') ? NetworkImage(path) : AssetImage(path);
