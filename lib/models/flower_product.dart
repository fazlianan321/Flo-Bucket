class FlowerProduct {
  final int id;
  final String name;
  final String category;
  final String image;
  final int price;
  final double rating;
  final String description;
  final int stock;
  final bool isActive;
  final String? documentId;

  const FlowerProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.image,
    required this.price,
    required this.rating,
    required this.description,
    this.stock = 0,
    this.isActive = true,
    this.documentId,
  });

  factory FlowerProduct.fromMap(Map<String, dynamic> data, String documentId) {
    return FlowerProduct(
      id: (data['id'] as num?)?.toInt() ?? 0,
      name: data['name']?.toString() ?? '',
      category: data['category']?.toString() ?? 'Bouquets',
      image: data['image']?.toString() ?? '',
      price: (data['price'] as num?)?.toInt() ?? 0,
      rating: (data['rating'] as num?)?.toDouble() ?? 5.0,
      description: data['description']?.toString() ?? '',
      stock: (data['stock'] as num?)?.toInt() ?? 0,
      isActive: data['isActive'] as bool? ?? true,
      documentId: documentId,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'image': image,
        'price': price,
        'rating': rating,
        'description': description,
        'stock': stock,
        'isActive': isActive,
      };
}
