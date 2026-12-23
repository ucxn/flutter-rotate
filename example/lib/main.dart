// ignore_for_file: deprecated_member_use
import 'package:bro_rotate/bro_rotate.dart';
import 'package:flutter/material.dart';

// 不传 storage：配置只存在内存里，示例够用。
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await OrientationPolicy.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '旋转引擎示例',
    darkTheme: ThemeData.dark(),
    home: const HomePage(),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('旋转引擎示例')),
    body: Center(
      child: FilledButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const OrientationSettingsPage(),
          ),
        ),
        child: const Text('打开旋转设置'),
      ),
    ),
  );
}
