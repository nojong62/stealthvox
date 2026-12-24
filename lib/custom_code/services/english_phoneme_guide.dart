// Static guides for common American-English phonemes. Audio references use the existing local practice catalog only.
class EnglishSoundExample {
  const EnglishSoundExample(this.text, this.assetId);
  final String text;
  final String? assetId;
}

class EnglishPhonemeGuide {
  const EnglishPhonemeGuide(this.symbol, this.features, this.examples);
  final String symbol;
  final List<int> features;
  final List<EnglishSoundExample> examples;
  String instruction(String languageCode) {
    final strings =
        _featureCopy[languageCode.toLowerCase()] ?? _featureCopy['en']!;
    return features.map((i) => strings[i]).join(' ');
  }
}

EnglishPhonemeGuide? englishPhonemeGuide(String? raw) {
  if (raw == null) return null;
  final normalized =
      raw.trim().replaceAll(RegExp(r'[/ˈˌːˑ͜͡]'), '').toLowerCase();
  final symbol = _aliases[normalized] ?? normalized;
  return englishPhonemeGuides[symbol];
}

const _aliases = <String, String>{
  'g': 'ɡ',
  'r': 'ɹ',
  'th': 'θ',
  'dh': 'ð',
  'sh': 'ʃ',
  'zh': 'ʒ',
  'ch': 'tʃ',
  'jh': 'dʒ',
  'ng': 'ŋ',
  'y': 'j',
  'iy': 'i',
  'ih': 'ɪ',
  'eh': 'ɛ',
  'ae': 'æ',
  'aa': 'ɑ',
  'ao': 'ɔ',
  'uh': 'ʊ',
  'uw': 'u',
  'ah': 'ʌ',
  'ax': 'ə',
  'er': 'ɝ',
  'axr': 'ɚ',
  'ey': 'eɪ',
  'ow': 'oʊ',
  'ay': 'aɪ',
  'aw': 'aʊ',
  'oy': 'ɔɪ',
  'e': 'eɪ',
  'o': 'oʊ',
  'ɜr': 'ɝ',
  'ər': 'ɚ',
  'dx': 'ɾ',
};

const englishPhonemeGuides = <String, EnglishPhonemeGuide>{
  "p": EnglishPhonemeGuide("p", [
    0,
    13
  ], [
    EnglishSoundExample("Copy", "word18"),
    EnglishSoundExample("Probably", "word43"),
    EnglishSoundExample("Parallel", "word101")
  ]),
  "b": EnglishPhonemeGuide("b", [
    0,
    14
  ], [
    EnglishSoundExample("Berry", "word16"),
    EnglishSoundExample("Business", "word177"),
    EnglishSoundExample("Bomb", "word91")
  ]),
  "t": EnglishPhonemeGuide("t", [
    3,
    13
  ], [
    EnglishSoundExample("Tough", "word36"),
    EnglishSoundExample("Temperature", "word46"),
    EnglishSoundExample("Thought", "word35")
  ]),
  "d": EnglishPhonemeGuide("d", [
    3,
    14
  ], [
    EnglishSoundExample("Debt", "word58"),
    EnglishSoundExample("Drought", "word106"),
    EnglishSoundExample("Different", "word174")
  ]),
  "k": EnglishPhonemeGuide("k", [
    7,
    13
  ], [
    EnglishSoundExample("Copy", "word18"),
    EnglishSoundExample("Queue", "word66"),
    EnglishSoundExample("Chaos", "word63")
  ]),
  "ɡ": EnglishPhonemeGuide("ɡ", [
    7,
    14
  ], [
    EnglishSoundExample("Girl", "word2"),
    EnglishSoundExample("Ghost", "word161"),
    EnglishSoundExample("Guarantee", "word172")
  ]),
  "f": EnglishPhonemeGuide("f", [
    1,
    15
  ], [
    EnglishSoundExample("Free", "word8"),
    EnglishSoundExample("Foreign", "word84"),
    EnglishSoundExample("Fifth", "word52")
  ]),
  "v": EnglishPhonemeGuide("v", [
    1,
    16
  ], [
    EnglishSoundExample("Very", "word15"),
    EnglishSoundExample("Vegetable", "word20"),
    EnglishSoundExample("Vehicle", "word158")
  ]),
  "θ": EnglishPhonemeGuide("θ", [
    2,
    15
  ], [
    EnglishSoundExample("Think", "word13"),
    EnglishSoundExample("Three", "word7"),
    EnglishSoundExample("Thought", "word35")
  ]),
  "ð": EnglishPhonemeGuide("ð", [
    2,
    16
  ], [
    EnglishSoundExample("Weather", "word11"),
    EnglishSoundExample("Whether", "word12"),
    EnglishSoundExample("Though", "word37")
  ]),
  "s": EnglishPhonemeGuide("s", [
    4,
    15
  ], [
    EnglishSoundExample("Sink", "word14"),
    EnglishSoundExample("Sixth", "word51"),
    EnglishSoundExample("Scene", "word95")
  ]),
  "z": EnglishPhonemeGuide("z", [
    4,
    16
  ], [
    EnglishSoundExample("Scissors", "word94"),
    EnglishSoundExample("Design", "word85"),
    EnglishSoundExample("Business", "word177")
  ]),
  "ʃ": EnglishPhonemeGuide("ʃ", [
    5,
    15
  ], [
    EnglishSoundExample("Sheet", "word27"),
    EnglishSoundExample("Chef", "word126"),
    EnglishSoundExample("Machine", "word127")
  ]),
  "ʒ": EnglishPhonemeGuide("ʒ", [
    5,
    16
  ], [
    EnglishSoundExample("Measure", "word141"),
    EnglishSoundExample("Vision", "word147"),
    EnglishSoundExample("Treasure", "word142")
  ]),
  "h": EnglishPhonemeGuide("h", [
    8,
    15
  ], [
    EnglishSoundExample("Handbag", "word166"),
    EnglishSoundExample("Handsome", "word168"),
    EnglishSoundExample("Hyperbole", "word109")
  ]),
  "tʃ": EnglishPhonemeGuide("tʃ", [
    5,
    17
  ], [
    EnglishSoundExample("Beach", "word28"),
    EnglishSoundExample("Chestnut", "word169"),
    EnglishSoundExample("Chocolate", "word176")
  ]),
  "dʒ": EnglishPhonemeGuide("dʒ", [
    5,
    18
  ], [
    EnglishSoundExample("General", "word182"),
    EnglishSoundExample("Jewelry", "word55"),
    EnglishSoundExample("Vegetable", "word20")
  ]),
  "m": EnglishPhonemeGuide("m", [
    0,
    19
  ], [
    EnglishSoundExample("Month", "word9"),
    EnglishSoundExample("Muscle", "word93"),
    EnglishSoundExample("Comb", "word89")
  ]),
  "n": EnglishPhonemeGuide("n", [
    3,
    19
  ], [
    EnglishSoundExample("Knife", "word80"),
    EnglishSoundExample("Know", "word82"),
    EnglishSoundExample("Natural", "word181")
  ]),
  "ŋ": EnglishPhonemeGuide("ŋ", [
    7,
    19
  ], [
    EnglishSoundExample("Think", "word13"),
    EnglishSoundExample("Sink", "word14"),
    EnglishSoundExample("Wrong", "word75")
  ]),
  "l": EnglishPhonemeGuide("l", [
    10,
    20
  ], [
    EnglishSoundExample("Light", "word6"),
    EnglishSoundExample("Library", "word4"),
    EnglishSoundExample("Literally", "word40")
  ]),
  "ɹ": EnglishPhonemeGuide("ɹ", [
    9,
    20
  ], [
    EnglishSoundExample("Right", "word5"),
    EnglishSoundExample("Really", "word3"),
    EnglishSoundExample("Rural", "word30")
  ]),
  "j": EnglishPhonemeGuide("j", [
    12,
    20
  ], [
    EnglishSoundExample("Yogurt", "word163"),
    EnglishSoundExample("Yacht", "word164"),
    EnglishSoundExample("Queue", "word66")
  ]),
  "w": EnglishPhonemeGuide("w", [
    11,
    20
  ], [
    EnglishSoundExample("World", "word1"),
    EnglishSoundExample("Work", "word21"),
    EnglishSoundExample("Weather", "word11")
  ]),
  "i": EnglishPhonemeGuide("i", [
    22
  ], [
    EnglishSoundExample("Sheet", "word27"),
    EnglishSoundExample("Beach", "word28"),
    EnglishSoundExample("Recipe", "word24")
  ]),
  "ɪ": EnglishPhonemeGuide("ɪ", [
    23
  ], [
    EnglishSoundExample("Sink", "word14"),
    EnglishSoundExample("Think", "word13"),
    EnglishSoundExample("Different", "word174")
  ]),
  "ɛ": EnglishPhonemeGuide("ɛ", [
    24
  ], [
    EnglishSoundExample("Very", "word15"),
    EnglishSoundExample("Berry", "word16"),
    EnglishSoundExample("Weather", "word11")
  ]),
  "æ": EnglishPhonemeGuide("æ", [
    25
  ], [
    EnglishSoundExample("Handbag", "word166"),
    EnglishSoundExample("Lamb", "word92"),
    EnglishSoundExample("Answer", "word72")
  ]),
  "ɑ": EnglishPhonemeGuide("ɑ", [
    26
  ], [
    EnglishSoundExample("Honest", "word77"),
    EnglishSoundExample("Bomb", "word91"),
    EnglishSoundExample("Yacht", "word164")
  ]),
  "ɔ": EnglishPhonemeGuide("ɔ", [
    27
  ], [
    EnglishSoundExample("Thought", "word35"),
    EnglishSoundExample("Walk", "word22"),
    EnglishSoundExample("Cough", "word105")
  ]),
  "ʊ": EnglishPhonemeGuide("ʊ", [
    29
  ], [
    EnglishSoundExample("Look at him.", "sentence4"),
    EnglishSoundExample("Put it on.", "sentence52"),
    EnglishSoundExample("It's good to know.", "sentence110")
  ]),
  "u": EnglishPhonemeGuide("u", [
    30
  ], [
    EnglishSoundExample("Through", "word34"),
    EnglishSoundExample("Queue", "word66"),
    EnglishSoundExample("Brewery", "word54")
  ]),
  "ʌ": EnglishPhonemeGuide("ʌ", [
    31
  ], [
    EnglishSoundExample("Tough", "word36"),
    EnglishSoundExample("Rough", "word104"),
    EnglishSoundExample("Thumb", "word90")
  ]),
  "ə": EnglishPhonemeGuide("ə", [
    32
  ], [
    EnglishSoundExample("Comfortable", "word19"),
    EnglishSoundExample("Vegetable", "word20"),
    EnglishSoundExample("Available", "word197")
  ]),
  "ɝ": EnglishPhonemeGuide("ɝ", [
    33
  ], [
    EnglishSoundExample("World", "word1"),
    EnglishSoundExample("Girl", "word2"),
    EnglishSoundExample("Work", "word21")
  ]),
  "ɚ": EnglishPhonemeGuide("ɚ", [
    33,
    41
  ], [
    EnglishSoundExample("Weather", "word11"),
    EnglishSoundExample("Whether", "word12"),
    EnglishSoundExample("Answer", "word72")
  ]),
  "eɪ": EnglishPhonemeGuide("eɪ", [
    36,
    34,
    39
  ], [
    EnglishSoundExample("Ache", "word65"),
    EnglishSoundExample("Ballet", "word116"),
    EnglishSoundExample("Café", "word131")
  ]),
  "oʊ": EnglishPhonemeGuide("oʊ", [
    28,
    35,
    39
  ], [
    EnglishSoundExample("Though", "word37"),
    EnglishSoundExample("Ghost", "word161"),
    EnglishSoundExample("Know", "word82")
  ]),
  "aɪ": EnglishPhonemeGuide("aɪ", [
    37,
    34,
    39
  ], [
    EnglishSoundExample("Right", "word5"),
    EnglishSoundExample("Light", "word6"),
    EnglishSoundExample("Write", "word76")
  ]),
  "aʊ": EnglishPhonemeGuide("aʊ", [
    37,
    35,
    39
  ], [
    EnglishSoundExample("Drought", "word106"),
    EnglishSoundExample("Doubt", "word59"),
    EnglishSoundExample("Hour", "word78")
  ]),
  "ɔɪ": EnglishPhonemeGuide("ɔɪ", [
    27,
    34,
    39
  ], [
    EnglishSoundExample("Boy", null),
    EnglishSoundExample("Choice", null),
    EnglishSoundExample("Voice", null)
  ]),
  "ɾ": EnglishPhonemeGuide(
      "ɾ", [3, 21], [EnglishSoundExample("Literally", "word40")]),
  "ɫ": EnglishPhonemeGuide("ɫ", [
    40,
    20
  ], [
    EnglishSoundExample("World", "word1"),
    EnglishSoundExample("Girl", "word2"),
    EnglishSoundExample("Muscle", "word93")
  ]),
};

const _featureCopy = <String, List<String>>{
  "en": [
    "Close both lips.",
    "Touch the lower lip to the upper teeth.",
    "Place the tongue tip lightly between the front teeth.",
    "Touch the tongue tip to the ridge behind the upper teeth.",
    "Bring the tongue tip close to the tooth ridge, leaving a narrow gap.",
    "Raise the front of the tongue just behind the tooth ridge; leave a narrow gap.",
    "Raise the front of the tongue toward the hard palate.",
    "Raise the back of the tongue to the soft palate.",
    "Keep the mouth open and let air flow gently through the throat.",
    "Curl the tongue tip back or bunch the middle of the tongue; do not touch the roof of the mouth.",
    "Touch the tongue tip to the ridge; let air escape along the sides.",
    "Round the lips and raise the back of the tongue.",
    "Raise the front of the tongue toward the hard palate without touching it.",
    "Release the blocked air without vocal cord vibration.",
    "Release the blocked air with voice.",
    "Blow steadily without voice.",
    "Let air flow steadily with vocal cord vibration.",
    "Start with a brief closure, then release into a hiss without voice.",
    "Start with a brief closure, then release into a voiced hiss.",
    "Use your voice and let air flow through the nose.",
    "Use your voice and keep the airflow smooth.",
    "Tap the ridge very lightly and quickly with the tongue tip.",
    "Raise the front of the tongue high; spread the lips slightly.",
    "Relax the tongue, slightly lower and farther back than /i/. Keep the sound short.",
    "Keep the tongue in the middle-front and open the jaw slightly.",
    "Open the jaw wide and keep the tongue low and forward.",
    "Open the jaw and keep the tongue low and back, lips unrounded.",
    "Keep the tongue back and low-mid; round the lips gently.",
    "Start with the tongue mid-back and the lips rounded.",
    "Raise the back of the tongue slightly; round the lips loosely.",
    "Raise the back of the tongue high and round the lips.",
    "Keep the tongue central and slightly lowered; relax the lips.",
    "Relax the jaw and tongue in the center; say an unstressed short vowel.",
    "Keep the tongue in an R-like shape without touching the roof; voice the vowel.",
    "Glide toward a high front tongue position.",
    "Glide toward a high back tongue position with rounded lips.",
    "Start with a mid-high front tongue position.",
    "Start with an open jaw and a low central tongue.",
    "Bring the tongue back and round the lips slightly.",
    "Move smoothly between the two positions as one vowel.",
    "Touch the ridge lightly with the tongue tip and raise the back of the tongue; let air escape along the sides.",
    "Keep this vowel unstressed and brief.",
  ],
  "ko": [
    "두 입술을 닫으세요.",
    "아랫입술을 윗니에 살짝 대세요.",
    "혀끝을 앞니 사이에 살짝 내미세요.",
    "혀끝을 윗니 바로 뒤의 잇몸에 대세요.",
    "혀끝을 윗니 뒤 잇몸 가까이 두고 좁은 틈을 만드세요.",
    "혀 앞부분을 윗니 뒤 잇몸보다 조금 뒤로 올리고 좁은 틈을 만드세요.",
    "혀 앞부분을 단단한 입천장 쪽으로 올리세요.",
    "혀 뒷부분을 부드러운 입천장에 대세요.",
    "입을 열고 목에서 공기가 가볍게 흐르게 하세요.",
    "혀끝을 뒤로 살짝 말거나 혀 가운데를 모으세요. 입천장에 닿지 않게 하세요.",
    "혀끝을 윗니 뒤 잇몸에 대고 혀 양옆으로 공기를 보내세요.",
    "입술을 둥글게 하고 혀 뒷부분을 올리세요.",
    "혀 앞부분을 단단한 입천장 가까이 두되 닿지 않게 하세요.",
    "막았던 공기를 터뜨리세요. 성대는 울리지 마세요.",
    "성대를 울리면서 막았던 공기를 터뜨리세요.",
    "성대를 울리지 않고 바람을 계속 내보내세요.",
    "성대를 울리면서 바람을 계속 내보내세요.",
    "공기를 잠깐 막았다가 성대 울림 없이 마찰음으로 내보내세요.",
    "공기를 잠깐 막았다가 성대를 울리며 마찰음으로 내보내세요.",
    "성대를 울리며 공기를 코로 보내세요.",
    "성대를 울리면서 공기를 부드럽게 흐르게 하세요.",
    "혀끝으로 잇몸을 아주 짧고 가볍게 한 번 튕기세요.",
    "혀 앞부분을 높이 올리고 입술을 약간 옆으로 펴세요.",
    "/i/보다 혀를 조금 낮추고 뒤로 두세요. 힘을 빼고 짧게 발음하세요.",
    "혀 앞부분을 중간 높이에 두고 턱을 조금 여세요.",
    "턱을 크게 열고 혀를 낮게, 앞쪽에 두세요.",
    "턱을 열고 혀를 낮게 뒤쪽에 두세요. 입술은 둥글게 하지 마세요.",
    "혀를 뒤쪽의 중간보다 낮은 높이에 두고 입술을 가볍게 둥글게 하세요.",
    "혀를 뒤쪽 중간 높이에 두고 입술을 둥글게 하면서 시작하세요.",
    "혀 뒷부분을 조금 높이고 입술을 느슨하게 둥글게 하세요.",
    "혀 뒷부분을 높이 올리고 입술을 둥글게 하세요.",
    "혀를 입 가운데보다 조금 낮게 두고 입술에 힘을 빼세요.",
    "턱과 혀에 힘을 빼고 입 가운데에서 강세 없이 짧게 소리 내세요.",
    "혀를 R 발음 모양으로 유지하되 입천장에 닿지 않게 하고 모음을 내세요.",
    "혀 앞부분을 높이는 방향으로 부드럽게 이동하세요.",
    "혀 뒷부분을 올리고 입술을 둥글게 하는 방향으로 이동하세요.",
    "혀 앞부분을 중간보다 높게 두고 시작하세요.",
    "턱을 크게 열고 혀를 낮은 가운데에 두고 시작하세요.",
    "혀를 뒤쪽에 두고 입술을 약간 둥글게 하세요.",
    "두 위치를 한 모음처럼 자연스럽게 이어 발음하세요.",
    "혀끝을 잇몸에 가볍게 대고 혀 뒷부분을 올려 양옆으로 공기를 내보내세요.",
    "이 모음은 강세 없이 짧게 발음하세요.",
  ],
  "ja": [
    "両唇を閉じます。",
    "下唇を上の歯に当てます。",
    "舌先を前歯の間に出します。",
    "舌先を上の歯の裏の歯茎に当てます。",
    "舌先を歯茎に近づけ狭い隙間を作ります。",
    "舌の前部を歯茎の少し後ろへ上げます。",
    "舌の前部を硬口蓋へ上げます。",
    "舌の奥を軟口蓋へ上げます。",
    "口を開け喉から軽く息を流します。",
    "舌先を反らすか中央を盛り上げ、口蓋に触れません。",
    "舌先を歯茎に当て、両側から息を流します。",
    "唇を丸め、舌の奥を上げます。",
    "舌の前部を硬口蓋へ近づけ、触れません。",
    "息を破裂させ、声帯を振動させません。",
    "声帯を振動させながら息を破裂させます。",
    "声を出さず息を流し続けます。",
    "声を出しながら息を流します。",
    "息を一瞬止め、無声の摩擦音に移ります。",
    "息を一瞬止め、有声の摩擦音に移ります。",
    "声を出し鼻から息を流します。",
    "声を出し息を滑らかに流します。",
    "舌先で歯茎を速く軽く一度叩きます。",
    "舌の前部を高くし唇を少し横に広げます。",
    "/i/ より舌を低く後ろにして短く発音します。",
    "舌の前部を中間の高さにし顎を少し開きます。",
    "顎を大きく開け、舌を低く前にします。",
    "顎を開け舌を低く後ろへ。唇は丸めません。",
    "舌を後方のやや低い位置にし唇を軽く丸めます。",
    "舌を後方の中間の高さにし唇を丸めて始めます。",
    "舌の奥を少し上げ唇を緩く丸めます。",
    "舌の奥を高くし唇を丸めます。",
    "舌を中央より少し低くし唇を緩めます。",
    "顎と舌を緩め短い弱い母音を出します。",
    "R の舌の形を保ち口蓋に触れず母音を出します。",
    "舌を前方の高い位置へ移します。",
    "舌を後方の高い位置へ移し唇を丸めます。",
    "舌を前方のやや高い位置にして始めます。",
    "顎を開け舌を中央の低い位置にして始めます。",
    "舌を後方にし唇を少し丸めます。",
    "二つの位置を一つの母音として滑らかにつなげます。",
    "舌先を歯茎に当て舌の奥を上げ両側に息を流します。",
    "強勢を置かず短く発音します。",
  ],
  "zh": [
    "闭合双唇。",
    "下唇轻触上齿。",
    "舌尖轻轻伸到前齿之间。",
    "舌尖接触上齿后方的齿龈。",
    "舌尖靠近齿龈，留下窄缝。",
    "舌前部抬向齿龈后方，留窄缝。",
    "舌前部抬向硬腭。",
    "舌后部抬起接触软腭。",
    "张嘴，让气流轻柔通过喉部。",
    "舌尖略后卷或舌中部隆起，不触碰上腭。",
    "舌尖抵住齿龈，气流从舌两侧通过。",
    "嘴唇拢圆，抬起舌后部。",
    "舌前部靠近硬腭但不接触。",
    "释放阻塞的气流，声带不振动。",
    "声带振动，同时释放气流。",
    "持续送气，声带不振动。",
    "声带振动，持续送气。",
    "先短暂阻塞，再释放无声摩擦音。",
    "先短暂阻塞，再释放有声摩擦音。",
    "声带振动，气流从鼻腔通过。",
    "声带振动，气流顺畅。",
    "舌尖快速轻触齿龈一次。",
    "舌前部抬高，双唇略展开。",
    "比 /i/ 稍低稍后，放松并短促发音。",
    "舌前部处于中间高度，略张颌。",
    "大幅张颌，舌位低而靠前。",
    "张颌，舌位低而靠后，嘴唇不圆。",
    "舌位靠后且稍低，嘴唇轻圆。",
    "舌位后部中等高度开始，嘴唇圆。",
    "舌后部稍抬高，嘴唇松圆。",
    "舌后部抬高，嘴唇圆。",
    "舌位居中略低，嘴唇放松。",
    "下颌和舌头放松，发短弱中央元音。",
    "保持 R 音舌形，不碰上腭，发元音。",
    "滑向前高舌位。",
    "滑向后高舌位，嘴唇圆。",
    "从前部中高舌位开始。",
    "张颌，舌位低而居中。",
    "舌位靠后，嘴唇略圆。",
    "将两种舌位平滑连成一个元音。",
    "舌尖触齿龈并抬高舌后部，气流走两侧。",
    "元音短而不重读。",
  ],
  "es": [
    "Cierra ambos labios.",
    "Toca los dientes superiores con el labio inferior.",
    "Coloca la punta de la lengua entre los dientes.",
    "Toca la encía detrás de los dientes superiores.",
    "Acerca la lengua a la encía dejando un espacio estrecho.",
    "Eleva la lengua un poco detrás de la encía.",
    "Eleva la parte anterior hacia el paladar duro.",
    "Eleva la parte posterior hacia el paladar blando.",
    "Abre la boca y deja salir aire por la garganta.",
    "Curva la punta o eleva el centro de la lengua sin tocar el paladar.",
    "Toca la encía con la punta y deja salir aire por los lados.",
    "Redondea los labios y eleva la lengua posterior.",
    "Acerca la lengua al paladar duro sin tocarlo.",
    "Suelta el aire sin vibrar las cuerdas vocales.",
    "Suelta el aire con voz.",
    "Mantén el aire continuo sin voz.",
    "Mantén el aire con voz.",
    "Cierra brevemente y suelta con fricción sin voz.",
    "Cierra brevemente y suelta con fricción y voz.",
    "Usa la voz y deja salir aire por la nariz.",
    "Usa la voz con flujo suave.",
    "Da un toque muy rápido y ligero a la encía.",
    "Eleva la lengua delante y estira un poco los labios.",
    "Baja y retrasa un poco la lengua respecto a /i/. Relaja y acorta.",
    "Lengua delante a media altura; abre un poco la mandíbula.",
    "Abre mucho la mandíbula; lengua baja y anterior.",
    "Abre la mandíbula; lengua baja y posterior, labios sin redondear.",
    "Lengua posterior baja-media, labios algo redondeados.",
    "Empieza con lengua posterior media y labios redondeados.",
    "Eleva un poco la lengua posterior; redondea los labios sin tensión.",
    "Eleva la lengua posterior y redondea los labios.",
    "Lengua central un poco baja, labios relajados.",
    "Relaja mandíbula y lengua; vocal breve sin acento.",
    "Mantén la posición de R sin tocar el paladar.",
    "Desliza hacia una posición alta y anterior.",
    "Desliza hacia posición alta posterior, labios redondeados.",
    "Empieza con lengua alta-media y anterior.",
    "Empieza con mandíbula abierta y lengua baja central.",
    "Lleva la lengua atrás y redondea un poco los labios.",
    "Une ambas posiciones suavemente en una sola vocal.",
    "Toca la encía y eleva la lengua posterior; aire por los lados.",
    "Vocal breve, sin acento.",
  ],
  "fr": [
    "Fermez les deux lèvres.",
    "Touchez les dents du haut avec la lèvre inférieure.",
    "Placez la pointe de la langue entre les dents.",
    "Touchez la gencive derrière les dents du haut.",
    "Approchez la pointe de la gencive en laissant un petit espace.",
    "Élevez l’avant de la langue un peu derrière la gencive.",
    "Élevez l’avant de la langue vers le palais dur.",
    "Élevez l’arrière vers le palais mou.",
    "Ouvrez la bouche; laissez passer l’air par la gorge.",
    "Recourbez la pointe ou élevez le milieu de la langue sans toucher le palais.",
    "Touchez la gencive, air sur les côtés de la langue.",
    "Arrondissez les lèvres et élevez l’arrière de la langue.",
    "Approchez la langue du palais dur sans le toucher.",
    "Relâchez l’air sans vibration des cordes vocales.",
    "Relâchez l’air avec la voix.",
    "Faites passer l’air en continu sans voix.",
    "Faites passer l’air en continu avec voix.",
    "Bloquez brièvement puis relâchez avec friction sans voix.",
    "Bloquez brièvement puis relâchez avec friction et voix.",
    "Utilisez la voix; air par le nez.",
    "Utilisez la voix avec un flux doux.",
    "Touchez très brièvement la gencive.",
    "Langue avant haute, lèvres légèrement étirées.",
    "Langue un peu plus basse et arrière que /i/. Son bref et détendu.",
    "Langue avant à mi-hauteur, mâchoire légèrement ouverte.",
    "Mâchoire grande ouverte, langue basse et avant.",
    "Mâchoire ouverte, langue basse arrière, lèvres non arrondies.",
    "Langue arrière à hauteur basse-moyenne, lèvres légèrement arrondies.",
    "Commencez langue arrière à mi-hauteur, lèvres arrondies.",
    "Élevez un peu l’arrière de la langue; lèvres arrondies sans tension.",
    "Langue arrière haute, lèvres arrondies.",
    "Langue centrale légèrement basse, lèvres détendues.",
    "Relâchez mâchoire et langue; voyelle centrale brève et non accentuée.",
    "Gardez la langue en position R sans toucher le palais.",
    "Glissez vers une position haute et avant.",
    "Glissez vers une position haute arrière, lèvres arrondies.",
    "Commencez langue avant à hauteur moyenne-haute.",
    "Commencez mâchoire ouverte, langue basse centrale.",
    "Reculez la langue et arrondissez légèrement les lèvres.",
    "Reliez les deux positions en une seule voyelle.",
    "Touchez la gencive et élevez l’arrière; air sur les côtés.",
    "Voyelle brève et non accentuée.",
  ],
  "de": [
    "Schließe beide Lippen.",
    "Lege die Unterlippe an die oberen Zähne.",
    "Lege die Zungenspitze zwischen die Zähne.",
    "Berühre den Zahndamm hinter den oberen Zähnen.",
    "Nähere die Zunge dem Zahndamm mit schmalem Spalt.",
    "Hebe die Vorderzunge etwas hinter dem Zahndamm.",
    "Hebe die Vorderzunge zum harten Gaumen.",
    "Hebe die Hinterzunge zum weichen Gaumen.",
    "Mund öffnen, Luft sanft durch den Hals.",
    "Rolle die Zungenspitze zurück oder wölbe die Zunge ohne Gaumenkontakt.",
    "Berühre den Zahndamm, Luft seitlich.",
    "Runde die Lippen und hebe die Hinterzunge.",
    "Nähere die Vorderzunge dem harten Gaumen ohne Kontakt.",
    "Löse den Luftverschluss ohne Stimme.",
    "Löse den Luftverschluss mit Stimme.",
    "Lasse Luft ohne Stimme stetig strömen.",
    "Lasse Luft mit Stimme stetig strömen.",
    "Schließe kurz, löse mit stimmloser Reibung.",
    "Schließe kurz, löse mit stimmhafter Reibung.",
    "Lasse Luft mit Stimme durch die Nase.",
    "Lasse Luft mit Stimme gleichmäßig strömen.",
    "Tippe kurz und leicht an den Zahndamm.",
    "Vorderzunge hoch, Lippen etwas spreizen.",
    "Zunge etwas tiefer und hinten als bei /i/. Kurz und entspannt.",
    "Vorderzunge mittelhoch, Kiefer etwas offen.",
    "Kiefer weit öffnen, Zunge tief vorne.",
    "Kiefer öffnen, Zunge tief hinten, Lippen ungerundet.",
    "Hinterzunge eher tief, Lippen leicht runden.",
    "Beginne mit mittelhoher Hinterzunge und runden Lippen.",
    "Hinterzunge etwas heben, Lippen locker runden.",
    "Hinterzunge hoch, Lippen rund.",
    "Zunge zentral etwas tiefer, Lippen entspannt.",
    "Kiefer und Zunge entspannen; kurzer unbetonter Zentralvokal.",
    "R-Zungenform ohne Gaumenkontakt halten.",
    "Gleite zur hohen Vorderzungenposition.",
    "Gleite zur hohen Hinterzunge mit runden Lippen.",
    "Beginne mit mittelhoher Vorderzunge.",
    "Beginne mit offenem Kiefer und tiefer zentraler Zunge.",
    "Zunge hinten, Lippen leicht runden.",
    "Verbinde beide Positionen fließend.",
    "Zahndamm berühren, Hinterzunge heben; Luft seitlich.",
    "Kurz und unbetont.",
  ],
  "hi": [
    "दोनों होंठ बंद करें।",
    "निचले होंठ को ऊपरी दाँतों से लगाएँ।",
    "जीभ की नोक दाँतों के बीच रखें।",
    "जीभ की नोक ऊपरी दाँतों के पीछे मसूड़े पर लगाएँ।",
    "जीभ मसूड़े के पास, थोड़ा अंतर छोड़ें।",
    "जीभ का अगला भाग मसूड़े से थोड़ा पीछे उठाएँ।",
    "जीभ आगे कठोर तालु की ओर उठाएँ।",
    "जीभ पीछे नरम तालु से लगाएँ।",
    "मुँह खोलें और गले से धीरे हवा निकालें।",
    "जीभ पीछे मोड़ें या बीच उठाएँ, तालु न छुएँ।",
    "जीभ मसूड़े पर, हवा किनारों से निकालें।",
    "होंठ गोल करें और जीभ पीछे उठाएँ।",
    "जीभ कठोर तालु के पास रखें, छुएँ नहीं।",
    "रुकी हवा छोड़ें, स्वर तंतु न कंपन करें।",
    "आवाज़ के साथ रुकी हवा छोड़ें।",
    "बिना आवाज़ लगातार हवा निकालें।",
    "आवाज़ के साथ लगातार हवा निकालें।",
    "हवा रोकें, फिर बिना आवाज़ के घर्षण से छोड़ें।",
    "हवा रोकें, फिर आवाज़ और घर्षण से छोड़ें।",
    "आवाज़ के साथ नाक से हवा निकालें।",
    "आवाज़ के साथ हवा सहज बहने दें।",
    "जीभ मसूड़े से बहुत जल्दी हल्की टकराएँ।",
    "जीभ आगे ऊँची, होंठ थोड़े फैलाएँ।",
    "/i/ से जीभ थोड़ी नीचे पीछे; छोटा ढीला स्वर।",
    "जीभ आगे मध्यम, जबड़ा थोड़ा खुला।",
    "जबड़ा खूब खोलें, जीभ आगे नीचे।",
    "जबड़ा खोलें, जीभ नीचे पीछे; होंठ गोल नहीं।",
    "जीभ पीछे थोड़ी नीचे, होंठ हल्के गोल।",
    "जीभ पीछे मध्यम और होंठ गोल करके शुरू करें।",
    "जीभ पीछे थोड़ा उठाएँ, होंठ ढीले गोल।",
    "जीभ पीछे ऊँची, होंठ गोल।",
    "जीभ बीच में थोड़ी नीचे, होंठ ढीले।",
    "जबड़ा व जीभ ढीली; छोटा बिना ज़ोर मध्य स्वर।",
    "जीभ R के आकार में रखें, तालु न छुएँ।",
    "जीभ आगे ऊँचे स्थान की ओर ले जाएँ।",
    "जीभ पीछे ऊँची, होंठ गोल करें।",
    "जीभ आगे मध्यम से ऊँची रखकर शुरू करें।",
    "जबड़ा खोलकर जीभ बीच में नीचे रखें।",
    "जीभ पीछे, होंठ थोड़े गोल।",
    "दोनों स्थितियों को एक स्वर की तरह जोड़ें।",
    "जीभ मसूड़े पर और पिछला भाग ऊँचा; हवा किनारों से।",
    "बिना ज़ोर के छोटा स्वर।",
  ],
  "ru": [
    "Сомкните губы.",
    "Коснитесь нижней губой верхних зубов.",
    "Поместите кончик языка между зубами.",
    "Коснитесь бугорка за верхними зубами.",
    "Приблизьте язык к бугорку, оставив щель.",
    "Поднимите переднюю часть языка за бугорком.",
    "Поднимите переднюю часть к твёрдому нёбу.",
    "Поднимите заднюю часть к мягкому нёбу.",
    "Откройте рот, мягко пропускайте воздух через горло.",
    "Загните кончик или поднимите середину языка, не касаясь нёба.",
    "Коснитесь бугорка, пропуская воздух по бокам.",
    "Округлите губы и поднимите заднюю часть языка.",
    "Приблизьте язык к твёрдому нёбу, не касаясь.",
    "Разомкните преграду без голоса.",
    "Разомкните преграду с голосом.",
    "Непрерывно выдыхайте без голоса.",
    "Непрерывно выдыхайте с голосом.",
    "Кратко перекройте воздух, затем выпустите с глухим трением.",
    "Кратко перекройте воздух, затем выпустите со звонким трением.",
    "Используйте голос, воздух через нос.",
    "Используйте голос и плавный поток воздуха.",
    "Кратко и легко коснитесь бугорка.",
    "Высоко поднимите переднюю часть языка, слегка растяните губы.",
    "Язык ниже и дальше назад, чем при /i/. Кратко и расслабленно.",
    "Язык впереди на средней высоте, челюсть слегка открыта.",
    "Широко откройте челюсть, язык низко спереди.",
    "Челюсть открыта, язык низко сзади, губы не округляйте.",
    "Язык сзади и немного низко, губы слегка округлены.",
    "Начните с заднего языка средней высоты и округлённых губ.",
    "Слегка поднимите заднюю часть языка, губы округлите свободно.",
    "Высоко поднимите заднюю часть языка, округлите губы.",
    "Язык по центру немного ниже, губы расслаблены.",
    "Расслабьте челюсть и язык; короткий безударный звук.",
    "Положение языка для R, без контакта с нёбом.",
    "Перейдите к высокому переднему положению.",
    "Перейдите к высокому заднему положению, губы округлены.",
    "Начните с передней части языка выше средней высоты.",
    "Начните с открытой челюсти и низкого центрального языка.",
    "Отведите язык назад и округлите губы.",
    "Соедините две позиции в один гласный.",
    "Коснитесь бугорка, поднимите заднюю часть; воздух по бокам.",
    "Кратко и без ударения.",
  ],
  "pt": [
    "Feche os dois lábios.",
    "Toque os dentes superiores com o lábio inferior.",
    "Coloque a ponta da língua entre os dentes.",
    "Toque a gengiva atrás dos dentes superiores.",
    "Aproxime a língua da gengiva deixando uma abertura.",
    "Eleve a língua um pouco atrás da gengiva.",
    "Eleve a parte anterior para o palato duro.",
    "Eleve a parte posterior para o palato mole.",
    "Abra a boca e deixe o ar sair pela garganta.",
    "Curve a ponta ou eleve o centro da língua sem tocar o palato.",
    "Toque a gengiva, ar pelos lados da língua.",
    "Arredonde os lábios e eleve a língua posterior.",
    "Aproxime a língua do palato duro sem tocar.",
    "Solte o ar sem vibrar as cordas vocais.",
    "Solte o ar com voz.",
    "Deixe o ar fluir continuamente sem voz.",
    "Deixe o ar fluir continuamente com voz.",
    "Bloqueie brevemente e solte com fricção sem voz.",
    "Bloqueie brevemente e solte com fricção e voz.",
    "Use a voz e deixe o ar passar pelo nariz.",
    "Use a voz com fluxo suave.",
    "Toque a gengiva muito rapidamente e de leve.",
    "Eleve a língua para a frente; estique um pouco os lábios.",
    "Língua um pouco mais baixa e atrás que /i/. Curto e relaxado.",
    "Língua anterior média, mandíbula um pouco aberta.",
    "Abra bem a mandíbula, língua baixa à frente.",
    "Mandíbula aberta, língua baixa atrás, lábios não arredondados.",
    "Língua posterior meio baixa, lábios levemente arredondados.",
    "Comece com língua posterior média e lábios arredondados.",
    "Eleve um pouco a língua posterior, arredonde os lábios sem tensão.",
    "Eleve a língua posterior e arredonde os lábios.",
    "Língua central um pouco baixa, lábios relaxados.",
    "Relaxe mandíbula e língua; vogal central curta e átona.",
    "Mantenha a língua em posição de R sem tocar o palato.",
    "Deslize para posição alta e anterior.",
    "Deslize para posição alta posterior, lábios arredondados.",
    "Comece com língua anterior meio alta.",
    "Comece com mandíbula aberta e língua baixa central.",
    "Leve a língua para trás e arredonde os lábios.",
    "Una as duas posições suavemente em uma só vogal.",
    "Toque a gengiva e eleve a língua posterior; ar pelos lados.",
    "Curta e átona.",
  ],
  "it": [
    "Chiudi entrambe le labbra.",
    "Tocca i denti superiori con il labbro inferiore.",
    "Metti la punta della lingua tra i denti.",
    "Tocca la gengiva dietro i denti superiori.",
    "Avvicina la lingua alla gengiva lasciando una fessura.",
    "Solleva la lingua poco dietro la gengiva.",
    "Solleva la parte anteriore verso il palato duro.",
    "Solleva la parte posteriore verso il palato molle.",
    "Apri la bocca e lascia passare l’aria dalla gola.",
    "Piega la punta indietro o solleva il centro senza toccare il palato.",
    "Tocca la gengiva, lascia uscire l’aria dai lati.",
    "Arrotonda le labbra e solleva la lingua posteriore.",
    "Avvicina la lingua al palato duro senza toccarlo.",
    "Rilascia l’aria senza vibrazione delle corde vocali.",
    "Rilascia l’aria con la voce.",
    "Fai passare l’aria continuamente senza voce.",
    "Fai passare l’aria continuamente con voce.",
    "Blocca brevemente e rilascia con frizione sorda.",
    "Blocca brevemente e rilascia con frizione sonora.",
    "Usa la voce, aria dal naso.",
    "Usa la voce con flusso d’aria regolare.",
    "Tocca la gengiva molto brevemente.",
    "Solleva la lingua davanti e allarga leggermente le labbra.",
    "Lingua più bassa e indietro rispetto a /i/. Breve e rilassata.",
    "Lingua anteriore media, mandibola leggermente aperta.",
    "Apri molto la mandibola, lingua bassa e anteriore.",
    "Mandibola aperta, lingua bassa posteriore, labbra non arrotondate.",
    "Lingua posteriore medio-bassa, labbra leggermente arrotondate.",
    "Inizia con lingua posteriore media e labbra arrotondate.",
    "Solleva un po’ la lingua posteriore, labbra arrotondate senza tensione.",
    "Solleva la lingua posteriore e arrotonda le labbra.",
    "Lingua centrale poco bassa, labbra rilassate.",
    "Rilassa mandibola e lingua; vocale centrale breve e atona.",
    "Posizione R senza toccare il palato.",
    "Scivola verso una posizione anteriore alta.",
    "Scivola verso una posizione posteriore alta con labbra arrotondate.",
    "Inizia con lingua anteriore medio-alta.",
    "Inizia con mandibola aperta e lingua bassa centrale.",
    "Porta la lingua indietro e arrotonda le labbra.",
    "Unisci le due posizioni in una sola vocale.",
    "Tocca la gengiva e solleva la lingua posteriore; aria dai lati.",
    "Vocale breve e atona.",
  ],
  "nl": [
    "Sluit beide lippen.",
    "Raak de boventanden aan met de onderlip.",
    "Plaats het puntje van de tong tussen de tanden.",
    "Raak de rand achter de boventanden aan.",
    "Houd de tong vlak bij de tandrand met een smalle opening.",
    "Hef de voortong iets achter de tandrand.",
    "Hef de voortong naar het harde gehemelte.",
    "Hef de achtertong naar het zachte gehemelte.",
    "Open de mond en laat lucht zacht door de keel stromen.",
    "Krul de tongpunt terug of bol de tong zonder gehemeltecontact.",
    "Raak de tandrand, lucht langs de zijkanten.",
    "Rond de lippen en hef de achtertong.",
    "Breng de voortong dicht bij het gehemelte zonder het te raken.",
    "Laat lucht los zonder stembandtrilling.",
    "Laat lucht los met stem.",
    "Laat lucht voortdurend stromen zonder stem.",
    "Laat lucht voortdurend stromen met stem.",
    "Sluit kort af, laat los met stemloze wrijving.",
    "Sluit kort af, laat los met stemhebbende wrijving.",
    "Gebruik stem, lucht door de neus.",
    "Gebruik stem met soepele luchtstroom.",
    "Tik de tandrand één keer snel en licht aan.",
    "Voortong hoog, lippen licht gespreid.",
    "Tong iets lager en verder achter dan /i/. Kort en ontspannen.",
    "Voortong middelhoog, kaak iets open.",
    "Kaak wijd open, tong laag vooraan.",
    "Kaak open, tong laag achteraan, lippen ongerond.",
    "Achtertong middellaag, lippen licht gerond.",
    "Begin met middelhoge achtertong en geronde lippen.",
    "Hef de achtertong iets, rond de lippen losjes.",
    "Achtertong hoog, lippen rond.",
    "Tong centraal iets laag, lippen ontspannen.",
    "Ontspan kaak en tong; korte onbeklemtoonde klinker.",
    "R-tongvorm zonder het gehemelte te raken.",
    "Glijd naar hoge voortong.",
    "Glijd naar hoge achtertong, lippen gerond.",
    "Begin met middelhoge voortong.",
    "Begin met open kaak en lage centrale tong.",
    "Tong naar achteren, lippen licht gerond.",
    "Verbind beide posities soepel tot één klinker.",
    "Raak tandrand en hef achtertong, lucht langs de zijkanten.",
    "Kort en onbeklemtoond.",
  ],
};
