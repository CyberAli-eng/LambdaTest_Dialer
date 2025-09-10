class CallFeedback {
  final String contactName;
  final String phoneNumber;
  final DateTime callStart;
  final DateTime callEnd;
  final int rating;
  final String notes;

  CallFeedback({
    required this.contactName,
    required this.phoneNumber,
    required this.callStart,
    required this.callEnd,
    required this.rating,
    required this.notes,
  });

  Duration get duration => callEnd.difference(callStart);

  Map<String, dynamic> toJson() => {
    "contactName": contactName,
    "phoneNumber": phoneNumber,
    "callStart": callStart.toIso8601String(),
    "callEnd": callEnd.toIso8601String(),
    "duration": duration.inSeconds,
    "rating": rating,
    "notes": notes,
  };
}
