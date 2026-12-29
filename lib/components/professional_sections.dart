import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

List<String> skillList(dynamic raw) {
  final text = raw?.toString() ?? '';
  return text
      .split(RegExp(r'[,;\n]'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();
}

class StatusBadges extends StatelessWidget {
  const StatusBadges(this.data, {this.centered = true, super.key});
  final Map<String, dynamic> data;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final company = data['type'] == 'ENTREPRISE';
    final open = data['ouvertAuxMissions'] != false;
    final available = data['disponible'] == true;
    final verified = data['badgeVerifie'] == true;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: centered ? WrapAlignment.center : WrapAlignment.start,
      children: [
        if (company)
          const _Badge(Icons.apartment_outlined, 'Entreprise', green),
        if (verified) const _Badge(Icons.verified, 'Vérifié', green),
        if (!company && open)
          const _Badge(Icons.work_outline, 'Ouvert aux missions', orange),
        if (available) const _Badge(Icons.bolt, 'Disponible', green),
      ],
    );
  }
}

class SkillChips extends StatelessWidget {
  const SkillChips(this.raw, {super.key});
  final dynamic raw;

  @override
  Widget build(BuildContext context) {
    final skills = skillList(raw);
    if (skills.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: skills
          .map(
            (skill) => Chip(
              label: Text(skill),
              visualDensity: VisualDensity.compact,
              backgroundColor: green.withValues(alpha: .12),
              labelStyle: const TextStyle(
                color: green,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide.none,
            ),
          )
          .toList(),
    );
  }
}

class ProfileStory extends StatelessWidget {
  const ProfileStory(this.data, {super.key});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final about = data['bio']?.toString() ?? '';
    final experience = data['experience']?.toString() ?? '';
    final formation = data['formation']?.toString() ?? '';
    final skills = skillList(data['competences']);
    if (about.isEmpty &&
        experience.isEmpty &&
        formation.isEmpty &&
        skills.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (about.isNotEmpty) _block('À propos', about),
        if (skills.isNotEmpty) ...[
          const _Title('Compétences'),
          const SizedBox(height: 8),
          SkillChips(data['competences']),
          const SizedBox(height: 16),
        ],
        if (experience.isNotEmpty) _block('Expérience', experience),
        if (formation.isNotEmpty) _block('Formation', formation),
      ],
    );
  }

  Widget _block(String title, String body) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Title(title),
      const SizedBox(height: 6),
      Text(body),
      const SizedBox(height: 16),
    ],
  );
}

class CompanyCard extends StatelessWidget {
  const CompanyCard(this.data, {this.onOpenSite, super.key});
  final Map<String, dynamic> data;
  final VoidCallback? onOpenSite;

  @override
  Widget build(BuildContext context) {
    final slogan = data['slogan']?.toString() ?? '';
    final sector = data['secteur']?.toString() ?? '';
    final size = data['taille']?.toString() ?? '';
    final year = data['anneeCreation']?.toString() ?? '';
    final site = data['siteWeb']?.toString() ?? '';
    final specialties = data['specialites']?.toString() ?? '';
    final about = data['description']?.toString() ?? '';
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Title('Page entreprise'),
            if (slogan.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                slogan,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              [
                if (sector.isNotEmpty) sector,
                if (size.isNotEmpty) '$size personnes',
                if (year.isNotEmpty) 'depuis $year',
              ].join(' · '),
              style: TextStyle(color: Colors.grey.shade700),
            ),
            if (about.isNotEmpty) ...[const SizedBox(height: 10), Text(about)],
            if (specialties.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Spécialités',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SkillChips(specialties),
            ],
            if (site.isNotEmpty && onOpenSite != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onOpenSite,
                icon: const Icon(Icons.language),
                label: const Text('Voir le site'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.label, this.color);
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ],
    ),
  );
}
