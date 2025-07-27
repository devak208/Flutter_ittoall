// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_approval.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DeviceApprovalAdapter extends TypeAdapter<DeviceApproval> {
  @override
  final int typeId = 1;

  @override
  DeviceApproval read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DeviceApproval(
      success: fields[0] as bool,
      androidId: fields[1] as String,
      isApproved: fields[2] as bool,
      message: fields[3] as String,
      timestamp: fields[4] as DateTime,
      expiresAt: fields[5] as DateTime,
      isExpired: fields[6] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, DeviceApproval obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.success)
      ..writeByte(1)
      ..write(obj.androidId)
      ..writeByte(2)
      ..write(obj.isApproved)
      ..writeByte(3)
      ..write(obj.message)
      ..writeByte(4)
      ..write(obj.timestamp)
      ..writeByte(5)
      ..write(obj.expiresAt)
      ..writeByte(6)
      ..write(obj.isExpired);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceApprovalAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
