import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../pages/author_profile_page.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../app.dart';

class PublicationCard extends StatefulWidget {
  const PublicationCard(
    this.data, {
    this.currentUserId,
    this.isActive = true,
    super.key,
  });
  final Map<String, dynamic> data;
  final String? currentUserId;
  final bool isActive;

  @override
  State<PublicationCard> createState() => _PublicationCardState();
}

class _PublicationCardState extends State<PublicationCard> {
  static final Set<String> _countedViews = {};
  bool liked = false;
  late int likes;
  late int views;

  @override
  void initState() {
    super.initState();
    likes = (widget.data['likesCount'] as num?)?.toInt() ?? 0;
    views = (widget.data['vuesCount'] as num?)?.toInt() ?? 0;
    if (widget.isActive) _registerView();
  }

  @override
  void didUpdateWidget(covariant PublicationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) _registerView();
  }

  void _registerView() {
    final id = widget.data['id']?.toString();
    if (id != null && _countedViews.add(id)) {
      views += 1;
      _countView(id);
    }
  }

  String? get authorId => widget.data['auteurId']?.toString();
  String get authorName =>
      widget.data['auteurNom']?.toString() ??
      widget.data['auteurTelephone']?.toString() ??
      'Talent WARAP';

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
              ? VideoMedia(
                  url: api.resolveMediaUrl(media),
                  isActive: widget.isActive,
                )
              : Image.network(
                  api.resolveMediaUrl(media),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: Colors.black87),
                ),
        if (media == null || media.isEmpty)
          const ColoredBox(color: Colors.black87),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC000000)],
              ),
            ),
          ),
        ),
        Positioned(
          top: 42,
          left: 56,
          child: SafeArea(
            child: Row(
              children: [
                const Icon(Icons.play_circle_fill, color: orange),
                const SizedBox(width: 8),
                const Text(
                  'WARAP',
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
          top: 40,
          right: 12,
          child: SafeArea(
            child: PopupMenuButton<String>(
              tooltip: 'Options de la publication',
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (value) {
                if (value == 'report') _report();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'report',
                  child: Text('Signaler la publication'),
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
                color: liked ? red : Colors.white,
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
                label: '${widget.data['partagesCount'] ?? 0}',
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
                      backgroundColor: paleYellow,
                      backgroundImage: authorPhotoUrl == null
                          ? null
                          : NetworkImage(api.resolveMediaUrl(authorPhotoUrl!)),
                      child: authorPhotoUrl == null
                          ? const Icon(Icons.person, color: orange)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            authorName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if ((widget.data['auteurTitre']?.toString() ?? '')
                              .isNotEmpty)
                            Text(
                              widget.data['auteurTitre'].toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70),
                            ),
                        ],
                      ),
                    ),
                    if (widget.data['auteurDisponible'] == true) ...[
                      const SizedBox(width: 8),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          color: green,
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Text(
                            'Disponible',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$views vues'
                '${(widget.data['auteurVille']?.toString() ?? '').isEmpty ? '' : ' · ${widget.data['auteurVille']}'}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 6),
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

  Future<void> _countView(String id) async {
    try {
      await api.post('/api/publications/$id/vue', {});
    } catch (_) {}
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
      '$authorName partage une réalisation sur WARAP',
      if (description.isNotEmpty) description,
      if (media != null && media.isNotEmpty) api.resolveMediaUrl(media),
    ].join('\n');
    await Share.share(text);
    final id = widget.data['id'];
    if (id == null) return;
    try {
      await api.post('/api/publications/$id/partage', {});
    } catch (_) {}
  }

  Future<void> _report() async {
    final userId = widget.currentUserId;
    final publicationId = widget.data['id']?.toString();
    if (userId == null || publicationId == null) {
      _message('Connectez-vous pour signaler cette publication.');
      return;
    }
    final reason = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text(
                'Pourquoi signalez-vous cette publication ?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            for (final option in [
              'Contenu inapproprié',
              'Arnaque ou fraude',
              'Harcèlement',
              'Autre motif',
            ])
              ListTile(
                title: Text(option),
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    );
    if (reason == null || !mounted) return;
    try {
      await api.post('/api/signalements?auteurId=$userId', {
        'typeCible': 'PUBLICATION',
        'cibleId': publicationId,
        'motif': reason,
      });
      if (mounted) {
        _message('Votre signalement a été transmis à la modération.');
      }
    } catch (error) {
      if (mounted) _message(error.toString());
    }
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
  const VideoMedia({required this.url, this.isActive = true, super.key});
  final String url;
  final bool isActive;
  @override
  State<VideoMedia> createState() => _VideoMediaState();
}

class _VideoMediaState extends State<VideoMedia> with RouteAware {
  late final VideoPlayerController controller =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));
  Object? playbackError;
  bool isPlaying = false;
  bool userPaused = false;
  bool wasPlayingBeforeRoute = false;

  @override
  void initState() {
    super.initState();
    controller.addListener(_handleControllerChanged);
    _initialize();
  }

  @override
  void didUpdateWidget(covariant VideoMedia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) _syncPlayback();
  }

  Future<void> _initialize() async {
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await _syncPlayback();
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) setState(() => playbackError = error);
    }
  }

  Future<void> _syncPlayback() async {
    if (!controller.value.isInitialized) return;
    try {
      if (widget.isActive && !userPaused) {
        await controller.play();
      } else {
        await controller.pause();
      }
      if (mounted && playbackError != null) {
        setState(() => playbackError = null);
      }
    } catch (error) {
      if (mounted) setState(() => playbackError = error);
    }
  }

  void _handleControllerChanged() {
    final currentPlaying = controller.value.isPlaying;
    if (mounted && currentPlaying != isPlaying) {
      setState(() => isPlaying = currentPlaying);
    }
  }

  Future<void> _togglePlayback() async {
    if (!controller.value.isInitialized) return;
    userPaused = controller.value.isPlaying;
    try {
      if (userPaused) {
        await controller.pause();
      } else {
        await controller.play();
      }
    } catch (error) {
      if (mounted) setState(() => playbackError = error);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) kwataRouteObserver.subscribe(this, route);
  }

  @override
  void didPushNext() {
    wasPlayingBeforeRoute = controller.value.isPlaying;
    _pause();
  }

  @override
  void didPopNext() {
    if (mounted && wasPlayingBeforeRoute) {
      userPaused = false;
      _syncPlayback();
    }
  }

  void _pause() {
    if (controller.value.isInitialized) controller.pause();
  }

  @override
  void dispose() {
    kwataRouteObserver.unsubscribe(this);
    controller.removeListener(_handleControllerChanged);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => playbackError != null
      ? const Center(
          child: Icon(
            Icons.play_disabled_outlined,
            color: Colors.white70,
            size: 48,
          ),
        )
      : controller.value.isInitialized
      ? Stack(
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
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _togglePlayback,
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
                            subtitle: Text(item['contenu']?.toString() ?? ''),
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
