// 日本赤十字社『血液事業年度報（令和7年度）』および総務省人口統計に基づく
// 「いのちをつなぐ献血ナビ」(kenketsu-navi.pages.dev) 共通の公式統計データセット。

class PrefectureStat {
  const PrefectureStat({
    required this.code,
    required this.name,
    required this.shortName,
    required this.tileLabel,
    required this.region,
    required this.tileRow,
    required this.tileCol,
    required this.donationRate,
    required this.maleRate,
    required this.femaleRate,
    required this.ageRates,
  });

  final String code;
  final String name;
  final String shortName;
  final String tileLabel;
  final String region;
  final int tileRow;
  final int tileCol;
  final double donationRate;
  final double maleRate;
  final double femaleRate;
  final Map<String, double> ageRates;

  double rateForAgeGroup(String ageGroup) => ageRates[ageGroup] ?? donationRate;

  /// 約○人に1人の献血者か（例: 4.2% -> 24）
  int oneInN(String ageGroup) {
    final r = rateForAgeGroup(ageGroup);
    if (r <= 0.1) return 100;
    return (100.0 / r).round().clamp(1, 999);
  }
}

const List<String> kAgeGroups = [
  '16〜19歳',
  '20代',
  '30代',
  '40代',
  '50代',
  '60代',
];

const double kNationalAverageRate = 5.9;

const List<PrefectureStat> kPrefectureStats = [
  PrefectureStat(code: '01', name: '北海道', shortName: '北海道', tileLabel: '北海', region: '北海道・東北', tileRow: 0, tileCol: 10, donationRate: 7.9, maleRate: 11.1, femaleRate: 4.8, ageRates: {'16〜19歳': 7.8, '20〜29歳': 7.5, '30〜39歳': 6.8, '40〜49歳': 8.0, '50〜59歳': 10.2, '60〜69歳': 6.5}),
  PrefectureStat(code: '02', name: '青森県', shortName: '青森', tileLabel: '青森', region: '北海道・東北', tileRow: 1, tileCol: 10, donationRate: 5.9, maleRate: 8.2, femaleRate: 3.6, ageRates: {'16〜19歳': 5.8, '20〜29歳': 5.9, '30〜39歳': 5.9, '40〜49歳': 6.6, '50〜59歳': 7.7, '60〜69歳': 3.7}),
  PrefectureStat(code: '03', name: '岩手県', shortName: '岩手', tileLabel: '岩手', region: '北海道・東北', tileRow: 2, tileCol: 10, donationRate: 6.2, maleRate: 8.4, femaleRate: 3.8, ageRates: {'16〜19歳': 4.2, '20〜29歳': 6.2, '30〜39歳': 6.1, '40〜49歳': 6.7, '50〜59歳': 7.9, '60〜69歳': 4.4}),
  PrefectureStat(code: '04', name: '宮城県', shortName: '宮城', tileLabel: '宮城', region: '北海道・東北', tileRow: 3, tileCol: 10, donationRate: 6.2, maleRate: 8.7, femaleRate: 3.6, ageRates: {'16〜19歳': 6.0, '20〜29歳': 5.6, '30〜39歳': 5.4, '40〜49歳': 6.4, '50〜59歳': 8.2, '60〜69歳': 4.8}),
  PrefectureStat(code: '05', name: '秋田県', shortName: '秋田', tileLabel: '秋田', region: '北海道・東北', tileRow: 2, tileCol: 9, donationRate: 6.5, maleRate: 9.3, femaleRate: 3.7, ageRates: {'16〜19歳': 4.6, '20〜29歳': 6.8, '30〜39歳': 7.0, '40〜49歳': 7.0, '50〜59歳': 8.9, '60〜69歳': 4.1}),
  PrefectureStat(code: '06', name: '山形県', shortName: '山形', tileLabel: '山形', region: '北海道・東北', tileRow: 3, tileCol: 9, donationRate: 6.5, maleRate: 8.9, femaleRate: 4.0, ageRates: {'16〜19歳': 6.1, '20〜29歳': 5.9, '30〜39歳': 6.1, '40〜49歳': 7.1, '50〜59歳': 8.9, '60〜69歳': 4.4}),
  PrefectureStat(code: '07', name: '福島県', shortName: '福島', tileLabel: '福島', region: '北海道・東北', tileRow: 4, tileCol: 10, donationRate: 6.6, maleRate: 9.5, femaleRate: 3.5, ageRates: {'16〜19歳': 4.6, '20〜29歳': 5.1, '30〜39歳': 6.2, '40〜49歳': 7.3, '50〜59歳': 9.3, '60〜69歳': 5.0}),
  PrefectureStat(code: '08', name: '茨城県', shortName: '茨城', tileLabel: '茨城', region: '関東・甲信越', tileRow: 5, tileCol: 10, donationRate: 5.7, maleRate: 7.7, femaleRate: 3.5, ageRates: {'16〜19歳': 5.4, '20〜29歳': 4.3, '30〜39歳': 4.7, '40〜49歳': 5.8, '50〜59歳': 8.1, '60〜69歳': 4.9}),
  PrefectureStat(code: '09', name: '栃木県', shortName: '栃木', tileLabel: '栃木', region: '関東・甲信越', tileRow: 5, tileCol: 9, donationRate: 7.7, maleRate: 10.3, femaleRate: 4.9, ageRates: {'16〜19歳': 11.2, '20〜29歳': 6.6, '30〜39歳': 6.6, '40〜49歳': 8.0, '50〜59歳': 10.1, '60〜69歳': 5.5}),
  PrefectureStat(code: '10', name: '群馬県', shortName: '群馬', tileLabel: '群馬', region: '関東・甲信越', tileRow: 5, tileCol: 8, donationRate: 7.2, maleRate: 9.6, femaleRate: 4.5, ageRates: {'16〜19歳': 6.8, '20〜29歳': 5.0, '30〜39歳': 5.8, '40〜49歳': 7.3, '50〜59歳': 10.4, '60〜69歳': 6.1}),
  PrefectureStat(code: '11', name: '埼玉県', shortName: '埼玉', tileLabel: '埼玉', region: '関東・甲信越', tileRow: 6, tileCol: 9, donationRate: 4.9, maleRate: 6.7, femaleRate: 3.1, ageRates: {'16〜19歳': 3.9, '20〜29歳': 3.6, '30〜39歳': 3.8, '40〜49歳': 4.9, '50〜59歳': 7.1, '60〜69歳': 4.7}),
  PrefectureStat(code: '12', name: '千葉県', shortName: '千葉', tileLabel: '千葉', region: '関東・甲信越', tileRow: 6, tileCol: 10, donationRate: 5.8, maleRate: 7.7, femaleRate: 3.6, ageRates: {'16〜19歳': 4.7, '20〜29歳': 4.5, '30〜39歳': 4.6, '40〜49歳': 5.7, '50〜59歳': 8.1, '60〜69歳': 5.3}),
  PrefectureStat(code: '13', name: '東京都', shortName: '東京', tileLabel: '東京', region: '関東・甲信越', tileRow: 7, tileCol: 10, donationRate: 6.0, maleRate: 7.8, femaleRate: 4.1, ageRates: {'16〜19歳': 5.8, '20〜29歳': 5.4, '30〜39歳': 5.0, '40〜49歳': 5.8, '50〜59歳': 7.9, '60〜69歳': 5.5}),
  PrefectureStat(code: '14', name: '神奈川県', shortName: '神奈川', tileLabel: '神奈', region: '関東・甲信越', tileRow: 8, tileCol: 10, donationRate: 5.6, maleRate: 7.6, femaleRate: 3.4, ageRates: {'16〜19歳': 4.4, '20〜29歳': 4.6, '30〜39歳': 4.4, '40〜49歳': 5.3, '50〜59歳': 7.6, '60〜69歳': 5.6}),
  PrefectureStat(code: '15', name: '新潟県', shortName: '新潟', tileLabel: '新潟', region: '関東・甲信越', tileRow: 4, tileCol: 8, donationRate: 6.9, maleRate: 9.7, femaleRate: 3.9, ageRates: {'16〜19歳': 5.2, '20〜29歳': 6.0, '30〜39歳': 5.9, '40〜49歳': 7.1, '50〜59歳': 9.5, '60〜69歳': 5.5}),
  PrefectureStat(code: '16', name: '山梨県', shortName: '山梨', tileLabel: '富山', region: '関東・甲信越', tileRow: 5, tileCol: 7, donationRate: 7.5, maleRate: 10.3, femaleRate: 4.5, ageRates: {'16〜19歳': 10.3, '20〜29歳': 5.5, '30〜39歳': 6.0, '40〜49歳': 7.3, '50〜59歳': 10.2, '60〜69歳': 6.2}),
  PrefectureStat(code: '17', name: '長野県', shortName: '長野', tileLabel: '石川', region: '関東・甲信越', tileRow: 5, tileCol: 6, donationRate: 6.2, maleRate: 8.6, femaleRate: 3.6, ageRates: {'16〜19歳': 3.8, '20〜29歳': 5.0, '30〜39歳': 5.2, '40〜49歳': 6.5, '50〜59歳': 8.7, '60〜69歳': 5.2}),
  PrefectureStat(code: '18', name: '富山県', shortName: '富山', tileLabel: '福井', region: '東海・北陸', tileRow: 6, tileCol: 6, donationRate: 6.2, maleRate: 8.8, femaleRate: 3.5, ageRates: {'16〜19歳': 6.1, '20〜29歳': 5.9, '30〜39歳': 5.6, '40〜49歳': 6.4, '50〜59歳': 8.2, '60〜69歳': 4.4}),
  PrefectureStat(code: '19', name: '石川県', shortName: '石川', tileLabel: '山梨', region: '東海・北陸', tileRow: 7, tileCol: 9, donationRate: 6.5, maleRate: 9.3, femaleRate: 3.7, ageRates: {'16〜19歳': 5.4, '20〜29歳': 5.4, '30〜39歳': 5.4, '40〜49歳': 6.7, '50〜59歳': 9.2, '60〜69歳': 5.3}),
  PrefectureStat(code: '20', name: '福井県', shortName: '福井', tileLabel: '長野', region: '東海・北陸', tileRow: 6, tileCol: 8, donationRate: 5.9, maleRate: 8.3, femaleRate: 3.5, ageRates: {'16〜19歳': 3.9, '20〜29歳': 4.7, '30〜39歳': 5.1, '40〜49歳': 6.0, '50〜59歳': 8.4, '60〜69歳': 5.3}),
  PrefectureStat(code: '21', name: '岐阜県', shortName: '岐阜', tileLabel: '岐阜', region: '東海・北陸', tileRow: 6, tileCol: 7, donationRate: 5.3, maleRate: 7.5, femaleRate: 3.1, ageRates: {'16〜19歳': 4.0, '20〜29歳': 3.6, '30〜39歳': 4.2, '40〜49歳': 5.4, '50〜59歳': 7.6, '60〜69歳': 5.1}),
  PrefectureStat(code: '22', name: '静岡県', shortName: '静岡', tileLabel: '静岡', region: '東海・北陸', tileRow: 7, tileCol: 8, donationRate: 5.8, maleRate: 8.2, femaleRate: 3.1, ageRates: {'16〜19歳': 4.4, '20〜29歳': 4.3, '30〜39歳': 4.9, '40〜49歳': 6.0, '50〜59歳': 8.2, '60〜69歳': 4.8}),
  PrefectureStat(code: '23', name: '愛知県', shortName: '愛知', tileLabel: '愛知', region: '東海・北陸', tileRow: 7, tileCol: 7, donationRate: 5.7, maleRate: 7.9, femaleRate: 3.4, ageRates: {'16〜19歳': 4.5, '20〜29歳': 4.9, '30〜39歳': 4.6, '40〜49歳': 5.7, '50〜59歳': 7.9, '60〜69歳': 5.3}),
  PrefectureStat(code: '24', name: '三重県', shortName: '三重', tileLabel: '三重', region: '東海・北陸', tileRow: 8, tileCol: 7, donationRate: 5.7, maleRate: 8.5, femaleRate: 2.8, ageRates: {'16〜19歳': 2.5, '20〜29歳': 3.9, '30〜39歳': 4.9, '40〜49歳': 6.1, '50〜59歳': 8.6, '60〜69歳': 5.0}),
  PrefectureStat(code: '25', name: '滋賀県', shortName: '滋賀', tileLabel: '滋賀', region: '近畿', tileRow: 7, tileCol: 6, donationRate: 5.8, maleRate: 8.3, femaleRate: 3.2, ageRates: {'16〜19歳': 3.9, '20〜29歳': 4.0, '30〜39歳': 4.6, '40〜49歳': 6.0, '50〜59歳': 8.6, '60〜69歳': 5.5}),
  PrefectureStat(code: '26', name: '京都府', shortName: '京都', tileLabel: '京都', region: '近畿', tileRow: 7, tileCol: 5, donationRate: 6.9, maleRate: 9.7, femaleRate: 4.1, ageRates: {'16〜19歳': 4.2, '20〜29歳': 5.7, '30〜39歳': 5.5, '40〜49歳': 6.7, '50〜59歳': 9.2, '60〜69歳': 7.1}),
  PrefectureStat(code: '27', name: '大阪府', shortName: '大阪', tileLabel: '大阪', region: '近畿', tileRow: 8, tileCol: 5, donationRate: 6.8, maleRate: 8.9, femaleRate: 4.7, ageRates: {'16〜19歳': 3.9, '20〜29歳': 5.4, '30〜39歳': 5.6, '40〜49歳': 6.7, '50〜59歳': 9.4, '60〜69歳': 6.9}),
  PrefectureStat(code: '28', name: '兵庫県', shortName: '兵庫', tileLabel: '兵庫', region: '近畿', tileRow: 7, tileCol: 4, donationRate: 6.1, maleRate: 8.6, femaleRate: 3.7, ageRates: {'16〜19歳': 3.8, '20〜29歳': 4.8, '30〜39歳': 4.9, '40〜49歳': 6.1, '50〜59歳': 8.5, '60〜69歳': 5.9}),
  PrefectureStat(code: '29', name: '奈良県', shortName: '奈良', tileLabel: '奈良', region: '近畿', tileRow: 8, tileCol: 6, donationRate: 6.0, maleRate: 8.4, femaleRate: 3.7, ageRates: {'16〜19歳': 3.4, '20〜29歳': 4.8, '30〜39歳': 5.1, '40〜49歳': 6.0, '50〜59歳': 8.2, '60〜69歳': 5.7}),
  PrefectureStat(code: '30', name: '和歌山県', shortName: '和歌山', tileLabel: '和歌', region: '近畿', tileRow: 9, tileCol: 5, donationRate: 7.4, maleRate: 10.3, femaleRate: 4.6, ageRates: {'16〜19歳': 6.2, '20〜29歳': 6.1, '30〜39歳': 6.6, '40〜49歳': 7.9, '50〜59歳': 10.0, '60〜69歳': 6.0}),
  PrefectureStat(code: '31', name: '鳥取県', shortName: '鳥取', tileLabel: '鳥取', region: '中国・四国', tileRow: 7, tileCol: 3, donationRate: 6.8, maleRate: 10.6, femaleRate: 2.9, ageRates: {'16〜19歳': 3.3, '20〜29歳': 6.0, '30〜39歳': 6.4, '40〜49歳': 7.7, '50〜59歳': 9.7, '60〜69歳': 4.8}),
  PrefectureStat(code: '32', name: '島根県', shortName: '島根', tileLabel: '島根', region: '中国・四国', tileRow: 7, tileCol: 2, donationRate: 5.5, maleRate: 8.3, femaleRate: 2.6, ageRates: {'16〜19歳': 2.5, '20〜29歳': 4.1, '30〜39歳': 4.7, '40〜49歳': 5.8, '50〜59歳': 8.8, '60〜69歳': 4.5}),
  PrefectureStat(code: '33', name: '岡山県', shortName: '岡山', tileLabel: '岡山', region: '中国・四国', tileRow: 8, tileCol: 4, donationRate: 6.4, maleRate: 9.6, femaleRate: 3.2, ageRates: {'16〜19歳': 4.1, '20〜29歳': 5.0, '30〜39歳': 5.1, '40〜49歳': 7.0, '50〜59歳': 9.4, '60〜69歳': 5.4}),
  PrefectureStat(code: '34', name: '広島県', shortName: '広島', tileLabel: '広島', region: '中国・四国', tileRow: 8, tileCol: 3, donationRate: 6.8, maleRate: 10.0, femaleRate: 3.5, ageRates: {'16〜19歳': 3.7, '20〜29歳': 5.2, '30〜39歳': 5.4, '40〜49歳': 6.8, '50〜59歳': 10.0, '60〜69歳': 6.1}),
  PrefectureStat(code: '35', name: '山口県', shortName: '山口', tileLabel: '山口', region: '中国・四国', tileRow: 8, tileCol: 2, donationRate: 6.0, maleRate: 9.3, femaleRate: 2.6, ageRates: {'16〜19歳': 3.1, '20〜29歳': 4.5, '30〜39歳': 5.3, '40〜49歳': 6.3, '50〜59歳': 8.8, '60〜69歳': 5.0}),
  PrefectureStat(code: '36', name: '徳島県', shortName: '徳島', tileLabel: '徳島', region: '中国・四国', tileRow: 10, tileCol: 3, donationRate: 6.3, maleRate: 9.8, femaleRate: 2.8, ageRates: {'16〜19歳': 2.6, '20〜29歳': 4.4, '30〜39歳': 5.4, '40〜49歳': 7.4, '50〜59歳': 9.1, '60〜69歳': 5.1}),
  PrefectureStat(code: '37', name: '香川県', shortName: '香川', tileLabel: '香川', region: '中国・四国', tileRow: 9, tileCol: 3, donationRate: 6.1, maleRate: 9.3, femaleRate: 2.8, ageRates: {'16〜19歳': 3.6, '20〜29歳': 4.3, '30〜39歳': 5.0, '40〜49歳': 6.4, '50〜59歳': 9.1, '60〜69歳': 5.5}),
  PrefectureStat(code: '38', name: '愛媛県', shortName: '愛媛', tileLabel: '愛媛', region: '中国・四国', tileRow: 9, tileCol: 2, donationRate: 6.6, maleRate: 9.6, femaleRate: 3.6, ageRates: {'16〜19歳': 4.2, '20〜29歳': 6.3, '30〜39歳': 5.9, '40〜49歳': 7.2, '50〜59歳': 9.0, '60〜69歳': 4.9}),
  PrefectureStat(code: '39', name: '高知県', shortName: '高知', tileLabel: '高知', region: '中国・四国', tileRow: 10, tileCol: 2, donationRate: 7.1, maleRate: 9.8, femaleRate: 4.3, ageRates: {'16〜19歳': 3.1, '20〜29歳': 7.0, '30〜39歳': 7.1, '40〜49歳': 8.1, '50〜59歳': 9.0, '60〜69歳': 5.2}),
  PrefectureStat(code: '40', name: '福岡県', shortName: '福岡', tileLabel: '福岡', region: '九州・沖縄', tileRow: 8, tileCol: 1, donationRate: 6.7, maleRate: 9.6, femaleRate: 3.9, ageRates: {'16〜19歳': 5.6, '20〜29歳': 5.2, '30〜39歳': 5.4, '40〜49歳': 6.9, '50〜59歳': 9.7, '60〜69歳': 5.9}),
  PrefectureStat(code: '41', name: '佐賀県', shortName: '佐賀', tileLabel: '佐賀', region: '九州・沖縄', tileRow: 8, tileCol: 0, donationRate: 7.0, maleRate: 10.2, femaleRate: 3.9, ageRates: {'16〜19歳': 3.1, '20〜29歳': 4.6, '30〜39歳': 6.2, '40〜49歳': 8.0, '50〜59歳': 10.8, '60〜69歳': 5.9}),
  PrefectureStat(code: '42', name: '長崎県', shortName: '長崎', tileLabel: '長崎', region: '九州・沖縄', tileRow: 9, tileCol: 0, donationRate: 6.8, maleRate: 10.5, femaleRate: 3.3, ageRates: {'16〜19歳': 3.6, '20〜29歳': 5.3, '30〜39歳': 6.2, '40〜49歳': 7.8, '50〜59歳': 10.1, '60〜69歳': 5.0}),
  PrefectureStat(code: '43', name: '熊本県', shortName: '熊本', tileLabel: '熊本', region: '九州・沖縄', tileRow: 10, tileCol: 0, donationRate: 7.1, maleRate: 10.7, femaleRate: 3.6, ageRates: {'16〜19歳': 5.8, '20〜29歳': 5.8, '30〜39歳': 6.0, '40〜49歳': 7.8, '50〜59歳': 10.1, '60〜69歳': 5.8}),
  PrefectureStat(code: '44', name: '大分県', shortName: '大分', tileLabel: '大分', region: '九州・沖縄', tileRow: 9, tileCol: 1, donationRate: 7.1, maleRate: 10.7, femaleRate: 3.5, ageRates: {'16〜19歳': 2.9, '20〜29歳': 4.8, '30〜39歳': 6.0, '40〜49歳': 8.1, '50〜59歳': 10.9, '60〜69歳': 5.8}),
  PrefectureStat(code: '45', name: '宮崎県', shortName: '宮崎', tileLabel: '宮崎', region: '九州・沖縄', tileRow: 10, tileCol: 1, donationRate: 6.4, maleRate: 9.3, femaleRate: 3.5, ageRates: {'16〜19歳': 3.8, '20〜29歳': 5.1, '30〜39歳': 5.6, '40〜49歳': 6.9, '50〜59歳': 9.3, '60〜69歳': 5.2}),
  PrefectureStat(code: '46', name: '鹿児島県', shortName: '鹿児島', tileLabel: '鹿児', region: '九州・沖縄', tileRow: 11, tileCol: 1, donationRate: 6.3, maleRate: 9.6, femaleRate: 3.0, ageRates: {'16〜19歳': 3.5, '20〜29歳': 5.3, '30〜39歳': 5.8, '40〜49歳': 7.1, '50〜59歳': 9.3, '60〜69歳': 4.5}),
  PrefectureStat(code: '47', name: '沖縄県', shortName: '沖縄', tileLabel: '沖縄', region: '九州・沖縄', tileRow: 11, tileCol: 0, donationRate: 5.8, maleRate: 8.8, femaleRate: 2.7, ageRates: {'16〜19歳': 3.6, '20〜29歳': 4.1, '30〜39歳': 5.4, '40〜49歳': 7.0, '50〜59歳': 8.7, '60〜69歳': 3.7}),
];

final Map<String, PrefectureStat> kPrefectureByCode = {
  for (final p in kPrefectureStats) p.code: p,
};

PrefectureStat prefectureByCode(String code) =>
    kPrefectureByCode[code] ?? kPrefectureByCode['13']!;

const Map<String, List<String>> kPopularRoomsByPrefCode = {
  '01': ['大通献血ルーム', 'アスティ献血ルーム', '新さっぽろ献血ルーム', '献血バス'],
  '04': ['AER20献血ルーム', '杜の都献血ルームAOBA', '献血バス'],
  '11': ['大宮献血ルームウエスト', '川越クレアモール献血ルーム', '越谷レイクタウン献血ルーム', '献血バス'],
  '12': ['モノレールちば駅献血ルーム', '柏献血ルーム', '津田沼献血ルーム', '献血バス'],
  '13': ['新宿西口献血ルーム', 'akiba:F献血ルーム', '有楽町献血ルーム', '渋谷ハチ公前献血ルーム', '献血バス'],
  '14': ['横浜駅東口クロスポート', '横浜Leaf献血ルーム', 'かわさきルフロン献血ルーム', '献血バス'],
  '23': ['ゲートタワー26', '栄献血ルーム', '大須万松寺献血ルーム', '献血バス'],
  '26': ['献血ルーム四条', '献血ルーム京都駅前', '献血バス'],
  '27': ['西梅田献血ルーム', '御堂筋献血ルーム', 'なんば献血ルーム', '献血バス'],
  '28': ['ミント神戸15献血ルーム', '三宮センタープラザ献血ルーム', '献血バス'],
  '34': ['献血ルーム「ピース」', '献血ルーム「もみじ」', '献血バス'],
  '40': ['おっしょい博多', 'キャナルシティ献血ルーム', '天神西通り献血ルーム', '献血バス'],
};

List<String> popularRoomsForPref(String code) =>
    kPopularRoomsByPrefCode[code] ?? const ['献血ルーム', '献血バス'];
