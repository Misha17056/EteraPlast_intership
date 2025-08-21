import 'package:flutter/material.dart';

class Breakpoints {
  static const double xs = 600;
  static const double sm = 900;
  static const double md = 1200;
  static const double lg = 1600;
}

class Responsive {
  static bool isXs(BuildContext context) => MediaQuery.of(context).size.width < Breakpoints.xs;
  static bool isSm(BuildContext context) => MediaQuery.of(context).size.width < Breakpoints.sm;
  static bool isMd(BuildContext context) => MediaQuery.of(context).size.width < Breakpoints.md;
  static bool isLg(BuildContext context) => MediaQuery.of(context).size.width >= Breakpoints.md;

  static EdgeInsets pagePadding(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w < Breakpoints.xs) return const EdgeInsets.all(12);
    if (w < Breakpoints.sm) return const EdgeInsets.all(16);
    if (w < Breakpoints.md) return const EdgeInsets.all(20);
    return const EdgeInsets.all(24);
  }

  static double controlGap(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w < Breakpoints.xs) return 8;
    if (w < Breakpoints.sm) return 12;
    return 16;
  }

  static double sectionGap(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w < Breakpoints.xs) return 8;
    if (w < Breakpoints.sm) return 12;
    return 16;
  }
}
