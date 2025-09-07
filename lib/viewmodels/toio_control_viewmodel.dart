import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fb;
import 'package:hello_world_app/models/toio_cube.dart';
import 'package:hello_world_app/services/bluetooth_service.dart';

/// UIの状態を明確に表現するためのenum
enum ToioControlPageState {
  bluetoothOff,
  scanning,
  connecting,
  connected,
}

class ToioControlViewModel extends ChangeNotifier {
  final MyBluetoothService _bluetoothService;

  List<fb.ScanResult> _scanResults = [];
  List<fb.ScanResult> get scanResults => _scanResults;

  bool _isScanning = false;
  bool get isScanning => _isScanning;

  ToioCube? _toioCube;
  ToioCube? get toioCube => _toioCube;

  fb.BluetoothAdapterState _adapterState = fb.BluetoothAdapterState.unknown;
  fb.BluetoothAdapterState get adapterState => _adapterState;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  StreamSubscription<List<fb.ScanResult>>? _scanResultsSubscription;
  StreamSubscription<fb.BluetoothConnectionState>? _connectionStateSubscription;
  StreamSubscription<fb.BluetoothAdapterState>? _adapterStateSubscription;

  /// 現在のUI状態を返す
  ToioControlPageState get pageState {
    if (adapterState != fb.BluetoothAdapterState.on) {
      return ToioControlPageState.bluetoothOff;
    }
    if (_toioCube != null) {
      switch (_toioCube!.connectionState) {
        case ToioConnectionState.connecting:
          return ToioControlPageState.connecting;
        case ToioConnectionState.connected:
          return ToioControlPageState.connected;
        case ToioConnectionState.disconnected:
          break;
      }
    }
    return ToioControlPageState.scanning;
  }

  ToioControlViewModel(this._bluetoothService) {
    _adapterStateSubscription = _bluetoothService.adapterState.listen((state) {
      _adapterState = state;
      if (state == fb.BluetoothAdapterState.on) {
        startScan();
      }
      notifyListeners();
    });

    _connectionStateSubscription =
        _bluetoothService.connectionState.listen((state) {
      if (_toioCube != null) {
        _toioCube!.updateConnectionState(state);
        if (state == fb.BluetoothConnectionState.disconnected) {
          _toioCube = null;
          startScan();
        }
        notifyListeners();
      }
    });
    _bluetoothService.checkPermissions();
    _bluetoothService.currentAdapterState.then((state) {
      _adapterState = state;
      if (state == fb.BluetoothAdapterState.on) {
        startScan();
      }
      notifyListeners();
    });
  }

  void startScan() async {
    _errorMessage = null; // スキャン開始時にエラーメッセージをクリア
    _isScanning = true;
    _scanResults = [];
    notifyListeners();

    _bluetoothService.startScan();
    _scanResultsSubscription = _bluetoothService.scanResults.listen((results) {
      _scanResults = results;
      notifyListeners();
    });

    // Stop scan after timeout
    Future.delayed(const Duration(seconds: 5), () {
      if (_isScanning) {
        _bluetoothService.stopScan();
        _isScanning = false;
        notifyListeners();
      }
    });
  }

  Future<void> connectToDevice(BluetoothDevice device) async {
    if (_toioCube?.connectionState == ToioConnectionState.connecting) return;

    _toioCube = ToioCube.fromBluetoothDevice(device);
    _toioCube!.connectionState = ToioConnectionState.connecting;
    _errorMessage = null;
    notifyListeners();

    await _bluetoothService.stopScan();
    _isScanning = false;

    try {
      // 接続試行にタイムアウトを設定
      await _bluetoothService
          .connectToDevice(device)
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      _errorMessage = "接続に失敗しました: $e";
      _toioCube = null;
      notifyListeners();
    }
  }

  Future<void> disconnectFromDevice() async {
    await _bluetoothService.disconnectFromDevice();
  }

  Future<void> controlMotor(bool rotateRight) async {
    try {
      await _bluetoothService.controlMotor(rotateRight);
    } catch (e) {
      print("Motor control failed: $e"); // For debugging
    }
  }

  Future<void> stopMotor() async {
    try {
      await _bluetoothService.stopMotor();
    } catch (e) {
      print("Motor stop failed: $e"); // For debugging
    }
  }

  Future<void> turnBluetoothOn() async {
    try {
      await _bluetoothService.turnBluetoothOn();
    } catch (e) {
      // Handle error, e.g., direct to app settings
      print("Failed to turn on Bluetooth: $e");
    }
  }

  @override
  void dispose() {
    _scanResultsSubscription?.cancel();
    _connectionStateSubscription?.cancel();
    _adapterStateSubscription?.cancel();
    _bluetoothService.dispose();
    super.dispose();
  }
}
