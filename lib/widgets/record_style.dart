// Geçmiş kaydının ekranda görünüşü (Geçmiş sekmesi ve Ana sayfa kullanır).

import 'package:flutter/material.dart';

import '../app_strings.dart';
import '../app_theme.dart';
import '../models/result_status.dart';
import '../models/scan_record.dart';
import '../services/record_check.dart';

/// Yazı ve simge rengi.
Color statusColor(ResultStatus status, AppColors colors) => switch (status) {
  ResultStatus.safe => colors.safe,
  ResultStatus.caution => colors.caution,
  ResultStatus.danger => colors.danger,
};

/// Nokta ve çubukların rengi; yalnız sarı, yazıdakinden canlıdır.
Color statusFill(ResultStatus status, AppColors colors) =>
    status == ResultStatus.caution
    ? colors.cautionFill
    : statusColor(status, colors);

/// Satırda gösterilen durum: güncelliğini yitiren yeşil, sarı görünür.
ResultStatus shownStatus(ScanRecord record, StaleReason? stale) =>
    stale == null ? record.status : ResultStatus.caution;

/// Satır başlığı: ürün adı; ad yoksa taramanın türü.
String recordTitle(ScanRecord record) {
  final name = record.productName;
  if (name != null) return name;
  return record.source == ScanSource.barcode
      ? AppStrings.barcodeProduct
      : AppStrings.labelPhoto;
}
