// Uygulamanın temaları: her birinin koyu ve açık renkleri ile kendi biçimi.
// Okibi moru ücretsizdir, diğerleri marketten alınır (SPEC 1.22).

import 'package:flutter/material.dart';

import 'app_shape.dart';
import 'app_theme.dart';
import 'models/shop_item.dart';

class AppLook {
  const AppLook({
    required this.name,
    required this.night,
    required this.day,
    required this.shape,
    this.free = false,
  });

  /// Değişmeyen kısa ad; telefonda ve hesapta bu saklanır.
  final String name;

  final AppColors night;
  final AppColors day;
  final AppShape shape;
  final bool free;

  ShopItem get item => ShopItem(ShopKind.theme, name);

  AppColors colors({required bool light}) => light ? day : night;

  ThemeData theme({required bool light}) =>
      AppTheme.build(colors(light: light), shape);

  static AppLook byName(String? name) =>
      appLooks.firstWhere((look) => look.name == name, orElse: () => okibi);
}

const AppLook okibi = AppLook(
  name: 'okibi',
  night: AppColors.night,
  day: AppColors.day,
  shape: AppShape.classic,
  free: true,
);

/// Market'teki ve Profil > Temalar'daki sıra.
const List<AppLook> appLooks = [okibi, _ocean, _sunset, _rose, _graphite];

// Yeşil, sarı ve kırmızının tonu bütün temalarda aynıdır; yalnız arkalarındaki
// zemin değişir. Böylece "uygun" ve "uygun değil" her temada tanınır.
const _nightSafe = Color(0xFF6EE0A2);
const _nightCaution = Color(0xFFFFC857);
const _nightDanger = Color(0xFFFF8793);
const _daySafe = Color(0xFF14613A);
const _dayCaution = Color(0xFF824800);
const _dayDanger = Color(0xFFA81E2E);

const AppLook _ocean = AppLook(
  name: 'okyanus',
  shape: AppShape.ocean,
  night: AppColors(
    brightness: Brightness.dark,
    background: Color(0xFF04141F),
    card: Color(0xFF0C2C40),
    glass: Color(0x14B8E6FF),
    bar: Color(0xD9062233),
    text: Color(0xFFEAF7FD),
    textSoft: Color(0xFFB0CEDD),
    border: Color(0x3380D4FF),
    accent: Color(0xFF6CD0F7),
    onAccent: Color(0xFF032230),
    accentSoft: Color(0x336CD0F7),
    selected: Color(0xFF0B5878),
    safe: _nightSafe,
    safeBg: Color(0x296EE0A2),
    caution: _nightCaution,
    cautionBg: Color(0x29FFC857),
    cautionFill: _nightCaution,
    danger: _nightDanger,
    dangerBg: Color(0x29FF8793),
    scan: [Color(0xFF38A3D1), Color(0xFF0A6187), Color(0xFF053349)],
    lights: [
      Color(0xB30B6C96),
      Color(0x80109AA0),
      Color(0xA61B4F9C),
      Color(0x8038A3D1),
    ],
  ),
  day: AppColors(
    brightness: Brightness.light,
    background: Color(0xFFE1F2FA),
    card: Color(0xFFFFFFFF),
    glass: Color(0xFFFFFFFF),
    bar: Color(0xFFFFFFFF),
    text: Color(0xFF052B3D),
    textSoft: Color(0xFF335A6E),
    border: Color(0x330A6187),
    accent: Color(0xFF0A6187),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFCBE9F6),
    selected: Color(0xFFBFE4F4),
    safe: _daySafe,
    safeBg: Color(0xFFDDF3E6),
    caution: _dayCaution,
    cautionBg: Color(0xFFFFF1D6),
    cautionFill: Color(0xFFD07A00),
    danger: _dayDanger,
    dangerBg: Color(0xFFFDE2E5),
    scan: [Color(0xFF38A3D1), Color(0xFF0A6187), Color(0xFF053349)],
    lights: [
      Color(0x73BDE6F7),
      Color(0x80D3F4F0),
      Color(0x80D2E3FA),
      Color(0x59BDE6F7),
    ],
  ),
);

const AppLook _sunset = AppLook(
  name: 'gun_batimi',
  shape: AppShape.sunset,
  night: AppColors(
    brightness: Brightness.dark,
    background: Color(0xFF1C0B1E),
    card: Color(0xFF3A1A2C),
    glass: Color(0x14FFD9C2),
    bar: Color(0xD92A1020),
    text: Color(0xFFFFF1E8),
    textSoft: Color(0xFFE3C2B8),
    border: Color(0x33FFB38A),
    accent: Color(0xFFFF9E6D),
    onAccent: Color(0xFF331002),
    accentSoft: Color(0x33FF9E6D),
    selected: Color(0xFF8A3520),
    safe: _nightSafe,
    safeBg: Color(0x296EE0A2),
    caution: _nightCaution,
    cautionBg: Color(0x29FFC857),
    cautionFill: _nightCaution,
    danger: _nightDanger,
    dangerBg: Color(0x29FF8793),
    scan: [Color(0xFFF2894B), Color(0xFFB8391F), Color(0xFF5C1230)],
    lights: [
      Color(0x99A83A5B),
      Color(0x80B8501F),
      Color(0x995B2A7A),
      Color(0x66C9622A),
    ],
  ),
  day: AppColors(
    brightness: Brightness.light,
    background: Color(0xFFFFEFE3),
    card: Color(0xFFFFFFFF),
    glass: Color(0xFFFFFFFF),
    bar: Color(0xFFFFFFFF),
    text: Color(0xFF3B1408),
    textSoft: Color(0xFF6E4334),
    border: Color(0x33A8380F),
    accent: Color(0xFFA8380F),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFFFDCC7),
    selected: Color(0xFFFFD3B8),
    safe: _daySafe,
    safeBg: Color(0xFFDDF3E6),
    caution: _dayCaution,
    cautionBg: Color(0xFFFFF1D6),
    cautionFill: Color(0xFFD07A00),
    danger: _dayDanger,
    dangerBg: Color(0xFFFDE2E5),
    scan: [Color(0xFFE57A3C), Color(0xFFB8391F), Color(0xFF6B1530)],
    lights: [
      Color(0x73FFD6BD),
      Color(0x80FFDDE4),
      Color(0x80FFE9C2),
      Color(0x59FFD0B0),
    ],
  ),
);

const AppLook _rose = AppLook(
  name: 'gul',
  shape: AppShape.rose,
  night: AppColors(
    brightness: Brightness.dark,
    background: Color(0xFF1D0714),
    card: Color(0xFF3A1229),
    glass: Color(0x14FFC9E0),
    bar: Color(0xD92A0B1D),
    text: Color(0xFFFFEFF6),
    textSoft: Color(0xFFE2BACC),
    border: Color(0x33FF9CC8),
    accent: Color(0xFFFF9CC8),
    onAccent: Color(0xFF3A0420),
    accentSoft: Color(0x33FF9CC8),
    selected: Color(0xFF8C1D55),
    safe: _nightSafe,
    safeBg: Color(0x296EE0A2),
    caution: _nightCaution,
    cautionBg: Color(0x29FFC857),
    cautionFill: _nightCaution,
    danger: _nightDanger,
    dangerBg: Color(0x29FF8793),
    scan: [Color(0xFFE8609B), Color(0xFFA61C5F), Color(0xFF560A33)],
    lights: [
      Color(0x99A61C5F),
      Color(0x80C23F6B),
      Color(0x996B1F6E),
      Color(0x66E8609B),
    ],
  ),
  day: AppColors(
    brightness: Brightness.light,
    background: Color(0xFFFDEAF2),
    card: Color(0xFFFFFFFF),
    glass: Color(0xFFFFFFFF),
    bar: Color(0xFFFFFFFF),
    text: Color(0xFF3F0A25),
    textSoft: Color(0xFF6F3C54),
    border: Color(0x33A61C5F),
    accent: Color(0xFFA61C5F),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFFBD3E3),
    selected: Color(0xFFF9C9DD),
    safe: _daySafe,
    safeBg: Color(0xFFDDF3E6),
    caution: _dayCaution,
    cautionBg: Color(0xFFFFF1D6),
    cautionFill: Color(0xFFD07A00),
    danger: _dayDanger,
    dangerBg: Color(0xFFFDE2E5),
    scan: [Color(0xFFE8609B), Color(0xFFA61C5F), Color(0xFF6A0E40)],
    lights: [
      Color(0x73FACFE1),
      Color(0x80FFE1D9),
      Color(0x80EEDCFA),
      Color(0x59F9C9DD),
    ],
  ),
);

const AppLook _graphite = AppLook(
  name: 'grafit',
  shape: AppShape.graphite,
  night: AppColors(
    brightness: Brightness.dark,
    background: Color(0xFF0D0F12),
    card: Color(0xFF1E2229),
    glass: Color(0x14FFFFFF),
    bar: Color(0xF0151820),
    text: Color(0xFFF1F3F6),
    textSoft: Color(0xFFB9C0CB),
    border: Color(0x40FFFFFF),
    accent: Color(0xFFD5DCE6),
    onAccent: Color(0xFF14171C),
    accentSoft: Color(0x2ED5DCE6),
    selected: Color(0xFF454D5A),
    safe: _nightSafe,
    safeBg: Color(0x296EE0A2),
    caution: _nightCaution,
    cautionBg: Color(0x29FFC857),
    cautionFill: _nightCaution,
    danger: _nightDanger,
    dangerBg: Color(0x29FF8793),
    scan: [Color(0xFF77818F), Color(0xFF3C434E), Color(0xFF1A1D23)],
    lights: [
      Color(0x803A424E),
      Color(0x66505866),
      Color(0x802C3440),
      Color(0x59626C7B),
    ],
  ),
  day: AppColors(
    brightness: Brightness.light,
    background: Color(0xFFE9ECF0),
    card: Color(0xFFFFFFFF),
    glass: Color(0xFFFFFFFF),
    bar: Color(0xFFFFFFFF),
    text: Color(0xFF15181D),
    textSoft: Color(0xFF4A515C),
    border: Color(0x402B313B),
    accent: Color(0xFF2F3743),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFD9DEE5),
    selected: Color(0xFFCFD5DE),
    safe: _daySafe,
    safeBg: Color(0xFFDDF3E6),
    caution: _dayCaution,
    cautionBg: Color(0xFFFFF1D6),
    cautionFill: Color(0xFFD07A00),
    danger: _dayDanger,
    dangerBg: Color(0xFFFDE2E5),
    scan: [Color(0xFF77818F), Color(0xFF3C434E), Color(0xFF1A1D23)],
    lights: [
      Color(0x80DCE1E8),
      Color(0x80F4F5F7),
      Color(0x80D8DFEA),
      Color(0x59FFFFFF),
    ],
  ),
);
