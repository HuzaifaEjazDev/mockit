class Creation {
  final int? id;
  final String title;
  final String imageData; // Base64 encoded image data
  final String productType;
  final String variant;
  final DateTime createdAt;
  final String? taskKey;

  Creation({
    this.id,
    required this.title,
    required this.imageData,
    required this.productType,
    required this.variant,
    required this.createdAt,
    this.taskKey,
  });

  // Convert Creation to Map for database
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'imageData': imageData,
      'productType': productType,
      'variant': variant,
      'createdAt': createdAt.toIso8601String(),
      'taskKey': taskKey,
    };
  }

  // Convert Map to Creation
  factory Creation.fromMap(Map<String, dynamic> map) {
    return Creation(
      id: map['id'],
      title: map['title'] ?? '',
      imageData: map['imageData'] ?? '',
      productType: map['productType'] ?? '',
      variant: map['variant'] ?? '',
      createdAt: DateTime.parse(map['createdAt']),
      taskKey: map['taskKey'],
    );
  }

  // Copy with method for updates
  Creation copyWith({
    int? id,
    String? title,
    String? imageData,
    String? productType,
    String? variant,
    DateTime? createdAt,
    String? taskKey,
  }) {
    return Creation(
      id: id ?? this.id,
      title: title ?? this.title,
      imageData: imageData ?? this.imageData,
      productType: productType ?? this.productType,
      variant: variant ?? this.variant,
      createdAt: createdAt ?? this.createdAt,
      taskKey: taskKey ?? this.taskKey,
    );
  }
}
