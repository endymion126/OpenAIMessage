import 'package:flutter/material.dart';

class MomentsPage extends StatelessWidget {
  const MomentsPage({super.key});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('轻友圈')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMomentCard(),
          const SizedBox(height: 16),
          _buildMomentCard(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: const Color(0xFFD4483A),
        child: const Icon(Icons.add_a_photo),
      ),
    );
  }
  
  Widget _buildMomentCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFE88B6B),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Center(child: Text('满', style: TextStyle(color: Colors.white))),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('林小满', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('2小时前', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('周末露营超开心！山顶的日出太美了'),
          const SizedBox(height: 12),
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: Icon(Icons.image, size: 48, color: Colors.grey)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.favorite_outline),
                label: const Text('12'),
              ),
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('3'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}