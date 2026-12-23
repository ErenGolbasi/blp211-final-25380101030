// Fotoğraf kırpma: çerçeveyi sürükleme hesabı ve resmin kesilmesi.
// Yalnız dart:ui kullanır; ek paket yok.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Çerçevenin ekrandaki en küçük kenarı.
const double minCropSize = 56;

/// Açılan fotoğrafın en uzun kenarı (piksel); daha büyüğü belleği zorlar.
const int maxPhotoSide = 4096;

/// Çerçevenin tutulan kenarları. Hiçbiri tutulmadıysa çerçeve taşınır.
class CropGrip {
  const CropGrip({
    this.left = false,
    this.top = false,
    this.right = false,
    this.bottom = false,
  });

  final bool left;
  final bool top;
  final bool right;
  final bool bottom;

  bool get isMove => !left && !top && !right && !bottom;
}

/// Parmak [point] noktasına basınca çerçevenin neresi tutulur?
/// Kenara [reach] kadar yakınsa o kenar (köşede ikisi), içerideyse taşıma,
/// uzaktaysa null.
CropGrip? gripAt(Rect frame, Offset point, {double reach = 36}) {
  if (!frame.inflate(reach).contains(point)) return null;
  // Küçük çerçevede ortası taşımaya kalsın diye içeriden pay daralır.
  final insideX = math.min(reach, frame.width / 3);
  final insideY = math.min(reach, frame.height / 3);
  return CropGrip(
    left: point.dx - frame.left <= insideX,
    top: point.dy - frame.top <= insideY,
    right: frame.right - point.dx <= insideX,
    bottom: frame.bottom - point.dy <= insideY,
  );
}

/// Çerçeveyi [delta] kadar sürükler; [bounds] (fotoğraf) dışına çıkmaz.
Rect dragCrop(Rect frame, CropGrip grip, Offset delta, {required Size bounds}) {
  if (grip.isMove) {
    return Rect.fromLTWH(
      (frame.left + delta.dx).clamp(0, math.max(0, bounds.width - frame.width)),
      (frame.top + delta.dy).clamp(
        0,
        math.max(0, bounds.height - frame.height),
      ),
      frame.width,
      frame.height,
    );
  }
  // max/min: çok ince fotoğrafta alt sınır üst sınırı geçmesin.
  var Rect(:left, :top, :right, :bottom) = frame;
  if (grip.left) {
    left = (left + delta.dx).clamp(0, math.max(0, right - minCropSize));
  }
  if (grip.top) {
    top = (top + delta.dy).clamp(0, math.max(0, bottom - minCropSize));
  }
  if (grip.right) {
    right = (right + delta.dx).clamp(
      math.min(left + minCropSize, bounds.width),
      bounds.width,
    );
  }
  if (grip.bottom) {
    bottom = (bottom + delta.dy).clamp(
      math.min(top + minCropSize, bounds.height),
      bounds.height,
    );
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

/// Fotoğrafı açar; çok büyükse oranını koruyarak küçültür.
Future<Image> decodePhoto(Uint8List bytes) async {
  final codec = await instantiateImageCodecWithSize(
    await ImmutableBuffer.fromUint8List(bytes),
    getTargetSize: (width, height) {
      final scale = maxPhotoSide / math.max(width, height);
      // Yalnız genişlik verilir; yükseklik orana göre kendiliğinden bulunur.
      return scale < 1
          ? TargetImageSize(width: (width * scale).round())
          : const TargetImageSize();
    },
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

/// [part] (0 ile 1 arası oranlar) içinde kalan bölümü PNG olarak verir.
Future<Uint8List> cropPhoto(Image image, Rect part) async {
  // Tam piksellere yuvarlanır: resim ölçeklenmeden, bulanıklaşmadan kesilir.
  final left = (part.left * image.width).round();
  final top = (part.top * image.height).round();
  final width = math.max(1, (part.right * image.width).round() - left);
  final height = math.max(1, (part.bottom * image.height).round() - top);
  final recorder = PictureRecorder();
  Canvas(recorder)
      .drawImage(image, Offset(-left.toDouble(), -top.toDouble()), Paint());
  final cropped = await recorder.endRecording().toImage(width, height);
  try {
    final data = await cropped.toByteData(format: ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    cropped.dispose();
  }
}
