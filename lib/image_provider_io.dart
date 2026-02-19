import 'dart:io';

import 'package:flutter/widgets.dart';

ImageProvider? createImageProvider(String path) {
  if (path.startsWith('http')) {
    return NetworkImage(path);
  }
  return FileImage(File(path));
}
