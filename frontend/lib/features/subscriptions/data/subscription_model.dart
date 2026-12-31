class SubscriptionUsageModel {
  final String plan;
  final String status;
  final String planName;
  final String priceFormatted;
  final int ordersUsedThisMonth;
  final int? maxOrdersPerMonth;
  final double usagePercentage;
  final int maxOutlets;
  final int outletsCount;
  final DateTime? expiresAt;
  final bool isLimitReached;

  const SubscriptionUsageModel({
    required this.plan,
    required this.status,
    required this.planName,
    required this.priceFormatted,
    required this.ordersUsedThisMonth,
    this.maxOrdersPerMonth,
    required this.usagePercentage,
    required this.maxOutlets,
    required this.outletsCount,
    this.expiresAt,
    required this.isLimitReached,
  });

  factory SubscriptionUsageModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionUsageModel(
      plan: json['plan'] as String? ?? 'free',
      status: json['status'] as String? ?? 'active',
      planName: json['plan_name'] as String? ?? 'Free Trial',
      priceFormatted: json['price_formatted'] as String? ?? 'Rp0',
      ordersUsedThisMonth: json['orders_used_this_month'] as int? ?? 0,
      maxOrdersPerMonth: json['max_orders_per_month'] as int?,
      usagePercentage: double.tryParse(json['usage_percentage']?.toString() ?? '0') ?? 0.0,
      maxOutlets: json['max_outlets'] as int? ?? 1,
      outletsCount: json['outlets_count'] as int? ?? 1,
      expiresAt: json['expires_at'] != null ? DateTime.tryParse(json['expires_at'].toString()) : null,
      isLimitReached: json['is_limit_reached'] as bool? ?? false,
    );
  }
}
