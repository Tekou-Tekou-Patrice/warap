import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../services/analytics.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({
    required this.userId,
    required this.otherUserId,
    required this.productId,
    required this.title,
    super.key,
  });

  final String userId;
  final String otherUserId;
  final String productId;
  final String title;

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final message = TextEditingController();
  final picker = ImagePicker();
  late Future<dynamic> conversations;
  bool sending = false;
  WebSocketChannel? channel;
  bool socketReady = false;

  @override
  void initState() {
    super.initState();
    conversations = _load();
    _connectSocket();
  }

  Future<void> _connectSocket() async {
    try {
      final uri = api.webSocketUri(
        '/ws/chat?productId=${Uri.encodeQueryComponent(widget.productId)}'
        '&userId=${Uri.encodeQueryComponent(widget.userId)}',
      );
      final socket = WebSocketChannel.connect(uri);
      await socket.ready;
      channel = socket;
      if (mounted) setState(() => socketReady = true);
      socket.stream.listen(
        _receive,
        onError: (_) {
          if (mounted) {
            setState(() => socketReady = false);
            _showError(
              'Connexion temps réel indisponible. Le chat utilise le mode classique.',
            );
          }
        },
        onDone: () {
          if (mounted) setState(() => socketReady = false);
        },
      );
    } catch (_) {
      if (mounted) setState(() => socketReady = false);
    }
  }

  void _receive(dynamic raw) {
    try {
      final data = jsonDecode(raw.toString());
      if (data is! Map<String, dynamic>) return;
      if (data['error'] != null) {
        _showError(data['error'].toString());
        return;
      }
      if (data['content'] == null) return;
      if (data['productId']?.toString() != widget.productId) return;
      if (!mounted) return;
      setState(() {
        conversations = conversations.then(
          (items) => [...(items as List), data],
        );
      });
    } catch (_) {
      _showError('Réponse WebSocket invalide.');
    }
  }

  void _showError(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<dynamic> _load() async {
    final result = await api.get(
      '/api/conversations/utilisateur/${widget.userId}',
    );
    if (result is! List) return <dynamic>[];

    return result.where((item) {
      if (item is! Map<String, dynamic>) return false;
      final productId = item['produitId']?.toString();
      final senderId = _nestedId(item['expediteur']);
      final recipientId = _nestedId(item['destinataire']);
      final sameProduct = productId == widget.productId;
      final sameUsers =
          (senderId == widget.userId && recipientId == widget.otherUserId) ||
          (senderId == widget.otherUserId && recipientId == widget.userId);
      return sameProduct && sameUsers;
    }).toList();
  }

  String? _nestedId(dynamic value) {
    if (value is Map<String, dynamic>) return value['id']?.toString();
    return null;
  }

  @override
  void dispose() {
    channel?.sink.close();
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: true,
    appBar: AppBar(
      title: Text(widget.title),
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          onPressed: _refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          color: orange.withValues(alpha: .10),
          child: const Text(
            'Accordez-vous ici sur la livraison ou le retrait avant de payer.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: FutureBuilder<dynamic>(
            future: conversations,
            builder: (_, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Impossible de charger la discussion : ${snapshot.error}',
                  ),
                );
              }
              final items = (snapshot.data as List?) ?? [];
              if (items.isEmpty) {
                return const Center(
                  child: Text('Aucun message. Commencez la discussion.'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                itemBuilder: (_, index) {
                  final item = items[index] as Map<String, dynamic>;
                  final senderId =
                      item['senderId']?.toString() ??
                      _nestedId(item['expediteur']);
                  final mine = senderId == widget.userId;
                  return Align(
                    alignment: mine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 320),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: mine
                            ? green.withValues(alpha: .15)
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _messageContent(item),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SizedBox(
          height: 48,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _quickMessage('Je préfère une livraison.'),
                _quickMessage('Je préfère récupérer le produit.'),
                _quickMessage('Où peut-on se retrouver ?'),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Importer une image',
                  onPressed: sending ? null : _pickImage,
                  icon: const Icon(Icons.image_outlined, color: orange),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: message,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(
                      hintText: 'Écrire un message...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: sending ? null : _send,
                  icon: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _quickMessage(String text) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ActionChip(
      label: Text(text),
      onPressed: sending
          ? null
          : () {
              message.text = text;
              _send();
            },
    ),
  );

  Future<void> _refresh() async {
    final loaded = _load();
    if (mounted) {
      setState(() {
        conversations = loaded;
      });
    }
  }

  Future<void> _send() async {
    final content = message.text.trim();
    if (content.isEmpty) return;
    setState(() => sending = true);
    try {
      if (socketReady && channel != null) {
        channel!.sink.add(
          jsonEncode({
            'senderId': widget.userId,
            'recipientId': widget.otherUserId,
            'productId': widget.productId,
            'content': content,
          }),
        );
        analytics.track(widget.userId, 'message_sent');
        message.clear();
      } else {
        await api.post(
          '/api/conversations?expediteurId=${widget.userId}&destinataireId=${widget.otherUserId}',
          {'contenu': content, 'produitId': widget.productId},
        );
        analytics.track(widget.userId, 'message_sent');
        if (mounted) {
          final loaded = _load();
          setState(() {
            conversations = loaded;
          });
        }
        message.clear();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Widget _messageContent(Map<String, dynamic> item) {
    final content =
        item['content']?.toString() ?? item['contenu']?.toString() ?? '';
    final sentAt = item['createdAt']?.toString() ?? item['creeLe']?.toString();
    final isImage = content.startsWith('[[image]]');
    final value = isImage ? content.substring('[[image]]'.length) : content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isImage)
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              api.resolveMediaUrl(value),
              width: 220,
              height: 220,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Text('Image indisponible'),
            ),
          )
        else
          Text(value),
        if (sentAt != null && sentAt.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            _formatDate(sentAt),
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ],
      ],
    );
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return value;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} à $hour:$minute';
  }

  Future<void> _pickImage() async {
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => sending = true);
    try {
      final url = (await api.uploadMedia(picked, 'PHOTO')).url;
      await _sendContent('[[image]]$url');
    } catch (error) {
      _showError('Impossible d’envoyer l’image : $error');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _sendContent(String content) async {
    if (socketReady && channel != null) {
      channel!.sink.add(
        jsonEncode({
          'senderId': widget.userId,
          'recipientId': widget.otherUserId,
          'productId': widget.productId,
          'content': content,
        }),
      );
      return;
    }

    await api.post(
      '/api/conversations?expediteurId=${widget.userId}&destinataireId=${widget.otherUserId}',
      {'contenu': content, 'produitId': widget.productId},
    );
    if (mounted) {
      final loaded = _load();
      setState(() {
        conversations = loaded;
      });
    }
  }
}
