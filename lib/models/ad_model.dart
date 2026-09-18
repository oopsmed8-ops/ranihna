class AdModel {
  final int id;
  final String title;
  final String description;
  final String imageUrl;

  AdModel({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
  });

  factory AdModel.fromJson(Map<String, dynamic> j) => AdModel(
        id: j['id'] ?? 0,
        title: j['title'] ?? '',
        description: j['description'] ?? '',
        imageUrl: j['image_url'] ?? '',
      );
}