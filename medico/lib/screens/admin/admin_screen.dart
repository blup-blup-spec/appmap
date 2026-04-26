import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Panel', style: TextStyle(fontWeight: FontWeight.w600)),
          bottom: TabBar(
            indicatorColor: const Color(0xFF2196F3),
            labelColor: const Color(0xFF2196F3),
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(text: 'Pending'),
              Tab(text: 'All Users'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _PendingTab(fs: fs),
            _AllUsersTab(fs: fs),
          ],
        ),
      ),
    );
  }
}

class _PendingTab extends StatelessWidget {
  final FirestoreService fs;
  const _PendingTab({required this.fs});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: fs.getPendingUsers(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final users = snap.data ?? [];
        if (users.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline, size: 64, color: Colors.white.withValues(alpha: 0.2)),
                const SizedBox(height: 16),
                Text('No pending users', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 16)),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          itemBuilder: (ctx, i) {
            final user = users[i];
            return _UserCard(
              name: user['name'] ?? 'Unknown',
              email: user['email'] ?? '',
              roll: user['rollNumber'] ?? '',
              onApprove: () async {
                await fs.approveUser(user['id']);
                if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('User approved!'), backgroundColor: Color(0xFF00E676)));
              },
              onReject: () async {
                await fs.rejectUser(user['id']);
                if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('User rejected.'), backgroundColor: Color(0xFFEF5350)));
              },
            );
          },
        );
      },
    );
  }
}

class _AllUsersTab extends StatelessWidget {
  final FirestoreService fs;
  const _AllUsersTab({required this.fs});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: fs.getAllUsers(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final users = snap.data ?? [];
        if (users.isEmpty) {
          return const Center(child: Text('No users yet'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          itemBuilder: (ctx, i) {
            final user = users[i];
            final approved = user['approved'] == true;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1C2333),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: approved ? const Color(0xFF00E676).withValues(alpha: 0.15) : const Color(0xFFFFA726).withValues(alpha: 0.15),
                    child: Icon(Icons.person, color: approved ? const Color(0xFF00E676) : const Color(0xFFFFA726)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(user['email'] ?? '', style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.5))),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: approved ? const Color(0xFF00E676).withValues(alpha: 0.15) : const Color(0xFFFFA726).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      approved ? 'Approved' : 'Pending',
                      style: TextStyle(fontSize: 12, color: approved ? const Color(0xFF00E676) : const Color(0xFFFFA726), fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _UserCard extends StatelessWidget {
  final String name, email, roll;
  final VoidCallback onApprove, onReject;
  const _UserCard({required this.name, required this.email, required this.roll, required this.onApprove, required this.onReject});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C2333),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFFFA726).withValues(alpha: 0.15),
                child: const Icon(Icons.person, color: Color(0xFFFFA726)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    Text(email, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.5))),
                    if (roll.isNotEmpty) Text('Roll: $roll', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.3))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onApprove,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E676),
                    foregroundColor: Colors.black,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Approve'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFEF5350),
                    side: const BorderSide(color: Color(0xFFEF5350)),
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Reject'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
