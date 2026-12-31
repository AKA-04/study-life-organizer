import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

void main() {
  setUpAll(loadFonts);
  layoutTest('phone', phone, 'ar', 1.4);
  layoutTest('phone on its side', const Size(740, 340), 'en', 1.0);
}
