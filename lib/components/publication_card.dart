import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../pages/author_profile_page.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../app.dart';

class PublicationCard extends StatefulWidget {
  const PublicationCard(this.data, {this.currentUserId, super.key});
  final Map<String, dynamic> data;
  final String? currentUserId;

  @override
  State<PublicationCard> createState() => _PublicationCardState();
}

class _PublicationCardState extends State<PublicationCard> {
  bool liked = false;
  late int likes;

  @override
  void initState() {
    super.initState();
    likes = (widget.data['likesCount'] as num?)?.toInt() ?? 0;
  }

  String? get authorId => widget.data['auteurId']?.toString();
  String get authorName =>
      widget.data['auteurNom']?.toString() ??
      widget.data['auteurTelephone']?.toString() ??
      'Talent KwataJob';

  String? get authorPhotoUrl {
    final candidates = [
      widget.data['auteurPhotoUrl'],
      widget.data['photoUrl'],
      widget.data['profilPhotoUrl'],
      widget.data['logoUrl'],
      widget.data['auteurLogoUrl'],
    ];

    for (final candidate in candidates) {
      final value = candidate?.toString();
      if (value != null && value.isNotEmpty && value != 'null') {
        return value;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final media = widget.data['mediaUrl']?.toString();
    final isVideo = widget.data['type']?.toString() == 'VIDEO';
    return Stack(
      fit: StackFit.expand,
      children: [
        if (media != null && media.isNotEmpty)
          isVideo
              ? VideoMedia(url: api.resolveMediaUrl(media))
              : Image.network(
                  api.resolveMediaUrl(media),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: Colors.black87),
                ),
        if (media == null || media.isEmpty)
          const ColoredBox(color: Colors.black87),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xCC000000)],
            ),
          ),
        ),
        Positioned(
          top: 42,
          left: 16,
          child: SafeArea(
            child: Row(
              children: [
                const Icon(Icons.play_circle_fill, color: orange),
                const SizedBox(width: 8),
                const Text(
                  'KwataJob',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 105,
          child: Column(
            children: [
              _Action(
                icon: liked ? Icons.favorite : Icons.favorite_border,
                label: '$likes',
                color: liked ? Colors.red : Colors.white,
                onTap: _like,
              ),
              _Action(
                icon: Icons.comment_outlined,
                label: '${widget.data['commentairesCount'] ?? 0}',
                onTap: _comments,
              ),
              _Action(
                icon: Icons.person_add_alt_1,
                label: 'Profil',
                onTap: _profile,
              ),
              _Action(
                icon: Icons.chat_bubble_outline,
                label: 'Contacter',
                onTap: _contact,
              ),
              _Action(
                icon: Icons.share_outlined,
                label: 'Partager',
                onTap: _share,
              ),
            ],
          ),
        ),
        Positioned(
          left: 16,
          right: 78,
          bottom: 28,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: _profile,
                child: Row(
                  children: [
                    if (widget.data['auteurEntreprise'] == true)
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Icon(Icons.star, color: orange, size: 18),
                      ),
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFFFFE3CB),
                      backgroundImage: authorPhotoUrl == null
                          ? null
                          : NetworkImage(api.resolveMediaUrl(authorPhotoUrl!)),
                      child: authorPhotoUrl == null
                          ? const Icon(Icons.person, color: orange)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      authorName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.data['description']?.toString() ?? '',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _like() async {
    final id = widget.data['id'];
    final userId = widget.currentUserId;
    if (id == null || userId == null) {
      _message('Connectez-vous pour aimer cette réalisation.');
      return;
    }
    try {
      final result =
          await api.post('/api/publications/$id/like?userId=$userId', {})
              as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          liked = result['liked'] == true;
          likes = (result['likesCount'] as num?)?.toInt() ?? likes;
        });
      }
    } catch (error) {
      if (mounted) _message(error.toString());
    }
  }

  void _profile() {
    if (authorId == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AuthorProfilePage(userId: authorId!, name: authorName),
      ),
    );
  }

  void _contact() {
    final destination = authorId;
    final sender = widget.currentUserId;
    if (destination == null || sender == null) {
      _message('Connectez-vous pour contacter ce talent.');
      return;
    }

    showDialog(
      context: context,
      builder: (_) =>
          _ContactDialog(senderId: sender, destinationId: destination),
    );
  }

  Future<void> _share() async {
    final description = widget.data['description']?.toString() ?? '';
    final media = widget.data['mediaUrl']?.toString();
    final text = [
      '$authorName partage une réalisation sur KwataJob',
      if (description.isNotEmpty) description,
      if (media != null && media.isNotEmpty) api.resolveMediaUrl(media),
    ].join('\n');
    await Share.share(text);
  }

  void _comments() {
    final publicationId = widget.data['id']?.toString();
    if (publicationId == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => CommentsSheet(
        publicationId: publicationId,
        userId: widget.currentUserId,
      ),
    );
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

class VideoMedia extends StatefulWidget {
  const VideoMedia({required this.url, super.key});
  final String url;
  @override
  State<VideoMedia> createState() => _VideoMediaState();
}

class _VideoMediaState extends State<VideoMedia> with RouteAware {
  late final VideoPlayerController controller =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));

  @override
  void initState() {
    super.initState();
    controller.initialize().then((_) {
      if (mounted) setState(() {});
      controller.setLooping(true);
      controller.play();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) kwataRouteObserver.subscribe(this, route);
  }

  @override
  void didPushNext() {
    controller.pause();
  }

  @override
  void didPopNext() {
    if (mounted && controller.value.isInitialized) controller.play();
  }

  @override
  void dispose() {
    kwataRouteObserver.unsubscribe(this);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => controller.value.isInitialized
      ? GestureDetector(
          onTap: () => setState(
            () => controller.value.isPlaying
                ? controller.pause()
                : controller.play(),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: controller.value.size.width,
                  height: controller.value.size.height,
                  child: VideoPlayer(controller),
                ),
              ),
              IgnorePointer(
                child: AnimatedOpacity(
                  opacity: controller.value.isPlaying ? 0 : 1,
                  duration: const Duration(milliseconds: 180),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 42,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        )
      : const Center(child: CircularProgressIndicator(color: Colors.white));
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: 31),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    ),
  );
}

class CommentsSheet extends StatefulWidget {
  const CommentsSheet({
    required this.publicationId,
    required this.userId,
    super.key,
  });
  final String publicationId;
  final String? userId;
  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final input = TextEditingController();
  late Future<dynamic> comments = api.get(
    '/api/commentaires/publication/${widget.publicationId}',
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .65,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Commentaires',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              child: FutureBuilder<dynamic>(
                future: comments,
                builder: (_, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting)
                    return const Center(child: CircularProgressIndicator());
                  final data = (snapshot.data as List?) ?? [];
                  if (data.isEmpty)
                    return const Center(
                      child: Text('Soyez le premier à commenter.'),
                    );
                  return ListView(
                    children: data
                        .map(
                          (item) => ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.person),
                            ),
                            title: Text(
                              item['auteurNom']?.toString() ??
                                  item['auteurTelephone']?.toString() ??
                                  'Utilisateur',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              item['contenu']?.toString() ?? '',
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      decoration: const InputDecoration(
                        hintText: 'Écrire un commentaire...',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _send,
                    icon: const Icon(Icons.send, color: orange),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _send() async {
    if (widget.userId == null || input.text.trim().isEmpty) return;
    await api.post(
      '/api/commentaires?publicationId=${widget.publicationId}&auteurId=${widget.userId}',
      {'contenu': input.text.trim()},
    );
    input.clear();
    setState(
      () => comments = api.get(
        '/api/commentaires/publication/${widget.publicationId}',
      ),
    );
  }
}

class _ContactDialog extends StatefulWidget {
  const _ContactDialog({required this.senderId, required this.destinationId});
  final String senderId;
  final String destinationId;
  @override
  State<_ContactDialog> createState() => _ContactDialogState();
}

class _ContactDialogState extends State<_ContactDialog> {
  final message = TextEditingController();
  bool loading = false;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Contacter ce talent'),
    content: TextField(
      controller: message,
      maxLines: 3,
      decoration: const InputDecoration(hintText: 'Votre message'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: loading ? null : _send,
        child: loading
            ? const CircularProgressIndicator()
            : const Text('Envoyer'),
      ),
    ],
  );

  Future<void> _send() async {
    if (message.text.trim().isEmpty) return;
    setState(() => loading = true);
    try {
      await api.post(
        '/api/conversations?expediteurId=${widget.senderId}&destinataireId=${widget.destinationId}',
        {'contenu': message.text.trim()},
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
}
