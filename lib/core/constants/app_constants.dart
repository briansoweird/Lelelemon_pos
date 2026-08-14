class AppConstants {
  AppConstants._();

  static const String appName = 'LELELEMON POS';
  static const String productPhotosBucket = 'product-photos';

  /// Flat sales tax rate applied to every order (e.g. 0.12 = 12%).
  static const double taxRate = 0.12;

  /// Stock at or below this (and above zero) shows a "Low stock" warning.
  static const int lowStockThreshold = 5;

  static const double maxContentWidth = 1200;
  static const double mobileBreakpoint = 700;
  static const double tabletBreakpoint = 1000;
}
