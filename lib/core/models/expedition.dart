/// Satu ekspedisi yang sedang berjalan

/// `destinationName` disimpan saat berangkat supaya hadiah yang tertunda
/// tetap bisa ditampilkan walaupun daftar tujuan dari "server" belum/gagal
/// dimuat setelah aplikasi dibuka kembali.
class Expedition {
  const Expedition({
    required this.id,
    required this.petId,
    required this.destinationId,
    required this.destinationName,
    required this.startHour,
    required this.endHour,
  });

  final String id;
  final String petId;
  final String destinationId;
  final String destinationName;
  final int startHour;
  final int endHour;

  /// Sisa jam sampai ekspedisi selesai (tidak pernah negatif).
  int hoursRemaining(int currentHour) {
    final remaining = endHour - currentHour;
    return remaining < 0 ? 0 : remaining;
  }

  Expedition copyWith({
    String? id,
    String? petId,
    String? destinationId,
    String? destinationName,
    int? startHour,
    int? endHour,
  }) {
    return Expedition(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
      startHour: startHour ?? this.startHour,
      endHour: endHour ?? this.endHour,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'petId': petId,
        'destinationId': destinationId,
        'destinationName': destinationName,
        'startHour': startHour,
        'endHour': endHour,
      };

  factory Expedition.fromJson(Map<String, dynamic> json) {
    return Expedition(
      id: json['id'] as String,
      petId: json['petId'] as String,
      destinationId: json['destinationId'] as String,
      destinationName: json['destinationName'] as String,
      startHour: json['startHour'] as int,
      endHour: json['endHour'] as int,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Expedition &&
      other.id == id &&
      other.petId == petId &&
      other.destinationId == destinationId &&
      other.destinationName == destinationName &&
      other.startHour == startHour &&
      other.endHour == endHour;

  @override
  int get hashCode =>
      Object.hash(id, petId, destinationId, destinationName, startHour, endHour);
}