
class CaseModel {
  final String id;
  final String caseNumber;
  final String title;
  final String description;
  final String investigatorId;
  final String status;
  final DateTime createdAt;

  CaseModel({
    required this.id,
    required this.caseNumber,
    required this.title,
    required this.description,
    required this.investigatorId,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'caseNumber': caseNumber,
      'title': title,
      'description': description,
      'investigatorId': investigatorId,
      'status': status,
      'createdAt': createdAt,
    };
  }

  factory CaseModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return CaseModel(
      id: id,
      caseNumber: map['caseNumber'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      investigatorId: map['investigatorId'] ?? '',
      status: map['status'] ?? 'Open',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as dynamic).toDate()
          : DateTime.now(),
    );
  }
}
