// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'call_type.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CallTypeAdapter extends TypeAdapter<CallType> {
  @override
  final int typeId = 0;

  @override
  CallType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return CallType.outgoing;
      case 1:
        return CallType.incoming;
      case 2:
        return CallType.missed;
      case 3:
        return CallType.blocked;
      default:
        return CallType.outgoing;
    }
  }

  @override
  void write(BinaryWriter writer, CallType obj) {
    switch (obj) {
      case CallType.outgoing:
        writer.writeByte(0);
        break;
      case CallType.incoming:
        writer.writeByte(1);
        break;
      case CallType.missed:
        writer.writeByte(2);
        break;
      case CallType.blocked:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CallTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
