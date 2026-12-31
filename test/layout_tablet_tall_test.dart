import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

void main() {
  setUpAll(loadFonts);
  layoutTest('tablet, tall', tabletTall, 'ar', 1.0);
  layoutTest('tablet, tall', tabletTall, 'en', 1.4);
}
