import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SuccessScreen extends StatelessWidget {
  final String receiver;
  final String amount;

  const SuccessScreen({
    super.key,
    required this.receiver,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 80),
            const SizedBox(height: 16),
            Text("Paid ₹$amount",
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text("to $receiver"),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () async {
                final userId = FirebaseAuth.instance.currentUser!.uid;

                final userRef =
                    FirebaseFirestore.instance.collection('users').doc(userId);
                FirebaseFirestore.instance.collection('transactions').add({
                  'receiver': receiver,
                  'userId': userId,
                  'amount': int.parse(amount),
                  'date': Timestamp.now(),
                });

                await userRef.update({
                  'spent': FieldValue.increment(int.parse(amount)),
                });

                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  (route) => false,
                );
              },
              child: const Text("Done"),
            )
          ],
        ),
      ),
    );
  }
}
