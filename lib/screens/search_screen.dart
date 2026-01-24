import 'package:flutter/material.dart';
import 'amount_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: TextField(
          controller: controller,
          keyboardType: TextInputType.text,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: "Enter name",
            border: InputBorder.none,
          ),
        ),
      ),
      body: ListTile(
        title: const Text("Pay"),
        subtitle: Text(
          controller.text.isEmpty ? "Enter name to pay" : controller.text,
        ),
        trailing: ElevatedButton(
          onPressed: controller.text.isEmpty
              ? null
              : () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AmountScreen(receiver: controller.text),
                    ),
                  );
                },
          child: const Text("Pay"),
        ),
      ),
    );
  }
}
