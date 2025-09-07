import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fb;
import 'package:hello_world_app/viewmodels/toio_control_viewmodel.dart';
import 'package:provider/provider.dart';

class ToioControlPage extends StatelessWidget {
  const ToioControlPage({super.key});

  @override
  Widget build(BuildContext context) {
    // context.watch を使用すると、ViewModel の変更をリッスンし、UIを再構築します。
    final viewModel = context.watch<ToioControlViewModel>();

    Widget body;
    // ViewModelの状態に基づいて表示するウィジェットを決定します。
    // このような分岐には、ViewModelにenumの状態を持たせるとよりクリーンになります。
    if (viewModel.adapterState != fb.BluetoothAdapterState.on) {
      body = const _BluetoothOffView();
    } else if (viewModel.pageState == ToioControlPageState.connecting) {
      body = const _ConnectingView();
    } else if (viewModel.toioCube != null) {
      body = const _ConnectedView();
    } else {
      body = const _ScanningView();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('toio™ コントローラー'),
        actions: [
          if (viewModel.adapterState == fb.BluetoothAdapterState.on &&
              !viewModel.isScanning &&
              viewModel.toioCube == null)
            IconButton(
              icon: const Icon(Icons.refresh),
              // context.read はメソッド呼び出しに使用し、不要な再構築を防ぎます。
              onPressed: () => context.read<ToioControlViewModel>().startScan(),
            )
        ],
      ),
      body: body,
    );
  }
}

class _ScanningView extends StatelessWidget {
  const _ScanningView();

  @override
  Widget build(BuildContext context) {
    // `select` を使うと、特定のプロパティの変更のみを監視できます。
    final isScanning = context.select((ToioControlViewModel vm) => vm.isScanning);
    final scanResults = context.select((ToioControlViewModel vm) => vm.scanResults);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isScanning)
            const Column(
              children: [
                Text('toio™コア キューブをスキャン中...'),
                SizedBox(height: 20),
                CircularProgressIndicator(),
              ],
            )
          else
            const Text('toio™コア キューブが見つかりません。\n再スキャンするには更新ボタンを押してください。'),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.builder(
              itemCount: scanResults.length,
              itemBuilder: (context, index) {
                final result = scanResults[index];
                return ListTile(
                  title: Text(result.device.platformName.isNotEmpty
                      ? result.device.platformName
                      : 'toio Core Cube'),
                  subtitle: Text(result.device.remoteId.toString()),
                  onTap: () => context
                      .read<ToioControlViewModel>()
                      .connectToDevice(result.device),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BluetoothOffView extends StatelessWidget {
  const _BluetoothOffView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.bluetooth_disabled, size: 80, color: Colors.grey),
          const SizedBox(height: 20),
          const Text(
            'Bluetoothがオフになっています',
            style: TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 10),
          const Text('toio™に接続するにはBluetoothをオンにしてください。'),
          if (Platform.isAndroid)
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: ElevatedButton(
                child: const Text('Bluetoothをオンにする'),
                onPressed: () async {
                  try {
                    await context.read<ToioControlViewModel>().turnBluetoothOn();
                  } catch (e) {
                    // async処理の後にcontextを使う場合、ウィジェットがまだマウントされているか確認するのが安全です。
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Bluetoothをオンにできませんでした: $e')),
                    );
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ConnectedView extends StatelessWidget {
  const _ConnectedView();

  @override
  Widget build(BuildContext context) {
    // このウィジェットは一度構築されれば、内部の状態は変わらないため `read` を使用します。
    final viewModel = context.read<ToioControlViewModel>();
    // デバイス名は変更される可能性がないため、`select` で監視します。
    final deviceName =
        context.select((ToioControlViewModel vm) => vm.toioCube!.name);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('接続先: $deviceName'),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => viewModel.controlMotor(false), // 左回転
            child: const Text('左回転'),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => viewModel.controlMotor(true), // 右回転
            child: const Text('右回転'),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: viewModel.stopMotor,
            child: const Text('停止'),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: viewModel.disconnectFromDevice,
            child: const Text('切断'),
          ),
        ],
      ),
    );
  }
}

class _ConnectingView extends StatelessWidget {
  const _ConnectingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('接続中...'),
          SizedBox(height: 20),
          CircularProgressIndicator(),
        ],
      ),
    );
  }
}