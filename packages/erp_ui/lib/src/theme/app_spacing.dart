import 'package:flutter/widgets.dart';

/// Spacing follows a 4-point grid.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  static const EdgeInsets pageCompact = EdgeInsets.all(lg);
  static const EdgeInsets pageMedium = EdgeInsets.all(xl);
  static const EdgeInsets pageExpanded = EdgeInsets.symmetric(
    horizontal: xxl,
    vertical: xxl,
  );
}

abstract final class AppRadii {
  static const double sm = 8;
  static const double md = 10;
  static const double lg = 14;
  static const double xl = 20;
  static const double pill = 999;

  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius control = BorderRadius.all(Radius.circular(md));
}
