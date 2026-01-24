import 'package:cloud_firestore/cloud_firestore.dart';

Future<bool> isDuplicatePayment({
  required String receiver,
  required double amount,
  required String userId,
}) async {
  final doc =
      await FirebaseFirestore.instance.collection('budgets').doc(userId).get();
  if (!doc.exists) {
    throw Exception('Config document not found');
  }

  // Read duplicateWindowMinutes
  final int duplicateWindowMinutes = doc.get('duplicateWindowMinutes');
  final DateTime timeAgo =
      DateTime.now().subtract(Duration(minutes: duplicateWindowMinutes));

  final snapshot = await FirebaseFirestore.instance
      .collection('transactions')
      .where('receiver', isEqualTo: receiver)
      .get();

  for (var doc in snapshot.docs) {
    final timestamp = (doc['date'] as Timestamp).toDate();

    final prevAmount = double.tryParse(doc['amount'].toString()) ?? 0;

    if (timestamp.isAfter(timeAgo) && (prevAmount - amount).abs() <= 50) {
      return true;
    }
  }

  return false;
}
