// main.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'order_signalr_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:rest/services/database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!Platform.isAndroid && !Platform.isIOS) {
    // Required for Windows, macOS, Linux
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(MyApp());
}

class MyApp extends StatefulWidget {

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final List<Map<String, dynamic>> _orders = [];
  late OrderSignalRService _signalRService;
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _signalRService = OrderSignalRService(
      onOrderReceived: (order) {
        setState(() {
          _orders.insert(0, order);
        });
      },
      onConnectionChanged: (connected)async {
        setState(() {
          _isConnected = connected;
        });
        print( 'Connection status: $connected');
        if (!_isConnected) {
          _loadOrdersFromSQLite(); // fallback
        }
      },
    );

    _initSignalRAndLoadFallback();
  }

  Future<void> _initSignalRAndLoadFallback() async {
    await _signalRService.connect();
    if (_orders.isEmpty) {
      // SignalR didn't load any data, load from local
      _loadOrdersFromSQLite();
    }
  }

  Future<void> _loadOrdersFromSQLite() async {
    final localOrders = await DatabaseHelper().getOrders();
    setState(() {
      _orders.clear();
      _orders.addAll(localOrders);
    });
  }

  @override
  void dispose() {
    _signalRService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Real-Time Orders',
      home: Scaffold(
        appBar: AppBar(title: Text('Live Orders')),
        body: _orders.isEmpty
            ? Center(child: CircularProgressIndicator())
            : ListView.builder(
                itemCount: _orders.length,
                itemBuilder: (context, index) {
                  final order = _orders[index];
                  return ListTile(
                    title: Text(order['customerName'] ?? ''),
                    subtitle: Text(order['item'] ?? ''),
                    trailing: Text(order['id']?.toString() ?? ''),
                  );
                },
              ),
      ),
    );
  }
}
