// Geçmiş kaydının ekranda görünüşü (Geçmiş sekmesi ve Ana sayfa kullanır).

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/result_status.dart';
import '../models/scan_record.dart';
import '../services/record_check.dart';

Color statusColor(ResultStatus status) {
  switch (status) {
    case ResultStatus.safe:
      return AppColors.safe;
    case ResultStatus.caution:
      return AppColors.caution;
    case ResultStatus.danger:
      return AppColors.danger;
  }
}

/// Kaydın nokta rengi: güncelliğini yitiren yeşil, sarı görünür.
Color recordColor(ScanRecord record, StaleReason? stale) =>
    stale == null ? statusColor(record.status) : AppColors.caution;

/// Satır başlığı: ürün adı; ad yoksa taramanın türü.
String recordTitle(ScanRecord record) {
  final name = record.productName;
  if (name != null) return name;
  return record.source == ScanSource.barcode
      ? AppStrings.barcodeProduct
      : AppStrings.labelPhoto;
}
