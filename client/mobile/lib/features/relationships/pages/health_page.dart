import 'package:flutter/material.dart';

class HealthPage extends StatelessWidget {
  const HealthPage({super.key});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('关系')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildHealthCard('沈知遥', '商务伙伴', 85, const Color(0xFFD4944A)),
          const SizedBox(height: 12),
          _buildHealthCard('林小满', '密友', 92, const Color(0xFFE88B6B)),
          const SizedBox(height: 12),
          _buildHealthCard('周野', '普通朋友', 68, const Color(0xFFE8A050)),
        ],
      ),
    );
  }
  
  Widget _buildHealthCard(String name, String tag, int score, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Center(
              child: Text(
                name[0],
                style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(tag, style: TextStyle(fontSize: 10, color: color)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$score', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
              const Text('健康分', style: TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }
}