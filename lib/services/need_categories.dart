import 'api.dart';

Future<List<String>> loadNeedCategories() async {
  final settings = await api.get('/api/admin/settings', cache: true);
  if (settings is! Map<String, dynamic>) {
    throw const FormatException('Configuration des besoins invalide');
  }
  return parseNeedCategories(settings['besoinsCategories']);
}

List<String> parseNeedCategories(Object? value) {
  if (value is! String || value.trim().isEmpty) return [];
  return value
      .split(RegExp(r'\r?\n'))
      .map((category) => category.trim())
      .where(
        (category) => category.isNotEmpty && category.toLowerCase() != 'tous',
      )
      .toSet()
      .toList();
}
