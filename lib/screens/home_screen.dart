import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:upi/utils/challenge_banner.dart';
import 'search_screen.dart';

/// ---------------------- HOME SCREEN ----------------------
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  static bool challengeShownThisSession = false;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static final List<Color> avatarColors = [
    Colors.red,
    Colors.green,
    Colors.blue,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.pink,
    Colors.indigo,
  ];

  Color randomColor() {
    return avatarColors[Random().nextInt(avatarColors.length)];
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!HomeScreen.challengeShownThisSession) {
        HomeScreen.challengeShownThisSession = true;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const ChallengeAlert(),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _appBar(context),
              _banner(),
              _quickActions(),
              _quickChipsRow(),
              _peopleSection(),
              _recentTransactions(),
            ],
          ),
        ),
      ),
    );
  }

  /// ---------------------- APP BAR ----------------------
  Widget _appBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, color: Colors.grey),
                    SizedBox(width: 10),
                    Text(
                      "Pay anyone on UPI",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.deepPurple,
            child: const Icon(Icons.person, color: Colors.white),
          ),
        ],
      ),
    );
  }

  /// ---------------------- BANNER IMAGE ----------------------
  Widget _banner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
        child: Image.asset(
          'assets/images/banner.jpeg',
          height: 140,
          width: double.infinity,
          fit: BoxFit.fill,
        ),
      ),
    );
  }

  /// ---------------------- QUICK ACTIONS ----------------------
  Widget _quickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _action(Icons.qr_code_scanner, "Scan any QR code"),
          _action(Icons.send, "Pay anyone"),
          _action(Icons.account_balance, "Bank transfer"),
          _action(Icons.phone_android, "Mobile Recharge"),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 65,
          height: 65,
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: const Color.fromARGB(255, 20, 67, 100)),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 56,
          height: 56,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  /// ---------------------- QUICK CHIPS ----------------------
  Widget quickChip({
    required IconData icon,
    required String title,
    Color iconColor = Colors.blue,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: Colors.blue.shade50,
            child: Icon(icon, size: 25, color: iconColor),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }

  Widget _quickChipsRow() {
    return SizedBox(
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          quickChip(icon: Icons.rocket_launch, title: "UPI Lite\nActivate"),
          quickChip(
              icon: Icons.emoji_events,
              title: "Rewards\nNew",
              iconColor: Colors.orange),
          quickChip(
              icon: Icons.account_balance_wallet,
              title: "UPI ID",
              iconColor: Colors.green),
          quickChip(
              icon: Icons.local_offer,
              title: "Offers",
              iconColor: Colors.purple),
        ],
      ),
    );
  }

  /// ---------------------- PEOPLE SECTION ----------------------
  Widget _peopleSection() {
    final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
    print("CURRENT UID: $currentUserId");
    print("AUTH UID: ${FirebaseAuth.instance.currentUser?.uid}");

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            "People",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 100,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('transactions')
                .where('userId', isEqualTo: currentUserId)
                // .orderBy('date', descending: true)
                .limit(12)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No people yet"));
              }

              final docs = snapshot.data!.docs;
              final seen = <String>{};
              final List<String> people = [];

              for (final doc in docs) {
                final name = doc['receiver'];
                if (name != null && !seen.contains(name)) {
                  seen.add(name);
                  people.add(name);
                }
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: people.length,
                itemBuilder: (_, i) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: randomColor(),
                          child: Text(
                            people[i][0].toUpperCase(),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 18),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 60,
                          child: Text(
                            people[i],
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// ---------------------- RECENT TRANSACTIONS ----------------------
  Widget _recentTransactions() {
    final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Recent transactions",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('transactions')
                .where('userId', isEqualTo: currentUserId)
                // .orderBy('date', descending: true)
                .limit(12)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Text("No transactions yet");

              return Column(
                children: docs.map((doc) {
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: randomColor(),
                      child: Text(
                        doc['receiver'][0],
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(doc['receiver']),
                    subtitle: Text(
                      doc['date'] != null
                          ? (doc['date'] as Timestamp)
                              .toDate()
                              .toString()
                              .substring(0, 16)
                          : "Processing…",
                    ),
                    trailing: Text(
                      "₹${doc['amount']}",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
