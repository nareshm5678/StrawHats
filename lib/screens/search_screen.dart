import 'package:flutter/material.dart';
import 'amount_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    controller = TextEditingController();
    // Auto-focus search field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasText = controller.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF3C4043)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pay',
          style: TextStyle(
            color: Color(0xFF3C4043),
            fontSize: 20,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F4),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: controller,
                focusNode: _focusNode,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(
                  fontSize: 16,
                  color: Color(0xFF3C4043),
                ),
                decoration: InputDecoration(
                  hintText: 'Search name or UPI ID',
                  hintStyle: TextStyle(
                    fontSize: 16,
                    color: const Color(0xFF3C4043).withOpacity(0.6),
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFF5F6368),
                    size: 22,
                  ),
                  suffixIcon: hasText
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: Color(0xFF5F6368),
                            size: 20,
                          ),
                          onPressed: () {
                            controller.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),

          // Content
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: hasText ? _buildResults() : _buildEmptyState(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    return ListView(
      key: const ValueKey('results'),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      children: [
        _buildResultItem(),
      ],
    );
  }

  Widget _buildResultItem() {
    final initial = controller.text[0].toUpperCase();

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AmountScreen(receiver: controller.text),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    _getColorForInitial(initial),
                    _getColorForInitial(initial).withOpacity(0.7),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Name & UPI
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    controller.text,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF3C4043),
                      letterSpacing: 0.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${controller.text.toLowerCase().replaceAll(' ', '')}@paytm',
                    style: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFF3C4043).withOpacity(0.6),
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),

            // Arrow
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Color(0xFF5F6368),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      key: const ValueKey('empty'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person_search_outlined,
            size: 80,
            color: const Color(0xFF5F6368).withOpacity(0.4),
          ),
          const SizedBox(height: 24),
          const Text(
            'Search for people',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w400,
              color: Color(0xFF3C4043),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter name or UPI ID to send money',
            style: TextStyle(
              fontSize: 14,
              color: const Color(0xFF3C4043).withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Color _getColorForInitial(String initial) {
    final colors = [
      const Color(0xFF1A73E8), // Blue
      const Color(0xFF0F9D58), // Green
      const Color(0xFFF4B400), // Yellow
      const Color(0xFFDB4437), // Red
      const Color(0xFF7B1FA2), // Purple
      const Color(0xFFE91E63), // Pink
    ];

    final index = initial.codeUnitAt(0) % colors.length;
    return colors[index];
  }
}
