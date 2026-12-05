import 'package:material_ui/material_ui.dart';

import 'breed_catalog.dart';
import 'cat_api.dart';
import 'cat_deck.dart';
import 'design.dart';

void main() => runApp(const Kototinder());

class Kototinder extends StatelessWidget {
  const Kototinder({this.api, super.key});

  final CatApi? api;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Кототиндер',
    debugShowCheckedModeBanner: false,
    theme: catTheme(),
    home: _Home(api: api),
  );
}

class _Home extends StatefulWidget {
  const _Home({this.api});

  final CatApi? api;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> with SingleTickerProviderStateMixin {
  late final CatApi _api = widget.api ?? CatApi();
  late final TabController _tabs;
  var _activeTab = 0;
  var _openedCatalog = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this)..addListener(_selectTab);
  }

  void _selectTab() {
    if (_activeTab == _tabs.index) return;
    setState(() {
      _activeTab = _tabs.index;
      if (_activeTab == 1) _openedCatalog = true;
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: green,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.pets, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 11),
          Flexible(child: Text('Кототиндер', style: titleStyle(context))),
        ],
      ),
    ),
    body: IndexedStack(
      index: _activeTab,
      sizing: StackFit.expand,
      children: [
        TickerMode(
          enabled: _activeTab == 0,
          child: CatDeck(api: _api),
        ),
        if (_openedCatalog)
          TickerMode(
            enabled: _activeTab == 1,
            child: BreedCatalog(api: _api),
          )
        else
          const SizedBox.shrink(),
      ],
    ),
    bottomNavigationBar: Material(
      color: linen,
      child: SafeArea(
        top: false,
        child: TabBar(
          controller: _tabs,
          indicatorColor: green,
          labelColor: green,
          unselectedLabelColor: mutedInk,
          tabs: [
            const Tab(icon: Icon(Icons.pets_outlined), text: 'Коты'),
            Semantics(
              identifier: 'breeds_tab',
              child: const Tab(
                key: ValueKey('breeds_tab'),
                icon: Icon(Icons.menu_book_outlined),
                text: 'Породы',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
