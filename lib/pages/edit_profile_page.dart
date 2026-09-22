import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import '../services/api.dart';
import '../theme/app_theme.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({required this.userId, super.key});
  final String userId;
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  Map<String, dynamic>? profile;
  final name = TextEditingController();
  final bio = TextEditingController();
  final city = TextEditingController();
  final district = TextEditingController();
  final sector = TextEditingController();
  XFile? selectedPhoto;
  String? photoUrl;
  String profileType = 'PARTICULIER';
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await api.getProfile(widget.userId);
      profile = data;
      name.text = data['nom']?.toString() ?? '';
      bio.text = data['bio']?.toString() ?? '';
      city.text = data['ville']?.toString() ?? '';
      district.text = data['quartier']?.toString() ?? '';
      sector.text = data['secteur']?.toString() ?? '';
      profileType = data['type']?.toString() ?? 'PARTICULIER';
      photoUrl = data['photoUrl']?.toString();
    } catch (_) {
      profile = null;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('Modifier mon profil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: GestureDetector(
              onTap: pickPhoto,
              child: CircleAvatar(
                radius: 48,
                backgroundColor: const Color(0xFFFFE3CB),
                backgroundImage: selectedPhoto != null
                    ? FileImage(File(selectedPhoto!.path))
                    : photoUrl != null &&
                          photoUrl!.isNotEmpty &&
                          photoUrl != 'null'
                    ? NetworkImage(api.resolveMediaUrl(photoUrl!))
                    : null,
                child:
                    selectedPhoto == null &&
                        (photoUrl == null ||
                            photoUrl!.isEmpty ||
                            photoUrl == 'null')
                    ? const Icon(Icons.add_a_photo, size: 34, color: orange)
                    : null,
              ),
            ),
          ),
          Center(
            child: TextButton.icon(
              onPressed: pickPhoto,
              icon: const Icon(Icons.image_outlined),
              label: const Text('Ajouter ou changer la photo'),
            ),
          ),
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Nom affiché'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: city,
            decoration: const InputDecoration(labelText: 'Ville'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: district,
            decoration: const InputDecoration(labelText: 'Quartier'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: profileType,
            decoration: const InputDecoration(labelText: 'Type de profil'),
            items: const [
              DropdownMenuItem(
                value: 'PARTICULIER',
                child: Text('Particulier'),
              ),
              DropdownMenuItem(value: 'ENTREPRISE', child: Text('Entreprise')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => profileType = value);
            },
          ),
          if (profileType == 'ENTREPRISE') ...[
            const SizedBox(height: 12),
            TextField(
              controller: sector,
              decoration: const InputDecoration(
                labelText: 'Secteur d’activité',
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: bio,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Bio et compétences'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: saving ? null : save,
            style: FilledButton.styleFrom(
              backgroundColor: green,
              minimumSize: const Size.fromHeight(52),
            ),
            child: saving
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Enregistrer les modifications'),
          ),
        ],
      ),
    );
  }

  Future<void> save() async {
    if (profile?['id'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil introuvable. Créez d’abord votre profil.'),
        ),
      );
      return;
    }
    setState(() => saving = true);
    try {
      if (selectedPhoto != null) {
        photoUrl = await api.uploadMedia(selectedPhoto!, 'PHOTO');
      }
      await api.put('/api/profils/${profile!['id']}', {
        'nom': name.text.trim(),
        'ville': city.text.trim(),
        'quartier': district.text.trim(),
        'bio': bio.text.trim(),
        'type': profileType,
        'secteur': sector.text.trim(),
        'photoUrl': photoUrl,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) setState(() => selectedPhoto = picked);
  }
}
