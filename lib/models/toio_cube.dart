import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// 接続状態を表すenum
enum ToioConnectionState {
  connecting,
  connected,
  disconnected,
}

/// toio™コア キューブのデバイス情報と状態を保持するデータクラス
class ToioCube {
  final BluetoothDevice _device;

  /// デバイスID
  String get id => _device.remoteId.toString();

  /// デバイス名
  String get name =>
      _device.platformName.isNotEmpty ? _device.platformName : 'toio Core Cube';

  /// 接続状態
  ToioConnectionState connectionState = ToioConnectionState.disconnected;

  /// バッテリー残量 (0-100) - 将来の拡張用
  int? batteryLevel;

  ToioCube.fromBluetoothDevice(this._device);

  /// flutter_blue_plus の接続状態を ToioConnectionState に変換して更新する
  void updateConnectionState(BluetoothConnectionState state) {
    connectionState = switch (state) {
      BluetoothConnectionState.connecting => ToioConnectionState.connecting,
      BluetoothConnectionState.connected => ToioConnectionState.connected,
      _ => ToioConnectionState.disconnected,
    };
  }
}