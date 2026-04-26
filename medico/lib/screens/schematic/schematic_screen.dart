import 'package:flutter/material.dart';

class SchematicScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const SchematicScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final title = data['title']?.toString() ?? 'Medical Schematic';
    final disclaimer = data['disclaimer']?.toString() ?? '';
    final steps = (data['schematic'] as List<dynamic>?)?.map((s) => s.toString()).toList() ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F0), // Light paper-like background
      appBar: AppBar(
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
      ),
      body: steps.isEmpty
          ? const Center(child: Text('No schematic data available', style: TextStyle(color: Colors.grey)))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1565C0),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      title.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Steps
                  ...List.generate(steps.length, (i) {
                    return Column(
                      children: [
                        _buildStep(i + 1, steps[i], steps.length),
                        if (i < steps.length - 1) _buildArrow(),
                      ],
                    );
                  }),

                  const SizedBox(height: 20),

                  // Disclaimer
                  if (disclaimer.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8EAF6),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF9FA8DA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 16, color: Color(0xFF5C6BC0)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(disclaimer, style: const TextStyle(fontSize: 11, color: Color(0xFF5C6BC0))),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildStep(int number, String text, int totalSteps) {
    // Color based on position
    Color accentColor;
    Color bgColor;
    IconData icon;

    if (number == 1) {
      accentColor = const Color(0xFF2E7D32); // Green for first
      bgColor = const Color(0xFFE8F5E9);
      icon = Icons.play_circle_outline;
    } else if (number == totalSteps) {
      accentColor = const Color(0xFFC62828); // Red for last
      bgColor = const Color(0xFFFFEBEE);
      icon = Icons.stop_circle_outlined;
    } else {
      accentColor = const Color(0xFF1565C0); // Blue for middle
      bgColor = Colors.white;
      icon = Icons.circle_outlined;
    }

    // Parse text for highlighted terms (CAPS words)
    final richText = _buildRichText(text, accentColor);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accentColor.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step number circle
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Step text
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: richText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRichText(String text, Color accentColor) {
    // Highlight words in ALL CAPS (2+ chars) and words in parentheses
    final spans = <TextSpan>[];
    final regex = RegExp(r'(\b[A-Z]{2,}\b|\([^)]+\))');
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      // Normal text before match
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: text.substring(lastEnd, match.start),
          style: TextStyle(fontSize: 14, color: Colors.grey.shade800, height: 1.5),
        ));
      }
      // Highlighted match
      final matchText = match.group(0)!;
      final isParenthesized = matchText.startsWith('(');
      spans.add(TextSpan(
        text: matchText,
        style: TextStyle(
          fontSize: 14,
          color: isParenthesized ? const Color(0xFFE65100) : accentColor,
          fontWeight: FontWeight.w700,
          height: 1.5,
          backgroundColor: isParenthesized
              ? const Color(0xFFFFF3E0)
              : accentColor.withValues(alpha: 0.08),
        ),
      ));
      lastEnd = match.end;
    }

    // Remaining text
    if (lastEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastEnd),
        style: TextStyle(fontSize: 14, color: Colors.grey.shade800, height: 1.5),
      ));
    }

    if (spans.isEmpty) {
      spans.add(TextSpan(
        text: text,
        style: TextStyle(fontSize: 14, color: Colors.grey.shade800, height: 1.5),
      ));
    }

    return RichText(text: TextSpan(children: spans));
  }

  Widget _buildArrow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Center(
        child: Column(
          children: [
            Container(width: 2, height: 16, color: const Color(0xFF90A4AE)),
            const Icon(Icons.arrow_drop_down, color: Color(0xFF90A4AE), size: 22),
          ],
        ),
      ),
    );
  }
}
