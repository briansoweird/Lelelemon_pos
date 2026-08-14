class AppSettingsData {
  const AppSettingsData({required this.taxRate, required this.pwdDiscountRate, required this.seniorDiscountRate});

  final double taxRate;
  final double pwdDiscountRate;
  final double seniorDiscountRate;

  factory AppSettingsData.fromMap(Map<String, dynamic> map) {
    return AppSettingsData(
      taxRate: (map['tax_rate'] as num).toDouble(),
      pwdDiscountRate: (map['pwd_discount_rate'] as num).toDouble(),
      seniorDiscountRate: (map['senior_discount_rate'] as num).toDouble(),
    );
  }
}
