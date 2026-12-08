/// Hadiah ekspedisi yang sudah selesai tetapi belum diambil (FR-EKS-04).
/// Satu ekspedisi menghasilkan tepat satu [PendingReward].
class PendingReward {
  const PendingReward({
    required this.id,
    required this.expeditionId,
    required this.petId,
    required this.destinationId,
    required this.destinationName,
  });

  final String id;
  final String expeditionId;
  final String petId;
  final String destinationId;
  final String destinationName;

  PendingReward copyWith({
    String? id,
    String? expeditionId,
    String? petId,
    String? destinationId,
    String? destinationName,
  }) {
    return PendingReward(
      id: id ?? this.id,
      expeditionId: expeditionId ?? this.expeditionId,
      petId: petId ?? this.petId,
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'expeditionId': expeditionId,
        'petId': petId,
        'destinationId': destinationId,
        'destinationName': destinationName,
      };

  factory PendingReward.fromJson(Map<String, dynamic> json) {
    return PendingReward(
      id: json['id'] as String,
      expeditionId: json['expeditionId'] as String,
      petId: json['petId'] as String,
      destinationId: json['destinationId'] as String,
      destinationName: json['destinationName'] as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PendingReward &&
      other.id == id &&
      other.expeditionId == expeditionId &&
      other.petId == petId &&
      other.destinationId == destinationId &&
      other.destinationName == destinationName;

  @override
  int get hashCode =>
      Object.hash(id, expeditionId, petId, destinationId, destinationName);
}

/// Hasil `claimReward` dari server setelah dikonversi dari `Map` mentah.
class RewardResult {
  const RewardResult({required this.coins, this.itemId});

  final int coins;

  /// id barang (mis. `biskuit`, `ikan`, `obat`) atau `null` bila tidak ada.
  final String? itemId;
}