import 'package:flutter/material.dart';
import 'success_screen.dart';

class ConfirmPinScreen extends StatefulWidget {
  final String receiver;
  final String amount;

  const ConfirmPinScreen({
    super.key,
    required this.receiver,
    required this.amount,
  });

  @override
  State<ConfirmPinScreen> createState() => _ConfirmPinScreenState();
}

class _ConfirmPinScreenState extends State<ConfirmPinScreen> {
  String pin = "";

  void addPin(String v) {
    if (pin.length < 4) {
      setState(() => pin += v);
      if (pin.length == 4) {
        Future.delayed(const Duration(milliseconds: 300), () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => SuccessScreen(
                receiver: widget.receiver,
                amount: widget.amount,
              ),
            ),
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const SizedBox(height: 80),
          Text("Pay ₹${widget.amount}",
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              4,
              (i) => Container(
                margin: const EdgeInsets.all(6),
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: i < pin.length ? Colors.blue : Colors.grey.shade300,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          const Spacer(),
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 3,
            children: [
              for (int i = 1; i <= 9; i++)
                TextButton(
                  onPressed: () => addPin(i.toString()),
                  child:
                      Text(i.toString(), style: const TextStyle(fontSize: 22)),
                ),
              const SizedBox(),
              TextButton(
                onPressed: () => addPin("0"),
                child: const Text("0", style: TextStyle(fontSize: 22)),
              ),
              IconButton(
                icon: const Icon(Icons.backspace),
                onPressed: () {
                  if (pin.isNotEmpty) {
                    setState(() => pin = pin.substring(0, pin.length - 1));
                  }
                },
              )
            ],
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
