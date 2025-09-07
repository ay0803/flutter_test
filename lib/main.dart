import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'package:provider/provider.dart';
import 'package:hello_world_app/services/bluetooth_service.dart';
import 'package:hello_world_app/viewmodels/toio_control_viewmodel.dart';
import 'package:hello_world_app/toio_control_page.dart';

void main() {
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => ChangeNotifierProvider(
        create: (_) => ToioControlViewModel(MyBluetoothService()),
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      useInheritedMediaQuery: true,
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      title: 'Flutter toio Control',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const ToioControlPage(),
    );
  }
}