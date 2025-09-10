import 'package:hive/hive.dart';

part 'call_type.g.dart';

@HiveType(typeId: 0)
enum CallType {
  @HiveField(0)
  outgoing,

  @HiveField(1)
  incoming,

  @HiveField(2)
  missed,

  @HiveField(3)
  blocked,
}
