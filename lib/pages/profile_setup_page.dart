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
  final title = TextEditingController();
  final skills = TextEditingController();
  final experience = TextEditingController();
  final education = TextEditingController();
  final companySlogan = TextEditingController();
  final companyWebsite = TextEditingController();
  final companyFoundedYear = TextEditingController();
  final companySpecialties = TextEditingController();
  XFile? photo;
  String profileType = 'PARTICULIER';
  bool available = false;
  bool openForMissions = true;
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    bio.dispose();
    city.dispose();
    neighborhood.dispose();
    sector.dispose();
    title.dispose();
    skills.dispose();
    experience.dispose();
    education.dispose();
    companySlogan.dispose();
    companyWebsite.dispose();
    companyFoundedYear.dispose();
    companySpecialties.dispose();
    super.dispose();
  }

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
            backgroundColor: paleYellow,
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
          const SizedBox(height: 14),
          TextField(
            controller: companySlogan,
            decoration: const InputDecoration(labelText: 'Slogan'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: companyFoundedYear,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Année de création'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: companyWebsite,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: 'Site web'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: companySpecialties,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Spécialités',
              hintText: 'Séparez les spécialités par des virgules',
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
            labelText: 'Présentation',
            alignLabelWithHint: true,
            prefixIcon: Icon(Icons.edit_note),
          ),
        ),
        const SizedBox(height: 14),
        if (profileType != 'ENTREPRISE') ...[
          TextField(
            controller: title,
            decoration: const InputDecoration(
              labelText: 'Titre professionnel',
              hintText: 'Ex. : Électricien bâtiment',
            ),
          ),
        ],
        const SizedBox(height: 14),
        TextField(
          controller: skills,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Compétences',
            hintText: 'Séparez les compétences par des virgules',
          ),
        ),
        const SizedBox(height: 14),
        if (profileType != 'ENTREPRISE') ...[
          TextField(
            controller: experience,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Expérience'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: education,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Formation'),
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Disponible pour de nouvelles missions'),
          value: available,
          onChanged: (value) => setState(() => available = value),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Ouvert aux missions'),
          value: openForMissions,
          onChanged: (value) => setState(() => openForMissions = value),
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
              : const Text('Continuer vers WARAP'),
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
        photoUrl = (await api.uploadMedia(photo!, 'PHOTO')).url;
      }
      await api.post('/api/profils?userId=${widget.userId}', {
        'nom': name.text.trim(),
        'ville': city.text.trim(),
        'quartier': neighborhood.text.trim(),
        'bio': bio.text.trim(),
        'type': profileType,
        'secteur': sector.text.trim(),
        'photoUrl': photoUrl,
        'competences': skills.text.trim(),
        'disponible': available,
        'ouvertAuxMissions': openForMissions,
        if (profileType != 'ENTREPRISE') ...{
          'titre': title.text.trim(),
          'experience': experience.text.trim(),
          'formation': education.text.trim(),
        },
      });
      if (profileType == 'ENTREPRISE') {
        await api.put('/api/entreprises/utilisateur/${widget.userId}', {
          'nom': name.text.trim(),
          'description': bio.text.trim(),
          'ville': city.text.trim(),
          'secteur': sector.text.trim(),
          'logoUrl': photoUrl,
          'slogan': companySlogan.text.trim(),
          'siteWeb': companyWebsite.text.trim(),
          'anneeCreation': int.tryParse(companyFoundedYear.text.trim()),
          'specialites': companySpecialties.text.trim(),
        });
      }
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
