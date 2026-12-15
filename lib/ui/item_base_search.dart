import 'package:material_ui/material_ui.dart';

import '../domain/build_report.dart';
import 'core/app_text.dart';

class ItemBaseSearch extends StatefulWidget {
  const ItemBaseSearch({
    super.key,
    required this.slot,
    required this.bases,
    required this.onSelect,
  });
  final String slot;
  final Future<List<JsonMap>> bases;
  final ValueChanged<JsonMap> onSelect;

  @override
  State<ItemBaseSearch> createState() => _ItemBaseSearchState();
}

class _ItemBaseSearchState extends State<ItemBaseSearch> {
  String query = '';
  bool _matches(JsonMap base) {
    final slot = widget.slot.replaceFirst(RegExp(r' (Swap|Third)$'), '');
    if (!jsonStrings(base['slots']).contains(slot)) return false;
    final name = '${base["ru"]} ${base["name"]} ${base["id"]}'.toLowerCase();
    return name.contains(query);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText('База не найдена. Выберите замену для этого слота.'),
        const SizedBox(height: 8),
        TextField(
          key: const Key('search-item-base'),
          decoration: const InputDecoration(
            label: AppText('Найти базу предмета'),
          ),
          onChanged: (value) =>
              setState(() => query = value.trim().toLowerCase()),
        ),
        FutureBuilder<List<JsonMap>>(
          future: widget.bases,
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return const AppText('Справочник недоступен');
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final results = snapshot.requireData.where(_matches).toList();
            if (results.isEmpty) return const AppText('Ничего не найдено');
            return SizedBox(
              height: 172,
              child: ListView.builder(
                primary: false,
                itemCount: results.length,
                itemBuilder: (context, index) => _choice(results[index]),
              ),
            );
          },
        ),
      ],
    ),
  );

  Widget _choice(JsonMap base) {
    final id = base['id'].toString().split('/').last;
    final name = base['ru']?.toString() ?? '';
    return ListTile(
      dense: true,
      title: Text(name.isEmpty ? base['name'] as String : name),
      subtitle: Text('${base["name"]} · $id'),
      onTap: () => widget.onSelect(base),
    );
  }
}
