import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';

import '../services/api.dart';
import '../theme/app_theme.dart';

class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({
    required this.userId,
    required this.onDone,
    super.key,
  });
  final String userId;
  final VoidCallback onDone;
  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final name = TextEditingController();
  final bio = TextEditingController();
  final city = TextEditingController();
  final neighborhood = TextEditingController();
  final sector = TextEditingController();
  XFile? photo;
  String profileType = 'PARTICULIER';
  bool loading = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Créer mon profil')),
    body: ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const Icon(Icons.person_pin_circle_outlined, size: 64, color: green),
        GestureDetector(
          onTap: pickPhoto,
          child: CircleAvatar(
            radius: 48,
            backgroundColor: const Color(0xFFFFE3CB),
            backgroundImage: photo == null
                ? null
                : FileImage(File(photo!.path)),
            child: photo == null
                ? const Icon(Icons.add_a_photo, size: 34, color: green)
                : null,
          ),
        ),
        TextButton.icon(
          onPressed: pickPhoto,
          icon: const Icon(Icons.image_outlined),
          label: const Text('Ajouter une photo de profil'),
        ),
        const SizedBox(height: 12),
        const Text(
          'Présentez-vous',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Votre profil aide les clients à vous trouver et à vous faire confiance.',
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 26),
        TextField(
          controller: name,
          decoration: const InputDecoration(
            labelText: 'Nom affiché',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: profileType,
          decoration: const InputDecoration(
            labelText: 'Type de profil',
            prefixIcon: Icon(Icons.category_outlined),
          ),
          items: const [
            DropdownMenuItem(value: 'PARTICULIER', child: Text('Particulier')),
            DropdownMenuItem(value: 'ENTREPRISE', child: Text('Entreprise')),
          ],
          onChanged: (value) {
            if (value != null) setState(() => profileType = value);
          },
        ),
        if (profileType == 'ENTREPRISE') ...[
          const SizedBox(height: 14),
          TextField(
            controller: sector,
            decoration: const InputDecoration(
              labelText: 'Secteur d’activité',
              prefixIcon: Icon(Icons.business_center_outlined),
            ),
          ),
        ],
        const SizedBox(height: 14),
        TextField(
          controller: city,
          decoration: const InputDecoration(
            labelText: 'Ville',
            prefixIcon: Icon(Icons.location_city_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: neighborhood,
          decoration: const InputDecoration(
            labelText: 'Quartier (facultatif)',
            prefixIcon: Icon(Icons.map_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: bio,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Bio et compétences',
            alignLabelWithHint: true,
            prefixIcon: Icon(Icons.edit_note),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: loading ? null : save,
          style: FilledButton.styleFrom(
            backgroundColor: green,
            minimumSize: const Size.fromHeight(54),
          ),
          child: loading
              ? const CircularProgressIndicator(color: Colors.white)
              : const Text('Continuer vers KwataJob'),
        ),
      ],
    ),
  );

  Future<void> save() async {
    if (name.text.trim().isEmpty || city.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom et la ville sont obligatoires.')),
      );
      return;
    }
    setState(() => loading = true);
    try {
      String? photoUrl;
      if (photo != null) {
        photoUrl = await api.uploadMedia(photo!, 'PHOTO');
      }
      await api.post('/api/profils?userId=${widget.userId}', {
        'nom': name.text.trim(),
        'ville': city.text.trim(),
        'quartier': neighborhood.text.trim(),
        'bio': bio.text.trim(),
        'type': profileType,
        'secteur': sector.text.trim(),
        'photoUrl': photoUrl,
      });
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('profile_complete_${widget.userId}', true);
      widget.onDone();
    } catch (exception) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(exception.toString())));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) setState(() => photo = picked);
  }
}
