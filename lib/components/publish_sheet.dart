import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'common.dart';
import '../services/api.dart';
import '../pages/subscription_page.dart';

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
  String type = 'PHOTO';
  bool loading = false;

  Future<void> pickMedia() async {
    final picked = type == 'PHOTO'
        ? await picker.pickImage(source: ImageSource.gallery, imageQuality: 85)
        : await picker.pickVideo(
            source: ImageSource.gallery,
            maxDuration: const Duration(minutes: 2),
          );
    if (picked != null) setState(() => selectedMedia = picked);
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
          value: type,
          items: const [
            DropdownMenuItem(value: 'PHOTO', child: Text('Photo')),
            DropdownMenuItem(value: 'VIDEO', child: Text('Vidéo')),
          ],
          onChanged: (v) => setState(() {
            type = v!;
            selectedMedia = null;
          }),
          decoration: const InputDecoration(labelText: 'Type'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: loading ? null : pickMedia,
          icon: Icon(
            type == 'PHOTO'
                ? Icons.photo_library_outlined
                : Icons.video_library_outlined,
          ),
          label: Text(
            selectedMedia == null
                ? 'Choisir une ${type == 'PHOTO' ? 'image' : 'vidéo'}'
                : 'Changer le média',
          ),
        ),
        if (selectedMedia != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              selectedMedia!.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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
            onPressed: loading
                ? null
                : () async {
                    if (selectedMedia == null) {
                      message(
                        context,
                        'Choisissez d’abord une image ou une vidéo.',
                      );
                      return;
                    }
                    setState(() => loading = true);
                    try {
                      if (type == 'VIDEO') {
                        final quota =
                            await api.get(
                                  '/api/publications/quota?userId=${widget.userId}',
                                )
                                as Map<String, dynamic>;
                        if (quota['allowed'] != true) {
                          if (mounted) {
                            setState(() => loading = false);
                            await _showQuotaDialog();
                          }
                          return;
                        }
                      }
                      final mediaUrl = await api.uploadMedia(
                        selectedMedia!,
                        type,
                      );
                      await api
                          .post('/api/publications?auteurId=${widget.userId}', {
                            'type': type,
                            'mediaUrl': mediaUrl,
                            'description': description.text.trim(),
                          });
                      if (mounted) Navigator.pop(context, true);
                    } catch (e) {
                      if (mounted)
                        message(
                          context,
                          e.toString().replaceFirst('Exception: ', ''),
                        );
                    } finally {
                      if (mounted) setState(() => loading = false);
                    }
                  },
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
