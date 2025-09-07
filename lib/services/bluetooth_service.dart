import 'dart:async';
import 'dart:io';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fb;
import 'package:permission_handler/permission_handler.dart';

// toio™コア キューブ BLE仕様
// サービスUUID
const String TOIO_SERVICE_UUID = "10b20100-5b3b-4571-9508-cf3efcd7b2e6";
// モーター特性UUID
const String MOTOR_CHARACTERISTIC_UUID = "10b20102-5b3b-4571-9508-cf3efcd7b2e6";

class MyBluetoothService {
  fb.BluetoothDevice? _toioDevice;
  fb.BluetoothCharacteristic? _motorCharacteristic;
  StreamSubscription<List<fb.ScanResult>>? _scanSubscription;
  StreamSubscription<fb.BluetoothConnectionState>? _connectionStateSubscription;
  StreamSubscription<fb.BluetoothAdapterState>? _adapterStateSubscription;

  // StreamControllers for exposing state changes
  final _scanResultsController = StreamController<List<fb.ScanResult>>.broadcast();
  Stream<List<fb.ScanResult>> get scanResults => _scanResultsController.stream;

  final _connectionStateController = StreamController<fb.BluetoothConnectionState>.broadcast();
  Stream<fb.BluetoothConnectionState> get connectionState => _connectionStateController.stream;

  final _adapterStateController = StreamController<fb.BluetoothAdapterState>.broadcast();
  Stream<fb.BluetoothAdapterState> get adapterState => _adapterStateController.stream;

  MyBluetoothService() {
    _adapterStateSubscription = fb.FlutterBluePlus.adapterState.listen((state) {
      _adapterStateController.add(state);
    });
  }

  Future<void> checkPermissions() async {
    if (Platform.isAndroid) {
      await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.location,
      ].request();
    } else if (Platform.isIOS) {
      await Permission.bluetooth.request();
    }
  }

  Future<fb.BluetoothAdapterState> get currentAdapterState async {
    return fb.FlutterBluePlus.adapterState.first;
  }

  void startScan() {
    _scanResultsController.add([]); // Clear previous scan results
    _scanSubscription?.cancel(); // Cancel any active scan

    _scanSubscription = fb.FlutterBluePlus.scanResults.listen((results) {
      final toioResults = results
          .where((r) => r.advertisementData.serviceUuids
              .any((uuid) => uuid.toString().toLowerCase() == TOIO_SERVICE_UUID))
          .toList();
      _scanResultsController.add(toioResults);
    });

    fb.FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));
  }

  Future<void> stopScan() async {
    await fb.FlutterBluePlus.stopScan();
    _scanSubscription?.cancel();
  }

  Future<void> connectToDevice(fb.BluetoothDevice device) async {
    _toioDevice = device;
    _connectionStateSubscription?.cancel();

    _connectionStateSubscription = device.connectionState.listen((state) async {
      _connectionStateController.add(state);
      if (state == fb.BluetoothConnectionState.connected) {
        await _discoverServices();
      }
    });

    try {
      await device.connect();
    } catch (e) {
      rethrow; // Re-throw to be handled by ViewModel
    }
  }

  Future<void> disconnectFromDevice() async {
    await _toioDevice?.disconnect();
    _toioDevice = null;
    _motorCharacteristic = null;
  }

  Future<void> _discoverServices() async {
    if (_toioDevice == null) return;
    try {
      List<fb.BluetoothService> services = await _toioDevice!.discoverServices();
      for (var service in services) {
        if (service.uuid.toString().toLowerCase() == TOIO_SERVICE_UUID) {
          for (var characteristic in service.characteristics) {
            if (characteristic.uuid.toString().toLowerCase() ==
                MOTOR_CHARACTERISTIC_UUID) {
              _motorCharacteristic = characteristic;
              return;
            }
          }
        }
      }
    } catch (e) {
      rethrow; // Re-throw to be handled by ViewModel
    }
  }

  Future<void> controlMotor(bool rotateRight) async {
    if (_motorCharacteristic == null) {
      throw Exception("Motor characteristic not found.");
    }
    const speed = 100;
    final leftDirection = rotateRight ? 0x01 : 0x02;
    final rightDirection = rotateRight ? 0x02 : 0x01;

    List<int> value = [
      0x02,
      0x01,
      leftDirection,
      speed,
      0x02,
      rightDirection,
      speed,
      0x00,
    ];
    await _motorCharacteristic!.write(value, withoutResponse: true);
  }

  Future<void> stopMotor() async {
    if (_motorCharacteristic == null) {
      throw Exception("Motor characteristic not found.");
    }
    List<int> value = [0x01, 0x01, 0x01, 0, 0x02, 0x01, 0];
    await _motorCharacteristic!.write(value, withoutResponse: true);
  }

  void dispose() {
    _scanSubscription?.cancel();
    _connectionStateSubscription?.cancel();
    _adapterStateSubscription?.cancel();
    _scanResultsController.close();
    _connectionStateController.close();
    _adapterStateController.close();
  }

  Future<void> turnBluetoothOn() async {
    try {
      await fb.FlutterBluePlus.turnOn();
    } catch (e) {
      // If turning on fails, it might be due to permission issues or system limitations.
      // In such cases, direct the user to app settings.
      rethrow;
    }
  }
}
