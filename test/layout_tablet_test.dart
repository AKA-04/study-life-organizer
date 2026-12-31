import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

void main() {
  setUpAll(loadFonts);
  layoutTest('tablet, wide', tabletWide, 'en', 1.0);
  layoutTest('tablet, wide', tabletWide, 'ar', 1.4);
  layoutTest('tablet, split', tabletHalf, 'ar', 1.4);
}
