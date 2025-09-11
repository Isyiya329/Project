import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'MeasurementsPage.dart';

class BluetoothPage extends StatefulWidget {
  const BluetoothPage({super.key});

  @override
  State<BluetoothPage> createState() => _BluetoothPageState();
}

class _BluetoothPageState extends State<BluetoothPage> {
  final List<BluetoothDevice> devicesList = [];
  final Map<DeviceIdentifier, StreamSubscription<BluetoothConnectionState>>
  _deviceStateSubscriptions = {};

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  @override
  void dispose() {
    for (var sub in _deviceStateSubscriptions.values) {
      sub.cancel();
    }
    _deviceStateSubscriptions.clear();
    super.dispose();
  }

  void _startScan() {
    devicesList.clear();

    FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 5),
    );

    FlutterBluePlus.scanResults.listen((results) {
      for (var r in results) {
        if (!devicesList.contains(r.device)) {
          setState(() {
            devicesList.add(r.device);
          });

          _deviceStateSubscriptions[r.device.id] =
              r.device.connectionState.listen((state) {
                debugPrint('Device ${r.device.id} connection state: $state');
              });
        }
      }
    });
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect();

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MeasurementsPage(device: device),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Connection error: $e"),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Bluetooth"),
      ),
      body: Column(
        children: [
          ElevatedButton(
            onPressed: _startScan,
            child: const Text("Search devices"),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: devicesList.length,
              itemBuilder: (context, index) {
                final device = devicesList[index];
                final deviceName =
                device.name.isNotEmpty ? device.name : device.id.toString();

                return ListTile(
                  title: Text(deviceName),
                  subtitle: Text(device.id.toString()),
                  trailing: ElevatedButton(
                    onPressed: () => _connectToDevice(device),
                    child: const Text("Connect"),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
