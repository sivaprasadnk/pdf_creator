class SavedPdfDocument {
  const SavedPdfDocument({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.modifiedAt,
    this.isFavorite = false,
  });

  final String name;
  final String path;
  final int sizeBytes;
  final DateTime modifiedAt;
  final bool isFavorite;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    final kb = sizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(2)} MB';
  }

  SavedPdfDocument copyWith({
    String? name,
    String? path,
    int? sizeBytes,
    DateTime? modifiedAt,
    bool? isFavorite,
  }) {
    return SavedPdfDocument(
      name: name ?? this.name,
      path: path ?? this.path,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
