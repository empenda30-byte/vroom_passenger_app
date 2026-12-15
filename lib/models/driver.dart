class Driver {
  final int id;
  final String name;
  final String phoneNumber;
  final String currentLatitude;
  final String currentLongitude;

  Driver({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.currentLatitude,
    required this.currentLongitude,
  });

  factory Driver.fromJson(
    Map<String, dynamic> json,
  ) {
    return Driver(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      phoneNumber:
          json['phone_number'] ?? '',
      currentLatitude:
          json['current_latitude']
                  ?.toString() ??
              '',
      currentLongitude:
          json['current_longitude']
                  ?.toString() ??
              '',
    );
  }
}