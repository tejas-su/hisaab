/// The curated words the *More* sheet offers as ready-made categories: a tap saves the entry
/// and makes the category on first use (FR-AD-9 AC-8, D226).
///
/// Words that already belong to a built-in category are left out, so one kind of spending is
/// never split across two categories (BR-11); typing one points to its built-in instead.
abstract final class ReadyMadeCategories {
  /// Curated icon keys that overlap a built-in, mapped to that built-in's key.
  static const Map<String, String> overlaps = <String, String>{
    'eating_out': 'food',
    'snacks': 'food',
    'vegetables': 'food',
    'fruit': 'food',
    'milk': 'food',
    'fuel': 'travel',
    'auto': 'travel',
    'cab': 'travel',
    'bike': 'travel',
    'car': 'travel',
    'metro': 'travel',
    'train': 'travel',
    'parking': 'travel',
    'trip': 'travel',
    'medicine': 'health',
    'cleaning': 'home',
    'laundry': 'home',
    'repair': 'home',
    'plants': 'home',
    'gaming': 'fun',
    'movies': 'fun',
    'recharge': 'bills',
  };

  // why: the domain can't import the icon sheet's groups (presentation), so their order is
  // mirrored here; a test keeps the two in step.
  static const List<(String, List<String>)> _sheet = <(String, List<String>)>[
    ('food', <String>['groceries', 'vegetables', 'fruit', 'milk', 'chai', 'coffee', 'snacks', 'eating_out']),
    ('habits', <String>['cigarettes', 'beer', 'cold_drink', 'drinks', 'sweets', 'gaming', 'cards', 'lottery', 'paan', 'hookah']),
    ('around', <String>['fuel', 'auto', 'cab', 'bike', 'car', 'metro', 'train', 'parking', 'trip']),
    ('home', <String>['kids', 'school', 'family', 'pet', 'cleaning', 'laundry', 'repair', 'plants']),
    ('care', <String>['medicine', 'gym', 'yoga', 'salon', 'prayer', 'giving', 'gift', 'wedding']),
    ('things', <String>['clothes', 'shoes', 'jewellery', 'phone', 'recharge', 'movies', 'books', 'tag']),
  ];

  /// The ready-made words in the icon sheet's groups and order; empty groups are dropped.
  static final List<(String, List<String>)> groups = <(String, List<String>)>[
    for (final (String group, List<String> keys) in _sheet)
      if (keys.any(_offered)) (group, keys.where(_offered).toList()),
  ];

  static bool _offered(String key) => key != 'tag' && !overlaps.containsKey(key);
}
