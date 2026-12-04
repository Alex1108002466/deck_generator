import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'cards.dart';
import 'lang.dart';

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

enum GameMode { classic, nulls }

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

// ---------------------------------------------------------------------------
// Правила колоды.
// ---------------------------------------------------------------------------
const int deckSize = 8;

/// Типы карт, минимум которых задаёт пользователь.
const List<Kind> configurableKinds = [
  Kind.building,
  Kind.spell,
  Kind.tank,
  Kind.miniTank,
  Kind.winCon,
  Kind.champion,
  Kind.support,
];

String settingLabel(Kind k) => switch (k) {
      Kind.building => tr('Здания', 'Buildings'),
      Kind.spell => tr('Заклинания', 'Spells'),
      Kind.tank => tr('Танки', 'Tanks'),
      Kind.miniTank => tr('Мини-танки', 'Mini-tanks'),
      Kind.winCon => tr('Вин-кондишены', 'Win conditions'),
      Kind.champion => tr('Чемпионы', 'Champions'),
      Kind.support => tr('Поддержка', 'Support'),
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

/// Карты по ID.
final Map<int, CardInfo> cardsById = {for (final c in allCards) c.id: c};

/// Карты по алфавиту на выбранном языке.
List<CardInfo> cardsSortedByName() => [...allCards]..sort(
    (a, b) =>
        a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
  );

// ---------------------------------------------------------------------------
// Средний эликсир.
// ---------------------------------------------------------------------------

/// Как в игре: среднее округляется до десятых (7.25 показывается как 7.3).
double displayedElixir(double avg) => ((avg * 10 + 0.5 + 1e-9).floor()) / 10;

/// Средний эликсир колоды. Карты с переменной ценой (Mirror) не считаются.
double averageElixir(List<CardInfo> deck) {
  final paid = deck.where((c) => c.elixir > 0).toList();
  if (paid.isEmpty) return 0;
  return paid.fold<int>(0, (a, c) => a + c.elixir) / paid.length;
}

/// Самый низкий и самый высокий средний эликсир, возможный в игре
/// (в показанном, округлённом виде). Считается по всем картам и учитывает
/// колоды с Mirror: у них среднее берётся по семи картам.
List<double> _computeElixirBounds() {
  final paid = allCards.where((c) => c.elixir > 0).map((c) => c.elixir).toList()
    ..sort();
  final zeros = allCards.where((c) => c.elixir == 0).length;
  var lo = double.infinity;
  var hi = 0.0;
  for (var z = 0; z <= zeros && z < deckSize; z++) {
    final n = deckSize - z;
    if (paid.length < n) continue;
    final cheapest = paid.take(n).fold<int>(0, (a, b) => a + b) / n;
    final dearest = paid.reversed.take(n).fold<int>(0, (a, b) => a + b) / n;
    lo = min(lo, displayedElixir(cheapest));
    hi = max(hi, displayedElixir(dearest));
  }
  return [lo, hi];
}

final List<double> _elixirBounds = _computeElixirBounds();
final double elixirFloor = _elixirBounds[0];
final double elixirCeil = _elixirBounds[1];

// ---------------------------------------------------------------------------
// Генерация колоды.
// ---------------------------------------------------------------------------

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
/// (0 и 99) означают «без ограничений». Сравнивается эликсир в том виде,
/// в каком его показывает игра (округлённый до десятых).
class DeckFilter {
  final Set<int> banned;

  /// Обязательные карты: они всегда попадают в колоду.
  final Set<int> must;
  final double minAvg;
  final double maxAvg;
  const DeckFilter({
    this.banned = const {},
    this.must = const {},
    this.minAvg = 0.0,
    this.maxAvg = 99.0,
  });

  bool get limitsElixir => minAvg > 0.0 || maxAvg < 99.0;

  bool acceptsAverage(double avg) {
    final shown = displayedElixir(avg);
    return shown >= minAvg - 0.001 && shown <= maxAvg + 0.001;
  }

  /// [sum] — сумма эликсира платных карт, [zeros] — число карт без цены.
  bool acceptsSum(int sum, int zeros) {
    final paid = deckSize - zeros;
    return acceptsAverage(paid <= 0 ? 0.0 : sum / paid);
  }

  bool accepts(List<CardInfo> deck) => acceptsAverage(averageElixir(deck));
}

String _errNoCards() => tr(
      'Слишком много карт исключено, из оставшихся колоду не собрать.',
      'Too many cards are excluded to build a deck.',
    );

String _errRequired() => tr(
      'Обязательные карты не получается совместить с остальными настройками '
          '(например, больше двух чемпионов, слишком много карт или не тот средний эликсир).',
      'The required cards cannot be combined with the other settings '
          '(for example, more than two champions, too many cards or the wrong average elixir).',
    );

String _errNoElixir() => tr(
      'Колоды с таким средним эликсиром и таким составом не нашлось. '
          'Расширьте диапазон, сбросьте минимумы в 0 или верните исключённые карты.',
      'No deck matches this average elixir and composition. '
          'Widen the range, reset the minimums to 0 or restore excluded cards.',
    );

/// Подбирает случайную колоду, которая точно подходит под настройки.
///
/// Динамическое программирование по картам: для каждого промежуточного
/// состояния (сколько карт взято, сумма эликсира, сколько карт без цены,
/// сколько взято в текущем типе) считаем, сколькими способами можно
/// достроить колоду. Карты выбираются пропорционально этим числам, поэтому
/// любая допустимая колода равновероятна, а недопустимых не бывает.
/// Перебор «наугад» для узких диапазонов (например, 1.3–1.3) не находил
/// колоду никогда, а здесь она находится всегда, если существует.
class DeckSampler {
  final List<CardInfo> _cards = [];
  final List<int> _need = [];
  final List<bool> _last = [];
  final List<bool> _must = [];
  bool _impossible = false;
  late final int _sums;
  late final int _zeros;
  late final int _counters;
  late final List<bool> _allowed;
  late final Float64List _ways;

  DeckSampler(Map<Kind, int> counts, List<CardInfo> pool, DeckFilter filter) {
    var maxNeed = maxChampions;
    var maxCost = 1;
    var zeroCards = 0;

    // Карты идут блоками по типам; в блоке запоминаем нужный минимум.
    for (final kind in configurableKinds) {
      final inKind = pool.where((c) => c.kind == kind).toList();
      var need = counts[kind] ?? 0;
      if (kind == Kind.champion && need > maxChampions) need = maxChampions;
      if (inKind.isEmpty) {
        if (need > 0) _impossible = true;
        continue;
      }
      if (need > maxNeed) maxNeed = need;
      for (var k = 0; k < inKind.length; k++) {
        _cards.add(inKind[k]);
        _need.add(need);
        _last.add(k == inKind.length - 1);
        _must.add(filter.must.contains(inKind[k].id));
      }
    }
    for (final c in pool) {
      if (c.elixir > maxCost) maxCost = c.elixir;
      if (c.elixir == 0) zeroCards++;
    }

    _sums = deckSize * maxCost + 1;
    _zeros = min(zeroCards, deckSize) + 1;
    _counters = maxNeed + 1;
    _allowed = [
      for (var z = 0; z < _zeros; z++)
        for (var s = 0; s < _sums; s++) filter.acceptsSum(s, z),
    ];

    final n = _cards.length;
    _ways = Float64List((n + 1) * (deckSize + 1) * _sums * _zeros * _counters);

    // Конец списка: колода должна быть полной и подходить по эликсиру.
    for (var z = 0; z < _zeros; z++) {
      for (var s = 0; s < _sums; s++) {
        if (_allowed[z * _sums + s]) _ways[_ix(n, deckSize, s, z, 0)] = 1;
      }
    }

    for (var i = n - 1; i >= 0; i--) {
      final maxC = _cards[i].kind == Kind.champion ? maxChampions : _need[i];
      final cost = _cards[i].elixir;
      for (var j = 0; j <= deckSize; j++) {
        for (var s = 0; s < _sums; s++) {
          for (var z = 0; z < _zeros; z++) {
            for (var c = 0; c <= maxC; c++) {
              var total = 0.0;
              final skipC = _nextCounter(i, c, false);
              // Обязательную карту пропустить нельзя.
              if (skipC >= 0 && !_must[i]) {
                total += _ways[_ix(i + 1, j, s, z, skipC)];
              }
              if (j < deckSize) {
                final ns = s + cost;
                final nz = z + (cost == 0 ? 1 : 0);
                if (ns < _sums && nz < _zeros) {
                  final takeC = _nextCounter(i, c, true);
                  if (takeC >= 0) {
                    total += _ways[_ix(i + 1, j + 1, ns, nz, takeC)];
                  }
                }
              }
              _ways[_ix(i, j, s, z, c)] = total;
            }
          }
        }
      }
    }
  }

  int _ix(int i, int j, int s, int z, int c) =>
      (((i * (deckSize + 1) + j) * _sums + s) * _zeros + z) * _counters + c;

  /// Сколько допустимых колод существует.
  double get total => _impossible ? 0.0 : _ways[_ix(0, 0, 0, 0, 0)];

  /// Новое значение счётчика текущего типа после решения по карте [i]
  /// или -1, если правило нарушено (мало карт типа или больше двух чемпионов).
  int _nextCounter(int i, int c, bool take) {
    final isChamp = _cards[i].kind == Kind.champion;
    var next = c;
    if (take) {
      next = c + 1;
      if (isChamp) {
        if (next > maxChampions) return -1;
      } else if (next > _need[i]) {
        next = _need[i];
      }
    }
    if (_last[i]) {
      return next < _need[i] ? -1 : 0;
    }
    return next;
  }

  /// Случайная допустимая колода или null, если таких нет.
  List<CardInfo>? sample(Random rnd) {
    if (total <= 0) return null;
    final deck = <CardInfo>[];
    var j = 0;
    var s = 0;
    var z = 0;
    var c = 0;
    for (var i = 0; i < _cards.length; i++) {
      final skipC = _nextCounter(i, c, false);
      final skipW = (skipC >= 0 && !_must[i])
          ? _ways[_ix(i + 1, j, s, z, skipC)]
          : 0.0;
      var takeW = 0.0;
      var takeC = -1;
      var ns = s;
      var nz = z;
      if (j < deckSize) {
        final cost = _cards[i].elixir;
        ns = s + cost;
        nz = z + (cost == 0 ? 1 : 0);
        if (ns < _sums && nz < _zeros) {
          takeC = _nextCounter(i, c, true);
          if (takeC >= 0) takeW = _ways[_ix(i + 1, j + 1, ns, nz, takeC)];
        }
      }
      final sum = skipW + takeW;
      if (sum <= 0) return null;
      if (rnd.nextDouble() * sum < takeW) {
        deck.add(_cards[i]);
        j++;
        s = ns;
        z = nz;
        c = takeC;
      } else {
        c = skipC;
      }
    }
    return deck.length == deckSize ? deck : null;
  }
}

DeckSampler? _cachedSampler;
String _cachedKey = '';

/// Таблица считается один раз на набор настроек, повторные нажатия
/// «Сгенерировать» с теми же настройками её переиспользуют.
DeckSampler _samplerFor(
  Map<Kind, int> counts,
  List<CardInfo> pool,
  DeckFilter filter,
) {
  final key = '${configurableKinds.map((k) => counts[k] ?? 0).join(',')}|'
      '${pool.map((c) => c.id).join(',')}|'
      '${(filter.must.toList()..sort()).join(',')}|'
      '${filter.minAvg}|${filter.maxAvg}';
  final cached = _cachedSampler;
  if (cached != null && _cachedKey == key) return cached;
  final sampler = DeckSampler(counts, pool, filter);
  _cachedSampler = sampler;
  _cachedKey = key;
  return sampler;
}

DeckResult generateDeck(
  Map<Kind, int> counts,
  Random rnd, [
  DeckFilter filter = const DeckFilter(),
]) {
  final pool = allCards.where((c) => !filter.banned.contains(c.id)).toList();

  // Если из-за исключённых карт минимум по типу не набрать, говорим об этом.
  for (final kind in configurableKinds) {
    var need = counts[kind] ?? 0;
    if (kind == Kind.champion && need > maxChampions) need = maxChampions;
    final have = pool.where((c) => c.kind == kind).length;
    if (have < need) {
      return DeckResult.fail(
        tr(
          'Не хватает карт типа «${settingLabel(kind)}»: доступно $have, '
              'а нужно минимум $need. Верните карты из исключённых или уменьшите минимум.',
          'Not enough "${settingLabel(kind)}" cards: $have available, '
              'at least $need needed. Restore excluded cards or lower the minimum.',
        ),
      );
    }
  }

  // Обязательная карта не должна быть среди исключённых.
  final poolIds = pool.map((c) => c.id).toSet();
  if (filter.must.any((id) => !poolIds.contains(id))) {
    return DeckResult.fail(_errRequired());
  }

  final deck = _samplerFor(counts, pool, filter).sample(rnd);
  if (deck != null) return DeckResult.ok(arrangeSlots(deck, rnd));

  // Не вышло: из-за эликсира или из-за самого состава?
  if (filter.limitsElixir) {
    final free = DeckFilter(banned: filter.banned, must: filter.must);
    if (_samplerFor(counts, pool, free).sample(rnd) != null) {
      return DeckResult.fail(_errNoElixir());
    }
  }
  if (filter.must.isNotEmpty) return DeckResult.fail(_errRequired());
  return DeckResult.fail(_errNoCards());
}

/// Проверка правил колоды: минимумы по типам, не больше двух чемпионов и
/// только в ячейках 2 и 3 по порядку, нет исключённых карт, средний эликсир
/// в допустимых пределах.
bool deckSatisfies(
  List<CardInfo> deck,
  Map<Kind, int> counts,
  DeckFilter filter,
) {
  if (deck.length != deckSize) return false;
  if (deck.map((c) => c.id).toSet().length != deck.length) return false;
  if (deck.any((c) => filter.banned.contains(c.id))) return false;
  final ids = deck.map((c) => c.id).toSet();
  if (filter.must.any((id) => !ids.contains(id))) return false;
  for (final kind in configurableKinds) {
    var need = counts[kind] ?? 0;
    if (kind == Kind.champion && need > maxChampions) need = maxChampions;
    if (deck.where((c) => c.kind == kind).length < need) return false;
  }
  final champSlots = <int>[
    for (var i = 0; i < deck.length; i++)
      if (deck[i].kind == Kind.champion) i,
  ];
  if (champSlots.length > maxChampions) return false;
  for (var i = 0; i < champSlots.length; i++) {
    if (champSlots[i] != championSlots[i]) return false;
  }
  return filter.accepts(deck);
}

// ---------------------------------------------------------------------------
// Приложение.
// ---------------------------------------------------------------------------
class GenerApp extends StatelessWidget {
  const GenerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Generator',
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
  final TextEditingController _requiredCtrl = TextEditingController();

  GameMode _mode = GameMode.classic;
  late List<CardInfo> _deck;

  RangeValues _elixir = RangeValues(elixirFloor, elixirCeil);
  final Set<int> _banned = {};
  final Set<int> _required = {};
  final List<List<int>> _history = [];
  String _nullsPlayerId = defaultNullsId;
  String _query = '';
  String _requiredQuery = '';
  SharedPreferences? _prefs;

  final Map<Kind, int> _counts = {
    Kind.building: 0,
    Kind.spell: 0,
    Kind.tank: 0,
    Kind.miniTank: 0,
    Kind.winCon: 0,
    Kind.champion: 0,
    Kind.support: 0,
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
    _requiredCtrl.dispose();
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
      must: _required,
      minAvg: lo <= elixirFloor + 0.001 ? 0.0 : lo,
      maxAvg: hi >= elixirCeil - 0.001 ? 99.0 : hi,
    );
  }

  bool get _elixirIsFull =>
      _round1(_elixir.start) <= elixirFloor + 0.001 &&
      _round1(_elixir.end) >= elixirCeil - 0.001;

  String get _elixirLabel {
    if (_elixirIsFull) return tr('Без ограничений', 'No limit');
    final lo = _round1(_elixir.start).toStringAsFixed(1);
    final hi = _round1(_elixir.end).toStringAsFixed(1);
    return tr('От $lo до $hi', 'From $lo to $hi');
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
      final savedRequired = (p.getStringList('required') ?? const <String>[])
          .map(int.tryParse)
          .whereType<int>()
          .where((id) => cardsById.containsKey(id) && !banned.contains(id))
          .take(deckSize)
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
      final langRu = p.getBool('langRu');

      final counts = <Kind, int>{};
      for (final k in configurableKinds) {
        counts[k] = p.getInt('count_${k.name}') ?? _counts[k]!;
      }
      final countsOk = counts.values.every((v) => v >= 0) &&
          counts.values.fold(0, (a, b) => a + b) <= deckSize &&
          (counts[Kind.champion] ?? 0) <= maxChampions;

      if (!mounted) return;
      setState(() {
        if (langRu != null) Lang.ru = langRu;
        _banned
          ..clear()
          ..addAll(banned);
        _required
          ..clear()
          ..addAll(savedRequired);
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
      await p.setStringList('required', _required.map((e) => '$e').toList());
      await p.setStringList(
        'history',
        _history.map((ids) => ids.join(',')).toList(),
      );
      await p.setString('nullsId', _nullsPlayerId);
      await p.setDouble('elixirLo', _elixir.start);
      await p.setDouble('elixirHi', _elixir.end);
      await p.setInt('mode', _mode.index);
      await p.setBool('langRu', Lang.ru);
      for (final k in configurableKinds) {
        await p.setInt('count_${k.name}', _counts[k]!);
      }
    } catch (_) {}
  }

  // ------------------------------------------------------------ генерация

  DeckResult _generate() => generateDeck(_counts, _rnd, _filter);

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

  /// Долгое нажатие на карту: заменить её любой другой картой так, чтобы
  /// колода по-прежнему подходила под все настройки. Старая карта не
  /// исключается и может выпасть снова.
  void _replaceInDeck(int index) {
    final old = _deck[index];
    final filter = _filter;
    if (!deckSatisfies(_deck, _counts, filter)) {
      _snack(
        tr(
          'Колода не подходит под текущие настройки. Нажмите «Сгенерировать».',
          'The deck no longer matches the settings. Tap "Generate".',
        ),
      );
      return;
    }
    if (_required.contains(old.id)) {
      _snack(
        tr(
          '«${old.displayName}» обязательная карта, её нельзя заменить',
          '"${old.displayName}" is a required card and cannot be swapped',
        ),
      );
      return;
    }
    final candidates = <CardInfo>[];
    for (final c in allCards) {
      if (_deck.contains(c)) continue;
      final next = List.of(_deck)..[index] = c;
      if (deckSatisfies(next, _counts, filter)) candidates.add(c);
    }
    if (candidates.isEmpty) {
      _snack(
        tr(
          'Для «${old.displayName}» нет замены, которая сохранит правила колоды',
          'No replacement for "${old.displayName}" keeps the deck rules',
        ),
      );
      return;
    }
    final replacement = candidates[_rnd.nextInt(candidates.length)];
    final oldDeck = _deck;
    setState(() => _deck = List.of(_deck)..[index] = replacement);
    _snack(
      tr(
        '«${old.displayName}» заменена на «${replacement.displayName}»',
        '"${old.displayName}" replaced with "${replacement.displayName}"',
      ),
      action: SnackBarAction(
        label: tr('Отменить', 'Undo'),
        onPressed: () => setState(() => _deck = oldDeck),
      ),
    );
  }

  void _toggleBan(CardInfo c) {
    setState(() {
      if (!_banned.remove(c.id)) {
        _banned.add(c.id);
        // Исключённая карта не может быть обязательной.
        _required.remove(c.id);
      }
    });
    _save();
  }

  void _clearBans() {
    setState(_banned.clear);
    _save();
  }

  /// Можно ли сейчас отметить карту обязательной: она не исключена, всего
  /// обязательных не больше 8, чемпионов среди них не больше двух.
  bool _canRequire(CardInfo c) {
    if (_required.contains(c.id)) return true;
    if (_banned.contains(c.id)) return false;
    if (_required.length >= deckSize) return false;
    if (c.kind == Kind.champion) {
      final champs = _required.where((id) => cardsById[id]?.kind == Kind.champion).length;
      if (champs >= maxChampions) return false;
    }
    return true;
  }

  void _toggleRequired(CardInfo c) {
    if (!_canRequire(c)) return;
    setState(() {
      if (!_required.remove(c.id)) _required.add(c.id);
    });
    _save();
  }

  void _clearRequired() {
    setState(_required.clear);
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
      if (!ok) _snack(tr('Не удалось открыть ссылку', 'Could not open the link'));
    } catch (_) {
      _snack(tr('Не удалось открыть ссылку', 'Could not open the link'));
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _link));
    _snack(tr('Ссылка скопирована', 'Link copied'));
  }

  void _setLang(bool ru) {
    setState(() => Lang.ru = ru);
    _save();
  }

  void _openSettings() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Настройки', 'Settings')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Язык', 'Language')),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Русский')),
                ButtonSegment(value: false, label: Text('English')),
              ],
              selected: {Lang.ru},
              onSelectionChanged: (s) {
                Navigator.of(ctx).pop();
                _setLang(s.first);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr('Закрыть', 'Close')),
          ),
        ],
      ),
    );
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
    final a = elixirFloor.toStringAsFixed(1);
    final b = elixirCeil.toStringAsFixed(1);
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.water_drop),
        title: Text(tr('Средний эликсир колоды', 'Deck average elixir')),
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
              tr(
                'Ползунок покрывает весь диапазон, возможный в игре: от $a до $b. ',
                'The slider covers every average possible in the game: from $a to $b. ',
              ),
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
                label: Text(tr('Без ограничений', 'No limit')),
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
        title: Text(tr('Состав колоды', 'Deck composition')),
        subtitle: Text(
          _total == 0
              ? tr('Ничего не требуется, колода из любых карт',
                  'No requirements, any cards')
              : tr('Минимумы заданы на $_total из $deckSize слотов',
                  'Minimums set for $_total of $deckSize slots'),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              tr(
                'Сколько карт каждого типа будет в колоде как минимум. '
                    'Остальные слоты добираются любыми картами.',
                'How many cards of each type the deck will have at least. '
                    'The remaining slots are filled with any cards.',
              ),
              style: const TextStyle(fontSize: 12),
            ),
          ),
          for (final kind in configurableKinds)
            _CountRow(
              label: settingLabel(kind),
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
                label: Text(tr('Сбросить всё в 0', 'Reset all to 0')),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
                  onLongPress: () => _replaceInDeck(i),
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
                    kindLabel(k),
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
    final shown = cardsSortedByName()
        .where((c) =>
            q.isEmpty ||
            c.displayName.toLowerCase().contains(q) ||
            c.name.toLowerCase().contains(q))
        .toList();
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.block),
        title: Text(tr('Исключённые карты', 'Excluded cards')),
        subtitle: Text(
          _banned.isEmpty
              ? tr('Все карты участвуют', 'All cards are in play')
              : tr('Исключено: ${_banned.length}',
                  'Excluded: ${_banned.length}'),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: tr('Поиск карты', 'Search cards'),
                isDense: true,
                border: const OutlineInputBorder(),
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
                        c.displayName,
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
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton(
                onPressed: _banned.isEmpty ? null : _clearBans,
                child: Text(tr('Вернуть все', 'Restore all')),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _requiredCard() {
    final q = _requiredQuery;
    final shown = cardsSortedByName()
        .where((c) =>
            q.isEmpty ||
            c.displayName.toLowerCase().contains(q) ||
            c.name.toLowerCase().contains(q))
        .toList();
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.push_pin),
        title: Text(tr('Обязательные карты', 'Required cards')),
        subtitle: Text(
          _required.isEmpty
              ? tr('Не заданы', 'None set')
              : tr('Выбрано: ${_required.length} из $deckSize',
                  'Selected: ${_required.length} of $deckSize'),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _requiredCtrl,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: tr('Поиск карты', 'Search cards'),
                isDense: true,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) =>
                  setState(() => _requiredQuery = v.trim().toLowerCase()),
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
                      label: Text(c.displayName),
                      selected: _required.contains(c.id),
                      showCheckmark: false,
                      selectedColor: Colors.green.shade800,
                      onSelected: _canRequire(c)
                          ? (_) => _toggleRequired(c)
                          : null,
                    ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton(
                onPressed: _required.isEmpty ? null : _clearRequired,
                child: Text(tr('Снять все', 'Clear all')),
              ),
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
      final avg = displayedElixir(averageElixir(cards)).toStringAsFixed(1);
      rows.add(
        ListTile(
          dense: true,
          title: Text(
            cards.map((c) => c.displayName).join(', '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(tr('Эликсир $avg', 'Elixir $avg')),
          trailing: const Icon(Icons.restart_alt),
          onTap: () => _restore(ids),
        ),
      );
    }
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.history),
        title: Text(tr('История', 'History')),
        subtitle: Text(
          rows.isEmpty
              ? tr('Пока пусто', 'Nothing yet')
              : tr('Последних колод: ${rows.length}',
                  'Recent decks: ${rows.length}'),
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
                child: Text(tr('Очистить историю', 'Clear history')),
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
          decoration: InputDecoration(
            labelText: tr('Мой ID для Nulls', 'My Nulls ID'),
            border: const OutlineInputBorder(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Генератор', 'Generator')),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: tr('Настройки', 'Settings'),
            onPressed: _openSettings,
          ),
        ],
      ),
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
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.water_drop, color: Colors.purpleAccent.shade100),
                const SizedBox(width: 6),
                Text(
                  tr(
                    'Средний эликсир: ${displayedElixir(_avgElixir).toStringAsFixed(1)}',
                    'Average elixir: ${displayedElixir(_avgElixir).toStringAsFixed(1)}',
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _deckView(),
            const SizedBox(height: 6),
            Text(
              tr(
                'Долгое нажатие на карту заменяет её другой.',
                'Long-press a card to swap it for another one.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.white54),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _regenerate,
              icon: const Icon(Icons.casino),
              label: Text(tr('Сгенерировать', 'Generate')),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _open,
                    icon: const Icon(Icons.open_in_new),
                    label: Text(tr('Открыть в игре', 'Open in game')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copy,
                    icon: const Icon(Icons.copy),
                    label: Text(tr('Копировать', 'Copy')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _countsCard(),
            _gap(),
            _elixirCard(),
            _gap(),
            _bannedCard(),
            _gap(),
            _requiredCard(),
            _gap(),
            _historyCard(),
            if (_mode == GameMode.nulls) ...[
              _gap(),
              _idCard(),
            ],
            const SizedBox(height: 12),
            Text(
              tr(
                'Неофициальное приложение. Clash Royale и изображения карт — '
                    'собственность Supercell.',
                'Unofficial app. Clash Royale and card images are property '
                    'of Supercell.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  final CardInfo card;
  final VoidCallback? onLongPress;
  const _CardTile({required this.card, this.onLongPress});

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
                // Капля чуть выходит за картинку к углу плитки.
                clipBehavior: Clip.none,
                children: [
                  Image.asset(
                    cardAssetPath(card),
                    fit: BoxFit.contain,
                    // Нет файла в assets — пробуем интернет, затем значок.
                    errorBuilder: (context, error, stack) => Image.network(
                      cardImageUrl(card),
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stack) => const Center(
                        child: Icon(
                          Icons.style,
                          color: Colors.black38,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -3,
                    top: -3,
                    child: _ElixirBadge(elixir: card.elixir),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 26,
              child: Center(
                child: Text(
                  card.displayName,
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

/// Картинка капли эликсира (прозрачный фон, обрезана по краям капли).
/// Если файла нет, рисуется похожая капля кодом (_DropPainter).
const String elixirDropAsset = 'assets/others/elixir.png';

/// Капля эликсира с ценой карты. У карт с переменной ценой (Mirror) вместо
/// цифры «?».
class _ElixirBadge extends StatelessWidget {
  final int elixir;
  const _ElixirBadge({required this.elixir});

  @override
  Widget build(BuildContext context) {
    final label = elixir > 0 ? '$elixir' : '?';
    const base = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w900,
      height: 1,
    );
    return SizedBox(
      width: 23,
      height: 29,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            elixirDropAsset,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) =>
                CustomPaint(painter: _DropPainter()),
          ),
          // Цифра в круглой части капли.
          Align(
            alignment: const Alignment(0, 0.25),
            child: Stack(
              children: [
                // Тёмная обводка цифры, как на каплях в игре.
                Text(
                  label,
                  style: base.copyWith(
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = 3
                      ..strokeJoin = StrokeJoin.round
                      ..color = const Color(0xFF3B0764),
                  ),
                ),
                Text(label, style: base.copyWith(color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Рисует каплю: острый верх и круглый низ.
class _DropPainter extends CustomPainter {
  Path _drop(double w, double h) {
    final r = w / 2;
    final cx = w / 2;
    final cy = h - r;
    return Path()
      ..moveTo(cx, 0)
      ..cubicTo(cx + r * 0.15, h * 0.22, w, cy - r * 0.55, w, cy)
      ..arcToPoint(Offset(0, cy), radius: Radius.circular(r), clockwise: true)
      ..cubicTo(0, cy - r * 0.55, cx - r * 0.15, h * 0.22, cx, 0)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Небольшой отступ, чтобы контур не обрезался по краям.
    canvas.save();
    canvas.translate(1, 1);
    final w = size.width - 2;
    final h = size.height - 2;
    final path = _drop(w, h);
    final rect = Rect.fromLTWH(0, 0, w, h);

    final fill = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, 0.2),
        radius: 0.95,
        colors: [Color(0xFFFF8CF5), Color(0xFFD22BE8), Color(0xFF7E1AA8)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawPath(path, fill);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF3B0764),
    );
    // Блик в левой верхней части круглой части капли.
    canvas.drawOval(
      Rect.fromLTWH(w * 0.2, h * 0.45, w * 0.18, h * 0.2),
      Paint()..color = const Color(0x66FFFFFF),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
        value == 0
            ? tr('не обязательно', 'not required')
            : tr('минимум $value в колоде', 'at least $value in the deck'),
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