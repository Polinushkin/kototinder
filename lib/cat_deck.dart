import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'breed_detail.dart';
import 'cat_api.dart';
import 'cat_models.dart';
import 'design.dart';

class CatDeck extends StatefulWidget {
  const CatDeck({required this.api, super.key});

  final CatApi api;

  @override
  State<CatDeck> createState() => _CatDeckState();
}

class _CatDeckState extends State<CatDeck> {
  Cat? _cat;
  Uint8List? _photo;
  CatFailure? _failure;
  var _likes = 0;
  var _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool advance = false, bool like = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failure = null;
      if (advance) {
        _cat = null;
        _photo = null;
      }
      if (like) _likes++;
    });

    try {
      final cat = _cat ?? await widget.api.randomCat();
      if (!mounted) return;
      _cat = cat;
      final bytes = await widget.api.photo(cat);
      if (!mounted) return;
      var decodeFailed = false;
      await precacheImage(
        MemoryImage(bytes),
        context,
        onError: (_, _) => decodeFailed = true,
      );
      if (!mounted) return;
      if (decodeFailed) throw CatFailure.photo;
      setState(() {
        _photo = bytes;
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

  void _choose({required bool like}) {
    if (_photo == null) return;
    _load(advance: true, like: like);
  }

  @override
  Widget build(BuildContext context) {
    final cat = _cat;
    final photo = _photo;
    final failure = _failure;
    final ready = photo != null && cat != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardHeight = math.max(
          210.0,
          math.min(540.0, constraints.maxHeight - 145),
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 470),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      identifier: 'like_counter',
                      liveRegion: true,
                      child: Container(
                        key: const ValueKey('like_counter'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: blush,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.favorite, color: brick, size: 17),
                            const SizedBox(width: 6),
                            Text(
                              'Лайки: $_likes',
                              style: const TextStyle(
                                color: brick,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (ready)
                    _CatCard(
                      key: ObjectKey(cat),
                      cat: cat,
                      photo: photo,
                      height: cardHeight,
                      onChoose: (like) => _choose(like: like),
                      onOpen: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              BreedDetailPage(breed: cat.breed, photo: photo),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.min(260.0, cardHeight),
                      ),
                      child: StatusPanel(
                        title: failure == null
                            ? 'Ищем кота'
                            : 'Кот пока недоступен',
                        message: failure?.message,
                        onRetry: failure == null ? null : _load,
                        onSkipPhoto: failure == CatFailure.photo
                            ? () => _load(advance: true)
                            : null,
                      ),
                    ),
                  if (failure == null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            identifier: 'dislike_button',
                            child: OutlinedButton.icon(
                              key: const ValueKey('dislike_button'),
                              onPressed: ready
                                  ? () => _choose(like: false)
                                  : null,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 10,
                                ),
                                minimumSize: const Size(0, 52),
                              ),
                              icon: const Icon(Icons.close),
                              label: const Text(
                                'Пропустить',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Semantics(
                            identifier: 'like_button',
                            child: FilledButton.icon(
                              key: const ValueKey('like_button'),
                              onPressed: ready
                                  ? () => _choose(like: true)
                                  : null,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 10,
                                ),
                                minimumSize: const Size(0, 52),
                              ),
                              icon: const Icon(Icons.favorite_border),
                              label: const Text(
                                'Лайк',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CatCard extends StatefulWidget {
  const _CatCard({
    required this.cat,
    required this.photo,
    required this.height,
    required this.onChoose,
    required this.onOpen,
    super.key,
  });

  final Cat cat;
  final Uint8List photo;
  final double height;
  final ValueChanged<bool> onChoose;
  final VoidCallback onOpen;

  @override
  State<_CatCard> createState() => _CatCardState();
}

class _CatCardState extends State<_CatCard> {
  var _drag = 0.0;

  void _finishDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final direction = velocity.abs() > 600 ? velocity : _drag;
    setState(() => _drag = 0);
    if (direction.abs() > 72) widget.onChoose(direction > 0);
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.cat.breed.name;
    final showingAction = _drag.abs() > 25;
    final liking = _drag > 0;
    return Semantics(
      identifier: 'cat_card',
      child: GestureDetector(
        key: const ValueKey('cat_card'),
        onTap: widget.onOpen,
        onHorizontalDragUpdate: (details) =>
            setState(() => _drag += details.delta.dx),
        onHorizontalDragEnd: _finishDrag,
        onHorizontalDragCancel: () => setState(() => _drag = 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: SizedBox(
            height: widget.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: linen,
                  child: Transform.translate(
                    offset: Offset((_drag * 0.22).clamp(-44.0, 44.0), 0),
                    child: Image.memory(
                      widget.photo,
                      fit: BoxFit.cover,
                      semanticLabel: 'Кот породы $name',
                    ),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xe31b281f), Color(0x00000000)],
                      stops: [0, 0.5],
                    ),
                  ),
                ),
                Positioned(
                  left: 18,
                  right: 16,
                  bottom: 17,
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          identifier: 'cat_breed_name',
                          child: Text(
                            name,
                            key: const ValueKey('cat_breed_name'),
                            style: titleStyle(context)
                                .copyWith(color: Colors.white),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(Icons.arrow_outward, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                if (showingAction)
                  Positioned(
                    top: 16,
                    left: 16,
                    child: ExcludeSemantics(
                      child: Chip(
                        backgroundColor: liking ? linen : blush,
                        avatar: Icon(liking ? Icons.favorite : Icons.close),
                        label: Text(liking ? 'Лайк' : 'Пропустить'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
