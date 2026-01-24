import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChallengeAlert extends StatefulWidget {
  const ChallengeAlert({super.key});

  @override
  State<ChallengeAlert> createState() => _ChallengeAlertState();
}

class _ChallengeAlertState extends State<ChallengeAlert> {
  late final String currentUserId;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser!.uid;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('challenges')
            .where('userId', isEqualTo: currentUserId)
            .snapshots(),
        builder: (context, snapshot) {
          /// LOADING
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 220,
              child: Center(child: CircularProgressIndicator()),
            );
          }

          if (!snapshot.hasData) {
            return const SizedBox.shrink();
          }

          /// ---------------- LOCAL FILTER ----------------
          final allDocs = snapshot.data!.docs;

          final activeChallenges = allDocs
              .map((e) => e.data() as Map<String, dynamic>)
              .where((c) => c['status'] == 'active')
              .toList();

          /// ---------------- LOCAL SORT ----------------
          activeChallenges.sort((a, b) {
            final aTime = (a['createdAt'] as Timestamp).toDate();
            final bTime = (b['createdAt'] as Timestamp).toDate();
            return bTime.compareTo(aTime);
          });

          /// PRINT TO CONSOLE
          for (final c in activeChallenges) {
            debugPrint(
              "Challenge: ${c['title']} | "
              "Progress: ${c['progress']} / ${c['target']} ${c['unit']}",
            );
          }

          if (activeChallenges.isEmpty) {
            return SizedBox(
              height: 200,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("No active challenges"),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Close"),
                  )
                ],
              ),
            );
          }

          /// ---------------- UI ----------------
          return SizedBox(
            height: 300,
            child: PageView.builder(
              controller: PageController(viewportFraction: 0.92),
              itemCount: activeChallenges.length,
              itemBuilder: (context, index) {
                final challenge = activeChallenges[index];

                final num progress = challenge['progress'] ?? 0;
                final num target = challenge['target'] ?? 0;
                final double percent =
                    target == 0 ? 0 : (progress / target).clamp(0.0, 1.0);

                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(challenge['emoji'] ?? '',
                              style: const TextStyle(fontSize: 28)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              challenge['title'] ?? '',
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(value: percent),
                      const SizedBox(height: 8),
                      Text(
                        "${challenge['progress']} ${challenge['unit']} / "
                        "${challenge['target']} ${challenge['unit']}",
                      ),
                      const Spacer(),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("Dismiss"),
                        ),
                      )
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
