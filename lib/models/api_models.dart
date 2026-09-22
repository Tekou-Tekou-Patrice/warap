class PublicationModel {
  const PublicationModel({
    required this.id,
    required this.description,
    required this.mediaUrl,
    required this.likesCount,
  });

  factory PublicationModel.fromJson(Map<String, dynamic> json) =>
      PublicationModel(
        id: json['id'],
        description: json['description']?.toString() ?? '',
        mediaUrl: json['mediaUrl']?.toString(),
        likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      );

  final dynamic id;
  final String description;
  final String? mediaUrl;
  final int likesCount;
}

class NeedModel {
  const NeedModel({
    required this.title,
    required this.description,
    required this.job,
    required this.city,
    required this.budget,
  });

  factory NeedModel.fromJson(Map<String, dynamic> json) => NeedModel(
    title: json['titre']?.toString() ?? 'Besoin de service',
    description: json['description']?.toString() ?? '',
    job: json['metier']?.toString() ?? 'Service',
    city: json['ville']?.toString() ?? 'Ville non précisée',
    budget: json['budget'],
  );

  final String title;
  final String description;
  final String job;
  final String city;
  final dynamic budget;
}

class ProductModel {
  const ProductModel({
    required this.title,
    required this.price,
    required this.city,
    required this.photos,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
    title: json['titre']?.toString() ?? 'Produit',
    price: json['prix'],
    city: json['ville']?.toString() ?? 'Cameroun',
    photos:
        (json['photos'] as List?)?.map((photo) => photo.toString()).toList() ??
        const [],
  );

  final String title;
  final dynamic price;
  final String city;
  final List<String> photos;
}
