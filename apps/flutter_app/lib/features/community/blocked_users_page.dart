import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/animeku_app.dart';

class BlockedUsersPage extends ConsumerStatefulWidget {
  const BlockedUsersPage({super.key});
  @override ConsumerState<BlockedUsersPage> createState() => _BlockedUsersPageState();
}

class _BlockedUsersPageState extends ConsumerState<BlockedUsersPage> {
  late Future<List<Map<String, dynamic>>> _future;
  @override void initState() { super.initState(); _future = ref.read(memberApiProvider).blockedUsers(); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Blocked members')),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text('Could not load blocked members: ${snapshot.error}'));
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const Center(child: Text('You have not blocked anyone.'));
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (_, index) {
            final block = items[index];
            final user = block['blockedUserId'] is Map ? Map<String, dynamic>.from(block['blockedUserId'] as Map) : <String, dynamic>{};
            final id = '${user['_id'] ?? block['blockedUserId']}';
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_off_outlined)),
              title: Text('${user['displayName'] ?? user['username'] ?? 'Member'}'),
              subtitle: Text('@${user['username'] ?? ''}'),
              trailing: TextButton(
                onPressed: () async {
                  try {
                    await ref.read(memberApiProvider).unblockUser(id);
                    if (mounted) setState(() => _future = ref.read(memberApiProvider).blockedUsers());
                  } catch (error) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not unblock member: $error')));
                  }
                },
                child: const Text('Unblock'),
              ),
            );
          },
        );
      },
    ),
  );
}
