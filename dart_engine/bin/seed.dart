import 'dart:io';

import 'package:dart_engine/dart_engine.dart';

/// Seeds the Glyph database with sample decks and notes.
///
/// Usage:
///   dart run bin/seed.dart [db_path]
///
/// If no path is given, uses GLYPH_DB_PATH env var or ../data/glyph.db.
/// Existing decks with the same name are skipped (idempotent).

void main(List<String> args) async {
  final dbPath = args.isNotEmpty
      ? args[0]
      : Platform.environment['GLYPH_DB_PATH'] ?? '../data/glyph.db';

  print('Seeding database: $dbPath');
  final db = GlyphDatabase(dbPath);

  await _seedCurrency(db);
  await _seedCapitals(db);
  await _seedMath(db);

  await db.close();
  print('Done.');
  exit(0);
}

Future<void> _seedCurrency(GlyphDatabase db) async {
  const deckName = 'Currency';
  final existing = await db.searchDecks(deckName);
  if (existing.any((d) => d.name == deckName)) {
    print('  Deck "$deckName" already exists, skipping.');
    return;
  }

  final deckId = await db.createDeck(deckName);
  print('  Created deck "$deckName" (id=$deckId)');

  final notes = [
    (q: 'What is the currency of Japan?', o1: 'Won', o2: 'Yen', o3: 'Yuan', o4: 'Ringgit', a: 2, t: 'asia,east-asia,money', e: 'The Japanese yen is the official currency of Japan. It is the third most traded currency in the foreign exchange market.'),
    (q: 'What is the currency of the United Kingdom?', o1: 'Euro', o2: 'Pound Sterling', o3: 'Swiss Franc', o4: 'Danish Krone', a: 2, t: 'europe,western-europe,money', e: 'The pound sterling is the official currency of the United Kingdom. It is the oldest currency still in use today.'),
    (q: 'What is the currency of India?', o1: 'Rupee', o2: 'Taka', o3: 'Rupiah', o4: 'Ringgit', a: 1, t: 'asia,south-asia,money', e: 'The Indian rupee is the official currency of India. The rupee symbol was adopted in 2010.'),
    (q: 'What is the currency of Brazil?', o1: 'Peso', o2: 'Real', o3: 'Sol', o4: 'Bolivar', a: 2, t: 'south-america,latin-america,money', e: 'The Brazilian real was introduced in 1994 as part of an economic stabilization plan.'),
    (q: 'What is the currency of Russia?', o1: 'Ruble', o2: 'Hryvnia', o3: 'Tenge', o4: 'Som', a: 1, t: 'europe,eastern-europe,money', e: null),
    (q: 'What is the currency of South Korea?', o1: 'Yen', o2: 'Yuan', o3: 'Won', o4: 'Baht', a: 3, t: 'asia,east-asia,money', e: null),
    (q: 'What is the currency of Switzerland?', o1: 'Euro', o2: 'Swiss Franc', o3: 'Krone', o4: 'Pound', a: 2, t: 'europe,western-europe,money', e: null),
    (q: 'What is the currency of Australia?', o1: 'Australian Dollar', o2: 'New Zealand Dollar', o3: 'Singapore Dollar', o4: 'Hong Kong Dollar', a: 1, t: 'oceania,money', e: null),
    (q: 'What is the currency of Mexico?', o1: 'Peso', o2: 'Real', o3: 'Sol', o4: 'Guarani', a: 1, t: 'north-america,latin-america,money', e: null),
    (q: 'What is the currency of China?', o1: 'Yen', o2: 'Won', o3: 'Yuan (Renminbi)', o4: 'Ringgit', a: 3, t: 'asia,east-asia,money', e: null),
    (q: 'What is the currency of South Africa?', o1: 'Rand', o2: 'Pula', o3: 'Kwacha', o4: 'Naira', a: 1, t: 'africa,southern-africa,money', e: null),
    (q: 'What is the currency of Turkey?', o1: 'Lira', o2: 'Dinar', o3: 'Dirham', o4: 'Shekel', a: 1, t: 'europe,asia,middle-east,money', e: null),
    (q: 'What is the currency of Saudi Arabia?', o1: 'Dinar', o2: 'Riyal', o3: 'Dirham', o4: 'Rial', a: 2, t: 'asia,middle-east,money', e: null),
    (q: 'What is the currency of Thailand?', o1: 'Ringgit', o2: 'Baht', o3: 'Dong', o4: 'Kip', a: 2, t: 'asia,southeast-asia,money', e: null),
    (q: 'What is the currency of Indonesia?', o1: 'Ringgit', o2: 'Rupiah', o3: 'Rupee', o4: 'Dong', a: 2, t: 'asia,southeast-asia,money', e: null),
    (q: 'What is the currency of Poland?', o1: 'Forint', o2: 'Zloty', o3: 'Koruna', o4: 'Lev', a: 2, t: 'europe,eastern-europe,money', e: null),
    (q: 'What is the currency of Sweden?', o1: 'Krone', o2: 'Krona', o3: 'Euro', o4: 'Mark', a: 2, t: 'europe,nordics,money', e: null),
    (q: 'What is the currency of Norway?', o1: 'Krona', o2: 'Krone', o3: 'Euro', o4: 'Franc', a: 2, t: 'europe,nordics,money', e: null),
    (q: 'What is the currency of Egypt?', o1: 'Dinar', o2: 'Dirham', o3: 'Pound', o4: 'Riyal', a: 3, t: 'africa,north-africa,middle-east,money', e: null),
    (q: 'What is the currency of Argentina?', o1: 'Real', o2: 'Peso', o3: 'Sol', o4: 'Bolivar', a: 2, t: 'south-america,latin-america,money', e: null),
    (q: 'What is the currency of Vietnam?', o1: 'Baht', o2: 'Dong', o3: 'Kip', o4: 'Riel', a: 2, t: 'asia,southeast-asia,money', e: null),
    (q: 'What is the currency of Malaysia?', o1: 'Rupiah', o2: 'Ringgit', o3: 'Baht', o4: 'Peso', a: 2, t: 'asia,southeast-asia,money', e: null),
    (q: 'What is the currency of Nigeria?', o1: 'Rand', o2: 'Naira', o3: 'Cedi', o4: 'Shilling', a: 2, t: 'africa,west-africa,money', e: null),
    (q: 'What is the currency of Pakistan?', o1: 'Rupee', o2: 'Taka', o3: 'Rial', o4: 'Dinar', a: 1, t: 'asia,south-asia,money', e: null),
    (q: 'What is the currency of Philippines?', o1: 'Peso', o2: 'Rupiah', o3: 'Ringgit', o4: 'Dong', a: 1, t: 'asia,southeast-asia,money', e: null),
    (q: 'What is the currency of Chile?', o1: 'Peso', o2: 'Sol', o3: 'Real', o4: 'Guarani', a: 1, t: 'south-america,latin-america,money', e: null),
    (q: 'What is the currency of Colombia?', o1: 'Peso', o2: 'Bolivar', o3: 'Sol', o4: 'Sucre', a: 1, t: 'south-america,latin-america,money', e: null),
    (q: 'What is the currency of Ukraine?', o1: 'Ruble', o2: 'Hryvnia', o3: 'Tenge', o4: 'Leu', a: 2, t: 'europe,eastern-europe,money', e: null),
    (q: 'What is the currency of Israel?', o1: 'Shekel', o2: 'Dinar', o3: 'Dirham', o4: 'Lira', a: 1, t: 'asia,middle-east,money', e: null),
    (q: 'What is the currency of New Zealand?', o1: 'Australian Dollar', o2: 'New Zealand Dollar', o3: 'Fijian Dollar', o4: 'Samoan Tala', a: 2, t: 'oceania,money', e: null),
  ];

  for (final n in notes) {
    await db.createNote(
      deckId,
      question: n.q,
      option1: n.o1,
      option2: n.o2,
      option3: n.o3,
      option4: n.o4,
      answer: n.a,
      tags: n.t,
      explanation: n.e,
    );
  }
  print('  Added ${notes.length} currency notes.');
}

Future<void> _seedCapitals(GlyphDatabase db) async {
  const deckName = 'Capitals';
  final existing = await db.searchDecks(deckName);
  if (existing.any((d) => d.name == deckName)) {
    print('  Deck "$deckName" already exists, skipping.');
    return;
  }

  final deckId = await db.createDeck(deckName);
  print('  Created deck "$deckName" (id=$deckId)');

  final notes = [
    (q: 'What is the capital of France?', o1: 'Lyon', o2: 'Paris', o3: 'Marseille', o4: 'Nice', a: 2, t: 'europe,western-europe,city', e: 'Paris has been the capital of France since the 10th century. It is home to the Eiffel Tower and the Louvre Museum.'),
    (q: 'What is the capital of Japan?', o1: 'Osaka', o2: 'Kyoto', o3: 'Tokyo', o4: 'Hiroshima', a: 3, t: 'asia,east-asia,city', e: 'Tokyo became the capital of Japan in 1868, replacing Kyoto. It is the most populous metropolitan area in the world.'),
    (q: 'What is the capital of Australia?', o1: 'Sydney', o2: 'Melbourne', o3: 'Canberra', o4: 'Perth', a: 3, t: 'oceania,city', e: null),
    (q: 'What is the capital of Canada?', o1: 'Toronto', o2: 'Vancouver', o3: 'Ottawa', o4: 'Montreal', a: 3, t: 'north-america,city', e: 'Ottawa was chosen as the capital in 1857 by Queen Victoria. It is located on the border between Ontario and Quebec.'),
    (q: 'What is the capital of Brazil?', o1: 'Rio de Janeiro', o2: 'Sao Paulo', o3: 'Brasilia', o4: 'Salvador', a: 3, t: 'south-america,latin-america,city', e: null),
    (q: 'What is the capital of Egypt?', o1: 'Alexandria', o2: 'Cairo', o3: 'Giza', o4: 'Luxor', a: 2, t: 'africa,north-africa,city', e: null),
    (q: 'What is the capital of Kenya?', o1: 'Mombasa', o2: 'Nairobi', o3: 'Kisumu', o4: 'Nakuru', a: 2, t: 'africa,east-africa,city', e: null),
    (q: 'What is the capital of Argentina?', o1: 'Cordoba', o2: 'Buenos Aires', o3: 'Rosario', o4: 'Mendoza', a: 2, t: 'south-america,latin-america,city', e: null),
    (q: 'What is the capital of Norway?', o1: 'Bergen', o2: 'Oslo', o3: 'Trondheim', o4: 'Stavanger', a: 2, t: 'europe,nordics,city', e: null),
    (q: 'What is the capital of India?', o1: 'Mumbai', o2: 'New Delhi', o3: 'Kolkata', o4: 'Chennai', a: 2, t: 'asia,south-asia,city', e: null),
    (q: 'What is the capital of China?', o1: 'Shanghai', o2: 'Beijing', o3: 'Guangzhou', o4: 'Shenzhen', a: 2, t: 'asia,east-asia,city', e: null),
    (q: 'What is the capital of Russia?', o1: 'St. Petersburg', o2: 'Moscow', o3: 'Novosibirsk', o4: 'Kazan', a: 2, t: 'europe,eastern-europe,city', e: null),
    (q: 'What is the capital of Germany?', o1: 'Munich', o2: 'Berlin', o3: 'Hamburg', o4: 'Frankfurt', a: 2, t: 'europe,western-europe,city', e: null),
    (q: 'What is the capital of Italy?', o1: 'Milan', o2: 'Rome', o3: 'Naples', o4: 'Florence', a: 2, t: 'europe,southern-europe,city', e: null),
    (q: 'What is the capital of Spain?', o1: 'Barcelona', o2: 'Madrid', o3: 'Valencia', o4: 'Seville', a: 2, t: 'europe,southern-europe,city', e: null),
    (q: 'What is the capital of Mexico?', o1: 'Guadalajara', o2: 'Mexico City', o3: 'Monterrey', o4: 'Cancun', a: 2, t: 'north-america,latin-america,city', e: null),
    (q: 'What is the capital of South Korea?', o1: 'Busan', o2: 'Seoul', o3: 'Incheon', o4: 'Gwangju', a: 2, t: 'asia,east-asia,city', e: null),
    (q: 'What is the capital of Thailand?', o1: 'Chiang Mai', o2: 'Bangkok', o3: 'Phuket', o4: 'Pattaya', a: 2, t: 'asia,southeast-asia,city', e: null),
    (q: 'What is the capital of Indonesia?', o1: 'Jakarta', o2: 'Surabaya', o3: 'Bandung', o4: 'Medan', a: 1, t: 'asia,southeast-asia,city', e: null),
    (q: 'What is the capital of Turkey?', o1: 'Istanbul', o2: 'Ankara', o3: 'Izmir', o4: 'Bursa', a: 2, t: 'europe,asia,middle-east,city', e: null),
    (q: 'What is the capital of Saudi Arabia?', o1: 'Jeddah', o2: 'Riyadh', o3: 'Mecca', o4: 'Medina', a: 2, t: 'asia,middle-east,city', e: null),
    (q: 'What is the capital of South Africa?', o1: 'Johannesburg', o2: 'Cape Town', o3: 'Pretoria', o4: 'Durban', a: 3, t: 'africa,southern-africa,city', e: null),
    (q: 'What is the capital of Nigeria?', o1: 'Lagos', o2: 'Abuja', o3: 'Kano', o4: 'Ibadan', a: 2, t: 'africa,west-africa,city', e: null),
    (q: 'What is the capital of Pakistan?', o1: 'Karachi', o2: 'Islamabad', o3: 'Lahore', o4: 'Peshawar', a: 2, t: 'asia,south-asia,city', e: null),
    (q: 'What is the capital of Bangladesh?', o1: 'Chittagong', o2: 'Dhaka', o3: 'Khulna', o4: 'Sylhet', a: 2, t: 'asia,south-asia,city', e: null),
    (q: 'What is the capital of Vietnam?', o1: 'Ho Chi Minh City', o2: 'Hanoi', o3: 'Da Nang', o4: 'Hue', a: 2, t: 'asia,southeast-asia,city', e: null),
    (q: 'What is the capital of Philippines?', o1: 'Cebu City', o2: 'Manila', o3: 'Davao', o4: 'Quezon City', a: 2, t: 'asia,southeast-asia,city', e: null),
    (q: 'What is the capital of Malaysia?', o1: 'Kuala Lumpur', o2: 'George Town', o3: 'Johor Bahru', o4: 'Kota Kinabalu', a: 1, t: 'asia,southeast-asia,city', e: null),
    (q: 'What is the capital of Ukraine?', o1: 'Lviv', o2: 'Kyiv', o3: 'Odessa', o4: 'Kharkiv', a: 2, t: 'europe,eastern-europe,city', e: null),
    (q: 'What is the capital of Poland?', o1: 'Krakow', o2: 'Warsaw', o3: 'Gdansk', o4: 'Wroclaw', a: 2, t: 'europe,eastern-europe,city', e: null),
  ];

  for (final n in notes) {
    await db.createNote(
      deckId,
      question: n.q,
      option1: n.o1,
      option2: n.o2,
      option3: n.o3,
      option4: n.o4,
      answer: n.a,
      tags: n.t,
      explanation: n.e,
    );
  }
  print('  Added ${notes.length} capital notes.');
}

Future<void> _seedMath(GlyphDatabase db) async {
  const deckName = 'Math';
  final existing = await db.searchDecks(deckName);
  if (existing.any((d) => d.name == deckName)) {
    print('  Deck "$deckName" already exists, skipping.');
    return;
  }

  final deckId = await db.createDeck(deckName);
  print('  Created deck "$deckName" (id=$deckId)');

  final notes = [
    (
      q: r'What is the derivative of $f(x) = x^2$?',
      o1: r'$2x$',
      o2: r'$x$',
      o3: r'$x^2$',
      o4: r'$\frac{x^3}{3}$',
      a: 1,
      t: 'calculus,derivatives',
      e: r'Using the power rule: $\frac{d}{dx}[x^n] = nx^{n-1}$. So $\frac{d}{dx}[x^2] = 2x$.',
    ),
    (
      q: r'What is $\int_0^1 x^2 \, dx$?',
      o1: r'$\frac{1}{2}$',
      o2: r'$\frac{1}{3}$',
      o3: r'$\frac{1}{4}$',
      o4: r'$1$',
      a: 2,
      t: 'calculus,integrals',
      e: r'$\int_0^1 x^2 \, dx = \left[\frac{x^3}{3}\right]_0^1 = \frac{1}{3} - 0 = \frac{1}{3}$.',
    ),
    (
      q: r'Solve for $x$: $$2x + 5 = 13$$',
      o1: r'$x = 3$',
      o2: r'$x = 4$',
      o3: r'$x = 5$',
      o4: r'$x = 6$',
      a: 2,
      t: 'algebra,linear-equations',
      e: r'Subtract 5 from both sides: $2x = 8$. Divide by 2: $x = 4$.',
    ),
    (
      q: r'What is the **Pythagorean theorem**?',
      o1: r'$a^2 + b^2 = c^2$',
      o2: r'$a^2 - b^2 = c^2$',
      o3: r'$a + b = c$',
      o4: r'$a \cdot b = c$',
      a: 1,
      t: 'geometry,triangles',
      e: r'In a right triangle, the square of the hypotenuse equals the sum of squares of the other two sides: $$a^2 + b^2 = c^2$$',
    ),
    (
      q: r'What is $\sum_{n=1}^{\infty} \frac{1}{2^n}$?',
      o1: r'$1$',
      o2: r'$2$',
      o3: r'$\frac{1}{2}$',
      o4: r'Diverges',
      a: 1,
      t: 'calculus,series',
      e: r'This is a geometric series with ratio $r = \frac{1}{2}$. Sum $= \frac{a}{1-r} = \frac{1/2}{1-1/2} = 1$.',
    ),
    (
      q: r'What is the value of $\pi$ approximately?',
      o1: r'$3.14159$',
      o2: r'$2.71828$',
      o3: r'$1.61803$',
      o4: r'$1.41421$',
      a: 1,
      t: 'geometry,constants',
      e: r'$\pi \approx 3.14159$ is the ratio of a circle circumference to its diameter. $e \approx 2.71828$ is Euler number, $\phi \approx 1.61803$ is the golden ratio, and $\sqrt{2} \approx 1.41421$.',
    ),
    (
      q: 'What is the **capital** of France?',
      o1: 'Lyon',
      o2: 'Paris',
      o3: 'Marseille',
      o4: 'Nice',
      a: 2,
      t: 'geography,europe',
      e: '**Paris** has been the capital since the 10th century. It is known for the *Eiffel Tower* and the *Louvre Museum*.',
    ),
    (
      q: r"If $f(x) = \sin(x)$, what is $f'\left(\frac{\pi}{2}\right)$?",
      o1: r'$0$',
      o2: r'$1$',
      o3: r'$-1$',
      o4: r'$\frac{\pi}{2}$',
      a: 1,
      t: 'calculus,trigonometry',
      e: r"$f'(x) = \cos(x)$. So $f'\left(\frac{\pi}{2}\right) = \cos\left(\frac{\pi}{2}\right) = 0$.",
    ),
  ];

  for (final n in notes) {
    await db.createNote(
      deckId,
      question: n.q,
      option1: n.o1,
      option2: n.o2,
      option3: n.o3,
      option4: n.o4,
      answer: n.a,
      tags: n.t,
      explanation: n.e,
      contentFormat: 'markdown',
    );
  }
  print('  Added ${notes.length} math notes.');
}
