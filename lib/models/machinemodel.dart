class MachineModel {
  final String id;
  final String name;
  final String qrCode;
  final List<String> failureTypes;
  final bool isActive;

  MachineModel({
    required this.id,
    required this.name,
    required this.qrCode,
    required this.failureTypes,
    this.isActive = true,
  });

  factory MachineModel.fromMap(Map<String, dynamic> map) {
    return MachineModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      qrCode: map['qrCode'] ?? '',
      failureTypes: List<String>.from(map['failureTypes'] ?? []),
      isActive: map['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'qrCode': qrCode,
      'failureTypes': failureTypes,
      'isActive': isActive,
    };
  }
}