import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Firestore Orders Stream',
      theme: ThemeData(primarySwatch: Colors.green),
      home: const OrdersPage(),
    );
  }
}

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  void insertOrder() async {
    final firestore = FirebaseFirestore.instance;

    final data = {
      'name': 'Burger',
      'quantity': 2,
      'timestamp': DateTime.now(),
    };

    try {
      await firestore.collection('orders').add(data);
      print('✅ Order added to Firestore!');
    } catch (e) {
      print('❌ Failed to add order: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersCollection = FirebaseFirestore.instance.collection('orders');

    return Scaffold(
      appBar: AppBar(title: const Text('Live Orders')),
      body: Column(
        children: [
          ElevatedButton(
            onPressed: insertOrder,
            child: const Text('Add Sample Order (Burger x2)'),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: ordersCollection.orderBy('timestamp', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('❌ Error loading orders'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs;

                if (docs.isEmpty) {
                  return const Center(child: Text('📭 No orders yet.'));
                }

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final order = docs[index].data() as Map<String, dynamic>;

                    final name = order['name']?.toString() ?? '(no name)';
                    final quantity = order['quantity']?.toString() ?? 'N/A';
                    final timestamp = (order['timestamp'] as Timestamp?)?.toDate();

                    return ListTile(
                      leading: const Icon(Icons.shopping_bag),
                      title: Text(name),
                      subtitle: Text('Quantity: $quantity'),
                      trailing: Text(
                        timestamp != null
                            ? timestamp.toString().substring(0, 16)
                            : 'No time',
                        style: const TextStyle(fontSize: 10),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
