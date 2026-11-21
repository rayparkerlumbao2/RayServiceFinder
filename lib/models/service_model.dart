class ServiceModel {
  final String id;
  final String providerId;
  final String title;
  final String category;
  final String description;
  final double price;
  final String priceUnit;
  final bool isNegotiable;
  final String location;
  final String contactPhone;
  final String contactEmail;

  const ServiceModel({
    required this.id,
    required this.providerId,
    required this.title,
    required this.category,
    required this.description,
    required this.price,
    this.priceUnit = '/hr',
    required this.isNegotiable,
    required this.location,
    required this.contactPhone,
    required this.contactEmail,
  });

  String get formattedPrice {
    if (isNegotiable) {
      return 'Negotiable';
    }
    final priceStr = price % 1 == 0 ? price.toInt().toString() : price.toStringAsFixed(2);
    final formattedNum = priceStr.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    final unit = priceUnit.isEmpty
        ? ''
        : (priceUnit.startsWith('/') || priceUnit.startsWith(' ')
            ? priceUnit
            : ' $priceUnit');
    return '₱$formattedNum$unit';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'providerId': providerId,
      'title': title,
      'category': category,
      'description': description,
      'price': price,
      'priceUnit': priceUnit,
      'isNegotiable': isNegotiable,
      'location': location,
      'contactPhone': contactPhone,
      'contactEmail': contactEmail,
    };
  }

  factory ServiceModel.fromMap(Map<String, dynamic> map, [String? id]) {
    return ServiceModel(
      id: id ?? (map['id'] ?? ''),
      providerId: map['providerId'] ?? '',
      title: map['title'] ?? '',
      category: map['category'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      priceUnit: map['priceUnit'] ?? '/hr',
      isNegotiable: map['isNegotiable'] ?? false,
      location: map['location'] ?? '',
      contactPhone: map['contactPhone'] ?? '',
      contactEmail: map['contactEmail'] ?? '',
    );
  }

  ServiceModel copyWith({
    String? id,
    String? providerId,
    String? title,
    String? category,
    String? description,
    double? price,
    String? priceUnit,
    bool? isNegotiable,
    String? location,
    String? contactPhone,
    String? contactEmail,
  }) {
    return ServiceModel(
      id: id ?? this.id,
      providerId: providerId ?? this.providerId,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      price: price ?? this.price,
      priceUnit: priceUnit ?? this.priceUnit,
      isNegotiable: isNegotiable ?? this.isNegotiable,
      location: location ?? this.location,
      contactPhone: contactPhone ?? this.contactPhone,
      contactEmail: contactEmail ?? this.contactEmail,
    );
  }
}
