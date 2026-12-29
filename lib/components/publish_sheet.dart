import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../pages/media_editor_page.dart';
import '../pages/subscription_page.dart';
import '../services/api.dart';
import 'common.dart';

class PublishSheet extends StatefulWidget {
  const PublishSheet({required this.userId, super.key});
  final String userId;

  @override
  State<PublishSheet> createState() => _PublishSheetState();
}

class _PublishSheetState extends State<PublishSheet> {
  final description = TextEditingController();
  final picker = ImagePicker();
  XFile? selectedMedia;
  bool loading = false;
  String type = 'PHOTO';
  bool? _companyPublisher;

  @override
  void dispose() {
    description.dispose();
    super.dispose();
  }

  Future<void> pickMedia(ImageSource source) async {
    if (type == 'VIDEO' && _companyPublisher == null) {
      try {
        final profile = await api.getProfile(widget.userId, cache: true);
        _companyPublisher = profile['type'] == 'ENTREPRISE';
      } catch (error) {
        if (mounted) {
          message(
            context,
            'Impossible de vérifier le type de votre profil : '
            '${error.toString().replaceFirst('Exception: ', '')}',
          );
        }
        return;
      }
    }
    final picked = type == 'PHOTO'
        ? await picker.pickImage(source: source, imageQuality: 85)
        : await picker.pickVideo(
            source: source,
            maxDuration: Duration(minutes: _companyPublisher == true ? 2 : 1),
          );
    if (picked != null && mounted) {
      setState(() {
        selectedMedia = picked;
      });
    }
  }

  Future<void> _openEditor() async {
    final source = selectedMedia;
    if (source == null) return;
    if (kIsWeb) {
      message(
        context,
        'La préparation avancée est disponible dans l’application mobile. Vous pouvez publier directement le fichier original.',
      );
      return;
    }
    final result = await Navigator.of(context).push<MediaEditResult>(
      MaterialPageRoute(
        builder: (_) =>
            MediaEditorPage(
              source: source,
              isPhoto: type == 'PHOTO',
              maxDuration: Duration(
                minutes: _companyPublisher == true ? 2 : 1,
              ),
            ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        selectedMedia = result.media;
        type = result.type;
      });
    }
  }

  Future<void> _publish() async {
    final media = selectedMedia;
    if (media == null) {
      message(context, 'Choisissez et préparez d’abord un média.');
      return;
    }
    setState(() => loading = true);
    try {
      if (type == 'VIDEO') {
        final quota =
            await api.get('/api/publications/quota?userId=${widget.userId}')
                as Map<String, dynamic>;
        if (quota['allowed'] != true) {
          if (mounted) {
            setState(() => loading = false);
            await _showQuotaDialog();
          }
          return;
        }
      }
      final uploadResult = await api.uploadMedia(
        media,
        type,
        userId: widget.userId,
      );
      await api.post('/api/publications?auteurId=${widget.userId}', {
        'type': type,
        'mediaUrl': uploadResult.url,
        'description': description.text.trim(),
      });
      if (uploadResult.videoTrimmed && mounted) {
        message(
          context,
          'La vidéo dépassait la durée autorisée : elle a été découpée à '
          '${_companyPublisher == true ? '2 minutes' : '1 minute'}.',
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        message(context, error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      left: 20,
      right: 20,
      top: 22,
      bottom: MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nouvelle réalisation',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: type,
          items: const [
            DropdownMenuItem(value: 'PHOTO', child: Text('Photo')),
            DropdownMenuItem(value: 'VIDEO', child: Text('Vidéo')),
          ],
          onChanged: loading
              ? null
              : (value) {
                  if (value == null) return;
                  setState(() {
                    type = value;
                    selectedMedia = null;
                  });
                },
          decoration: const InputDecoration(labelText: 'Type'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: loading
                    ? null
                    : () => pickMedia(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galerie'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: loading ? null : () => pickMedia(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Caméra'),
              ),
            ),
          ],
        ),
        if (selectedMedia != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              selectedMedia!.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: loading ? null : _openEditor,
              icon: const Icon(Icons.tune),
              label: const Text('Préparer et modifier (facultatif)'),
            ),
          ),
        ],
        if (type == 'VIDEO')
          Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Les vidéos sont limitées à '
              '${_companyPublisher == true ? '2 minutes' : '1 minute'}. '
              'Vous pouvez les découper et régler le son avant publication.',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        const SizedBox(height: 10),
        TextField(
          controller: description,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: loading || selectedMedia == null ? null : _publish,
            child: loading
                ? const CircularProgressIndicator()
                : const Text('Publier'),
          ),
        ),
      ],
    ),
  );

  Future<void> _showQuotaDialog() async {
    final subscribe = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quota vidéo atteint'),
        content: const Text(
          'Vous avez atteint les 5 vidéos gratuites. '
          'Souhaitez-vous choisir un abonnement pour continuer à publier ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Plus tard'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('S’abonner'),
          ),
        ],
      ),
    );
    if (subscribe == true && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SubscriptionPage(userId: widget.userId),
        ),
      );
    }
  }
}
