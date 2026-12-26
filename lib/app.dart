import 'package:material_ui/material_ui.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'models.dart';
import 'theme.dart';

/// Server URL. Default suits the Android emulator (10.0.2.2 = your computer).
/// On a real phone (e.g. Pixel 8 on the same Wi-Fi as your laptop) pass your
/// laptop's LAN IP: flutter run --dart-define=SERVER_URL=http://192.168.1.10:4000
const serverUrl = String.fromEnvironment(
  'SERVER_URL',
  defaultValue: 'http://10.0.2.2:4000',
);

class PingloApp extends StatelessWidget {
  const PingloApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pinglo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: PingloColors.paper,
        colorScheme: ColorScheme.fromSeed(seedColor: PingloColors.primary),
        useMaterial3: true,
      ),
      home: const PingloHome(),
    );
  }
}

class PingloHome extends StatefulWidget {
  const PingloHome({super.key});
  @override
  State<PingloHome> createState() => _PingloHomeState();
}

class _PingloHomeState extends State<PingloHome> {
  io.Socket? _socket;
  final _usernameCtrl = TextEditingController();
  final _draftCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  ChatUser? _me;
  ChatUser? _peer;
  List<ChatUser> _users = [];
  List<ChatMessage> _messages = [];
  String _error = '';
  bool _peerTyping = false;
  bool _joining = false;

  List<ChatUser> get _others => _users.where((u) => u.id != _me?.id).toList();

  @override
  void dispose() {
    _socket?.dispose();
    _usernameCtrl.dispose();
    _draftCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _join() {
    final username = _usernameCtrl.text.trim();
    if (username.isEmpty) {
      setState(() => _error = 'Pick a username first');
      return;
    }
    setState(() {
      _joining = true;
      _error = '';
    });
    final socket = io.io(
      serverUrl,
      io.OptionBuilder().setTransports(['websocket', 'polling']).build(),
    );
    _socket = socket;
    socket.onConnect((_) {
      socket.emitWithAck(
        'join',
        username,
        ack: (dynamic res) {
          if (!mounted) return;
          final map = Map<String, dynamic>.from(res as Map);
          setState(() {
            _joining = false;
            if (map['ok'] == true) {
              _me = ChatUser.fromJson(
                Map<String, dynamic>.from(map['user'] as Map),
              );
              _error = '';
            } else {
              _error =
                  map['error'] as String? ??
                  'Could not join. Is the server running?';
            }
          });
        },
      );
    });
    socket.on('users', (dynamic data) {
      if (!mounted) return;
      setState(() {
        _users = (data as List)
            .map((e) => ChatUser.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      });
    });
    socket.on('message:new', (dynamic data) {
      final m = ChatMessage.fromJson(Map<String, dynamic>.from(data as Map));
      if (!mounted || _peer?.id != m.from) return;
      setState(() => _messages = [..._messages, m]);
      socket.emit('message:read', m.from);
      _scrollToBottom();
    });
    socket.on('typing', (dynamic data) {
      final map = Map<String, dynamic>.from(data as Map);
      if (!mounted || _peer?.id != map['from']) return;
      setState(() => _peerTyping = map['isTyping'] == true);
    });
    socket.on('message:read', (dynamic data) {
      final ids = (Map<String, dynamic>.from(data as Map)['ids'] as List)
          .cast<String>();
      if (!mounted) return;
      setState(() {
        _messages = _messages
            .map((m) => ids.contains(m.id) ? m.copyWith(status: 'read') : m)
            .toList();
      });
    });
    socket.onConnectError((_) {
      if (!mounted) return;
      setState(() {
        _joining = false;
        _error =
            'Cannot reach server at $serverUrl. Check SERVER_URL and that the server is running.';
      });
    });
  }

  void _openChat(ChatUser user) {
    setState(() {
      _peer = user;
      _peerTyping = false;
      _messages = [];
    });
    _socket?.emitWithAck(
      'history',
      user.id,
      ack: (dynamic res) {
        if (!mounted) return;
        final map = Map<String, dynamic>.from(res as Map);
        setState(() {
          _messages = ((map['messages'] as List?) ?? [])
              .map(
                (e) =>
                    ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)),
              )
              .toList();
        });
        _scrollToBottom();
      },
    );
    _socket?.emit('message:read', user.id);
  }

  void _send() {
    final text = _draftCtrl.text.trim();
    final peer = _peer;
    if (text.isEmpty || peer == null) return;
    _draftCtrl.clear();
    _socket?.emit('typing', {'to': peer.id, 'isTyping': false});
    _socket?.emitWithAck(
      'message:send',
      {'to': peer.id, 'text': text},
      ack: (dynamic res) {
        if (!mounted) return;
        final map = Map<String, dynamic>.from(res as Map);
        setState(() {
          if (map['ok'] == true) {
            _messages = [
              ..._messages,
              ChatMessage.fromJson(
                Map<String, dynamic>.from(map['message'] as Map),
              ),
            ];
            _error = '';
          } else {
            _error = map['error'] as String? ?? 'Message failed';
          }
        });
        _scrollToBottom();
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_me == null) return _joinScreen(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 768;
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                if (wide || _peer == null)
                  SizedBox(
                    width: wide ? 320 : constraints.maxWidth,
                    child: _peoplePanel(),
                  ),
                if (wide || _peer != null)
                  Expanded(
                    child: _peer == null ? _pickPerson() : _chatPanel(wide),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _joinScreen(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: PingloColors.card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: PingloColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Pinglo',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: PingloColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Simple real-time chat. Pick a username, see who is online, start talking.',
                      style: TextStyle(
                        color: PingloColors.muted,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _usernameCtrl,
                      autocorrect: false,
                      textInputAction: TextInputAction.go,
                      onSubmitted: (_) => _join(),
                      decoration: _inputDecoration('Username, e.g. Sutun'),
                    ),
                    if (_error.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error,
                        style: const TextStyle(color: PingloColors.error),
                      ),
                    ],
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _joining ? null : _join,
                      style: FilledButton.styleFrom(
                        backgroundColor: PingloColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _joining ? 'Joining…' : 'Join chat',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Demo build: no password, messages live in server memory only.',
                      style: TextStyle(color: PingloColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
    ),
  );

  Widget _peoplePanel() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'People online',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: PingloColors.ink,
            ),
          ),
          Text(
            'Signed in as ${_me!.username}',
            style: const TextStyle(color: PingloColors.muted),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _others.isEmpty
                ? const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: Text(
                      'No one else online yet. Open Pinglo on a second phone or emulator with a different username.',
                      style: TextStyle(color: PingloColors.muted, height: 1.4),
                    ),
                  )
                : ListView.builder(
                    itemCount: _others.length,
                    itemBuilder: (context, i) {
                      final u = _others[i];
                      return Container(
                        margin: const EdgeInsets.only(top: 10),
                        decoration: BoxDecoration(
                          color: PingloColors.card,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          onTap: () => _openChat(u),
                          leading: CircleAvatar(
                            backgroundColor: PingloColors.accent,
                            child: Text(
                              u.username[0].toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          title: Text(
                            u.username,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: PingloColors.ink,
                            ),
                          ),
                          subtitle: const Text(
                            '● online',
                            style: TextStyle(
                              color: PingloColors.online,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _pickPerson() => const Padding(
    padding: EdgeInsets.all(20),
    child: Text(
      'Pick a person to start chatting.',
      style: TextStyle(color: PingloColors.muted),
    ),
  );

  Widget _chatPanel(bool wide) {
    final peer = _peer!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!wide)
                GestureDetector(
                  onTap: () => setState(() => _peer = null),
                  child: const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text(
                      '‹ People',
                      style: TextStyle(
                        color: PingloColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              Text(
                peer.username,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: PingloColors.ink,
                ),
              ),
              Text(
                _peerTyping ? 'typing…' : 'online',
                style: const TextStyle(color: PingloColors.muted),
              ),
            ],
          ),
        ),
        Expanded(
          child: _messages.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Say hello to ${peer.username}.',
                    style: const TextStyle(color: PingloColors.muted),
                  ),
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (context, i) {
                    final m = _messages[i];
                    final mine = m.from == _me!.id;
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
                        ),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mine
                              ? PingloColors.primary
                              : PingloColors.card,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(24),
                            topRight: const Radius.circular(24),
                            bottomLeft: Radius.circular(mine ? 24 : 6),
                            bottomRight: Radius.circular(mine ? 6 : 24),
                          ),
                          border: mine
                              ? null
                              : Border.all(color: const Color(0xFFF3F4F6)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              m.text,
                              style: TextStyle(
                                color: mine ? Colors.white : PingloColors.ink,
                                fontSize: 16,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${m.timeLabel}${mine ? '  ${m.ticks}' : ''}',
                              style: TextStyle(
                                color: mine
                                    ? const Color(0xFFC7D2FE)
                                    : PingloColors.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              _error,
              style: const TextStyle(color: PingloColors.error),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _draftCtrl,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  onChanged: (t) => _socket?.emit('typing', {
                    'to': peer.id,
                    'isTyping': t.isNotEmpty,
                  }),
                  decoration: _inputDecoration('Message ${peer.username}'),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _send,
                style: FilledButton.styleFrom(
                  backgroundColor: PingloColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Send',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
