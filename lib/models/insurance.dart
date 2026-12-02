class Insurance {
  final int? id;
  final String registration;
  final String vin;
  final String endDate;
  final String policyNumber;
  final String brandModel;
  final String company;
  final String owner;

  Insurance({this.id, required this.registration, required this.vin, required this.endDate, required this.policyNumber, required this.brandModel, required this.company, required this.owner});

  Map<String, dynamic> toMap() => {'id': id, 'registration': registration, 'vin': vin, 'endDate': endDate, 'policyNumber': policyNumber, 'brandModel': brandModel, 'company': company, 'owner': owner};

  factory Insurance.fromMap(Map<String, dynamic> map) => Insurance(id: map['id'], registration: map['registration'] ?? '', vin: map['vin'] ?? '', endDate: map['endDate'] ?? '', policyNumber: map['policyNumber'] ?? '', brandModel: map['brandModel'] ?? '', company: map['company'] ?? '', owner: map['owner'] ?? '');
}
