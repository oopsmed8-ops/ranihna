class StatsModel {
  final int orders;
  final int products;
  final int users;
  final double revenue;
  final int repairRequests;

  StatsModel({
    required this.orders,
    required this.products,
    required this.users,
    required this.revenue,
    required this.repairRequests,
  });

  factory StatsModel.fromJson(Map<String, dynamic> j) => StatsModel(
        orders: j['orders'] ?? 0,
        products: j['products'] ?? 0,
        users: j['users'] ?? 0,
        revenue: (j['revenue'] is num) ? (j['revenue'] as num).toDouble() : 0.0,
        repairRequests: j['repair_requests'] ?? 0,
      );
}