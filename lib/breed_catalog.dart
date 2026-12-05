import 'package:material_ui/material_ui.dart';

import 'breed_detail.dart';
import 'cat_api.dart';
import 'cat_models.dart';
import 'design.dart';

class BreedCatalog extends StatefulWidget {
  const BreedCatalog({required this.api, super.key});

  final CatApi api;

  @override
  State<BreedCatalog> createState() => _BreedCatalogState();
}

class _BreedCatalogState extends State<BreedCatalog> {
  List<CatBreed>? _breeds;
  CatFailure? _failure;
  var _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      final breeds = await widget.api.breeds();
      if (!mounted) return;
      setState(() {
        _breeds = breeds;
        _loading = false;
      });
    } on CatFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = failure;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final breeds = _breeds;
    final failure = _failure;
    if (breeds == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: StatusPanel(
              title: failure == null
                  ? 'Загружаем породы'
                  : 'Каталог недоступен',
              message: failure?.message,
              onRetry: failure == null ? null : _load,
            ),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          itemCount: breeds.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final breed = breeds[index];
            final origin = breed.origin;
            return ListTile(
              key: ValueKey(breed.id),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              title: Text(
                breed.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: origin == null ? null : Text(origin),
              trailing: const Icon(Icons.chevron_right, color: green),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BreedDetailPage(breed: breed),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
