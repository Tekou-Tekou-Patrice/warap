import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api.dart';
import '../services/need_categories.dart';
import '../theme/app_theme.dart';

class PublishNeedSheet extends StatefulWidget {
  const PublishNeedSheet({required this.userId, super.key});
  final String userId;
  @override
  State<PublishNeedSheet> createState() => _PublishNeedSheetState();
}

class _PublishNeedSheetState extends State<PublishNeedSheet> {
  final title = TextEditingController();
  final job = TextEditingController();
  final city = TextEditingController();
  final district = TextEditingController();
  final budget = TextEditingController();
  final description = TextEditingController();
  String urgency = 'MOYENNE';
  bool today = false;
  bool loading = false;
  String? selectedCategory;
  late Future<List<String>> categories = loadNeedCategories();
  late Future<dynamic> profile = api.getProfile(widget.userId);

  @override
  Widget build(BuildContext context) => _SheetFrame(
    title: 'Publier une mission',
    children: [
      FutureBuilder<dynamic>(
        future: profile,
        builder: (_, snapshot) {
          final data = snapshot.data as Map<String, dynamic>?;
          final photoUrl = data?['photoUrl']?.toString();
          return Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: paleYellow,
                backgroundImage:
                    photoUrl == null || photoUrl.isEmpty || photoUrl == 'null'
                    ? null
                    : NetworkImage(api.resolveMediaUrl(photoUrl)),
                child:
                    photoUrl == null || photoUrl.isEmpty || photoUrl == 'null'
                    ? const Icon(Icons.person, color: orange)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  data?['nom']?.toString() ?? 'Votre profil',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 14),
      TextField(
        controller: title,
        decoration: const InputDecoration(labelText: 'Titre'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: job,
        onChanged: (value) {
          if (selectedCategory != null && value != selectedCategory) {
            setState(() => selectedCategory = null);
          }
        },
        decoration: const InputDecoration(
          labelText: 'Métier recherché (facultatif)',
        ),
      ),
      FutureBuilder<List<String>>(
        future: categories,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Les catégories ne sont pas disponibles.'),
            );
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              const Text('Catégorie (facultative)'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Aucune'),
                    selected: selectedCategory == null,
                    onSelected: (_) => setState(() {
                      selectedCategory = null;
                      job.clear();
                    }),
                  ),
                  ...items.map(
                    (item) => ChoiceChip(
                      label: Text(item),
                      selected: selectedCategory == item,
                      onSelected: (_) => setState(() {
                        selectedCategory = item;
                        job.text = item;
                      }),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        initialValue: urgency,
        decoration: const InputDecoration(labelText: 'Urgence'),
        items: const [
          DropdownMenuItem(value: 'BASSE', child: Text('Quand vous pouvez')),
          DropdownMenuItem(value: 'MOYENNE', child: Text('Normale')),
          DropdownMenuItem(value: 'HAUTE', child: Text('Urgent')),
        ],
        onChanged: (value) {
          if (value != null) setState(() => urgency = value);
        },
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Mission du jour'),
        subtitle: const Text('À réaliser aujourd’hui, affichée en priorité.'),
        value: today,
        onChanged: (value) => setState(() => today = value),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: city,
              decoration: const InputDecoration(labelText: 'Ville'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: district,
              decoration: const InputDecoration(labelText: 'Quartier'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: budget,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Budget FCFA'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: description,
        maxLines: 4,
        decoration: const InputDecoration(labelText: 'Décrivez votre besoin'),
      ),
      const SizedBox(height: 16),
      _submit(context, 'Publier la mission', () async {
        await api.post('/api/besoins?userId=${widget.userId}', {
          'titre': title.text.trim(),
          'metier': job.text.trim().isEmpty ? null : job.text.trim(),
          'ville': city.text.trim(),
          'quartier': district.text.trim(),
          'budget': double.tryParse(budget.text.trim()),
          'description': description.text.trim(),
          'urgence': urgency,
          'baraDuJour': today,
        });
      }),
    ],
  );

  Widget _submit(
    BuildContext context,
    String label,
    Future<void> Function() action,
  ) => FilledButton(
    onPressed: loading
        ? null
        : () async {
            if (title.text.trim().isEmpty ||
                city.text.trim().isEmpty ||
                description.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Remplissez les champs obligatoires.'),
                ),
              );
              return;
            }
            setState(() => loading = true);
            try {
              await action();
              if (context.mounted) Navigator.pop(context, true);
            } catch (error) {
              if (context.mounted)
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(error.toString())));
            } finally {
              if (mounted) setState(() => loading = false);
            }
          },
    style: FilledButton.styleFrom(
      backgroundColor: green,
      minimumSize: const Size.fromHeight(52),
    ),
    child: loading
        ? const CircularProgressIndicator(color: Colors.white)
        : Text(label),
  );
}

class PublishProductSheet extends StatefulWidget {
  const PublishProductSheet({required this.userId, super.key});
  final String userId;
  @override
  State<PublishProductSheet> createState() => _PublishProductSheetState();
}

class _PublishProductSheetState extends State<PublishProductSheet> {
  final title = TextEditingController();
  final description = TextEditingController();
  final category = TextEditingController();
  final city = TextEditingController();
  final price = TextEditingController();
  final picker = ImagePicker();
  XFile? photo;
  bool loading = false;

  @override
  Widget build(BuildContext context) => _SheetFrame(
    title: 'Publier un produit',
    children: [
      TextField(
        controller: title,
        decoration: const InputDecoration(labelText: 'Nom du produit'),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: loading
            ? null
            : () async {
                final picked = await picker.pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 85,
                );
                if (picked != null) setState(() => photo = picked);
              },
        icon: const Icon(Icons.image_outlined),
        label: Text(photo == null ? 'Ajouter une image' : photo!.name),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: description,
        maxLines: 3,
        decoration: const InputDecoration(labelText: 'Description'),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: category,
              decoration: const InputDecoration(labelText: 'Catégorie'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: city,
              decoration: const InputDecoration(labelText: 'Ville'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: price,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Prix FCFA'),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: loading
            ? null
            : () async {
                if (title.text.trim().isEmpty || city.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Le nom et la ville sont obligatoires.'),
                    ),
                  );
                  return;
                }
                setState(() => loading = true);
                try {
                  String? photoUrl;
                  if (photo != null) {
                    photoUrl = (await api.uploadMedia(photo!, 'PHOTO')).url;
                  }
                  await api.post('/api/produits?userId=${widget.userId}', {
                    'titre': title.text.trim(),
                    'description': description.text.trim(),
                    'categorie': category.text.trim(),
                    'ville': city.text.trim(),
                    'prix': double.tryParse(price.text.trim()),
                    'photos': photoUrl == null ? <String>[] : [photoUrl],
                  });
                  if (context.mounted) Navigator.pop(context, true);
                } catch (error) {
                  if (context.mounted)
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(error.toString())));
                } finally {
                  if (mounted) setState(() => loading = false);
                }
              },
        style: FilledButton.styleFrom(
          backgroundColor: green,
          minimumSize: const Size.fromHeight(52),
        ),
        child: loading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text('Publier le produit'),
      ),
    ],
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      left: 20,
      right: 20,
      top: 22,
      bottom: MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    ),
  );
}
