/// Display copy only. Do not feed these strings to the conversation engine.
typedef AiBoardDisplayCopy = ({String title, String description});

AiBoardDisplayCopy localizeAiBoardInvite({
  required String uiLanguage,
  required String slot,
  required int revision,
  required String callLocale,
  required String title,
  required String opener,
  bool available = true,
  bool decorateTitle = true,
}) {
  final ui = _language(uiLanguage);
  final native = _language(callLocale);
  final values = _copy[slot];
  final row = values == null || revision < 0 ? null : values[revision % values.length];
  // Strip only a known server decoration, and localize it independently.
  final prefixEnd = title.indexOf(' | ');
  final undecorated = !available && prefixEnd >= 0 &&
          _limits.values.contains(title.substring(0,prefixEnd))
      ? title.substring(prefixEnd + 3)
      : title;
  final known = row != null && undecorated == row[0];
  final variant = values == null || revision < 0 ? null : _extra[ui]?[slot]?[revision % values.length];
  final AiBoardDisplayCopy selected = !known
      ? (title: undecorated, description: opener)
      : ui == 'ko'
          ? (title: row[2], description: row[3])
          : ui == native
              ? (title: row[0], description: row[1])
              : variant ?? (title: row[4], description: row[5]);
  return available || !decorateTitle
      ? selected
      : (title: (_limits[ui] ?? _limits['en']!) + ' | ' + selected.title, description: selected.description);
}
String _language(String locale) => locale.split(RegExp('[-_]')).first.toLowerCase();
const _limits = {
  'ko': '이용 한도 도달', 'en': 'Time limit reached',
  'ja': '利用時間上限', 'es': 'Límite de tiempo alcanzado',
  'fr': 'Limite de temps atteinte', 'pt': 'Limite de tempo atingido',
};
const _copy = <String,List<List<String>>>{
  'ko-01': [
    ['한국 시장에서 뭐부터 먹어볼까요?', '시장에 들어서면 제일 먼저 어떤 음식이 눈에 들어와요?', '한국 시장에서 뭐부터 먹어볼까요?', '시장에 들어서면 제일 먼저 어떤 음식이 눈에 들어와요?', 'What would you try first at a Korean market?', 'When you walk into a market, what food catches your eye first?'],
    ['동네 빵집에서 고르는 첫 메뉴', '처음 가 본 빵집에서는 어떤 빵부터 골라요?', '동네 빵집에서 고르는 첫 메뉴', '처음 가 본 빵집에서는 어떤 빵부터 골라요?', 'The first thing you pick at a neighborhood bakery', 'What bread would you try first at a bakery you hadn\'t been to before?'],
    ['매운 음식, 어디까지 먹어봤어요?', '지금까지 먹어 본 음식 중에 뭐가 제일 매웠어요?', '매운 음식, 어디까지 먹어봤어요?', '지금까지 먹어 본 음식 중에 뭐가 제일 매웠어요?', 'How spicy have you gone?', 'What\'s the spiciest thing you\'ve ever eaten?'],
  ],
  'ko-02': [
    ['대구에서 반나절, 어디 갈까요?', '대구에 반나절만 있다면 시장에 갈래요, 산책할래요?', '대구에서 반나절, 어디 갈까요?', '대구에 반나절만 있다면 시장에 갈래요, 산책할래요?', 'Where would you spend half a day in Daegu?', 'If you only had half a day in Daegu, would you visit a market or go for a walk?'],
    ['처음 가는 동네에서 길 묻기', '길을 잃으면 누구한테 어떻게 말을 걸어요?', '처음 가는 동네에서 길 묻기', '길을 잃으면 누구한테 어떻게 말을 걸어요?', 'Asking for directions in an unfamiliar neighborhood', 'If you got lost, who would you ask for help, and what would you say?'],
    ['비 오는 날 떠나는 당일치기', '비 오는 날 하루가 비면 어디 가고 싶어요?', '비 오는 날 떠나는 당일치기', '비 오는 날 하루가 비면 어디 가고 싶어요?', 'A rainy-day trip', 'If you had a rainy day free, where would you like to go?'],
  ],
  'ko-03': [
    ['요즘 본 것 중 다시 보고 싶은 장면', '최근 본 드라마나 영상 중에 기억에 남는 장면이 있어요?', '요즘 본 것 중 다시 보고 싶은 장면', '최근 본 드라마나 영상 중에 기억에 남는 장면이 있어요?', 'A scene you\'d like to watch again', 'Is there a scene from a show or video you\'ve seen lately that stuck with you?'],
    ['추천하고 싶은 노래 한 곡', '누군가에게 노래 하나만 추천한다면 뭐예요?', '추천하고 싶은 노래 한 곡', '누군가에게 노래 하나만 추천한다면 뭐예요?', 'One song you\'d recommend', 'If you could recommend just one song, what would it be?'],
    ['아무 계획 없는 주말', '이번 주말에 아무 계획도 없다면 뭐 하고 싶어요?', '아무 계획 없는 주말', '이번 주말에 아무 계획도 없다면 뭐 하고 싶어요?', 'A weekend with no plans', 'What would you like to do if you had no plans this weekend?'],
  ],
  'ko-04': [
    ['하루 중 가장 좋았던 10분', '오늘 가장 좋았던 순간을 하나만 꼽는다면요?', '하루 중 가장 좋았던 10분', '오늘 가장 좋았던 순간을 하나만 꼽는다면요?', 'The best ten minutes of your day', 'If you had to pick one favorite moment from today, what would it be?'],
    ['한 달 쉬면 가장 먼저 할 일', '한 달 동안 쉬어도 된다면 첫날엔 뭘 할래요?', '한 달 쉬면 가장 먼저 할 일', '한 달 동안 쉬어도 된다면 첫날엔 뭘 할래요?', 'The first thing you\'d do with a month off', 'If you had a whole month off, what would you do on your first day?'],
    ['예전에는 몰랐던 소소한 재미', '요즘 새로 재미를 붙인 일이 있어요?', '예전에는 몰랐던 소소한 재미', '요즘 새로 재미를 붙인 일이 있어요?', 'A little pleasure you only recently discovered', 'Is there anything you\'ve been enjoying lately that you didn\'t before?'],
  ],
  'ko-05': [
    ['가까운 사람에게 해주고 싶은 한마디', '누군가에게 건네고 싶은 말이 있다면, 이름은 말하지 않아도 돼요. 어떤 말이에요?', '가까운 사람에게 해주고 싶은 한마디', '누군가에게 건네고 싶은 말이 있다면, 이름은 말하지 않아도 돼요. 어떤 말이에요?', 'Something you\'d like to tell someone close to you', 'Is there something you\'d like to tell someone? You don\'t have to say who it is.'],
    ['처음 도전했을 때 기억나는 일', '처음이라 망설였지만 해보길 잘했다고 느낀 일이 있어요?', '처음 도전했을 때 기억나는 일', '처음이라 망설였지만 해보길 잘했다고 느낀 일이 있어요?', 'Something you remember trying for the first time', 'Have you ever hesitated to try something but ended up glad you did?'],
    ['언젠가 꼭 해보고 싶은 일', '잘해야 한다는 부담이 없다면 뭘 해보고 싶어요?', '언젠가 꼭 해보고 싶은 일', '잘해야 한다는 부담이 없다면 뭘 해보고 싶어요?', 'Something you\'d love to try someday', 'If you weren\'t worried about being good at it, what would you try?'],
  ],
  'en-01': [
    ['Your perfect day off', 'If tomorrow were completely free, what would you do first?', '완벽한 하루 휴가', '내일 하루가 온전히 비어 있다면, 가장 먼저 뭘 하고 싶어요?', 'Your perfect day off', 'If tomorrow were completely free, what would you do first?'],
    ['A local place worth visiting', 'Where would you take someone visiting your town for the first time?', '우리 동네에서 가볼 만한 곳', '처음 우리 동네에 온 사람을 어디에 데려가고 싶어요?', 'A local place worth visiting', 'Where would you take someone visiting your town for the first time?'],
    ['The best thing you ate this week', 'What was the best thing you ate this week?', '이번 주에 가장 맛있게 먹은 것', '이번 주에 먹은 것 중 뭐가 제일 맛있었어요?', 'The best thing you ate this week', 'What was the best thing you ate this week?'],
  ],
  'ja-01': [
    ['初めての韓国旅行、どこへ行く？', '韓国に初めて行くなら、いちばん行ってみたい場所はどこですか？', '첫 한국 여행, 어디로 갈까요?', '한국에 처음 간다면 가장 가보고 싶은 곳은 어디예요?', 'Your first trip to Korea', 'If this were your first trip to Korea, where would you most like to go?'],
    ['旅先のおみやげ、何を選ぶ？', '旅行のおみやげは、いつも何を選びますか？', '여행 기념품, 뭘 고를까요?', '여행을 가면 보통 어떤 기념품을 골라요?', 'What souvenirs do you pick up when you travel?', 'What do you usually choose as a souvenir when you travel?'],
    ['雨の日は何をする？', '雨の日に家で過ごすなら、何をして楽しみますか？', '비 오는 날엔 뭐 하세요?', '비 오는 날 집에서 시간을 보내면 뭐 하면서 즐겨요?', 'What do you do on a rainy day?', 'What do you enjoy doing if you spend a rainy day at home?'],
  ],
  'es-01': [
    ['¿Café, paseo o siesta?', 'Si tuvieras una tarde libre, ¿qué te apetecería hacer?', '커피, 산책, 아니면 낮잠?', '한가한 오후가 생긴다면 뭐 하고 싶어요?', 'Coffee, a walk, or a nap?', 'If you had an afternoon free, what would you feel like doing?'],
    ['El plato que siempre recomiendas', '¿Qué plato de tu ciudad le recomendarías a alguien que va por primera vez?', '늘 추천하는 음식 한 가지', '우리 도시에 처음 온 사람에게 어떤 음식을 추천할래요?', 'The dish you always recommend', 'What dish from your city would you recommend to a first-time visitor?'],
    ['Un viaje sin prisas', 'Si pudieras pasar tres días en cualquier lugar, ¿adónde irías?', '여유롭게 떠나는 여행', '어디든 사흘을 보낼 수 있다면 어디에 가고 싶어요?', 'A trip without rushing', 'If you could spend three days anywhere, where would you go?'],
  ],
  'fr-01': [
    ['Une chanson qui vous rappelle un souvenir', 'Quelle chanson vous rappelle un bon souvenir ?', '추억을 떠올리게 하는 노래', '좋았던 기억을 떠올리게 하는 노래가 있나요?', 'A song that brings back a memory', 'Which song brings back a good memory for you?'],
    ['Un petit plaisir du quotidien', 'Quel petit plaisir vous met de bonne humeur ?', '일상 속 작은 즐거움', '기분을 좋게 해주는 소소한 즐거움은 뭐예요?', 'A small everyday pleasure', 'What little pleasure puts you in a good mood?'],
    ['Votre quartier idéal', 'Qu’est-ce qui compte le plus pour vous dans un quartier où vous aimeriez vivre ?', '살고 싶은 동네', '살고 싶은 동네를 고를 때 뭐가 가장 중요해요?', 'Your ideal neighborhood', 'What matters most to you in a neighborhood you\'d want to live in?'],
  ],
  'pt-01': [
    ['Um fim de semana sem pressa', 'Se você tivesse um fim de semana livre, o que faria primeiro?', '느긋하게 보내는 주말', '주말이 통째로 비어 있다면 가장 먼저 뭘 할래요?', 'A weekend with nowhere to rush', 'If you had a free weekend, what would you do first?'],
    ['Um sabor que lembra casa', 'Que comida faz você lembrar de casa?', '집이 떠오르는 맛', '어떤 음식을 먹으면 집이 생각나요?', 'A taste that reminds you of home', 'What food reminds you of home?'],
    ['O melhor passeio na sua cidade', 'Aonde você levaria alguém que está visitando sua cidade pela primeira vez?', '우리 도시에서 가장 좋은 나들이', '우리 도시에 처음 온 사람과 어디로 나들이 가고 싶어요?', 'The best outing in your city', 'Where would you take someone visiting your city for the first time?'],
  ],
};

const _extra = <String,Map<String,List<AiBoardDisplayCopy>>>{
  'ja': {
    'ko-01': [
      (title: '韓国の市場でまず何を食べる？', description: '食べたものの味や、おすすめの食べ方について話してみましょう。'),
      (title: '初めてのパン屋で選ぶパン', description: '食べたものの味や、おすすめの食べ方について話してみましょう。'),
      (title: '今まで食べた一番辛い料理', description: '食べたものの味や、おすすめの食べ方について話してみましょう。'),
    ],
    'ko-02': [
      (title: '大邱で半日、どこに行く？', description: '行きたい場所や、そこでしてみたいことを話してみましょう。'),
      (title: '知らない街での道の聞き方', description: '行きたい場所や、そこでしてみたいことを話してみましょう。'),
      (title: '雨の日の日帰り旅行', description: '行きたい場所や、そこでしてみたいことを話してみましょう。'),
    ],
    'ko-03': [
      (title: 'もう一度見たいシーン', description: '印象に残った作品や思い出を話してみましょう。'),
      (title: 'おすすめしたい一曲', description: '印象に残った作品や思い出を話してみましょう。'),
      (title: '予定のない週末', description: '普段の過ごし方や、してみたいことを話してみましょう。'),
    ],
    'ko-04': [
      (title: '一日で一番よかった10分', description: '心に残ったことや、自分ならどうするかを話してみましょう。'),
      (title: '一か月休めたらまず何をする？', description: '心に残ったことや、自分ならどうするかを話してみましょう。'),
      (title: '最近見つけた小さな楽しみ', description: '興味のあることや、新しく楽しんでいることを話してみましょう。'),
    ],
    'ko-05': [
      (title: '大切な人に伝えたい一言', description: '心に残ったことや、自分ならどうするかを話してみましょう。'),
      (title: '初めて挑戦したときの思い出', description: '心に残ったことや、自分ならどうするかを話してみましょう。'),
      (title: 'いつかやってみたいこと', description: '興味のあることや、新しく楽しんでいることを話してみましょう。'),
    ],
    'en-01': [
      (title: '理想の休日', description: '普段の過ごし方や、してみたいことを話してみましょう。'),
      (title: '地元で案内したい場所', description: '行きたい場所や、そこでしてみたいことを話してみましょう。'),
      (title: '今週一番おいしかったもの', description: '食べたものの味や、おすすめの食べ方について話してみましょう。'),
    ],
    'ja-01': [
      (title: '初めての韓国旅行', description: '行きたい場所や、そこでしてみたいことを話してみましょう。'),
      (title: '旅行のおみやげ', description: '行きたい場所や、そこでしてみたいことを話してみましょう。'),
      (title: '雨の日の楽しみ', description: '普段の過ごし方や、してみたいことを話してみましょう。'),
    ],
    'es-01': [
      (title: 'コーヒー、散歩、それとも昼寝？', description: '普段の過ごし方や、してみたいことを話してみましょう。'),
      (title: 'いつもすすめる料理', description: '食べたものの味や、おすすめの食べ方について話してみましょう。'),
      (title: 'のんびり旅をするなら', description: '行きたい場所や、そこでしてみたいことを話してみましょう。'),
    ],
    'fr-01': [
      (title: '思い出を呼び起こす一曲', description: '印象に残った作品や思い出を話してみましょう。'),
      (title: '日常の小さな楽しみ', description: '普段の過ごし方や、してみたいことを話してみましょう。'),
      (title: '理想の街', description: '普段の過ごし方や、してみたいことを話してみましょう。'),
    ],
    'pt-01': [
      (title: 'ゆったり過ごす週末', description: '普段の過ごし方や、してみたいことを話してみましょう。'),
      (title: 'ふるさとを思い出す味', description: '食べたものの味や、おすすめの食べ方について話してみましょう。'),
      (title: '地元で一番おすすめのお出かけ先', description: '行きたい場所や、そこでしてみたいことを話してみましょう。'),
    ],
  },
  'es': {
    'ko-01': [
      (title: '¿Qué probarías primero en un mercado coreano?', description: 'Habla de lo que probarías o recomendarías y de por qué.'),
      (title: 'El primer pan que elegirías en una panadería nueva', description: 'Habla de lo que probarías o recomendarías y de por qué.'),
      (title: 'Lo más picante que has probado', description: 'Habla de lo que probarías o recomendarías y de por qué.'),
    ],
    'ko-02': [
      (title: '¿Dónde pasarías medio día en Daegu?', description: 'Cuenta adónde irías y qué te gustaría hacer allí.'),
      (title: 'Cómo pedir indicaciones en un barrio desconocido', description: 'Cuenta adónde irías y qué te gustaría hacer allí.'),
      (title: 'Una escapada de un día bajo la lluvia', description: 'Cuenta adónde irías y qué te gustaría hacer allí.'),
    ],
    'ko-03': [
      (title: 'Una escena que te gustaría volver a ver', description: 'Comparte una escena, una canción o un recuerdo que te llame la atención.'),
      (title: 'Una canción para recomendar', description: 'Comparte una escena, una canción o un recuerdo que te llame la atención.'),
      (title: 'Un fin de semana sin planes', description: 'Habla de lo que harías y de cómo te gusta pasar el tiempo.'),
    ],
    'ko-04': [
      (title: 'Los mejores diez minutos del día', description: 'Comparte un recuerdo o explica qué harías en esa situación.'),
      (title: 'Lo primero que harías con un mes libre', description: 'Comparte un recuerdo o explica qué harías en esa situación.'),
      (title: 'Un pequeño placer que acabas de descubrir', description: 'Cuenta qué te interesa o qué te gustaría probar.'),
    ],
    'ko-05': [
      (title: 'Algo que te gustaría decirle a alguien cercano', description: 'Comparte un recuerdo o explica qué harías en esa situación.'),
      (title: 'Un recuerdo de la primera vez que te atreviste', description: 'Comparte un recuerdo o explica qué harías en esa situación.'),
      (title: 'Algo que te gustaría intentar algún día', description: 'Cuenta qué te interesa o qué te gustaría probar.'),
    ],
    'en-01': [
      (title: 'Tu día libre ideal', description: 'Habla de lo que harías y de cómo te gusta pasar el tiempo.'),
      (title: 'Un rincón de tu ciudad que merece una visita', description: 'Cuenta adónde irías y qué te gustaría hacer allí.'),
      (title: 'Lo más rico que comiste esta semana', description: 'Habla de lo que probarías o recomendarías y de por qué.'),
    ],
    'ja-01': [
      (title: 'Tu primer viaje a Corea', description: 'Cuenta adónde irías y qué te gustaría hacer allí.'),
      (title: 'Recuerdos de viaje', description: 'Cuenta adónde irías y qué te gustaría hacer allí.'),
      (title: 'Un día de lluvia', description: 'Habla de lo que harías y de cómo te gusta pasar el tiempo.'),
    ],
    'es-01': [
      (title: '¿Café, paseo o siesta?', description: 'Habla de lo que harías y de cómo te gusta pasar el tiempo.'),
      (title: 'El plato que siempre recomiendas', description: 'Habla de lo que probarías o recomendarías y de por qué.'),
      (title: 'Un viaje sin prisas', description: 'Cuenta adónde irías y qué te gustaría hacer allí.'),
    ],
    'fr-01': [
      (title: 'Una canción que te trae un recuerdo', description: 'Comparte una escena, una canción o un recuerdo que te llame la atención.'),
      (title: 'Un pequeño placer cotidiano', description: 'Habla de lo que harías y de cómo te gusta pasar el tiempo.'),
      (title: 'Tu barrio ideal', description: 'Habla de lo que harías y de cómo te gusta pasar el tiempo.'),
    ],
    'pt-01': [
      (title: 'Un fin de semana sin prisas', description: 'Habla de lo que harías y de cómo te gusta pasar el tiempo.'),
      (title: 'Un sabor que te recuerda a casa', description: 'Habla de lo que probarías o recomendarías y de por qué.'),
      (title: 'El mejor paseo de tu ciudad', description: 'Cuenta adónde irías y qué te gustaría hacer allí.'),
    ],
  },
  'fr': {
    'ko-01': [
      (title: 'Que goûteriez-vous en premier dans un marché coréen ?', description: 'Parlez de ce que vous goûteriez ou recommanderiez, et pourquoi.'),
      (title: 'Le premier pain à choisir dans une nouvelle boulangerie', description: 'Parlez de ce que vous goûteriez ou recommanderiez, et pourquoi.'),
      (title: 'Le plat le plus épicé que vous ayez goûté', description: 'Parlez de ce que vous goûteriez ou recommanderiez, et pourquoi.'),
    ],
    'ko-02': [
      (title: 'Où passer une demi-journée à Daegu ?', description: 'Racontez où vous iriez et ce que vous aimeriez y faire.'),
      (title: 'Demander son chemin dans un quartier inconnu', description: 'Racontez où vous iriez et ce que vous aimeriez y faire.'),
      (title: 'Une escapade d’une journée sous la pluie', description: 'Racontez où vous iriez et ce que vous aimeriez y faire.'),
    ],
    'ko-03': [
      (title: 'Une scène que vous aimeriez revoir', description: 'Partagez une scène, une chanson ou un souvenir qui vous a marqué.'),
      (title: 'Une chanson à recommander', description: 'Partagez une scène, une chanson ou un souvenir qui vous a marqué.'),
      (title: 'Un week-end sans programme', description: 'Expliquez comment vous aimez passer votre temps.'),
    ],
    'ko-04': [
      (title: 'Les dix meilleures minutes de votre journée', description: 'Partagez un souvenir ou dites ce que vous feriez dans cette situation.'),
      (title: 'Que feriez-vous d’abord avec un mois de congé ?', description: 'Partagez un souvenir ou dites ce que vous feriez dans cette situation.'),
      (title: 'Un petit plaisir découvert récemment', description: 'Parlez de ce qui vous intéresse ou de ce que vous aimeriez essayer.'),
    ],
    'ko-05': [
      (title: 'Un mot à dire à quelqu’un de proche', description: 'Partagez un souvenir ou dites ce que vous feriez dans cette situation.'),
      (title: 'Le souvenir d’une première tentative', description: 'Partagez un souvenir ou dites ce que vous feriez dans cette situation.'),
      (title: 'Quelque chose que vous aimeriez essayer un jour', description: 'Parlez de ce qui vous intéresse ou de ce que vous aimeriez essayer.'),
    ],
    'en-01': [
      (title: 'Votre journée de congé idéale', description: 'Expliquez comment vous aimez passer votre temps.'),
      (title: 'Un coin de votre ville qui vaut le détour', description: 'Racontez où vous iriez et ce que vous aimeriez y faire.'),
      (title: 'Ce que vous avez mangé de meilleur cette semaine', description: 'Parlez de ce que vous goûteriez ou recommanderiez, et pourquoi.'),
    ],
    'ja-01': [
      (title: 'Un premier voyage en Corée', description: 'Racontez où vous iriez et ce que vous aimeriez y faire.'),
      (title: 'Les souvenirs de voyage', description: 'Racontez où vous iriez et ce que vous aimeriez y faire.'),
      (title: 'Une journée de pluie', description: 'Expliquez comment vous aimez passer votre temps.'),
    ],
    'es-01': [
      (title: 'Café, promenade ou sieste ?', description: 'Expliquez comment vous aimez passer votre temps.'),
      (title: 'Le plat que vous recommandez toujours', description: 'Parlez de ce que vous goûteriez ou recommanderiez, et pourquoi.'),
      (title: 'Un voyage sans se presser', description: 'Racontez où vous iriez et ce que vous aimeriez y faire.'),
    ],
    'fr-01': [
      (title: 'Une chanson qui vous rappelle un souvenir', description: 'Partagez une scène, une chanson ou un souvenir qui vous a marqué.'),
      (title: 'Un petit plaisir du quotidien', description: 'Expliquez comment vous aimez passer votre temps.'),
      (title: 'Votre quartier idéal', description: 'Expliquez comment vous aimez passer votre temps.'),
    ],
    'pt-01': [
      (title: 'Un week-end sans se presser', description: 'Expliquez comment vous aimez passer votre temps.'),
      (title: 'Une saveur qui vous rappelle la maison', description: 'Parlez de ce que vous goûteriez ou recommanderiez, et pourquoi.'),
      (title: 'La meilleure sortie dans votre ville', description: 'Racontez où vous iriez et ce que vous aimeriez y faire.'),
    ],
  },
  'pt': {
    'ko-01': [
      (title: 'O que você provaria primeiro em um mercado coreano?', description: 'Conte o que você provaria ou recomendaria e por quê.'),
      (title: 'O primeiro pão que você escolheria numa padaria nova', description: 'Conte o que você provaria ou recomendaria e por quê.'),
      (title: 'A comida mais apimentada que você já provou', description: 'Conte o que você provaria ou recomendaria e por quê.'),
    ],
    'ko-02': [
      (title: 'Onde passar meio dia em Daegu?', description: 'Conte aonde você iria e o que gostaria de fazer lá.'),
      (title: 'Como pedir informações num bairro desconhecido', description: 'Conte aonde você iria e o que gostaria de fazer lá.'),
      (title: 'Um passeio de um dia na chuva', description: 'Conte aonde você iria e o que gostaria de fazer lá.'),
    ],
    'ko-03': [
      (title: 'Uma cena que você gostaria de rever', description: 'Compartilhe uma cena, uma música ou uma lembrança que marcou você.'),
      (title: 'Uma música para recomendar', description: 'Compartilhe uma cena, uma música ou uma lembrança que marcou você.'),
      (title: 'Um fim de semana sem planos', description: 'Conte o que você faria e como gosta de passar o tempo.'),
    ],
    'ko-04': [
      (title: 'Os melhores dez minutos do seu dia', description: 'Compartilhe uma lembrança ou conte o que faria nessa situação.'),
      (title: 'O que você faria primeiro com um mês de folga?', description: 'Compartilhe uma lembrança ou conte o que faria nessa situação.'),
      (title: 'Um pequeno prazer que você descobriu recentemente', description: 'Fale do que desperta sua curiosidade ou do que você gostaria de experimentar.'),
    ],
    'ko-05': [
      (title: 'Algo que você gostaria de dizer a alguém próximo', description: 'Compartilhe uma lembrança ou conte o que faria nessa situação.'),
      (title: 'Uma lembrança de quando você tentou algo pela primeira vez', description: 'Compartilhe uma lembrança ou conte o que faria nessa situação.'),
      (title: 'Algo que você gostaria de tentar um dia', description: 'Fale do que desperta sua curiosidade ou do que você gostaria de experimentar.'),
    ],
    'en-01': [
      (title: 'Seu dia de folga perfeito', description: 'Conte o que você faria e como gosta de passar o tempo.'),
      (title: 'Um lugar da sua cidade que vale a visita', description: 'Conte aonde você iria e o que gostaria de fazer lá.'),
      (title: 'A melhor coisa que você comeu esta semana', description: 'Conte o que você provaria ou recomendaria e por quê.'),
    ],
    'ja-01': [
      (title: 'Sua primeira viagem à Coreia', description: 'Conte aonde você iria e o que gostaria de fazer lá.'),
      (title: 'Lembranças de viagem', description: 'Conte aonde você iria e o que gostaria de fazer lá.'),
      (title: 'Um dia de chuva', description: 'Conte o que você faria e como gosta de passar o tempo.'),
    ],
    'es-01': [
      (title: 'Café, passeio ou soneca?', description: 'Conte o que você faria e como gosta de passar o tempo.'),
      (title: 'O prato que você sempre recomenda', description: 'Conte o que você provaria ou recomendaria e por quê.'),
      (title: 'Uma viagem sem pressa', description: 'Conte aonde você iria e o que gostaria de fazer lá.'),
    ],
    'fr-01': [
      (title: 'Uma música que traz uma lembrança', description: 'Compartilhe uma cena, uma música ou uma lembrança que marcou você.'),
      (title: 'Um pequeno prazer do dia a dia', description: 'Conte o que você faria e como gosta de passar o tempo.'),
      (title: 'Seu bairro ideal', description: 'Conte o que você faria e como gosta de passar o tempo.'),
    ],
    'pt-01': [
      (title: 'Um fim de semana sem pressa', description: 'Conte o que você faria e como gosta de passar o tempo.'),
      (title: 'Um sabor que lembra casa', description: 'Conte o que você provaria ou recomendaria e por quê.'),
      (title: 'O melhor passeio na sua cidade', description: 'Conte aonde você iria e o que gostaria de fazer lá.'),
    ],
  },
};
