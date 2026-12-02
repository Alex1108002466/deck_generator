import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const GenerApp());

// ---------------------------------------------------------------------------
// Ссылки на колоду.
// Classic: база + ID карт через ';'
// Nulls: https://royale.link.nulls.gg/ru?nullsroyale://copyDeck?deck=...&slots=...&tt=...&id=...
// ---------------------------------------------------------------------------
const String classicLinkBase = 'https://link.clashroyale.com/deck/en?deck=';
const String nullsLinkBase =
    'https://royale.link.nulls.gg/ru?nullsroyale://copyDeck?deck=';
const String nullsTt = '159000000';
const String defaultNullsId = 'UYCC2V0V8';

String buildDeckLink(
  GameMode mode,
  List<CardInfo> deck, {
  String nullsId = defaultNullsId,
}) {
  final ids = deck.map((c) => c.id).join(';');
  if (mode == GameMode.classic) return classicLinkBase + ids;
  final slots = List.filled(deckSize, '0').join(';');
  final idPart = nullsId.isEmpty ? '' : '&id=$nullsId';
  return '$nullsLinkBase$ids&slots=$slots&tt=$nullsTt$idPart';
}

enum GameMode { classic, nulls }

/// custom — настраиваемая генерация, random — полный рандом (без баланса).
enum GenMode { custom, random }

enum Kind { tank, miniTank, winCon, champion, building, spell, support }

const Map<Kind, String> kindLabels = {
  Kind.tank: 'Танк',
  Kind.miniTank: 'Мини-танк',
  Kind.winCon: 'Вин-кондишен',
  Kind.champion: 'Чемпион',
  Kind.building: 'Здание',
  Kind.spell: 'Заклинание',
  Kind.support: 'Поддержка',
};

final Map<Kind, Color> kindColors = {
  Kind.tank: Colors.brown.shade200,
  Kind.miniTank: Colors.orange.shade200,
  Kind.winCon: Colors.red.shade200,
  Kind.champion: Colors.amber.shade300,
  Kind.building: Colors.blueGrey.shade200,
  Kind.spell: Colors.purple.shade200,
  Kind.support: Colors.green.shade200,
};

class CardInfo {
  final String name;
  final int id;
  final Kind kind;

  /// Стоимость в эликсире (0 — переменная, как у Mirror).
  final int elixir;

  /// Ключ для картинки (имя файла без .png).
  final String key;

  const CardInfo(this.name, this.id, this.kind, this.elixir, this.key);
}

// Картинки карт подгружаются из интернета. Если адрес изменится или
// картинка не загрузится, вместо неё показывается значок.
// Если хотите хранить картинки внутри приложения — положите их в assets/.
const String cardImageBase =
    'https://cdns3.royaleapi.com/static/img/cards/v11-a8e42334/';

String cardImageUrl(CardInfo c) => '$cardImageBase${c.key}.png';

const List<CardInfo> allCards = [
  // Танки
  CardInfo('Giant', 26000003, Kind.tank, 5, 'giant'),
  CardInfo('P.E.K.K.A', 26000004, Kind.tank, 7, 'pekka'),
  CardInfo('Golem', 26000009, Kind.tank, 8, 'golem'),
  CardInfo('Giant Skeleton', 26000020, Kind.tank, 6, 'giant-skeleton'),
  CardInfo('Lava Hound', 26000029, Kind.tank, 7, 'lava-hound'),
  CardInfo('Goblin Giant', 26000060, Kind.tank, 6, 'goblin-giant'),
  CardInfo('Electro Giant', 26000085, Kind.tank, 7, 'electro-giant'),
  // Мини-танки
  CardInfo('Knight', 26000000, Kind.miniTank, 3, 'knight'),
  CardInfo('Valkyrie', 26000011, Kind.miniTank, 4, 'valkyrie'),
  CardInfo('Prince', 26000016, Kind.miniTank, 5, 'prince'),
  CardInfo('Mini P.E.K.K.A', 26000018, Kind.miniTank, 4, 'mini-pekka'),
  CardInfo('Dark Prince', 26000027, Kind.miniTank, 4, 'dark-prince'),
  CardInfo('Bowler', 26000034, Kind.miniTank, 5, 'bowler'),
  CardInfo('Lumberjack', 26000035, Kind.miniTank, 4, 'lumberjack'),
  CardInfo('Ice Golem', 26000038, Kind.miniTank, 2, 'ice-golem'),
  CardInfo('Bandit', 26000046, Kind.miniTank, 3, 'bandit'),
  CardInfo('Royal Ghost', 26000050, Kind.miniTank, 3, 'royal-ghost'),
  CardInfo('Mega Knight', 26000055, Kind.miniTank, 7, 'mega-knight'),
  CardInfo('Fisherman', 26000061, Kind.miniTank, 3, 'fisherman'),
  CardInfo('Elixir Golem', 26000067, Kind.miniTank, 3, 'elixir-golem'),
  // Вин-кондишены
  CardInfo('Balloon', 26000006, Kind.winCon, 5, 'balloon'),
  CardInfo('Hog Rider', 26000021, Kind.winCon, 4, 'hog-rider'),
  CardInfo('Royal Giant', 26000024, Kind.winCon, 6, 'royal-giant'),
  CardInfo('Miner', 26000032, Kind.winCon, 3, 'miner'),
  CardInfo('Battle Ram', 26000036, Kind.winCon, 4, 'battle-ram'),
  CardInfo('Ram Rider', 26000051, Kind.winCon, 5, 'ram-rider'),
  CardInfo('Wall Breakers', 26000058, Kind.winCon, 2, 'wall-breakers'),
  CardInfo('Royal Hogs', 26000059, Kind.winCon, 5, 'royal-hogs'),
  CardInfo('Mortar', 27000002, Kind.winCon, 4, 'mortar'),
  CardInfo('X-Bow', 27000008, Kind.winCon, 6, 'x-bow'),
  CardInfo('Goblin Drill', 27000013, Kind.winCon, 4, 'goblin-drill'),
  CardInfo('Goblin Barrel', 28000004, Kind.winCon, 3, 'goblin-barrel'),
  CardInfo('Graveyard', 28000010, Kind.winCon, 5, 'graveyard'),
  // Чемпионы
  CardInfo('Mighty Miner', 26000065, Kind.champion, 4, 'mighty-miner'),
  CardInfo('Skeleton King', 26000069, Kind.champion, 4, 'skeleton-king'),
  CardInfo('Archer Queen', 26000072, Kind.champion, 5, 'archer-queen'),
  CardInfo('Golden Knight', 26000074, Kind.champion, 4, 'golden-knight'),
  CardInfo('Monk', 26000077, Kind.champion, 5, 'monk'),
  // Здания
  CardInfo('Cannon', 27000000, Kind.building, 3, 'cannon'),
  CardInfo('Goblin Hut', 27000001, Kind.building, 5, 'goblin-hut'),
  CardInfo('Inferno Tower', 27000003, Kind.building, 5, 'inferno-tower'),
  CardInfo('Bomb Tower', 27000004, Kind.building, 4, 'bomb-tower'),
  CardInfo('Barbarian Hut', 27000005, Kind.building, 6, 'barbarian-hut'),
  CardInfo('Tesla', 27000006, Kind.building, 4, 'tesla'),
  CardInfo('Elixir Collector', 27000007, Kind.building, 6, 'elixir-collector'),
  CardInfo('Tombstone', 27000009, Kind.building, 3, 'tombstone'),
  CardInfo('Furnace', 27000010, Kind.building, 4, 'furnace'),
  CardInfo('Goblin Cage', 27000012, Kind.building, 4, 'goblin-cage'),
  // Заклинания
  CardInfo('Fireball', 28000000, Kind.spell, 4, 'fireball'),
  CardInfo('Arrows', 28000001, Kind.spell, 3, 'arrows'),
  CardInfo('Rage', 28000002, Kind.spell, 2, 'rage'),
  CardInfo('Rocket', 28000003, Kind.spell, 6, 'rocket'),
  CardInfo('Freeze', 28000005, Kind.spell, 4, 'freeze'),
  CardInfo('Lightning', 28000007, Kind.spell, 6, 'lightning'),
  CardInfo('Zap', 28000008, Kind.spell, 2, 'zap'),
  CardInfo('Poison', 28000009, Kind.spell, 4, 'poison'),
  CardInfo('The Log', 28000011, Kind.spell, 2, 'the-log'),
  CardInfo('Tornado', 28000012, Kind.spell, 3, 'tornado'),
  CardInfo('Clone', 28000013, Kind.spell, 3, 'clone'),
  CardInfo('Earthquake', 28000014, Kind.spell, 3, 'earthquake'),
  CardInfo('Barbarian Barrel', 28000015, Kind.spell, 2, 'barbarian-barrel'),
  CardInfo('Giant Snowball', 28000017, Kind.spell, 2, 'giant-snowball'),
  CardInfo('Royal Delivery', 28000018, Kind.spell, 3, 'royal-delivery'),
  // Поддержка
  CardInfo('Archers', 26000001, Kind.support, 3, 'archers'),
  CardInfo('Goblins', 26000002, Kind.support, 2, 'goblins'),
  CardInfo('Minions', 26000005, Kind.support, 3, 'minions'),
  CardInfo('Witch', 26000007, Kind.support, 5, 'witch'),
  CardInfo('Barbarians', 26000008, Kind.support, 5, 'barbarians'),
  CardInfo('Skeletons', 26000010, Kind.support, 1, 'skeletons'),
  CardInfo('Skeleton Army', 26000012, Kind.support, 3, 'skeleton-army'),
  CardInfo('Bomber', 26000013, Kind.support, 2, 'bomber'),
  CardInfo('Musketeer', 26000014, Kind.support, 4, 'musketeer'),
  CardInfo('Baby Dragon', 26000015, Kind.support, 4, 'baby-dragon'),
  CardInfo('Wizard', 26000017, Kind.support, 5, 'wizard'),
  CardInfo('Spear Goblins', 26000019, Kind.support, 2, 'spear-goblins'),
  CardInfo('Minion Horde', 26000022, Kind.support, 5, 'minion-horde'),
  CardInfo('Ice Wizard', 26000023, Kind.support, 3, 'ice-wizard'),
  CardInfo('Guards', 26000025, Kind.support, 3, 'guards'),
  CardInfo('Princess', 26000026, Kind.support, 3, 'princess'),
  CardInfo('Three Musketeers', 26000028, Kind.support, 9, 'three-musketeers'),
  CardInfo('Ice Spirit', 26000030, Kind.support, 1, 'ice-spirit'),
  CardInfo('Fire Spirit', 26000031, Kind.support, 1, 'fire-spirit'),
  CardInfo('Sparky', 26000033, Kind.support, 6, 'sparky'),
  CardInfo('Inferno Dragon', 26000037, Kind.support, 4, 'inferno-dragon'),
  CardInfo('Mega Minion', 26000039, Kind.support, 3, 'mega-minion'),
  CardInfo('Dart Goblin', 26000040, Kind.support, 3, 'dart-goblin'),
  CardInfo('Goblin Gang', 26000041, Kind.support, 3, 'goblin-gang'),
  CardInfo('Electro Wizard', 26000042, Kind.support, 4, 'electro-wizard'),
  CardInfo('Elite Barbarians', 26000043, Kind.support, 6, 'elite-barbarians'),
  CardInfo('Hunter', 26000044, Kind.support, 4, 'hunter'),
  CardInfo('Executioner', 26000045, Kind.support, 5, 'executioner'),
  CardInfo('Royal Recruits', 26000047, Kind.support, 7, 'royal-recruits'),
  CardInfo('Night Witch', 26000048, Kind.support, 4, 'night-witch'),
  CardInfo('Bats', 26000049, Kind.support, 2, 'bats'),
  CardInfo('Zappies', 26000052, Kind.support, 4, 'zappies'),
  CardInfo('Rascals', 26000053, Kind.support, 5, 'rascals'),
  CardInfo('Cannon Cart', 26000054, Kind.support, 5, 'cannon-cart'),
  CardInfo('Skeleton Barrel', 26000056, Kind.support, 3, 'skeleton-barrel'),
  CardInfo('Flying Machine', 26000057, Kind.support, 4, 'flying-machine'),
  CardInfo('Magic Archer', 26000062, Kind.support, 4, 'magic-archer'),
  CardInfo('Electro Dragon', 26000063, Kind.support, 5, 'electro-dragon'),
  CardInfo('Firecracker', 26000064, Kind.support, 3, 'firecracker'),
  CardInfo('Battle Healer', 26000068, Kind.support, 4, 'battle-healer'),
  CardInfo('Skeleton Dragons', 26000080, Kind.support, 4, 'skeleton-dragons'),
  CardInfo('Mother Witch', 26000083, Kind.support, 4, 'mother-witch'),
  CardInfo('Electro Spirit', 26000084, Kind.support, 1, 'electro-spirit'),
  CardInfo('Phoenix', 26000087, Kind.support, 4, 'phoenix'),
  CardInfo('Mirror', 28000006, Kind.support, 0, 'mirror'),
  CardInfo('Heal Spirit', 28000016, Kind.support, 1, 'heal-spirit'),

  // Новые карты (ID взяты из ссылки на колоду)
  CardInfo('Little Prince', 26000093, Kind.champion, 3, 'little-prince'),
  CardInfo('Boss Bandit', 26000103, Kind.champion, 6, 'boss-bandit'),
  CardInfo('Rune Giant', 26000101, Kind.tank, 4, 'rune-giant'),
  CardInfo('Ronin', 26000106, Kind.miniTank, 5, 'ronin'),
  CardInfo('Goblin Demolisher', 26000095, Kind.support, 4, 'goblin-demolisher'),
  CardInfo('Suspicious Bush', 26000097, Kind.support, 2, 'suspicious-bush'),
  CardInfo('Berserker', 26000102, Kind.support, 2, 'berserker'),
  CardInfo('Spirit Empress', 28000025, Kind.support, 6, 'spirit-empress'),

  CardInfo('Goblinstein', 26000099, Kind.champion, 5, 'goblinstein'),
  CardInfo('Goblin Machine', 26000096, Kind.support, 5, 'goblin-machine'),
  CardInfo('Minion Giant', 26000107, Kind.winCon, 4, 'minion-giant'),
  CardInfo('Void', 28000023, Kind.spell, 5, 'void'),
  CardInfo('Goblin Curse', 28000024, Kind.spell, 2, 'goblin-curse'),
  CardInfo('Vines', 28000026, Kind.spell, 3, 'vines'),

  // ---------------------------------------------------------------
  // Новая карта: CardInfo('Название', ID, Kind.тип, эликсир, 'ключ-картинки'),
  // ---------------------------------------------------------------
];

const int deckSize = 8;

/// Типы карт, количество которых настраивается пользователем.
const List<Kind> configurableKinds = [
  Kind.building,
  Kind.spell,
  Kind.tank,
  Kind.miniTank,
  Kind.winCon,
  Kind.champion,
];

const Map<Kind, String> settingLabels = {
  Kind.building: 'Здания',
  Kind.spell: 'Заклинания',
  Kind.tank: 'Танки',
  Kind.miniTank: 'Мини-танки',
  Kind.winCon: 'Вин-кондишены',
  Kind.champion: 'Чемпионы',
};

/// Чемпионов в колоде не больше двух.
const int maxChampions = 2;

/// Чемпионы стоят только в ячейках 2 и 3 (индексы 1 и 2): первый чемпион
/// всегда попадает во 2-ю ячейку, второй — в 3-ю.
const List<int> championSlots = [1, 2];

/// Расставляет карты по ячейкам: чемпионы — по порядку в ячейки 2 и 3,
/// остальные карты — в оставшиеся места в случайном порядке.
List<CardInfo> arrangeSlots(List<CardInfo> cards, Random rnd) {
  final champs = cards.where((c) => c.kind == Kind.champion).toList()
    ..shuffle(rnd);
  final others = cards.where((c) => c.kind != Kind.champion).toList()
    ..shuffle(rnd);
  assert(champs.length <= championSlots.length);

  final slots = List<CardInfo?>.filled(cards.length, null);
  for (var i = 0; i < champs.length; i++) {
    slots[championSlots[i]] = champs[i];
  }
  var o = 0;
  for (var i = 0; i < slots.length; i++) {
    if (slots[i] == null) slots[i] = others[o++];
  }
  return slots.cast<CardInfo>();
}

/// Карты по ID и по алфавиту (для истории и списка исключений).
final Map<int, CardInfo> cardsById = {for (final c in allCards) c.id: c};
final List<CardInfo> cardsByName = [...allCards]
  ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

final List<int> _paidCosts = allCards
    .where((c) => c.elixir > 0)
    .map((c) => c.elixir)
    .toList()
  ..sort();

/// Самый дешёвый возможный средний эликсир колоды из 8 карт (округлён вниз
/// до десятых) и самый дорогой (округлён вверх). Считаются по всем картам
/// приложения, поэтому новые карты расширяют диапазон сами.
final double elixirFloor =
    (_paidCosts.take(deckSize).fold<int>(0, (a, b) => a + b) / deckSize * 10)
            .floor() /
        10;
final double elixirCeil = (_paidCosts.reversed
                .take(deckSize)
                .fold<int>(0, (a, b) => a + b) /
            deckSize *
            10)
        .ceil() /
    10;

/// Сколько раз пробуем собрать колоду под выбранный эликсир.
const int maxAttempts = 4000;

/// Средний эликсир колоды. Карты с переменной ценой (Mirror) не считаются.
double averageElixir(List<CardInfo> deck) {
  final paid = deck.where((c) => c.elixir > 0).toList();
  if (paid.isEmpty) return 0;
  return paid.fold<int>(0, (a, c) => a + c.elixir) / paid.length;
}

/// Результат генерации: либо колода, либо текст ошибки для пользователя.
class DeckResult {
  final List<CardInfo>? deck;
  final String? error;
  const DeckResult.ok(List<CardInfo> d)
      : deck = d,
        error = null;
  const DeckResult.fail(String e)
      : deck = null,
        error = e;
}

/// Исключённые карты и допустимый средний эликсир. Значения по умолчанию
/// (0 и 99) означают «без ограничений».
class DeckFilter {
  final Set<int> banned;
  final double minAvg;
  final double maxAvg;
  const DeckFilter({
    this.banned = const {},
    this.minAvg = 0.0,
    this.maxAvg = 99.0,
  });

  bool accepts(List<CardInfo> deck) {
    final avg = averageElixir(deck);
    return avg >= minAvg - 0.001 && avg <= maxAvg + 0.001;
  }
}

const String _errNoCards =
    'Слишком много карт исключено, из оставшихся колоду не собрать.';
const String _errNoElixir =
    'Под такой эликсир колода не нашлась. Расширьте диапазон или верните часть карт.';

/// Одна попытка настраиваемой колоды. null — карт не хватает даже на 8 слотов.
List<CardInfo>? _buildCustomOnce(
  Map<Kind, int> counts,
  List<CardInfo> pool,
  Random rnd,
) {
  final deck = <CardInfo>[];

  for (final kind in configurableKinds) {
    var n = counts[kind] ?? 0;
    if (kind == Kind.champion && n > maxChampions) n = maxChampions;
    final kindPool = pool.where((c) => c.kind == kind).toList()..shuffle(rnd);
    deck.addAll(kindPool.take(n));
  }

  // Остальные слоты — карты поддержки, затем любые оставшиеся.
  final support = pool
      .where((c) => c.kind == Kind.support && !deck.contains(c))
      .toList()
    ..shuffle(rnd);
  for (final c in support) {
    if (deck.length >= deckSize) break;
    deck.add(c);
  }
  if (deck.length < deckSize) {
    // Чемпионов в качестве «добивки» не берём — только то, что выбрал пользователь.
    final rest = pool
        .where((c) => !deck.contains(c) && c.kind != Kind.champion)
        .toList()
      ..shuffle(rnd);
    deck.addAll(rest.take(deckSize - deck.length));
  }

  return deck.length == deckSize ? deck : null;
}

DeckResult generateDeck(
  Map<Kind, int> counts,
  Random rnd, [
  DeckFilter filter = const DeckFilter(),
]) {
  final pool = allCards.where((c) => !filter.banned.contains(c.id)).toList();
  for (var i = 0; i < maxAttempts; i++) {
    final deck = _buildCustomOnce(counts, pool, rnd);
    if (deck == null) return const DeckResult.fail(_errNoCards);
    if (filter.accepts(deck)) return DeckResult.ok(arrangeSlots(deck, rnd));
  }
  return const DeckResult.fail(_errNoElixir);
}

DeckResult generateRandomDeck(
  Random rnd, [
  DeckFilter filter = const DeckFilter(),
]) {
  final pool = allCards.where((c) => !filter.banned.contains(c.id)).toList();
  for (var i = 0; i < maxAttempts; i++) {
    final shuffled = pool.toList()..shuffle(rnd);
    final deck = <CardInfo>[];
    var champs = 0;
    for (final c in shuffled) {
      if (deck.length >= deckSize) break;
      if (c.kind == Kind.champion) {
        if (champs >= maxChampions) continue;
        champs++;
      }
      deck.add(c);
    }
    if (deck.length < deckSize) return const DeckResult.fail(_errNoCards);
    if (filter.accepts(deck)) return DeckResult.ok(arrangeSlots(deck, rnd));
  }
  return const DeckResult.fail(_errNoElixir);
}

class GenerApp extends StatelessWidget {
  const GenerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Генератор',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const int _historyLimit = 12;

  final Random _rnd = Random();
  final TextEditingController _idCtrl =
      TextEditingController(text: defaultNullsId);
  final TextEditingController _searchCtrl = TextEditingController();

  GameMode _mode = GameMode.classic;
  GenMode _gen = GenMode.custom;
  late List<CardInfo> _deck;

  RangeValues _elixir = RangeValues(elixirFloor, elixirCeil);
  final Set<int> _banned = {};
  final List<List<int>> _history = [];
  String _nullsPlayerId = defaultNullsId;
  String _query = '';
  SharedPreferences? _prefs;

  final Map<Kind, int> _counts = {
    Kind.building: 1,
    Kind.spell: 2,
    Kind.tank: 0,
    Kind.miniTank: 1,
    Kind.winCon: 1,
    Kind.champion: 0,
  };

  @override
  void initState() {
    super.initState();
    _deck = generateDeck(_counts, _rnd).deck!;
    _loadPrefs();
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  int get _total => _counts.values.fold(0, (a, b) => a + b);

  double get _avgElixir => averageElixir(_deck);

  String get _link => buildDeckLink(_mode, _deck, nullsId: _nullsPlayerId);

  double _round1(double v) => (v * 10).round() / 10;

  /// Крайние положения ползунка передаём как «без ограничений».
  DeckFilter get _filter {
    final lo = _round1(_elixir.start);
    final hi = _round1(_elixir.end);
    return DeckFilter(
      banned: _banned,
      minAvg: lo <= elixirFloor + 0.001 ? 0.0 : lo,
      maxAvg: hi >= elixirCeil - 0.001 ? 99.0 : hi,
    );
  }

  bool get _elixirIsFull =>
      _round1(_elixir.start) <= elixirFloor + 0.001 &&
      _round1(_elixir.end) >= elixirCeil - 0.001;

  String get _elixirLabel {
    if (_elixirIsFull) return 'Без ограничений';
    final lo = _round1(_elixir.start);
    final hi = _round1(_elixir.end);
    return 'От ${lo.toStringAsFixed(1)} до ${hi.toStringAsFixed(1)}';
  }

  // ---------------------------------------------------------------- память

  List<int>? _parseIds(String s) {
    final ids = s.split(',').map(int.tryParse).whereType<int>().toList();
    if (ids.length != deckSize) return null;
    if (ids.any((i) => !cardsById.containsKey(i))) return null;
    return ids;
  }

  Future<void> _loadPrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      _prefs = p;

      final banned = (p.getStringList('banned') ?? const <String>[])
          .map(int.tryParse)
          .whereType<int>()
          .where(cardsById.containsKey)
          .toList();
      final history = (p.getStringList('history') ?? const <String>[])
          .map(_parseIds)
          .whereType<List<int>>()
          .take(_historyLimit)
          .toList();
      final id = p.getString('nullsId');
      final lo = p.getDouble('elixirLo');
      final hi = p.getDouble('elixirHi');
      final mode = p.getInt('mode');
      final gen = p.getInt('gen');

      final counts = <Kind, int>{};
      for (final k in configurableKinds) {
        counts[k] = p.getInt('count_${k.name}') ?? _counts[k]!;
      }
      final countsOk = counts.values.every((v) => v >= 0) &&
          counts.values.fold(0, (a, b) => a + b) <= deckSize &&
          (counts[Kind.champion] ?? 0) <= maxChampions;

      if (!mounted) return;
      setState(() {
        _banned
          ..clear()
          ..addAll(banned);
        _history
          ..clear()
          ..addAll(history);
        if (id != null) {
          _nullsPlayerId = id;
          _idCtrl.text = id;
        }
        if (lo != null && hi != null && lo <= hi) {
          _elixir = RangeValues(
            lo.clamp(elixirFloor, elixirCeil).toDouble(),
            hi.clamp(elixirFloor, elixirCeil).toDouble(),
          );
        }
        if (mode != null && mode >= 0 && mode < GameMode.values.length) {
          _mode = GameMode.values[mode];
        }
        if (gen != null && gen >= 0 && gen < GenMode.values.length) {
          _gen = GenMode.values[gen];
        }
        if (countsOk) _counts.addAll(counts);
        // Первая колода собрана до загрузки настроек — пересобираем,
        // если в ней оказались исключённые карты.
        if (_deck.any((c) => _banned.contains(c.id))) {
          final r = _generate();
          if (r.deck != null) _deck = r.deck!;
        }
      });
    } catch (_) {
      // Без сохранения приложение работает как раньше.
    }
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    try {
      await p.setStringList('banned', _banned.map((e) => '$e').toList());
      await p.setStringList(
        'history',
        _history.map((ids) => ids.join(',')).toList(),
      );
      await p.setString('nullsId', _nullsPlayerId);
      await p.setDouble('elixirLo', _elixir.start);
      await p.setDouble('elixirHi', _elixir.end);
      await p.setInt('mode', _mode.index);
      await p.setInt('gen', _gen.index);
      for (final k in configurableKinds) {
        await p.setInt('count_${k.name}', _counts[k]!);
      }
    } catch (_) {}
  }

  // ------------------------------------------------------------ генерация

  DeckResult _generate() => _gen == GenMode.custom
      ? generateDeck(_counts, _rnd, _filter)
      : generateRandomDeck(_rnd, _filter);

  void _regenerate() {
    final r = _generate();
    final deck = r.deck;
    if (deck == null) {
      _snack(r.error!);
      return;
    }
    setState(() {
      _deck = deck;
      _history.insert(0, deck.map((c) => c.id).toList());
      if (_history.length > _historyLimit) _history.removeLast();
    });
    _save();
  }

  void _restore(List<int> ids) {
    final cards = ids.map((i) => cardsById[i]).whereType<CardInfo>().toList();
    if (cards.length != deckSize) return;
    setState(() => _deck = cards);
  }

  /// Долгое нажатие на карту: исключить её и заменить картой того же типа.
  void _banFromDeck(int index) {
    final card = _deck[index];
    final candidates = allCards
        .where((c) =>
            c.kind == card.kind &&
            c.id != card.id &&
            !_banned.contains(c.id) &&
            !_deck.contains(c))
        .toList();
    if (candidates.isEmpty) {
      _snack('Для «${card.name}» нет замены, карта осталась в колоде');
      return;
    }
    final replacement = candidates[_rnd.nextInt(candidates.length)];
    final oldDeck = _deck;
    setState(() {
      _banned.add(card.id);
      _deck = List.of(_deck)..[index] = replacement;
    });
    _save();
    _snack(
      '«${card.name}» исключена, вместо неё ${replacement.name}',
      action: SnackBarAction(
        label: 'Отменить',
        onPressed: () {
          setState(() {
            _banned.remove(card.id);
            _deck = oldDeck;
          });
          _save();
        },
      ),
    );
  }

  void _toggleBan(CardInfo c) {
    setState(() {
      if (!_banned.remove(c.id)) _banned.add(c.id);
    });
    _save();
  }

  void _clearBans() {
    setState(_banned.clear);
    _save();
  }

  void _onIdChanged(String v) {
    final clean = v.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (clean != v) {
      _idCtrl.value = TextEditingValue(
        text: clean,
        selection: TextSelection.collapsed(offset: clean.length),
      );
    }
    setState(() => _nullsPlayerId = clean);
    _save();
  }

  // ---------------------------------------------------------------- прочее

  void _snack(String text, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  Future<void> _open() async {
    try {
      final ok = await launchUrl(
        Uri.parse(_link),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) _snack('Не удалось открыть ссылку');
    } catch (_) {
      _snack('Не удалось открыть ссылку');
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _link));
    _snack('Ссылка скопирована');
  }

  Widget _gap([double h = 12]) => SizedBox(height: h);

  void _resetElixir() {
    setState(() => _elixir = RangeValues(elixirFloor, elixirCeil));
    _save();
  }

  void _resetCounts() {
    setState(() {
      for (final k in configurableKinds) {
        _counts[k] = 0;
      }
    });
    _save();
  }

  Widget _elixirCard() {
    final divisions = ((elixirCeil - elixirFloor) * 10).round();
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.water_drop),
        title: const Text('Средний эликсир колоды'),
        subtitle: Text(_elixirLabel),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: RangeSlider(
              values: _elixir,
              min: elixirFloor,
              max: elixirCeil,
              divisions: divisions,
              labels: RangeLabels(
                _elixir.start.toStringAsFixed(1),
                _elixir.end.toStringAsFixed(1),
              ),
              onChanged: (v) => setState(() => _elixir = v),
              onChangeEnd: (_) => _save(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Text(
              'Ползунок покрывает весь диапазон, возможный в игре: '
              'от ${elixirFloor.toStringAsFixed(1)} до '
              '${elixirCeil.toStringAsFixed(1)}. '
              'Работает в обоих режимах генерации.',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton.icon(
                onPressed: _elixirIsFull ? null : _resetElixir,
                icon: const Icon(Icons.all_inclusive),
                label: const Text('Без ограничений'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _countsCard() {
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.tune),
        title: const Text('Состав колоды'),
        subtitle: Text(
          _total == 0
              ? 'Ничего не требуется, все слоты — поддержка'
              : 'Минимумы заданы на $_total из $deckSize слотов',
        ),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              'Сколько карт каждого типа будет в колоде как минимум. '
              'Остальные слоты добираются картами поддержки.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          for (final kind in configurableKinds)
            _CountRow(
              label: settingLabels[kind]!,
              value: _counts[kind]!,
              canAdd: _total < deckSize &&
                  (kind != Kind.champion || _counts[kind]! < maxChampions),
              onAdd: () {
                setState(() => _counts[kind] = _counts[kind]! + 1);
                _save();
              },
              onRemove: () {
                setState(() => _counts[kind] = _counts[kind]! - 1);
                _save();
              },
            ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
              child: TextButton.icon(
                onPressed: _total == 0 ? null : _resetCounts,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Сбросить всё в 0'),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              'Чемпионов не больше 2. Первый чемпион ставится во 2-ю ячейку, '
              'второй — в 3-ю.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  /// Колода как в игре: два ряда по четыре карты.
  Widget _deckView() {
    Widget row(int from) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = from; i < from + 4; i++) ...[
              if (i > from) const SizedBox(width: 6),
              Expanded(
                child: _CardTile(
                  card: _deck[i],
                  slot: i + 1,
                  onLongPress: () => _banFromDeck(i),
                ),
              ),
            ],
          ],
        );
    return Column(
      children: [
        row(0),
        const SizedBox(height: 8),
        row(4),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            for (final k in Kind.values)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: kindColors[k],
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    kindLabels[k]!,
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _bannedCard() {
    final q = _query;
    final shown = cardsByName
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q))
        .toList();
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.block),
        title: const Text('Исключённые карты'),
        subtitle: Text(
          _banned.isEmpty
              ? 'Все карты участвуют'
              : 'Исключено: ${_banned.length}',
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Поиск карты',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 6,
                children: [
                  for (final c in shown)
                    FilterChip(
                      label: Text(
                        c.name,
                        style: TextStyle(
                          decoration: _banned.contains(c.id)
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      selected: _banned.contains(c.id),
                      showCheckmark: false,
                      selectedColor: Colors.red.shade900,
                      onSelected: (_) => _toggleBan(c),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Нажмите на карту, которой у вас нет. '
                    'Выбор запоминается.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                TextButton(
                  onPressed: _banned.isEmpty ? null : _clearBans,
                  child: const Text('Вернуть все'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyCard() {
    final rows = <Widget>[];
    for (final ids in _history) {
      final cards =
          ids.map((i) => cardsById[i]).whereType<CardInfo>().toList();
      if (cards.length != deckSize) continue;
      rows.add(
        ListTile(
          dense: true,
          title: Text(
            cards.map((c) => c.name).join(', '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text('Эликсир ${averageElixir(cards).toStringAsFixed(1)}'),
          trailing: const Icon(Icons.restart_alt),
          onTap: () => _restore(ids),
        ),
      );
    }
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.history),
        title: const Text('История'),
        subtitle: Text(
          rows.isEmpty ? 'Пока пусто' : 'Последних колод: ${rows.length}',
        ),
        children: [
          ...rows,
          if (rows.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  setState(_history.clear);
                  _save();
                },
                child: const Text('Очистить историю'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _idCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          controller: _idCtrl,
          onChanged: _onIdChanged,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          maxLength: 20,
          decoration: const InputDecoration(
            labelText: 'Мой ID для Nulls',
            helperText: 'То, что стоит после id= в ссылке. Пусто — без id.',
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Генератор')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<GameMode>(
              segments: const [
                ButtonSegment(
                  value: GameMode.classic,
                  label: Text('Classic'),
                ),
                ButtonSegment(
                  value: GameMode.nulls,
                  label: Text('Nulls'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) {
                setState(() => _mode = s.first);
                _save();
              },
            ),
            const SizedBox(height: 8),
            SegmentedButton<GenMode>(
              segments: const [
                ButtonSegment(
                  value: GenMode.custom,
                  icon: Icon(Icons.tune),
                  label: Text('Настраиваемый'),
                ),
                ButtonSegment(
                  value: GenMode.random,
                  icon: Icon(Icons.shuffle),
                  label: Text('Полный рандом'),
                ),
              ],
              selected: {_gen},
              onSelectionChanged: (s) {
                setState(() => _gen = s.first);
                _save();
              },
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.water_drop, color: Colors.purpleAccent.shade100),
                const SizedBox(width: 6),
                Text(
                  'Средний эликсир: ${_avgElixir.toStringAsFixed(1)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _deckView(),
            const SizedBox(height: 6),
            const Text(
              'Долгое нажатие на карту исключает её и ставит другую того же типа.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.white54),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _regenerate,
              icon: const Icon(Icons.casino),
              label: const Text('Сгенерировать'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _open,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Открыть в игре'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copy,
                    icon: const Icon(Icons.copy),
                    label: const Text('Копировать'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_gen == GenMode.custom) ...[
              _countsCard(),
              _gap(),
            ],
            _elixirCard(),
            _gap(),
            _bannedCard(),
            _gap(),
            _historyCard(),
            if (_mode == GameMode.nulls) ...[
              _gap(),
              _idCard(),
            ],
            const SizedBox(height: 12),
            const Text(
              'Неофициальное приложение. Clash Royale и изображения карт — '
              'собственность Supercell.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  final CardInfo card;
  final int slot;
  final VoidCallback? onLongPress;
  const _CardTile({required this.card, required this.slot, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final color = kindColors[card.kind]!;
    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 0.83,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    cardImageUrl(card),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) => const Center(
                      child: Icon(Icons.style, color: Colors.black38, size: 32),
                    ),
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    child: _ElixirBadge(elixir: card.elixir),
                  ),
                  Positioned(
                    right: 2,
                    bottom: 0,
                    child: Text(
                      '$slot',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 26,
              child: Center(
                child: Text(
                  card.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ElixirBadge extends StatelessWidget {
  final int elixir;
  const _ElixirBadge({required this.elixir});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFB026FF),
        shape: BoxShape.circle,
      ),
      child: Text(
        elixir > 0 ? '$elixir' : '?',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  final String label;
  final int value;
  final bool canAdd;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _CountRow({
    required this.label,
    required this.value,
    required this.canAdd,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(label),
      subtitle: Text(
        value == 0 ? 'не обязательно' : 'минимум $value в колоде',
        style: TextStyle(
          fontSize: 12,
          color: value == 0 ? Colors.white38 : Colors.white70,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: value > 0 ? onRemove : null,
          ),
          SizedBox(
            width: 24,
            child: Text('$value', textAlign: TextAlign.center),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: canAdd ? onAdd : null,
          ),
        ],
      ),
    );
  }
}