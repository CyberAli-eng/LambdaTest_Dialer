import 'call_type.dart';
import 'package:hive/hive.dart';

part 'local_call_log.g.dart';

@HiveType(typeId: 1)
class LocalCallLog {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String contactName;

  @HiveField(2)
  final String phoneNumber;

  @HiveField(3)
  final DateTime callStart;

  @HiveField(4)
  final DateTime callEnd;

  @HiveField(5)
  final bool missed;

  @HiveField(6)
  final int durationSeconds;

  @HiveField(7)
  final int? rating;

  @HiveField(8)
  final String? notes;

  @HiveField(9)
  final String? tag;

  @HiveField(10)
  final CallType? callType;

  @HiveField(11)
  final bool? blocked;

  @HiveField(12)
  final String? recordingPath;

  @HiveField(13)
  final bool isFavorite;

  LocalCallLog({
    required this.id,
    required this.contactName,
    required this.phoneNumber,
    required this.callStart,
    required this.callEnd,
    required this.missed,
    required this.durationSeconds,
    this.rating,
    this.notes,
    this.tag,
    this.callType,
    this.blocked,
    this.recordingPath,
    this.isFavorite = false,
  });

  Duration get duration => Duration(seconds: durationSeconds);

  LocalCallLog copyWith({
    String? id,
    String? contactName,
    String? phoneNumber,
    DateTime? callStart,
    DateTime? callEnd,
    bool? missed,
    int? durationSeconds,
    int? rating,
    String? notes,
    String? tag,
    CallType? callType,
    bool? blocked,
    String? recordingPath,
    bool? isFavorite,
  }) {
    return LocalCallLog(
      id: id ?? this.id,
      contactName: contactName ?? this.contactName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      callStart: callStart ?? this.callStart,
      callEnd: callEnd ?? this.callEnd,
      missed: missed ?? this.missed,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      tag: tag ?? this.tag,
      callType: callType ?? this.callType,
      blocked: blocked ?? this.blocked,
      recordingPath: recordingPath ?? this.recordingPath,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'contactName': contactName,
    'phoneNumber': phoneNumber,
    'callStart': callStart.toIso8601String(),
    'callEnd': callEnd.toIso8601String(),
    'missed': missed,
    'durationSeconds': durationSeconds,
    'rating': rating,
    'notes': notes,
    'tag': tag,
    'callType': callType?.name,
    'blocked': blocked,
    'recordingPath': recordingPath,
    'isFavorite': isFavorite,
  };

  factory LocalCallLog.fromJson(Map<String, dynamic> json) => LocalCallLog(
    id: json['id'],
    contactName: json['contactName'],
    phoneNumber: json['phoneNumber'],
    callStart: DateTime.parse(json['callStart']),
    callEnd: DateTime.parse(json['callEnd']),
    missed: json['missed'],
    durationSeconds: json['durationSeconds'],
    rating: json['rating'],
    notes: json['notes'],
    tag: json['tag'],
    callType: _parseType(json['callType']),
    blocked: json['blocked'],
    recordingPath: json['recordingPath'],
    isFavorite: (json['isFavorite'] ?? false) as bool,
  );

  static CallType? _parseType(dynamic v) {
    if (v is String) {
      switch (v) {
        case 'outgoing':
          return CallType.outgoing;
        case 'incoming':
          return CallType.incoming;
        case 'missed':
          return CallType.missed;
        case 'blocked':
          return CallType.blocked;
      }
    }
    return null;
  }

  @override
  String toString() {
    return 'LocalCallLog{id: $id, contactName: $contactName, phoneNumber: $phoneNumber, duration: $durationSeconds}s';
  }
}