import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'cat_models.dart';
import 'design.dart';

class BreedDetailPage extends StatelessWidget {
  const BreedDetailPage({required this.breed, this.photo, super.key});

  final CatBreed breed;
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    final image = photo;
    final facts = [
      if (breed.origin case final String origin) ('Происхождение', origin),
      if (breed.lifespan case final String span)
        ('Продолжительность жизни', '$span лет'),
      if (breed.weightKg case final String weight) ('Вес', '$weight кг'),
      if (breed.temperament case final String temperament)
        ('Темперамент', temperament),
    ];
    final traits = image == null ? breed.traits.take(4).toList() : breed.traits;
    final shownFacts = image == null ? facts.take(4 - traits.length) : facts;

    return Scaffold(
      appBar: AppBar(title: Text(breed.name)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (image != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.memory(
                          image,
                          key: const ValueKey('cat_details_photo'),
                          fit: BoxFit.contain,
                          height: 280,
                          semanticLabel: 'Кот породы ${breed.name}',
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],
                    Text('О породе', style: titleStyle(context)),
                    const SizedBox(height: 8),
                    Text(
                      breed.description ?? 'В каталоге пока нет описания.',
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(height: 1.55),
                    ),
                    if (shownFacts.isNotEmpty || traits.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text('Характеристики', style: titleStyle(context)),
                      const SizedBox(height: 8),
                      for (final (label, value) in shownFacts)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(label),
                          subtitle: Text(value),
                        ),
                      for (final trait in traits) _TraitRow(trait: trait),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TraitRow extends StatelessWidget {
  const _TraitRow({required this.trait});

  final BreedTrait trait;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(child: Text(trait.name)),
          const SizedBox(width: 8),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var index = 0; index < 5; index++)
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: index < trait.score
                          ? green
                          : Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Text('${trait.score} / 5', style: const TextStyle(color: mutedInk)),
        ],
      ),
    );
  }
}
