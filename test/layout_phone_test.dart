import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

void main() {
  setUpAll(loadFonts);
  layoutTest('phone', phone, 'en', 1.0);
  layoutTest('phone', phone, 'ar', 1.0);
  layoutTest('phone', phone, 'en', 1.4);
}
