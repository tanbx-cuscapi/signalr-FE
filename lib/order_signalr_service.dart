// services/order_signalr_service.dart
import 'package:signalr_core/signalr_core.dart';
import 'package:rest/services/database_helper.dart';

class OrderSignalRService {
  late HubConnection _hubConnection;

  final void Function(Map<String, dynamic> order)? onOrderReceived;
  void Function(bool isConnected)? onConnectionChanged;

  OrderSignalRService({this.onOrderReceived, this.onConnectionChanged});

  Future<void> connect() async {
    _hubConnection = HubConnectionBuilder()
        .withUrl("http://10.0.2.2:7256/orderHub",
            HttpConnectionOptions(
              logging: (level, message) => print(message),
            ))
        .withAutomaticReconnect()
        .build();

    _hubConnection.on("ReceiveOrder", (arguments) async {
      if (arguments != null && arguments.isNotEmpty) {
        final order = Map<String, dynamic>.from(arguments[0] as Map);

        // Save to SQLite
        await DatabaseHelper().insertOrder({
          'id': order['id'],
          'customerName': order['customerName'],
          'item': order['item'],
          'createdAt': order['createdAt'],
        });

        onOrderReceived?.call(order);
      }
    });

    try {
      await _hubConnection.start();
      print("✅ SignalR connected!");
      onConnectionChanged?.call(true);
    } catch (e) {
      print("❌ SignalR connection failed: $e");
      onConnectionChanged?.call(false);
    }
  }

  Future<void> disconnect() async {
    await _hubConnection.stop();
    onConnectionChanged?.call(false);
  }
}
