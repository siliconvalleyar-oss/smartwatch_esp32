import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_blue/flutter_blue.dart';
import 'dart:async';
import 'dart:io';

import 'notification_service.dart';
import 'device_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const NWatchApp());
}

class NWatchApp extends StatelessWidget {
  const NWatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NWatch C6',
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.lime,
        accentColor: Colors.lime,
      ),
      home: const DeviceSelectionScreen(),
    );
  }
}

class DeviceSelectionScreen extends StatelessWidget {
  const DeviceSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('NWatch C6 - Select Device')),
      body: StreamBuilder<BluetoothDevice>(
        stream: FlutterBlue.instance.scanResults,
        builder: (context, snapshot) {
          final devices = snapshot.data ?? [];
          return ListView.builder(
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final device = devices[index].device;
              return ListTile(
                title: Text(device.name ?? 'Unknown Device'),
                subtitle: Text('ID: ${device.id}'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ConnectionScreen(),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  BluetoothDevice? _device;
  bool _isConnecting = false;
  String _status = 'Disconnected';
  final Set<BluetoothService> _services = {};
  final Set<BluetoothCharacteristic> _characteristics = {};

  @override
  void initState() {
    super.initState();
    _initializeBle();
  }

  Future<void> _initializeBle() async {
    FlutterBlue.instance.state.listen((state) {
      setState(() {
        _status = 'State: ${state.toString().split('.last)}';
      });
    });

    FlutterBlue.instance.startScan(timeout: const Duration(seconds: 8));
  }

  Future<void> _connectDevice(BluetoothDevice device) async {
    setState(() {
      _isConnecting = true;
      _status = 'Connecting...';
    });

    try {
      await device.connect();
      setState(() {
        _device = device;
        _status = 'Connected';
      });

      // Discover services
      final services = await device.discoverServices();
      setState(() {
        _services.clear();
        _services.addAll(services);
        _findAncsCharacteristics(services);
      });
    } catch (e) {
      setState(() {
        _status = 'Connection failed: $e';
      });
      // Try to reconnect or show error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to connect: $e')),
      );
    } finally {
      setState(() {
        _isConnecting = false;
      });
    }
  }

  void _findAncsCharacterisms(List<BluetoothService> services) {
    // ANCS service UUID: 0xAE1B0001-... (Apple Notification Center Service)
    // Based on the firmware, we need to find:
    // - ANCS service
    // - Characteristics for source, data, control
    
    for (final service in services) {
      // ANCS service UUID (16-bit): 0xAE1B
      if (service.uuid.toString().toUpperCase().contains('AE1B') ||
          service.uuid.toString().toUpperCase().contains('ANCS')) {
        print('Found ANCS service: ${service.uuid}');
        
        for (final characteristic in service.characteristics) {
          print('  Characteristic: ${characteristic.uuid} - ${characteristic.properties}');
          
          // These are the characteristics we need based on the firmware:
          // - Source characteristic (write-only, for attribute writes)
          // - Data characteristic (write-only, for notification data)
          // - Control characteristic (write-only, for enabling/disabling)
          // - Time characteristic (read-only, for getting time)
          
          setState(() {
            _characteristics.add(characteristic);
          });
          
          // Handle specific ANCS characteristics
          _handleAncsCharacteristic(characteristic);
        }
      }
    }
  }

  void _handleAncsCharacteristic(BluetoothCharacteristic characteristic) async {
    // Based on the ESP32-C6 firmware ANCS implementation:
    // - Control point: used to write attributes (uid, flags, category)
    // - Data source: used to read notification data
    // - Data control: used to enable/disable notifications
    
    characteristic.value.listen((List<int>? value) {
      if (value != null) {
        //print('Received: ${value.length} bytes');
      }
    });
  }

  Future<void> _sendNotification(
    String title,
    String message,
    String appName,
    int category,
    int flags,
  ) async {
    if (_characteristics.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No ANCS characteristics found')),
      );
      return;
    }

    // Based on the firmware's ANCS implementation:
    // We need to write to the control point first to set up the notification
    // Then write data source, then read time, etc.
    
    // The firmware expects:
    // 1. Write to control point with: uid (4 bytes), flags (1 byte), category (1 byte), 
    //   then attribute data (app name, title, message)
    // 2. Then discover characteristics
    // 3. Then subscribe to notifications
    
    setState(() => _status = 'Sending notification...');
    
    try {
      // Based on the ESP32-C6 firmware ancs_u32 function and the write pattern:
      // We need to construct the attribute packet:
      // [0] = event (2 for notification, 1 for removal)
      // [1] = flags
      // [2] = category
      // [3-6] = uid (uint32)
      // Then: [7-72] = app name (max 65 chars)
      //       [73-145] = title (max 72 chars)
      //       [146-326] = message (max 181 chars)
      
      // Build the attribute write packet
      final uid = DateTime.now().millisecondsSinceEpoch;
      final buffer = <int>[];
      
      // Event type: 1 = notification added, 2 = notification removed
      buffer.add(1); // event type: add
      
      // Flags
      buffer.add(flags);
      
      // Category
      buffer.add(category);
      
      // UID (4 bytes, little-endian)
      buffer.add(uid & 0xFF);
      buffer.add((uid >> 8) & 0xFF);
      buffer.add((uid >> 16) & 0xFF);
      buffer.add((uid >> 24) & 0xFF);
      
      // App name (up to 49 bytes based on firmware definition)
      final appBytes = appName.codeUnits;
      for (int i = 0; i < appBytes.length && i < 49; i++) {
        buffer.add(appBytes[i]);
      }
      // Pad to 49 bytes
      while (buffer.length < 4 + 49) {
        buffer.add(0);
      }
      
      // Title (up to 73 bytes)
      final titleBytes = title.codeUnits;
      for (int i = 0; i < titleBytes.length && i < 73; i++) {
        buffer.add(titleBytes[i]);
      }
      while (buffer.length < 4 + 49 + 73) {
        buffer.add(0);
      }
      
      // Message (up to 181 bytes)
      final messageBytes = message.codeUnits;
      for (int i = 0; i < messageBytes.length && i < 181; i++) {
        buffer.add(messageBytes[i]);
      }
      while (buffer.length < 4 + 49 + 73 + 181) {
        buffer.add(0);
      }
      
      // Write to the control characteristic (ANCS attribute write)
      if (_characteristics.isNotEmpty) {
        final controlChar = _characteristics.first;
        await controlChar.write(buffer);
        //print('Sent ANCS attribute write: ${buffer.length} bytes');
      }
      
      // Wait a moment then discover characteristics for data reading
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Now read the notification data from the data characteristic
      await _readNotificationData();
      
      setState(() => _status = 'Notification sent successfully');
      
    } catch (e) {
      setState(() => _status = 'Error sending: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _readNotificationData() async {
    // Based on the firmware, after writing attributes we need to:
    // 1. Discover the data characteristic
    // 2. Read from it to get the notification payload
    
    // For now, let's try to read from all characteristics
    for (final char in _characteristics) {
      try {
        final value = await char.read();
        //print('Read characteristic ${char.uuid}: ${value.length} bytes');
        if (value.isNotEmpty) {
          // Parse the notification data
          _parseNotificationData(value);
        }
      } catch (e) {
        //print('Error reading ${char.uuid}: $e');
      }
    }
  }

  void _parseNotificationData(List<int> data) {
    if (data.length < 7) return;
    
    // Based on the firmware's ble_phone.c parsing:
    // The notification data structure:
    // b[0] = event type (2 = notification, handled in gap handler)
    // b[1] = category flags
    // b[2-3] = uid (uint16)
    // b[4-6] = more data
    
    final event = data[0];
    final category = data[1] & 0x07; // category bits
    final uid = data[2] | (data[3] << 8); // uint16 uid
    
    // Extract app name, title, message from the parsed data
    // The firmware uses ancs_parser to decode this
    
    // For now, let's just display what we received
    //final appName = String.fromCharCodes(
    //    data.sublist(7, 7 + 49).takeWhile((c) => c != 0).map((c) => String.fromCharCode(c)));
    //final title = String.fromCharCodes(
    //    data.sublist(7 + 49, 7 + 49 + 73).takeWhile((c) => c != 0).map((c) => String.fromCharCode(c)));
    //final message = String.fromCharCodes(
    //    data.sublist(7 + 49 + 73, 7 + 49 + 73 + 181).takeWhile((c) => c != 0).map((c) => String.fromCharCode(c)));
    
    //print('Parsed notification - event: $event, category: $category, uid: $uid');
    
    // Show the notification in the UI
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Notification received - Category: $category, UID: $uid',
          maxLines: 3,
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_device?.name ?? 'Connecting to Device'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              setState(() {
                _status = 'Scanning...';
              });
              FlutterBlue.instance.startScan();
            },
          )
        ],
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status: $_status',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 24),
                Text(
                  'Services discovered: ${_services.length}',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Text(
                  'ANCS Characteristics: ${_characteristics.length}',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isConnecting ? null : () => _simulateNotification(context),
                  child: const Text('Test Notification'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _isConnecting ? null : () {
                    // Disconnect
                    _device?.disconnect();
                    setState(() {
                      _status = 'Disconnected';
                      _services.clear();
                      _characteristics.clear();
                    });
                  },
                  child: const Text('Disconnect'),
                ),
              ],
            ),
          ),
          const Divider(),
          _buildServicesList(),
          const Divider(),
          _buildCharacteristicsList(),
        ],
      ),
    );
  }

  Widget _buildServicesList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'Discovered Services',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
        ..._services.map((service) => ListTile(
          title: Text(
            service.uuid.toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            service.characteristics.length.toString() + ' characteristics',
          ),
          onTap: () {
            // Show characteristic details
          },
        )),
      ],
    );
  }

  Widget _buildCharacteristicsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'ANCS Characteristics',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
        ..._characteristics.map((char) => ListTile(
          title: Text(
            char.uuid.toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            char.properties.map((p) => p.toString()).join(', '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () async {
            // Read characteristic value when tapped
            try {
              final value = await char.read();
              //print('Characteristic value: ${value.length} bytes: ${value.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
              if (value.isNotEmpty && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${char.uuid}: ${value.length} bytes',
                      maxLines: 3,
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            }
          },
        )),
      ],
    );
  }

  void _simulateNotification(BuildContext context) {
    // Show a dialog to input notification details
    final TextEditingController titleCtrl = TextEditingController();
    final TextEditingController messageCtrl = TextEditingController();
    final TextEditingController appCtrl = TextEditingController();
    
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Send Test Notification'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: appCtrl,
              decoration: const InputDecoration(labelText: 'App Name'),
              //autofocus: true,
            ),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: messageCtrl,
              decoration: const InputDecoration(labelText: 'Message'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    ).then((_) {
      if (_) {
        _sendNotification(
          title: titleCtrl.text,
          message: messageCtrl.text,
          appName: appCtrl.text.isNotEmpty ? appCtrl.text : 'Test App',
          category: 3, // INCOMENT_CALL category
          flags: 0,
        );
      }
    });
  }
}