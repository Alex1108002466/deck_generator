import 'package:flutter/material.dart';

import 'lang.dart';

// ---------------------------------------------------------------------------
// ВСЕ КАРТЫ И ИХ НАЗВАНИЯ — В ЭТОМ ФАЙЛЕ.
//  * Английские названия: первый аргумент CardInfo(...) в списке allCards ниже.
//  * Русские названия: таблица cardNamesRu, ключ — последний аргумент
//    CardInfo(...) (имя картинки, например 'hog-rider').
// Если для карты нет русского названия, в русской версии показывается
// английское.
// ---------------------------------------------------------------------------

enum Kind { tank, miniTank, winCon, champion, building, spell, support }

String kindLabel(Kind k) => switch (k) {
      Kind.tank => tr('Танк', 'Tank'),
      Kind.miniTank => tr('Мини-танк', 'Mini-tank'),
      Kind.winCon => tr('Вин-кондишен', 'Win condition'),
      Kind.champion => tr('Чемпион', 'Champion'),
      Kind.building => tr('Здание', 'Building'),
      Kind.spell => tr('Заклинание', 'Spell'),
      Kind.support => tr('Поддержка', 'Support'),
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
  /// Английское название.
  final String name;
  final int id;
  final Kind kind;

  /// Стоимость в эликсире (0 — переменная, как у Mirror).
  final int elixir;

  /// Ключ для картинки (имя файла без .png) и для русского названия.
  final String key;

  const CardInfo(this.name, this.id, this.kind, this.elixir, this.key);

  /// Название на выбранном языке.
  String get displayName => Lang.ru ? (cardNamesRu[key] ?? name) : name;
}

// Картинки карт подгружаются из интернета. Если адрес изменится или
// картинка не загрузится, вместо неё показывается значок.
// Если хотите хранить картинки внутри приложения — положите их в assets/.
const String cardImageBase =
    'https://cdns3.royaleapi.com/static/img/cards/v11-a8e42334/';

String cardImageUrl(CardInfo c) => '$cardImageBase${c.key}.png';

/// Картинки лежат внутри приложения: assets/cards/<ключ>.png, где «-» в ключе
/// заменён на «_» (например, 'hog-rider' → assets/cards/hog_rider.png).
/// Если файла нет, берётся картинка из интернета (cardImageUrl).
String cardAssetPath(CardInfo c) =>
    'assets/cards/${c.key.replaceAll('-', '_')}.png';

/// Русские названия карт. Ключ — 'ключ-картинки' из списка allCards.
const Map<String, String> cardNamesRu = {
  'giant': 'Гигант',
  'pekka': 'П.Е.К.К.А.',
  'golem': 'Голем',
  'giant-skeleton': 'Гигантский скелет',
  'lava-hound': 'Адская гончая',
  'goblin-giant': 'Гоблин-гигант',
  'electro-giant': 'Электрогигант',
  'knight': 'Рыцарь',
  'valkyrie': 'Валькирия',
  'prince': 'Принц',
  'mini-pekka': 'Мини-П.Е.К.К.А.',
  'dark-prince': 'Темный принц',
  'bowler': 'Вышибала',
  'lumberjack': 'Дровосек',
  'ice-golem': 'Ледяной голем',
  'bandit': 'Бандитка',
  'royal-ghost': 'Королевский призрак',
  'mega-knight': 'Мегарыцарь',
  'fisherman': 'Рыбак',
  'elixir-golem': 'Эликсирный голем',
  'balloon': 'Шар',
  'hog-rider': 'Всадник на кабане',
  'royal-giant': 'Королевский гигант',
  'miner': 'Шахтер',
  'battle-ram': 'Боевой таран',
  'ram-rider': 'Всадница на баране',
  'wall-breakers': 'Стенобои',
  'royal-hogs': 'Королевские кабаны',
  'mortar': 'Мортира',
  'x-bow': 'Арбалет',
  'goblin-drill': 'Гоблинский бур',
  'goblin-barrel': 'Гоблинская бочка',
  'graveyard': 'Кладбище',
  'mighty-miner': 'Шустрый шахтер',
  'skeleton-king': 'Король скелетов',
  'archer-queen': 'Королева лучниц',
  'golden-knight': 'Золотой рыцарь',
  'monk': 'Монах',
  'cannon': 'Пушка',
  'goblin-hut': 'Хижина гоблинов',
  'inferno-tower': 'Адская башня',
  'bomb-tower': 'Башня-бомбежка',
  'barbarian-hut': 'Хижина варваров',
  'tesla': 'Тесла',
  'elixir-collector': 'Сборщик эликсира',
  'tombstone': 'Надгробие',
  'furnace': 'Печь',
  'goblin-cage': 'Клетка с гоблином',
  'fireball': 'Огненный шар',
  'arrows': 'Стрелы',
  'rage': 'Ярость',
  'rocket': 'Ракета',
  'freeze': 'Заморозка',
  'lightning': 'Молния',
  'zap': 'Разряд',
  'poison': 'Яд',
  'the-log': 'Бревно',
  'tornado': 'Торнадо',
  'clone': 'Клон',
  'earthquake': 'Землетрясение',
  'barbarian-barrel': 'Варварская бочка',
  'giant-snowball': 'Гигантский снежок',
  'royal-delivery': 'Королевская почта',
  'archers': 'Лучницы',
  'goblins': 'Гоблины',
  'minions': 'Миньоны',
  'witch': 'Ведьма',
  'barbarians': 'Варвары',
  'skeletons': 'Скелеты',
  'skeleton-army': 'Армия скелетов',
  'bomber': 'Подрывник',
  'musketeer': 'Мушкетер',
  'baby-dragon': 'Дракончик',
  'wizard': 'Колдун',
  'spear-goblins': 'Гоблины-копейщики',
  'minion-horde': 'Орда миньонов',
  'ice-wizard': 'Ледяной колдун',
  'guards': 'Стражи',
  'princess': 'Принцесса',
  'three-musketeers': 'Три мушкетера',
  'ice-spirit': 'Ледяной дух',
  'fire-spirit': 'Огненный дух',
  'sparky': 'Спарки',
  'inferno-dragon': 'Пламенный дракон',
  'mega-minion': 'Мегаминьон',
  'dart-goblin': 'Гоблин с дротиками',
  'goblin-gang': 'Банда гоблинов',
  'electro-wizard': 'Громовержец',
  'elite-barbarians': 'Элитные варвары',
  'hunter': 'Охотник',
  'executioner': 'Палач',
  'royal-recruits': 'Королевские рекруты',
  'night-witch': 'Ночная ведьма',
  'bats': 'Летучие мыши',
  'zappies': 'Мини-генераторы',
  'rascals': 'Разбойники',
  'cannon-cart': 'Повозка с пушкой',
  'skeleton-barrel': 'Бочка со скелетами',
  'flying-machine': 'Летучка',
  'magic-archer': 'Магический лучник',
  'electro-dragon': 'Электродракон',
  'firecracker': 'Огненная лучница',
  'battle-healer': 'Целительница-воин',
  'skeleton-dragons': 'Костяные драконы',
  'mother-witch': 'Ведьмина-бабушка',
  'electro-spirit': 'Электрический дух',
  'phoenix': 'Феникс',
  'mirror': 'Зеркало',
  'heal-spirit': 'Дух исцеления',
  'little-prince': 'Маленький принц',
  'boss-bandit': 'Главная бандитка',
  'rune-giant': 'Руническая гигантша',
  'ronin': 'Ронин',
  'goblin-demolisher': 'Гоблин-подрывник',
  'suspicious-bush': 'Подозрительный куст',
  'berserker': 'Берсеркша',
  'spirit-empress': 'Императрица духов',
  'goblinstein': 'Гоблинштейн',
  'goblin-machine': 'Гоблинская машина',
  'minion-giant': 'Миньон-гигант',
  'void': 'Бездна',
  'goblin-curse': 'Проклятие гоблинов',
  'vines': 'Лоза',
};

const List<CardInfo> allCards = [
  // Танки
  CardInfo('Giant', 26000003, Kind.tank, 5, 'giant'),
  CardInfo('P.E.K.K.A', 26000004, Kind.tank, 7, 'pekka'),
  CardInfo('Golem', 26000009, Kind.tank, 8, 'golem'),
  CardInfo('Giant Skeleton', 26000020, Kind.tank, 6, 'giant-skeleton'),
  CardInfo('Lava Hound', 26000029, Kind.tank, 7, 'lava-hound'),
  CardInfo('Goblin Giant', 26000060, Kind.tank, 6, 'goblin-giant'),
  CardInfo('Electro Giant', 26000085, Kind.tank, 7, 'electro-giant'),
  CardInfo('Mega Knight', 26000055, Kind.tank, 7, 'mega-knight'),
  CardInfo('Rune Giant', 26000101, Kind.tank, 4, 'rune-giant'),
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
  CardInfo('Fisherman', 26000061, Kind.miniTank, 3, 'fisherman'),
  CardInfo('Ronin', 26000106, Kind.miniTank, 5, 'ronin'),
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
  CardInfo('Minion Giant', 26000107, Kind.winCon, 4, 'minion-giant'),
  CardInfo('Elixir Golem', 26000067, Kind.winCon, 3, 'elixir-golem'),
  // Чемпионы
  CardInfo('Mighty Miner', 26000065, Kind.champion, 4, 'mighty-miner'),
  CardInfo('Skeleton King', 26000069, Kind.champion, 4, 'skeleton-king'),
  CardInfo('Archer Queen', 26000072, Kind.champion, 5, 'archer-queen'),
  CardInfo('Golden Knight', 26000074, Kind.champion, 4, 'golden-knight'),
  CardInfo('Monk', 26000077, Kind.champion, 5, 'monk'),
  CardInfo('Little Prince', 26000093, Kind.champion, 3, 'little-prince'),
  CardInfo('Boss Bandit', 26000103, Kind.champion, 6, 'boss-bandit'),
  CardInfo('Goblinstein', 26000099, Kind.champion, 5, 'goblinstein'),
  // Здания
  CardInfo('Cannon', 27000000, Kind.building, 3, 'cannon'),
  CardInfo('Goblin Hut', 27000001, Kind.building, 5, 'goblin-hut'),
  CardInfo('Inferno Tower', 27000003, Kind.building, 5, 'inferno-tower'),
  CardInfo('Bomb Tower', 27000004, Kind.building, 4, 'bomb-tower'),
  CardInfo('Barbarian Hut', 27000005, Kind.building, 6, 'barbarian-hut'),
  CardInfo('Tesla', 27000006, Kind.building, 4, 'tesla'),
  CardInfo('Elixir Collector', 27000007, Kind.building, 6, 'elixir-collector'),
  CardInfo('Tombstone', 27000009, Kind.building, 3, 'tombstone'),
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
  CardInfo('Void', 28000023, Kind.spell, 5, 'void'),
  CardInfo('Goblin Curse', 28000024, Kind.spell, 2, 'goblin-curse'),
  CardInfo('Vines', 28000026, Kind.spell, 3, 'vines'),
  // Поддержка
  CardInfo('Archers', 26000001, Kind.support, 3, 'archers'),
  CardInfo('Goblins', 26000002, Kind.support, 2, 'goblins'),
  CardInfo('Minions', 26000005, Kind.support, 3, 'minions'),
  CardInfo('Witch', 26000007, Kind.support, 5, 'witch'),
  CardInfo('Furnace', 27000010, Kind.support, 4, 'furnace'),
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
  CardInfo('Goblin Demolisher', 26000095, Kind.support, 4, 'goblin-demolisher'),
  CardInfo('Suspicious Bush', 26000097, Kind.support, 2, 'suspicious-bush'),
  CardInfo('Berserker', 26000102, Kind.support, 2, 'berserker'),
  CardInfo('Spirit Empress', 28000025, Kind.support, 6, 'spirit-empress'),
  CardInfo('Goblin Machine', 26000096, Kind.support, 5, 'goblin-machine'),

  // ---------------------------------------------------------------
  // Новая карта: CardInfo('English name', ID, Kind.тип, эликсир, 'ключ-картинки'),
  // и обязательно добавьте русское название в cardNamesRu выше (по ключу).
  // ---------------------------------------------------------------
];