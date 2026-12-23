// Bütün testlerden önce çalışır (flutter_test bu dosyayı adından tanır).
import 'dart:async';

import 'package:okibi/widgets/motion.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Durmadan dönen animasyonlar kapalı: yoksa pumpAndSettle hiç bitmez.
  loopingAnimations = false;
  await testMain();
}
