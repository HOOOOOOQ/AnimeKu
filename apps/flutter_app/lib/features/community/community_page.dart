import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../core/animeku_app.dart';
import '../profile/profile_page.dart';

class CommunityPage extends ConsumerStatefulWidget { const CommunityPage({super.key}); @override ConsumerState<CommunityPage> createState() => _CommunityPageState(); }
class _CommunityPageState extends ConsumerState<CommunityPage> {
  final _text = TextEditingController(); final _scroll = ScrollController(); final _picker = ImagePicker();
  final List<Map<String, dynamic>> _messages = []; final Set<String> _blocked = {};
  io.Socket? _socket; Timer? _typingTimer; DateTime _lastTyping = DateTime.fromMillisecondsSinceEpoch(0);
  bool _loading = true, _connected = false, _typing = false; String? _error; String _myId = '', _conversationId = 'global', _conversationTitle = 'Global community', _pendingImage = '';
  @override void initState() { super.initState(); _connect(); }
  Future<void> _connect() async {
    final token = await ref.read(authServiceProvider).accessToken();
    if (!mounted) return;
    if (token == null) { setState(() { _loading = false; _error = 'Sign in to join the Animeku community chat.'; }); return; }
    try {
      final profile = await ref.read(memberApiProvider).profile();
      final rawBlocks = await ref.read(memberApiProvider).blockedUsers();
      _myId = '${profile['_id'] ?? ''}';
      _blocked.addAll(rawBlocks.map((item) { final blocked = item['blockedUserId']; return '${blocked is Map ? blocked['_id'] : blocked}'; }));
      await _loadMessages();
      final configured = const String.fromEnvironment('API_BASE_URL', defaultValue: '/api');
      final parsed = Uri.tryParse(configured);
      final origin = parsed != null && parsed.hasScheme ? '${parsed.scheme}://${parsed.authority}' : Uri.base.origin;
      final socket = io.io(origin, io.OptionBuilder().setTransports(['websocket']).setAuth({'token': token}).disableAutoConnect().build());
      _socket = socket;
      socket.onConnect((_) { socket.emit('conversation:join', _conversationId); if (mounted) setState(() { _connected = true; _error = null; }); });
      socket.onDisconnect((_) { if (mounted) setState(() => _connected = false); });
      socket.onConnectError((error) { if (mounted) setState(() { _connected = false; _error = 'Chat connection failed: $error'; }); });
      socket.on('message:new', (dynamic value) { if (!mounted || value is! Map) return; final message = Map<String, dynamic>.from(value); if ('${message['conversationId']}' != _conversationId || _isBlocked(message)) return; setState(() => _messages.add(message)); _toBottom(); _markIncomingRead(message); });
      socket.on('typing', (dynamic _) { if (!mounted) return; setState(() => _typing = true); _typingTimer?.cancel(); _typingTimer = Timer(const Duration(seconds: 2), () { if (mounted) setState(() => _typing = false); }); });
      socket.on('message:read', (dynamic value) { if (!mounted || value is! Map) return; final id = '${value['messageId']}'; setState(() { for (final item in _messages) { if ('${item['_id'] ?? item['id']}' == id) { final reads = (item['readBy'] as List? ?? []).map((x) => '$x').toList(); if (!reads.contains('${value['userId']}')) reads.add('${value['userId']}'); item['readBy'] = reads; } } }); });
      socket.connect();
    } catch (error) { if (mounted) setState(() { _loading = false; _error = 'Could not open chat: $error'; }); }
  }
  Future<void> _loadMessages() async { setState(() { _loading = true; _error = null; }); try { final items = await ref.read(memberApiProvider).messages(conversationId: _conversationId); if (mounted) setState(() { _messages..clear()..addAll(items.where((item) => !_isBlocked(item))); _loading = false; }); } catch (error) { if (mounted) setState(() { _loading = false; _error = '$error'; }); } }
  bool _isBlocked(Map<String, dynamic> message) { final sender = message['senderId']; final id = '${sender is Map ? sender['_id'] : sender}'; return id.isNotEmpty && _blocked.contains(id); }
  void _markIncomingRead(Map<String, dynamic> message) { final sender = message['senderId']; final senderId = '${sender is Map ? sender['_id'] : sender}'; final messageId = '${message['_id'] ?? message['id'] ?? ''}'; if (_conversationId != 'global' && senderId != _myId && messageId.isNotEmpty) { _socket?.emit('message:read', {'messageId': messageId}); } }
  void _toBottom() { WidgetsBinding.instance.addPostFrameCallback((_) { if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut); }); }
  void _onTextChanged(String value) { if (_socket?.connected != true || DateTime.now().difference(_lastTyping).inMilliseconds < 900) return; _lastTyping = DateTime.now(); _socket?.emit('typing', {'conversationId': _conversationId}); }
  void _send() { final value = _text.text.trim(); if ((value.isEmpty && _pendingImage.isEmpty) || _socket?.connected != true) return; _socket!.emit('message:send', {'conversationId': _conversationId, 'content': value, if (_pendingImage.isNotEmpty) 'imageDataUrl': _pendingImage}); _text.clear(); setState(() => _pendingImage = ''); }
  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 78, maxWidth: 1280, maxHeight: 1280);
      if (file == null) return;
      final bytes = await file.readAsBytes(); if (bytes.length > 512 * 1024) { _toast('Image is larger than 512 KiB. Choose a smaller image.'); return; }
      final mime = _mimeFor(bytes); if (mime == null) { _toast('Choose a valid PNG, JPEG, or WebP image.'); return; }
      setState(() => _pendingImage = 'data:$mime;base64,${base64Encode(bytes)}');
    } catch (error) { _toast('Could not select image: $error'); }
  }
  String? _mimeFor(Uint8List bytes) {
    if (bytes.length > 3 && bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) return 'image/jpeg';
    if (bytes.length > 8 && bytes.sublist(0, 8).join(',') == '137,80,78,71,13,10,26,10') return 'image/png';
    if (bytes.length > 12 && String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' && String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') return 'image/webp';
    return null;
  }
  void _toast(String message) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message))); }
  Future<void> _openDirectory() async {
    final selected = await showModalBottomSheet<Map<String, dynamic>>(context: context, isScrollControlled: true, builder: (_) => const _CommunityDirectory());
    if (selected == null || !mounted) return;
    setState(() { _conversationId = '${selected['id']}'; _conversationTitle = '${selected['title']}'; _messages.clear(); });
    _socket?.emit('conversation:join', _conversationId);
    await _loadMessages();
  }
  Future<void> _openGlobal() async { setState(() { _conversationId = 'global'; _conversationTitle = 'Global community'; _messages.clear(); }); _socket?.emit('conversation:join', 'global'); await _loadMessages(); }
  Future<void> _onMessageAction(Map<String, dynamic> message, String action) async {
    final sender = message['senderId']; final senderId = '${sender is Map ? sender['_id'] : sender}'; final id = '${message['_id'] ?? message['id'] ?? ''}';
    try {
      if (action == 'delete' && id.isNotEmpty) { await ref.read(memberApiProvider).deleteMessage(id); setState(() { message['content'] = 'Message deleted'; message['attachment'] = null; message['deletedAt'] = DateTime.now().toIso8601String(); }); }
      if (action == 'block' && senderId.isNotEmpty) { await ref.read(memberApiProvider).blockUser(senderId); setState(() { _blocked.add(senderId); _messages.removeWhere(_isBlocked); }); if (_conversationId != 'global') await _openGlobal(); }
      if (action == 'report' && id.isNotEmpty) { await ref.read(memberApiProvider).reportMessage(id, 'Reported from the Animeku chat UI'); _toast('Report sent to moderation.'); }
    } catch (error) { _toast('Action failed: $error'); }
  }
  @override void dispose() { _socket?.dispose(); _typingTimer?.cancel(); _text.dispose(); _scroll.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(leading: _conversationId == 'global' ? null : IconButton(onPressed: _openGlobal, icon: const Icon(Icons.arrow_back)), title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_conversationTitle, style: const TextStyle(fontSize: 17)), Text(_typing ? 'Someone is typing…' : _connected ? 'Live · messages are moderated' : 'Reconnecting…', style: const TextStyle(fontSize: 11, color: Colors.white54))]), actions: [IconButton(tooltip: 'Find members / conversations', onPressed: _openDirectory, icon: const Icon(Icons.person_add_alt_1)), IconButton(tooltip: 'Profile', onPressed: () => context.push('/profile'), icon: const Icon(Icons.account_circle_outlined))]), body: Column(children: [Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 14), if (_error!.startsWith('Sign in')) FilledButton(onPressed: () => context.push('/login'), child: const Text('Sign in with Google')) else TextButton(onPressed: _connect, child: const Text('Retry'))]))) : _messages.isEmpty ? const Center(child: Text('Start the conversation.')) : ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 14, 16, 18), itemCount: _messages.length, itemBuilder: (_, index) { final message = _messages[index]; final sender = message['senderId'] is Map ? Map<String, dynamic>.from(message['senderId'] as Map) : <String, dynamic>{}; final mine = '${sender['_id'] ?? message['senderId']}' == _myId; return _MessageTile(message: message, mine: mine, onAction: (action) => _onMessageAction(message, action)); })), if (_pendingImage.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(14, 6, 14, 0), child: Row(children: [ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(base64Decode(_pendingImage.split(',').last), width: 78, height: 62, fit: BoxFit.cover)), IconButton(onPressed: () => setState(() => _pendingImage = ''), icon: const Icon(Icons.close))])), SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(10, 7, 10, 8), child: Row(children: [IconButton(onPressed: _connected ? _pickImage : null, tooltip: 'Attach image (max 512 KiB)', icon: const Icon(Icons.image_outlined)), Expanded(child: TextField(controller: _text, enabled: _connected, maxLength: 500, minLines: 1, maxLines: 4, onChanged: _onTextChanged, onSubmitted: (_) => _send(), decoration: InputDecoration(counterText: '', hintText: _connected ? 'Write a message…' : 'Connecting to chat…', filled: true, fillColor: const Color(0xff171822), border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)))), const SizedBox(width: 8), IconButton.filled(onPressed: _connected ? _send : null, icon: const Icon(Icons.send_rounded), style: IconButton.styleFrom(backgroundColor: const Color(0xff8b5cf6))) ])))]));
}

class _CommunityDirectory extends ConsumerStatefulWidget { const _CommunityDirectory(); @override ConsumerState<_CommunityDirectory> createState() => _CommunityDirectoryState(); }
class _CommunityDirectoryState extends ConsumerState<_CommunityDirectory> {
  final _search = TextEditingController(); Timer? _timer; String _query = '', _myId = ''; Future<List<Map<String, dynamic>>>? _membersFuture; Future<List<Map<String, dynamic>>>? _chatsFuture;
  @override void initState() { super.initState(); _chatsFuture = _loadConversations(); _membersFuture = ref.read(memberApiProvider).members(''); }
  Future<List<Map<String, dynamic>>> _loadConversations() async { try { final profile = await ref.read(memberApiProvider).profile(); _myId = '${profile['_id'] ?? ''}'; return await ref.read(memberApiProvider).conversations(); } catch (error) { debugPrint('Could not load chat directory: $error'); rethrow; } }
  @override void dispose() { _search.dispose(); _timer?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .75,
          child: Column(children: [
            const Text('Members and conversations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            TextField(
              controller: _search,
              onChanged: (value) {
                _timer?.cancel();
                _timer = Timer(const Duration(milliseconds: 350), () {
                  if (mounted) setState(() { _query = value.trim(); _membersFuture = ref.read(memberApiProvider).members(_query); });
                });
              },
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Find a member by username', filled: true),
            ),
            const SizedBox(height: 10),
            Expanded(child: _query.isEmpty
              ? FutureBuilder<List<Map<String, dynamic>>>(
                  future: _chatsFuture,
                  builder: (context, snapshot) {
                    final chats = snapshot.data ?? [];
                    return ListView(children: [
                      if (snapshot.connectionState == ConnectionState.waiting) const LinearProgressIndicator(),
                      if (snapshot.hasError) ListTile(title: Text('Could not load conversations: ${snapshot.error}')),
                      ...chats.map((chat) {
                        final members = (chat['members'] as List? ?? []).whereType<Map>().map((member) => Map<String, dynamic>.from(member)).toList();
                        final otherMembers = members.where((member) => '${member['_id']}' != _myId).toList();
                        final other = otherMembers.isEmpty ? (members.isEmpty ? <String, dynamic>{} : members.first) : otherMembers.first;
                        final title = '${other['displayName'] ?? other['username'] ?? 'Direct conversation'}';
                        return ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(title), subtitle: Text('${chat['lastMessage'] ?? 'Open direct chat'}'), onTap: () => Navigator.pop(context, {'id': '${chat['_id']}', 'title': title}));
                      }),
                      const Divider(),
                      const ListTile(title: Text('Find someone to message', style: TextStyle(fontWeight: FontWeight.bold))),
                      ..._memberTiles(),
                    ]);
                  },
                )
              : ListView(children: _memberTiles()),
            ),
          ]),
        ),
      ),
    );
  }
  List<Widget> _memberTiles() => [FutureBuilder<List<Map<String, dynamic>>>(future: _membersFuture, builder: (context, snapshot) { if (snapshot.connectionState == ConnectionState.waiting) return const LinearProgressIndicator(); if (snapshot.hasError) return ListTile(title: Text('Member search failed: ${snapshot.error}')); final members = snapshot.data ?? []; if (members.isEmpty) return const ListTile(title: Text('No matching members.')); return Column(children: members.map((member) => ListTile(leading: CircleAvatar(backgroundImage: member['avatar'] is String ? NetworkImage(member['avatar'] as String) : null, child: member['avatar'] == null ? const Icon(Icons.person) : null), title: Text('${member['displayName'] ?? member['username']}'), subtitle: Text('@${member['username']} · Lv.${member['level'] ?? 1}'), trailing: const Icon(Icons.chat_bubble_outline), onTap: () async { try { final conversation = await ref.read(memberApiProvider).startConversation('${member['_id']}'); if (context.mounted) Navigator.pop(context, {'id': '${conversation['_id']}', 'title': '${member['displayName'] ?? member['username']}'}); } catch (error) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not start chat: $error'))); } })).toList()); })];
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({required this.message, required this.mine, required this.onAction}); final Map<String, dynamic> message; final bool mine; final ValueChanged<String> onAction;
  @override Widget build(BuildContext context) {
    final sender = message['senderId'] is Map ? Map<String, dynamic>.from(message['senderId'] as Map) : <String, dynamic>{};
    final name = '${sender['displayName'] ?? sender['username'] ?? 'Member'}'; final date = DateTime.tryParse('${message['createdAt'] ?? ''}'); final time = date == null ? '' : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    final attachment = message['attachment'] is Map ? Map<String, dynamic>.from(message['attachment'] as Map) : null; final base64 = attachment?['base64'];
    return Padding(padding: const EdgeInsets.only(bottom: 14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [CircleAvatar(radius: 17, backgroundColor: const Color(0xff28223d), backgroundImage: sender['avatar'] is String ? NetworkImage(sender['avatar'] as String) : null, child: sender['avatar'] == null ? const Icon(Icons.person, size: 17, color: Color(0xffc4b5fd)) : null), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Flexible(child: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))), if (sender['level'] != null) Text('  Lv.${sender['level']}', style: const TextStyle(color: Color(0xffb7a0ff), fontSize: 10)), if (sender['verified'] != null && sender['verified'] != 'none') const Padding(padding: EdgeInsets.only(left: 4), child: VerifiedBadge()), const Spacer(), Text(time, style: const TextStyle(fontSize: 10, color: Colors.white38)), PopupMenuButton<String>(onSelected: onAction, itemBuilder: (_) => mine ? const [PopupMenuItem(value: 'delete', child: Text('Delete my message'))] : const [PopupMenuItem(value: 'block', child: Text('Block member')), PopupMenuItem(value: 'report', child: Text('Report message'))])]), if (base64 is String && base64.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6, bottom: 4), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(base64Decode(base64), width: 250, height: 190, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Text('Image attachment could not be displayed.')))), if ('${message['content'] ?? ''}'.isNotEmpty) Text('${message['content']}', style: const TextStyle(height: 1.35, color: Color(0xffe3e1ec))), if (mine && message['readBy'] is List && (message['readBy'] as List).length > 1) const Text('Read', style: TextStyle(color: Color(0xffa78bfa), fontSize: 10))]))]));
  }
}
