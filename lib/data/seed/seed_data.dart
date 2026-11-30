// Стартовый каталог. Цены условные (сомони) — мастер правит их под свой рынок.
import '../../domain/enums.dart';

class SeedCategory {
  final String key, ru, tg;
  const SeedCategory(this.key, this.ru, this.tg);
}

class SeedItem {
  final ItemKind kind;
  final String cat, name, brand, model, size, purpose, unit;
  final num part, service; // сомони
  final bool taxi;
  const SeedItem(this.cat, this.name,
      {this.kind = ItemKind.part,
      this.brand = '',
      this.model = '',
      this.size = '',
      this.purpose = '',
      this.unit = 'шт',
      this.part = 0,
      this.service = 0,
      this.taxi = false});
}

const seedCategories = <SeedCategory>[
  SeedCategory('pipes', 'Трубы', 'Қубурҳо'),
  SeedCategory('fittings', 'Фитинги', 'Фитингҳо'),
  SeedCategory('valves', 'Краны', 'Кранҳо'),
  SeedCategory('mixers', 'Смесители', 'Омехтакунакҳо'),
  SeedCategory('heaters', 'Водонагреватели', 'Обгармкунакҳо'),
  SeedCategory('floor', 'Тёплый пол', 'Фарши гарм'),
  SeedCategory('heating', 'Отопление', 'Гармидиҳӣ'),
  SeedCategory('sewer', 'Сифоны и канализация', 'Сифонҳо ва канализатсия'),
  SeedCategory('hoses', 'Подводки', 'Шлангҳои пайвасткунанда'),
  SeedCategory('fixtures', 'Сантехприборы', 'Асбобҳои санитарӣ'),
  SeedCategory('works', 'Работы', 'Корҳо'),
  SeedCategory('extras', 'Доп. расходы', 'Хароҷоти иловагӣ'),
];

const seedItems = <SeedItem>[
  // Трубы
  SeedItem('pipes', 'Труба ППР Ø20 PN20', brand: 'Pro Aqua', size: 'Ø20', purpose: 'холодная и горячая вода', unit: 'м', part: 10, service: 15),
  SeedItem('pipes', 'Труба ППР Ø25 PN20', brand: 'Pro Aqua', size: 'Ø25', purpose: 'стояк, магистраль', unit: 'м', part: 16, service: 18),
  SeedItem('pipes', 'Труба ППР Ø32 PN20', brand: 'Pro Aqua', size: 'Ø32', purpose: 'ввод, магистраль', unit: 'м', part: 26, service: 22),
  SeedItem('pipes', 'Труба ППР армированная Ø20', brand: 'Kalde', size: 'Ø20', purpose: 'горячая вода, отопление', unit: 'м', part: 14, service: 15),
  SeedItem('pipes', 'Труба металлопластиковая Ø16', brand: 'Valtec', size: 'Ø16', purpose: 'разводка воды', unit: 'м', part: 12, service: 15),
  SeedItem('pipes', 'Труба канализационная Ø50', size: 'Ø50', purpose: 'внутренняя канализация', unit: 'м', part: 14, service: 20),
  SeedItem('pipes', 'Труба канализационная Ø110', size: 'Ø110', purpose: 'стояк, унитаз', unit: 'м', part: 32, service: 35),

  // Фитинги
  SeedItem('fittings', 'Фитинги ППР Ø20', size: 'Ø20', purpose: 'уголки 90°, муфты, тройники', unit: 'компл', part: 120),
  SeedItem('fittings', 'Угол ППР 90°', size: 'Ø20', purpose: 'поворот трубы', part: 2, service: 5),
  SeedItem('fittings', 'Тройник ППР', size: 'Ø20', purpose: 'отвод', part: 3, service: 5),
  SeedItem('fittings', 'Муфта комбинированная ВР', size: 'Ø20×1/2″', purpose: 'переход на резьбу', part: 14, service: 5),
  SeedItem('fittings', 'Водорозетка ППР', size: 'Ø20×1/2″', purpose: 'под смеситель', part: 18, service: 10),

  // Краны
  SeedItem('valves', 'Шаровой кран 1/2″', brand: 'Bugatti', size: '1/2″', purpose: 'латунь, ручка-рычаг', part: 55, service: 20),
  SeedItem('valves', 'Шаровой кран 3/4″', brand: 'Valtec', size: '3/4″', purpose: 'латунь, бабочка, ввод', part: 80, service: 25),
  SeedItem('valves', 'Шаровой кран 1″', brand: 'Valtec', size: '1″', purpose: 'ввод в дом', part: 120, service: 30),
  SeedItem('valves', 'Кран угловой 1/2″', size: '1/2″×1/2″', purpose: 'подключение прибора', part: 30, service: 15),
  SeedItem('valves', 'Кран для стиральной машины', size: '1/2″×3/4″', purpose: 'с выходом под шланг', part: 35, service: 20),
  SeedItem('valves', 'Обратный клапан 1/2″', size: '1/2″', purpose: 'защита от обратного тока', part: 25, service: 15),
  SeedItem('valves', 'Редуктор давления 1/2″', brand: 'Valtec', size: '1/2″', purpose: 'защита сантехники', part: 210, service: 60),

  // Смесители
  SeedItem('mixers', 'Смеситель для ванны', brand: 'Grohe', model: 'Eurosmart', purpose: 'однорычажный, с душем', part: 950, service: 120),
  SeedItem('mixers', 'Смеситель для мойки', brand: 'Frap', purpose: 'высокий излив', part: 320, service: 100),
  SeedItem('mixers', 'Смеситель для раковины', brand: 'Frap', purpose: 'однорычажный', part: 180, service: 80),
  SeedItem('mixers', 'Смеситель для душа', brand: 'Frap', purpose: 'настенный', part: 210, service: 90),
  SeedItem('mixers', 'Гигиенический душ', brand: 'Ledeme', purpose: 'со смесителем', part: 280, service: 100),
  SeedItem('mixers', 'Душевая система', brand: 'Frap', purpose: 'тропический душ, стойка', part: 650, service: 200),

  // Водонагреватели
  SeedItem('heaters', 'Водонагреватель 50 л', brand: 'Thermex', model: 'ERS 50 V', purpose: '1,5 кВт, вертикальный', part: 1500, service: 250),
  SeedItem('heaters', 'Водонагреватель 80 л', brand: 'Thermex', model: 'ERS 80 V', purpose: '1,5 кВт, вертикальный', part: 1850, service: 250),
  SeedItem('heaters', 'Водонагреватель 100 л', brand: 'Ariston', purpose: '2 кВт, вертикальный', part: 2600, service: 280),
  SeedItem('heaters', 'Проточный водонагреватель', brand: 'Atmor', size: '5 кВт', purpose: 'на кран', part: 550, service: 120),
  SeedItem('heaters', 'Группа безопасности', size: '1/2″', purpose: 'клапан для бойлера', part: 45, service: 20),

  // Тёплый пол
  SeedItem('floor', 'Тёплый пол водяной', size: 'PEX Ø16', purpose: 'труба PEX Ø16, шаг 15 см', unit: 'м²', part: 85, service: 60),
  SeedItem('floor', 'Коллектор тёплого пола', brand: 'Valtec', size: '4 контура', purpose: 'с расходомерами', unit: 'компл', part: 1800, service: 400),
  SeedItem('floor', 'Смесительный узел', brand: 'Valtec', model: 'Combi', purpose: 'насос и термоклапан', unit: 'компл', part: 2200, service: 300),
  SeedItem('floor', 'Теплоизоляция', size: '30 мм', purpose: 'пенополистирол', unit: 'м²', part: 18, service: 8),

  // Отопление
  SeedItem('heating', 'Радиатор биметаллический', brand: 'Rifar', size: '500 мм', purpose: 'одна секция', unit: 'секц', part: 110, service: 25),
  SeedItem('heating', 'Котёл газовый 24 кВт', brand: 'Navien', model: 'Deluxe', purpose: 'двухконтурный', part: 8200, service: 1200),
  SeedItem('heating', 'Насос циркуляционный', brand: 'Grundfos', model: 'UPS 25-40', purpose: 'отопление', part: 1400, service: 200),
  SeedItem('heating', 'Бак расширительный 18 л', brand: 'Reflex', purpose: 'отопление', part: 380, service: 100),
  SeedItem('heating', 'Кран Маевского', size: '1/2″', purpose: 'спуск воздуха', part: 10, service: 10),

  // Сифоны и канализация
  SeedItem('sewer', 'Сифон для мойки', size: '1 1/2″', purpose: 'с переливом', part: 60, service: 40),
  SeedItem('sewer', 'Сифон для раковины', size: '1 1/4″', purpose: 'бутылочный', part: 40, service: 30),
  SeedItem('sewer', 'Обвязка для ванны', size: '1 1/2″', purpose: 'слив-перелив', part: 75, service: 60),
  SeedItem('sewer', 'Гофра для унитаза', size: 'Ø110', purpose: 'удлинённая', part: 25, service: 20),
  SeedItem('sewer', 'Трап душевой', brand: 'Viega', size: 'Ø50', purpose: 'с гидрозатвором', part: 180, service: 150),

  // Подводки
  SeedItem('hoses', 'Гибкая подводка', size: '60 см', purpose: 'нерж. оплётка', part: 25),
  SeedItem('hoses', 'Гибкая подводка', size: '40 см', purpose: 'нерж. оплётка', part: 20),
  SeedItem('hoses', 'Шланг для душа', size: '1,5 м', purpose: 'металлический', part: 45, service: 10),
  SeedItem('hoses', 'Подводка для газа', size: '1 м', purpose: 'сильфонная', part: 60, service: 20),

  // Сантехприборы
  SeedItem('fixtures', 'Унитаз-компакт', brand: 'Santek', purpose: 'косой выпуск', part: 1100, service: 200),
  SeedItem('fixtures', 'Инсталляция с подвесным унитазом', brand: 'Grohe', purpose: 'с кнопкой', unit: 'компл', part: 4200, service: 550),
  SeedItem('fixtures', 'Раковина с пьедесталом', brand: 'Santek', size: '55 см', part: 650, service: 150),
  SeedItem('fixtures', 'Ванна акриловая', brand: 'Triton', size: '170×70', part: 2400, service: 350),
  SeedItem('fixtures', 'Счётчик воды', brand: 'Valtec', size: '1/2″', part: 150, service: 80),
  SeedItem('fixtures', 'Фильтр грубой очистки', size: '1/2″', purpose: 'косой', part: 35, service: 30),

  // Работы (только цена услуги)
  SeedItem('works', 'Замена шарового крана', kind: ItemKind.work, purpose: 'без стоимости детали', service: 30),
  SeedItem('works', 'Замена смесителя', kind: ItemKind.work, purpose: 'демонтаж старого и установка', service: 100),
  SeedItem('works', 'Вывод точки водоснабжения', kind: ItemKind.work, unit: 'точка', service: 80),
  SeedItem('works', 'Вывод точки канализации', kind: ItemKind.work, unit: 'точка', service: 70),
  SeedItem('works', 'Штробление стены под трубу', kind: ItemKind.work, unit: 'м', service: 20),
  SeedItem('works', 'Демонтаж старых труб', kind: ItemKind.work, unit: 'м', service: 8),
  SeedItem('works', 'Демонтаж унитаза', kind: ItemKind.work, service: 60),
  SeedItem('works', 'Опрессовка системы', kind: ItemKind.work, unit: 'компл', service: 250),
  SeedItem('works', 'Прочистка засора', kind: ItemKind.work, service: 120),
  SeedItem('works', 'Подключение стиральной машины', kind: ItemKind.work, service: 100),
  SeedItem('works', 'Выезд мастера', kind: ItemKind.work, unit: 'рейс', service: 50),

  // Доп. расходы
  SeedItem('extras', 'Такси до базара и обратно', kind: ItemKind.extra, purpose: 'закупка материалов', unit: 'рейс', part: 40, taxi: true),
  SeedItem('extras', 'Расходные материалы', kind: ItemKind.extra, purpose: 'лента ФУМ, крепёж, герметик', unit: 'компл', part: 50),
  SeedItem('extras', 'Доставка материалов', kind: ItemKind.extra, unit: 'рейс', part: 60),
  SeedItem('extras', 'Вывоз мусора', kind: ItemKind.extra, unit: 'рейс', part: 50),
];

const defaultRoomsRu = ['Ванная', 'Кухня', 'Туалет', 'Котельная', 'Комната', 'Двор', 'Дополнительные расходы'];
const defaultRoomsTg = ['Ваннахона', 'Ошхона', 'Ҳоҷатхона', 'Дегхона', 'Ҳуҷра', 'Ҳавлӣ', 'Хароҷоти иловагӣ'];
