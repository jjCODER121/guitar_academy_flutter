// Встроенная стартовая база сантехники и отопления.
// Цены — ориентировочные (сомони), мастер правит их под свой рынок.
// Дата цены при посеве = дата первого запуска.

class SeedCategory {
  final String key;
  final String ru;
  final String tg;
  const SeedCategory(this.key, this.ru, this.tg);
}

class SeedPart {
  final String cat;
  final String name;
  final String brand;
  final String model;
  final String size;
  final String purpose;
  final String unit;
  final num price; // сомони
  const SeedPart(this.cat, this.name,
      {this.brand = '', this.model = '', this.size = '', this.purpose = '', this.unit = 'шт', required this.price});
}

class SeedWork {
  final String cat;
  final String name;
  final String unit;
  final num price; // сомони

  /// Ключи категорий деталей, к которым автоматически предлагается эта работа.
  final List<String> forPartCats;

  /// Слова в названии детали, при которых предлагается эта работа
  /// (уточняет связь внутри большой категории).
  final List<String> forPartWords;
  const SeedWork(this.cat, this.name, {this.unit = 'шт', required this.price, this.forPartCats = const [], this.forPartWords = const []});
}

const seedPartCategories = <SeedCategory>[
  SeedCategory('mixer', 'Смесители', 'Омехтакунакҳо'),
  SeedCategory('ppr', 'Трубы ППР', 'Қубурҳои ППР'),
  SeedCategory('ppr_fit', 'Фитинги ППР', 'Фитингҳои ППР'),
  SeedCategory('mp', 'Металлопластик', 'Металлопластик'),
  SeedCategory('sewer', 'Канализация', 'Канализатсия'),
  SeedCategory('valve', 'Краны и вентили', 'Кранҳо ва вентилҳо'),
  SeedCategory('toilet', 'Унитазы и инсталляции', 'Унитазҳо ва инсталятсияҳо'),
  SeedCategory('sink', 'Раковины и мойки', 'Дастшӯякҳо ва моечкаҳо'),
  SeedCategory('bath', 'Ванны и душ', 'Ваннаҳо ва душ'),
  SeedCategory('heater', 'Водонагреватели', 'Обгармкунакҳо'),
  SeedCategory('radiator', 'Радиаторы', 'Радиаторҳо'),
  SeedCategory('boiler', 'Котлы отопления', 'Дегҳои гармидиҳӣ'),
  SeedCategory('pump', 'Насосы', 'Насосҳо'),
  SeedCategory('meter', 'Счётчики и фильтры', 'Ҳисобкунакҳо ва филтрҳо'),
  SeedCategory('floor', 'Тёплый пол', 'Фарши гарм'),
  SeedCategory('consum', 'Расходники', 'Маводи истеъмолӣ'),
];

const seedWorkCategories = <SeedCategory>[
  SeedCategory('w_water', 'Водоснабжение', 'Обтаъминкунӣ'),
  SeedCategory('w_sewer', 'Канализация', 'Канализатсия'),
  SeedCategory('w_fixture', 'Сантехприборы', 'Асбобҳои санитарӣ'),
  SeedCategory('w_heat', 'Отопление', 'Гармидиҳӣ'),
  SeedCategory('w_demo', 'Демонтаж', 'Демонтаж'),
  SeedCategory('w_other', 'Прочее', 'Дигар'),
];

const seedParts = <SeedPart>[
  // Смесители
  SeedPart('mixer', 'Смеситель для раковины', brand: 'Frap', model: 'F1052', size: '1/2"', purpose: 'Однорычажный, на раковину', price: 180),
  SeedPart('mixer', 'Смеситель для раковины', brand: 'Grohe', model: 'BauEdge 23328', size: '1/2"', purpose: 'Однорычажный, на раковину', price: 950),
  SeedPart('mixer', 'Смеситель для кухни', brand: 'Frap', model: 'F4052', size: '1/2"', purpose: 'Высокий излив, на мойку', price: 220),
  SeedPart('mixer', 'Смеситель для кухни', brand: 'Ledeme', model: 'L4199', size: '1/2"', purpose: 'Гибкий излив', price: 260),
  SeedPart('mixer', 'Смеситель для ванны', brand: 'Frap', model: 'F3253', size: '1/2"', purpose: 'Длинный излив, с душем', price: 320),
  SeedPart('mixer', 'Смеситель для ванны', brand: 'Grohe', model: 'Eurosmart 33300', size: '1/2"', purpose: 'Короткий излив', price: 1250),
  SeedPart('mixer', 'Смеситель для душа', brand: 'Frap', model: 'F2052', size: '1/2"', purpose: 'Настенный', price: 210),
  SeedPart('mixer', 'Душевая система', brand: 'Frap', model: 'F2401', size: '', purpose: 'Тропический душ, стойка', price: 650),
  SeedPart('mixer', 'Гигиенический душ', brand: 'Ledeme', model: 'L6505', size: '1/2"', purpose: 'Со смесителем', price: 280),
  SeedPart('mixer', 'Шланг для душа', brand: '', model: '', size: '1,5 м', purpose: 'Металлический', price: 45),
  SeedPart('mixer', 'Лейка для душа', brand: '', model: '', size: '', purpose: '3 режима', price: 40),
  SeedPart('mixer', 'Подводка гибкая для воды', brand: '', model: '', size: '1/2" 40 см', purpose: 'Гайка-гайка', price: 18),
  SeedPart('mixer', 'Подводка гибкая для воды', brand: '', model: '', size: '1/2" 60 см', purpose: 'Гайка-гайка', price: 22),
  SeedPart('mixer', 'Эксцентрик для смесителя', brand: '', model: '', size: '1/2"×3/4"', purpose: 'С отражателем, пара', unit: 'компл', price: 35),

  // Трубы ППР
  SeedPart('ppr', 'Труба ППР PN20', brand: 'Kalde', size: '20 мм', purpose: 'Холодная/горячая вода', unit: 'м', price: 7),
  SeedPart('ppr', 'Труба ППР PN20', brand: 'Kalde', size: '25 мм', purpose: 'Холодная/горячая вода', unit: 'м', price: 11),
  SeedPart('ppr', 'Труба ППР PN20', brand: 'Kalde', size: '32 мм', purpose: 'Стояк, магистраль', unit: 'м', price: 18),
  SeedPart('ppr', 'Труба ППР армированная стекловолокном', brand: 'Pilsa', size: '20 мм', purpose: 'Горячая вода, отопление', unit: 'м', price: 10),
  SeedPart('ppr', 'Труба ППР армированная стекловолокном', brand: 'Pilsa', size: '25 мм', purpose: 'Горячая вода, отопление', unit: 'м', price: 15),
  SeedPart('ppr', 'Труба ППР армированная алюминием', brand: 'Kalde', size: '32 мм', purpose: 'Отопление', unit: 'м', price: 26),

  // Фитинги ППР
  SeedPart('ppr_fit', 'Угол ППР 90°', size: '20 мм', price: 1.5),
  SeedPart('ppr_fit', 'Угол ППР 90°', size: '25 мм', price: 2.5),
  SeedPart('ppr_fit', 'Угол ППР 45°', size: '20 мм', price: 1.5),
  SeedPart('ppr_fit', 'Тройник ППР', size: '20 мм', price: 2),
  SeedPart('ppr_fit', 'Тройник ППР', size: '25 мм', price: 3),
  SeedPart('ppr_fit', 'Муфта ППР', size: '20 мм', price: 1),
  SeedPart('ppr_fit', 'Муфта ППР', size: '25 мм', price: 1.5),
  SeedPart('ppr_fit', 'Муфта ППР комбинированная ВР', size: '20×1/2"', price: 12),
  SeedPart('ppr_fit', 'Муфта ППР комбинированная НР', size: '20×1/2"', price: 14),
  SeedPart('ppr_fit', 'Водорозетка ППР', size: '20×1/2"', purpose: 'Под смеситель', price: 15),
  SeedPart('ppr_fit', 'Обвод ППР', size: '20 мм', price: 5),
  SeedPart('ppr_fit', 'Заглушка ППР', size: '20 мм', price: 1),
  SeedPart('ppr_fit', 'Кран шаровой ППР', size: '20 мм', price: 25),
  SeedPart('ppr_fit', 'Кран шаровой ППР', size: '25 мм', price: 35),
  SeedPart('ppr_fit', 'Клипса для трубы', size: '20 мм', price: 0.5),

  // Металлопластик
  SeedPart('mp', 'Труба металлопластиковая', brand: 'Valtec', size: '16 мм', unit: 'м', price: 9),
  SeedPart('mp', 'Труба металлопластиковая', brand: 'Valtec', size: '20 мм', unit: 'м', price: 13),
  SeedPart('mp', 'Угол обжимной', size: '16×16', price: 18),
  SeedPart('mp', 'Тройник обжимной', size: '16×16×16', price: 24),
  SeedPart('mp', 'Переходник обжимной ВР', size: '16×1/2"', price: 14),

  // Канализация
  SeedPart('sewer', 'Труба канализационная ПП', size: '50 мм 1 м', purpose: 'Внутренняя', price: 12),
  SeedPart('sewer', 'Труба канализационная ПП', size: '50 мм 2 м', purpose: 'Внутренняя', price: 20),
  SeedPart('sewer', 'Труба канализационная ПП', size: '110 мм 1 м', purpose: 'Стояк, унитаз', price: 30),
  SeedPart('sewer', 'Труба канализационная ПП', size: '110 мм 2 м', purpose: 'Стояк, унитаз', price: 52),
  SeedPart('sewer', 'Отвод канализационный 45°', size: '50 мм', price: 4),
  SeedPart('sewer', 'Отвод канализационный 90°', size: '50 мм', price: 5),
  SeedPart('sewer', 'Отвод канализационный 45°', size: '110 мм', price: 12),
  SeedPart('sewer', 'Тройник канализационный 45°', size: '50 мм', price: 7),
  SeedPart('sewer', 'Тройник канализационный 45°', size: '110×50 мм', price: 18),
  SeedPart('sewer', 'Ревизия канализационная', size: '110 мм', price: 25),
  SeedPart('sewer', 'Переходник канализационный', size: '110×50 мм', price: 8),
  SeedPart('sewer', 'Гофра для унитаза', size: '110 мм', purpose: 'Удлинённая', price: 25),
  SeedPart('sewer', 'Сифон для раковины', brand: 'Ani Plast', size: '1 1/4"×40', price: 35),
  SeedPart('sewer', 'Сифон для мойки', brand: 'Ani Plast', size: '3 1/2"×40/50', purpose: 'С переливом', price: 55),
  SeedPart('sewer', 'Сифон для ванны', brand: 'Ani Plast', size: '1 1/2"×40/50', purpose: 'Обвязка с переливом', price: 75),
  SeedPart('sewer', 'Трап душевой', brand: 'Viega', size: '50 мм', purpose: 'С гидрозатвором', price: 180),
  SeedPart('sewer', 'Обратный клапан канализационный', size: '110 мм', price: 140),

  // Краны и вентили
  SeedPart('valve', 'Кран шаровой', brand: 'Valtec', model: 'Base', size: '1/2"', purpose: 'Бабочка ВР-ВР', price: 30),
  SeedPart('valve', 'Кран шаровой', brand: 'Valtec', model: 'Base', size: '3/4"', purpose: 'Ручка ВР-ВР', price: 45),
  SeedPart('valve', 'Кран шаровой', brand: 'Valtec', model: 'Base', size: '1"', purpose: 'Ручка ВР-ВР', price: 75),
  SeedPart('valve', 'Кран шаровой угловой', size: '1/2"×1/2"', purpose: 'Подключение прибора', price: 28),
  SeedPart('valve', 'Кран для стиральной машины', size: '1/2"×3/4"', purpose: 'С выходом под шланг', price: 32),
  SeedPart('valve', 'Обратный клапан', size: '1/2"', price: 25),
  SeedPart('valve', 'Редуктор давления', brand: 'Valtec', size: '1/2"', price: 210),
  SeedPart('valve', 'Предохранительный клапан', size: '1/2"', purpose: 'Для водонагревателя', price: 30),

  // Унитазы и инсталляции
  SeedPart('toilet', 'Унитаз-компакт', brand: 'Santek', model: 'Бриз', purpose: 'Косой выпуск', price: 1100),
  SeedPart('toilet', 'Унитаз-компакт', brand: 'Cersanit', model: 'Parva', purpose: 'Горизонтальный выпуск', price: 1350),
  SeedPart('toilet', 'Унитаз подвесной', brand: 'Cersanit', model: 'Carina', purpose: 'Безободковый', price: 1500),
  SeedPart('toilet', 'Инсталляция для унитаза', brand: 'Grohe', model: 'Rapid SL', purpose: 'С кнопкой', unit: 'компл', price: 2800),
  SeedPart('toilet', 'Инсталляция для унитаза', brand: 'Alcaplast', model: 'A100', purpose: 'Без кнопки', unit: 'компл', price: 1600),
  SeedPart('toilet', 'Чаша «Генуя» (напольная)', brand: '', purpose: 'Турецкий унитаз', price: 450),
  SeedPart('toilet', 'Бачок пластиковый', purpose: 'Верхний/нижний', price: 180),
  SeedPart('toilet', 'Арматура для бачка', brand: 'Ani Plast', purpose: 'Сливная + наливная', unit: 'компл', price: 85),
  SeedPart('toilet', 'Сиденье для унитаза', purpose: 'Микролифт', price: 170),
  SeedPart('toilet', 'Крепёж для унитаза', unit: 'компл', price: 15),

  // Раковины и мойки
  SeedPart('sink', 'Раковина с пьедесталом', brand: 'Santek', size: '55 см', price: 650),
  SeedPart('sink', 'Раковина накладная', brand: 'Cersanit', size: '50 см', purpose: 'На тумбу', price: 700),
  SeedPart('sink', 'Мойка кухонная нержавейка', size: '50×80', purpose: 'Накладная', price: 300),
  SeedPart('sink', 'Мойка кухонная врезная', brand: 'Granula', size: '50×78', purpose: 'Кварц', price: 1400),
  SeedPart('sink', 'Тумба с раковиной', size: '60 см', purpose: 'Комплект', unit: 'компл', price: 1800),

  // Ванны и душ
  SeedPart('bath', 'Ванна акриловая', brand: 'Triton', size: '170×70', price: 2400),
  SeedPart('bath', 'Ванна стальная', brand: 'Виз', size: '150×70', price: 1600),
  SeedPart('bath', 'Ножки для ванны', unit: 'компл', price: 120),
  SeedPart('bath', 'Душевой поддон', size: '90×90', purpose: 'Акрил', price: 850),
  SeedPart('bath', 'Душевая кабина', size: '90×90', purpose: 'Полный комплект', unit: 'компл', price: 4200),
  SeedPart('bath', 'Шторка для ванны стеклянная', size: '80 см', price: 1300),
  SeedPart('bath', 'Полотенцесушитель водяной', size: '50×60', purpose: 'Нержавейка', price: 650),

  // Водонагреватели
  SeedPart('heater', 'Водонагреватель накопительный', brand: 'Ariston', size: '50 л', purpose: 'Вертикальный', price: 2300),
  SeedPart('heater', 'Водонагреватель накопительный', brand: 'Ariston', size: '80 л', purpose: 'Вертикальный', price: 2700),
  SeedPart('heater', 'Водонагреватель накопительный', brand: 'Thermex', size: '100 л', purpose: 'Вертикальный', price: 3000),
  SeedPart('heater', 'Водонагреватель проточный', brand: 'Atmor', size: '5 кВт', purpose: 'Кран', price: 550),
  SeedPart('heater', 'Газовая колонка', brand: 'Bosch', model: 'Therm 4000', size: '10 л/мин', price: 3800),

  // Радиаторы
  SeedPart('radiator', 'Радиатор алюминиевый (секция)', brand: 'Royal Thermo', size: '500 мм', purpose: 'Межосевое 500', unit: 'секц', price: 75),
  SeedPart('radiator', 'Радиатор биметаллический (секция)', brand: 'Rifar', size: '500 мм', purpose: 'Межосевое 500', unit: 'секц', price: 110),
  SeedPart('radiator', 'Радиатор стальной панельный', brand: 'Kermi', size: '22 500×1000', price: 1600),
  SeedPart('radiator', 'Кран Маевского', size: '1/2"', price: 10),
  SeedPart('radiator', 'Комплект пробок для радиатора', size: '1/2"', unit: 'компл', price: 45),
  SeedPart('radiator', 'Кронштейн для радиатора', price: 8),
  SeedPart('radiator', 'Кран радиаторный угловой', brand: 'Valtec', size: '1/2"', price: 55),
  SeedPart('radiator', 'Термоголовка', brand: 'Danfoss', model: 'RAE', purpose: 'К терморегулятору', price: 230),

  // Котлы
  SeedPart('boiler', 'Котёл газовый настенный двухконтурный', brand: 'Baxi', model: 'Eco Four 24', size: '24 кВт', price: 9500),
  SeedPart('boiler', 'Котёл газовый настенный двухконтурный', brand: 'Navien', model: 'Deluxe 24K', size: '24 кВт', price: 8200),
  SeedPart('boiler', 'Котёл электрический', brand: 'Эван', size: '9 кВт', price: 4300),
  SeedPart('boiler', 'Котёл твердотопливный', brand: '', size: '20 кВт', purpose: 'Уголь/дрова', price: 6500),
  SeedPart('boiler', 'Бак расширительный', brand: 'Reflex', size: '18 л', purpose: 'Отопление', price: 380),
  SeedPart('boiler', 'Группа безопасности котла', size: '1"', unit: 'компл', price: 290),
  SeedPart('boiler', 'Дымоход коаксиальный', size: '60/100', unit: 'компл', price: 550),

  // Насосы
  SeedPart('pump', 'Насос циркуляционный', brand: 'Grundfos', model: 'UPS 25-40', size: '180 мм', price: 1400),
  SeedPart('pump', 'Насос циркуляционный', brand: 'Wilo', model: 'Star-RS 25/4', size: '180 мм', price: 1250),
  SeedPart('pump', 'Насос повышения давления', brand: 'Grundfos', model: 'UPA 15-90', price: 2100),
  SeedPart('pump', 'Насосная станция', brand: 'Aquario', model: 'ADP-255A', size: '24 л', price: 2600),

  // Счётчики и фильтры
  SeedPart('meter', 'Счётчик воды', brand: 'Valtec', size: '1/2"', purpose: 'Хол./гор.', price: 150),
  SeedPart('meter', 'Фильтр грубой очистки', size: '1/2"', purpose: 'Косой', price: 35),
  SeedPart('meter', 'Фильтр магистральный', brand: 'Аквафор', size: '10"', purpose: 'Колба с картриджем', price: 220),
  SeedPart('meter', 'Фильтр под мойку', brand: 'Аквафор', model: 'Кристалл', purpose: '3 ступени', unit: 'компл', price: 650),
  SeedPart('meter', 'Манометр', size: '0–10 бар', price: 40),
  SeedPart('meter', 'Коллектор с кранами', size: '3/4"×4 выхода', unit: 'компл', price: 420),

  // Тёплый пол
  SeedPart('floor', 'Труба для тёплого пола PEX-a', brand: 'Rehau', size: '16×2,0', unit: 'м', price: 12),
  SeedPart('floor', 'Коллектор тёплого пола', brand: 'Valtec', size: '4 контура', unit: 'компл', price: 1800),
  SeedPart('floor', 'Смесительный узел тёплого пола', brand: 'Valtec', model: 'Combi', unit: 'компл', price: 2200),
  SeedPart('floor', 'Теплоизоляция (пенополистирол)', size: '30 мм', unit: 'м²', price: 18),
  SeedPart('floor', 'Демпферная лента', unit: 'м', price: 2),

  // Расходники
  SeedPart('consum', 'Лён сантехнический', unit: 'уп', price: 8),
  SeedPart('consum', 'Паста уплотнительная', brand: 'Unipak', unit: 'уп', price: 25),
  SeedPart('consum', 'ФУМ-лента', unit: 'шт', price: 4),
  SeedPart('consum', 'Герметик силиконовый санитарный', unit: 'шт', price: 30),
  SeedPart('consum', 'Дюбель-гвоздь', size: '6×40', unit: 'уп', price: 15),
  SeedPart('consum', 'Хомут металлический с резиной', size: '1/2"', price: 6),
  SeedPart('consum', 'Хомут канализационный', size: '110 мм', price: 9),
  SeedPart('consum', 'Теплоизоляция для труб', size: '22 мм', unit: 'м', price: 3),
  SeedPart('consum', 'Шпилька сантехническая', size: '10×200', price: 6),
];

const seedWorks = <SeedWork>[
  // Водоснабжение
  SeedWork('w_water', 'Прокладка трубы ППР (до 25 мм)', unit: 'м', price: 15, forPartCats: ['ppr'], forPartWords: ['20 мм', '25 мм']),
  SeedWork('w_water', 'Прокладка трубы ППР (32 мм и более)', unit: 'м', price: 22, forPartWords: ['32 мм']),
  SeedWork('w_water', 'Прокладка металлопластиковой трубы', unit: 'м', price: 15, forPartCats: ['mp'], forPartWords: ['металлопласт']),
  SeedWork('w_water', 'Пайка соединения ППР', unit: 'шт', price: 5, forPartCats: ['ppr_fit']),
  SeedWork('w_water', 'Вывод точки водоснабжения', unit: 'точка', price: 80),
  SeedWork('w_water', 'Установка шарового крана', unit: 'шт', price: 30, forPartCats: ['valve'], forPartWords: ['кран']),
  SeedWork('w_water', 'Установка счётчика воды', unit: 'шт', price: 80, forPartWords: ['счётчик']),
  SeedWork('w_water', 'Установка фильтра грубой очистки', unit: 'шт', price: 40, forPartWords: ['фильтр грубой']),
  SeedWork('w_water', 'Установка магистрального фильтра', unit: 'шт', price: 70, forPartWords: ['фильтр магистральный']),
  SeedWork('w_water', 'Установка фильтра под мойку', unit: 'шт', price: 120, forPartWords: ['фильтр под мойку']),
  SeedWork('w_water', 'Установка редуктора давления', unit: 'шт', price: 60, forPartWords: ['редуктор']),
  SeedWork('w_water', 'Сборка коллектора', unit: 'шт', price: 200, forPartWords: ['коллектор с кранами']),
  SeedWork('w_water', 'Штробление стены под трубу', unit: 'м', price: 20),
  SeedWork('w_water', 'Установка насосной станции', unit: 'шт', price: 300, forPartWords: ['насосная станция']),
  SeedWork('w_water', 'Установка насоса повышения давления', unit: 'шт', price: 150, forPartWords: ['повышения давления']),

  // Канализация
  SeedWork('w_sewer', 'Прокладка канализации 50 мм', unit: 'м', price: 20, forPartWords: ['50 мм 1 м', '50 мм 2 м']),
  SeedWork('w_sewer', 'Прокладка канализации 110 мм', unit: 'м', price: 35, forPartWords: ['110 мм 1 м', '110 мм 2 м']),
  SeedWork('w_sewer', 'Вывод точки канализации', unit: 'точка', price: 70),
  SeedWork('w_sewer', 'Замена стояка канализации', unit: 'этаж', price: 450),
  SeedWork('w_sewer', 'Установка трапа', unit: 'шт', price: 200, forPartWords: ['трап']),
  SeedWork('w_sewer', 'Установка сифона', unit: 'шт', price: 40, forPartWords: ['сифон']),
  SeedWork('w_sewer', 'Прочистка засора', unit: 'шт', price: 120),

  // Сантехприборы
  SeedWork('w_fixture', 'Установка смесителя', unit: 'шт', price: 80, forPartCats: ['mixer'], forPartWords: ['смеситель']),
  SeedWork('w_fixture', 'Установка душевой системы', unit: 'шт', price: 200, forPartWords: ['душевая система']),
  SeedWork('w_fixture', 'Установка гигиенического душа', unit: 'шт', price: 100, forPartWords: ['гигиенический']),
  SeedWork('w_fixture', 'Установка унитаза-компакта', unit: 'шт', price: 200, forPartWords: ['унитаз-компакт']),
  SeedWork('w_fixture', 'Установка инсталляции с подвесным унитазом', unit: 'компл', price: 550, forPartWords: ['инсталляция', 'подвесной']),
  SeedWork('w_fixture', 'Установка чаши «Генуя»', unit: 'шт', price: 250, forPartWords: ['генуя']),
  SeedWork('w_fixture', 'Ремонт/замена арматуры бачка', unit: 'шт', price: 70, forPartWords: ['арматура для бачка']),
  SeedWork('w_fixture', 'Установка раковины', unit: 'шт', price: 150, forPartCats: ['sink'], forPartWords: ['раковина']),
  SeedWork('w_fixture', 'Установка тумбы с раковиной', unit: 'шт', price: 250, forPartWords: ['тумба']),
  SeedWork('w_fixture', 'Установка кухонной мойки', unit: 'шт', price: 150, forPartWords: ['мойка кухонная']),
  SeedWork('w_fixture', 'Установка ванны', unit: 'шт', price: 350, forPartWords: ['ванна']),
  SeedWork('w_fixture', 'Установка душевого поддона', unit: 'шт', price: 300, forPartWords: ['поддон']),
  SeedWork('w_fixture', 'Сборка душевой кабины', unit: 'шт', price: 600, forPartWords: ['душевая кабина']),
  SeedWork('w_fixture', 'Установка шторки', unit: 'шт', price: 150, forPartWords: ['шторка']),
  SeedWork('w_fixture', 'Установка полотенцесушителя', unit: 'шт', price: 180, forPartWords: ['полотенцесушитель']),
  SeedWork('w_fixture', 'Установка накопительного водонагревателя', unit: 'шт', price: 250, forPartWords: ['накопительный']),
  SeedWork('w_fixture', 'Установка проточного водонагревателя', unit: 'шт', price: 120, forPartWords: ['проточный']),
  SeedWork('w_fixture', 'Установка газовой колонки', unit: 'шт', price: 400, forPartWords: ['газовая колонка']),
  SeedWork('w_fixture', 'Подключение стиральной машины', unit: 'шт', price: 100, forPartWords: ['стиральной']),
  SeedWork('w_fixture', 'Подключение посудомоечной машины', unit: 'шт', price: 120),

  // Отопление
  SeedWork('w_heat', 'Установка радиатора', unit: 'шт', price: 200, forPartWords: ['радиатор стальной']),
  SeedWork('w_heat', 'Сборка секционного радиатора', unit: 'секц', price: 15, forPartWords: ['секция']),
  SeedWork('w_heat', 'Установка терморегулятора/термоголовки', unit: 'шт', price: 50, forPartWords: ['термоголовка', 'кран радиаторный']),
  SeedWork('w_heat', 'Монтаж газового котла', unit: 'шт', price: 1200, forPartWords: ['котёл газовый']),
  SeedWork('w_heat', 'Монтаж электрического котла', unit: 'шт', price: 800, forPartWords: ['котёл электрический']),
  SeedWork('w_heat', 'Монтаж твердотопливного котла', unit: 'шт', price: 1500, forPartWords: ['твердотопливный']),
  SeedWork('w_heat', 'Обвязка котла', unit: 'компл', price: 900, forPartCats: ['boiler']),
  SeedWork('w_heat', 'Установка циркуляционного насоса', unit: 'шт', price: 200, forPartWords: ['циркуляционный']),
  SeedWork('w_heat', 'Установка расширительного бака', unit: 'шт', price: 100, forPartWords: ['расширительный']),
  SeedWork('w_heat', 'Монтаж дымохода', unit: 'компл', price: 300, forPartWords: ['дымоход']),
  SeedWork('w_heat', 'Укладка тёплого пола', unit: 'м²', price: 45, forPartWords: ['тёплого пола pex', 'для тёплого пола']),
  SeedWork('w_heat', 'Монтаж коллектора тёплого пола', unit: 'компл', price: 450, forPartWords: ['коллектор тёплого', 'смесительный узел']),
  SeedWork('w_heat', 'Опрессовка системы', unit: 'система', price: 250),
  SeedWork('w_heat', 'Заполнение и запуск системы отопления', unit: 'система', price: 300),
  SeedWork('w_heat', 'Промывка системы отопления', unit: 'система', price: 500),

  // Демонтаж
  SeedWork('w_demo', 'Демонтаж унитаза', unit: 'шт', price: 60),
  SeedWork('w_demo', 'Демонтаж ванны', unit: 'шт', price: 120),
  SeedWork('w_demo', 'Демонтаж раковины', unit: 'шт', price: 40),
  SeedWork('w_demo', 'Демонтаж смесителя', unit: 'шт', price: 25),
  SeedWork('w_demo', 'Демонтаж радиатора', unit: 'шт', price: 80),
  SeedWork('w_demo', 'Демонтаж старых труб', unit: 'м', price: 8),

  // Прочее
  SeedWork('w_other', 'Выезд мастера', unit: 'выезд', price: 50),
  SeedWork('w_other', 'Консультация и замер', unit: 'шт', price: 50),
  SeedWork('w_other', 'Вынос мусора', unit: 'мешок', price: 10),
  SeedWork('w_other', 'Срочный вызов (выходные/ночь)', unit: 'выезд', price: 150),
];

/// Стандартные названия комнат для быстрого выбора.
const defaultRoomNamesRu = ['Санузел', 'Ванная', 'Туалет', 'Кухня', 'Котельная', 'Прихожая', 'Комната', 'Двор'];
const defaultRoomNamesTg = ['Ҳаммом', 'Ваннахона', 'Ҳоҷатхона', 'Ошхона', 'Дегхона', 'Даҳлез', 'Ҳуҷра', 'Ҳавлӣ'];

/// Типовые дополнительные расходы.
const defaultExpensesRu = ['Доставка материалов', 'Такси/транспорт', 'Вывоз мусора', 'Аренда инструмента', 'Подъём на этаж'];
