// Kısa titreşimler. Telefonun dokunma titreşimi kapalıysa titremez.

import 'package:flutter/services.dart';

import '../models/result_status.dart';

/// Yeni sonuç: tehlike büyüdükçe titreşim güçlenir.
Future<void> resultHaptic(ResultStatus status) => switch (status) {
  ResultStatus.safe => HapticFeedback.lightImpact(),
  ResultStatus.caution => HapticFeedback.mediumImpact(),
  ResultStatus.danger => HapticFeedback.heavyImpact(),
};

/// Yıldıza dokunma.
Future<void> favoriteHaptic() => HapticFeedback.selectionClick();

/// Kayıt silme.
Future<void> deleteHaptic() => HapticFeedback.mediumImpact();
