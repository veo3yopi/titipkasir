import 'package:flutter/widgets.dart';

import 'image_provider_stub.dart'
    if (dart.library.io) 'image_provider_io.dart';

ImageProvider? imageProviderFromPath(String path) {
  return createImageProvider(path);
}
