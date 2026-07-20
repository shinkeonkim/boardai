import 'splendor_state.dart';
import 'token_color.dart';

/// 스플랜더의 카드/노블 카탈로그.
///
/// **이 데이터는 실제 스플랜더 세트의 카드 90장과 노블 10장을 그대로
/// 재현하지 않습니다.** Space Cowboys/Asmodee 의 실물 카드 데이터는
/// 저작권 대상이며, 정확한 카드 스캔이 확보되기 전까지는 규칙 로직을
/// 검증하기 위한 대표성 있는 합성 데이터를 사용합니다.
///
/// 특징:
///  - 레벨별 카드 수 (40 / 30 / 20) 와 총합 90 유지
/// - 색 다양성 유지 (각 레벨에서 5색 보너스 균등 분포)
/// - 비용 총합과 프레스티지 범위가 실제 스플랜더와 유사
/// - 노블 10장, 각 3~4색 조건
class SplendorCatalog {
  const SplendorCatalog._();

  static final List<CardInfo> _cards = _generateCards();
  static final List<NobleInfo> _nobles = _generateNobles();

  static List<CardInfo> allCards() => List<CardInfo>.unmodifiable(_cards);

  static List<CardInfo> cardsByLevel(int level) =>
      _cards.where((c) => c.level == level).toList(growable: false);

  static CardInfo cardById(CardId id) => _cards.firstWhere((c) => c.id == id);

  static List<NobleInfo> allNobles() => List<NobleInfo>.unmodifiable(_nobles);

  static NobleInfo nobleById(NobleId id) =>
      _nobles.firstWhere((n) => n.id == id);

  static List<CardInfo> _generateCards() {
    final cards = <CardInfo>[];
    cards.addAll(_generateLevel1());
    cards.addAll(_generateLevel2());
    cards.addAll(_generateLevel3());
    return cards;
  }

  static List<CardInfo> _generateLevel1() {
    final result = <CardInfo>[];
    const colors = TokenColor.gems;
    for (final bonus in colors) {
      final others = colors.where((c) => c != bonus).toList();
      final costPartner1 = others[0];
      final costPartner2 = others[1];
      final costPartner3 = others[2];
      final costPartner4 = others[3];

      result.addAll(<CardInfo>[
        _c('l1_${bonus.name}_a', 1, 0, bonus, {costPartner1: 3}),
        _c('l1_${bonus.name}_b', 1, 0, bonus,
            {costPartner1: 1, costPartner2: 1, costPartner3: 1}),
        _c('l1_${bonus.name}_c', 1, 0, bonus,
            {costPartner1: 2, costPartner2: 1}),
        _c('l1_${bonus.name}_d', 1, 0, bonus,
            {costPartner2: 2, costPartner3: 2}),
        _c('l1_${bonus.name}_e', 1, 0, bonus,
            {costPartner1: 1, costPartner2: 2, costPartner4: 1}),
        _c('l1_${bonus.name}_f', 1, 0, bonus,
            {costPartner3: 3, costPartner4: 1}),
        _c('l1_${bonus.name}_g', 1, 0, bonus, {bonus: 3, costPartner4: 1}),
        _c('l1_${bonus.name}_h', 1, 1, bonus, {costPartner1: 4}),
      ]);
    }
    return result;
  }

  static List<CardInfo> _generateLevel2() {
    final result = <CardInfo>[];
    const colors = TokenColor.gems;
    for (final bonus in colors) {
      final others = colors.where((c) => c != bonus).toList();
      final p1 = others[0];
      final p2 = others[1];
      final p3 = others[2];
      final p4 = others[3];

      result.addAll(<CardInfo>[
        _c('l2_${bonus.name}_a', 2, 1, bonus, {p1: 2, p2: 3}),
        _c('l2_${bonus.name}_b', 2, 1, bonus, {p2: 2, p3: 2, p4: 2}),
        _c('l2_${bonus.name}_c', 2, 2, bonus, {p1: 5}),
        _c('l2_${bonus.name}_d', 2, 2, bonus, {p3: 3, p4: 3}),
        _c('l2_${bonus.name}_e', 2, 2, bonus, {p2: 4, bonus: 1}),
        _c('l2_${bonus.name}_f', 2, 3, bonus, {p4: 6}),
      ]);
    }
    return result;
  }

  static List<CardInfo> _generateLevel3() {
    final result = <CardInfo>[];
    const colors = TokenColor.gems;
    for (final bonus in colors) {
      final others = colors.where((c) => c != bonus).toList();
      final p1 = others[0];
      final p2 = others[1];
      final p3 = others[2];
      final p4 = others[3];

      result.addAll(<CardInfo>[
        _c('l3_${bonus.name}_a', 3, 3, bonus, {p1: 3, p2: 3, p3: 5}),
        _c('l3_${bonus.name}_b', 3, 4, bonus, {p4: 7}),
        _c('l3_${bonus.name}_c', 3, 4, bonus, {p1: 3, p2: 6, p3: 3}),
        _c('l3_${bonus.name}_d', 3, 5, bonus, {p4: 7, bonus: 3}),
      ]);
    }
    return result;
  }

  static List<NobleInfo> _generateNobles() {
    return const <NobleInfo>[
      NobleInfo(
        id: 'n_wg_b',
        prestige: 3,
        requirement: {
          TokenColor.white: 3,
          TokenColor.green: 3,
          TokenColor.blue: 3
        },
      ),
      NobleInfo(
        id: 'n_rk_b',
        prestige: 3,
        requirement: {
          TokenColor.red: 3,
          TokenColor.black: 3,
          TokenColor.blue: 3
        },
      ),
      NobleInfo(
        id: 'n_wr_g',
        prestige: 3,
        requirement: {
          TokenColor.white: 3,
          TokenColor.red: 3,
          TokenColor.green: 3
        },
      ),
      NobleInfo(
        id: 'n_gk_r',
        prestige: 3,
        requirement: {
          TokenColor.green: 3,
          TokenColor.black: 3,
          TokenColor.red: 3
        },
      ),
      NobleInfo(
        id: 'n_bk_w',
        prestige: 3,
        requirement: {
          TokenColor.blue: 3,
          TokenColor.black: 3,
          TokenColor.white: 3
        },
      ),
      NobleInfo(
        id: 'n_wr',
        prestige: 3,
        requirement: {TokenColor.white: 4, TokenColor.red: 4},
      ),
      NobleInfo(
        id: 'n_bg',
        prestige: 3,
        requirement: {TokenColor.blue: 4, TokenColor.green: 4},
      ),
      NobleInfo(
        id: 'n_kw',
        prestige: 3,
        requirement: {TokenColor.black: 4, TokenColor.white: 4},
      ),
      NobleInfo(
        id: 'n_gr',
        prestige: 3,
        requirement: {TokenColor.green: 4, TokenColor.red: 4},
      ),
      NobleInfo(
        id: 'n_kb',
        prestige: 3,
        requirement: {TokenColor.black: 4, TokenColor.blue: 4},
      ),
    ];
  }

  static CardInfo _c(
    String id,
    int level,
    int prestige,
    TokenColor bonus,
    Map<TokenColor, int> cost,
  ) =>
      CardInfo(
          id: id, level: level, prestige: prestige, cost: cost, bonus: bonus);
}
