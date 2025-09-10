// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_call_log.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LocalCallLogAdapter extends TypeAdapter<LocalCallLog> {
  @override
  final int typeId = 1;

  @override
  LocalCallLog read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LocalCallLog(
      id: fields[0] as String,
      contactName: fields[1] as String,
      phoneNumber: fields[2] as String,
      callStart: fields[3] as DateTime,
      callEnd: fields[4] as DateTime,
      missed: fields[5] as bool,
      durationSeconds: fields[6] as int,
      rating: fields[7] as int?,
      notes: fields[8] as String?,
      tag: fields[9] as String?,
      callType: fields[10] as CallType?,
      blocked: fields[11] as bool?,
      recordingPath: fields[12] as String?,
      isFavorite: fields[13] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, LocalCallLog obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.contactName)
      ..writeByte(2)
      ..write(obj.phoneNumber)
      ..writeByte(3)
      ..write(obj.callStart)
      ..writeByte(4)
      ..write(obj.callEnd)
      ..writeByte(5)
      ..write(obj.missed)
      ..writeByte(6)
      ..write(obj.durationSeconds)
      ..writeByte(7)
      ..write(obj.rating)
      ..writeByte(8)
      ..write(obj.notes)
      ..writeByte(9)
      ..write(obj.tag)
      ..writeByte(10)
      ..write(obj.callType)
      ..writeByte(11)
      ..write(obj.blocked)
      ..writeByte(12)
      ..write(obj.recordingPath)
      ..writeByte(13)
      ..write(obj.isFavorite);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocalCallLogAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
