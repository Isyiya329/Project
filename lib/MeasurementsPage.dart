import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class MeasurementsPage extends StatefulWidget {
  final BluetoothDevice device;
  const MeasurementsPage({super.key, required this.device});

  @override
  State<MeasurementsPage> createState() => _MeasurementsPageState();
}

class _MeasurementsPageState extends State<MeasurementsPage> {
  List<BluetoothService> _services = [];
  final Map<BluetoothCharacteristic, StreamSubscription<List<int>>> _subscriptions = {};
  final Map<Guid, String> _characteristicValues = {};

  @override
  void initState() {
    super.initState();
    _discoverServices();
  }

  @override
  void dispose() {
    for (var sub in _subscriptions.values) {
      sub.cancel();
    }
    widget.device.disconnect();
    super.dispose();
  }

  Future<void> _discoverServices() async {
    try {
      var state = await widget.device.state.first;
      if (state != BluetoothDeviceState.connected) {
        await widget.device.connect(autoConnect: false);
      }

      List<BluetoothService> services = await widget.device.discoverServices();
      setState(() {
        _services = services;
      });
      debugPrint("Discovered ${services.length} services on ${widget.device.name}");
    } catch (e) {
      debugPrint("Service discovery error: $e");
    }
  }

  String _toHexString(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ').toUpperCase();
  }

  Future<void> _readCharacteristic(BluetoothCharacteristic c) async {
    try {
      final value = await c.read();
      final hexValue = _toHexString(value);
      setState(() {
        _characteristicValues[c.uuid] = hexValue;
      });
      debugPrint("Read ${c.uuid}: $hexValue");
    } catch (e) {
      debugPrint("Read error ${c.uuid}: $e");
    }
  }

  Future<void> _subscribeCharacteristic(BluetoothCharacteristic c) async {
    try {
      await c.setNotifyValue(true);
      _subscriptions[c]?.cancel();

      final sub = c.value.listen((value) {
        final hexValue = _toHexString(value);
        setState(() {
          _characteristicValues[c.uuid] = hexValue;
        });
        debugPrint("Notification ${c.uuid}: $hexValue");
      });

      _subscriptions[c] = sub;

      debugPrint("Subscribed to notifications on ${c.uuid}");
    } catch (e) {
      debugPrint("Subscription error ${c.uuid}: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Explore ${widget.device.name}")),
      body: ListView.builder(
        itemCount: _services.length,
        itemBuilder: (context, index) {
          final service = _services[index];
          return ExpansionTile(
            title: Text("Service: ${service.uuid}"),
            children: service.characteristics.map((c) {
              final value = _characteristicValues[c.uuid] ?? "No data";
              return ListTile(
                title: Text("Characteristic: ${c.uuid}"),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Props: "
                        "${c.properties.read ? "read " : ""}"
                        "${c.properties.write ? "write " : ""}"
                        "${c.properties.notify ? "notify" : ""}"),
                    Text("Value: $value"),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (c.properties.read)
                      IconButton(
                        icon: const Icon(Icons.download),
                        onPressed: () => _readCharacteristic(c),
                      ),
                    if (c.properties.notify)
                      IconButton(
                        icon: const Icon(Icons.notifications),
                        onPressed: () => _subscribeCharacteristic(c),
                      ),
                  ],
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
