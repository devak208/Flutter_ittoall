// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cached_order.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CachedOrderAdapter extends TypeAdapter<CachedOrder> {
  @override
  final int typeId = 2;

  @override
  CachedOrder read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CachedOrder(
      orderNumber: fields[0] as String,
      userId: fields[1] as String?,
      phoneNumber: fields[2] as String,
      totalAmount: fields[3] as double,
      createdAt: fields[4] as DateTime,
      items: (fields[5] as List).cast<OrderItemData>(),
      isSynced: fields[6] as bool,
      syncStatus: fields[7] as String,
    );
  }

  @override
  void write(BinaryWriter writer, CachedOrder obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.orderNumber)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.phoneNumber)
      ..writeByte(3)
      ..write(obj.totalAmount)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.items)
      ..writeByte(6)
      ..write(obj.isSynced)
      ..writeByte(7)
      ..write(obj.syncStatus);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CachedOrderAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class HiveOrderItemDataAdapter extends TypeAdapter<HiveOrderItemData> {
  @override
  final int typeId = 3;

  @override
  HiveOrderItemData read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HiveOrderItemData(
      productId: fields[0] as String,
      productCode: fields[1] as String,
      productName: fields[2] as String,
      quantity: fields[3] as int,
      unitPrice: fields[4] as double,
      totalPrice: fields[5] as double,
    );
  }

  @override
  void write(BinaryWriter writer, HiveOrderItemData obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.productId)
      ..writeByte(1)
      ..write(obj.productCode)
      ..writeByte(2)
      ..write(obj.productName)
      ..writeByte(3)
      ..write(obj.quantity)
      ..writeByte(4)
      ..write(obj.unitPrice)
      ..writeByte(5)
      ..write(obj.totalPrice);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HiveOrderItemDataAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
