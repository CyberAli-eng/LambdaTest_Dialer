class CRMContact {
  final String id;
  final String name;
  final String phoneNumber; // primary phone number
  final List<String> allPhoneNumbers; // all phone numbers
  final String pictureUrl;

  CRMContact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.allPhoneNumbers,
    required this.pictureUrl,
  });

  factory CRMContact.fromJson(Map<String, dynamic> json) {
    return CRMContact(
      id: json['id'],
      name: json['name'],
      phoneNumber: json['phoneNumber'],
      allPhoneNumbers: List<String>.from(json['allPhoneNumbers'] ?? []),
      pictureUrl: json['pictureUrl'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phoneNumber': phoneNumber,
    'allPhoneNumbers': allPhoneNumbers,
    'pictureUrl': pictureUrl,
  };
}