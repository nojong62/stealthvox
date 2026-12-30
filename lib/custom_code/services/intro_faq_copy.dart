// ====================================================================
// ❓ [INTRO-FAQ] 인트로 첫 화면 아래로 펼쳐 둔 FAQ의 글(스크롤로 읽는다).
// --------------------------------------------------------------------
// 처음 온 사람이 "이게 나한테 맞나"를 판단하는 데 필요한 것만 고른다.
// 출처는 앱 안 사용 설명(`guide_ui_localization.dart`)과 지금 코드다 —
// `back/` 아래 옛 매뉴얼은 없어진 기능(Clone AI·Step Expand)이 섞여 있어
// 쓰지 않는다.
//
// 로그인 전 화면이라 폰 언어를 따른다(`IntroWelcomePageCopy`와 같은 규칙).
// 버튼·모드 이름은 앱 화면의 라벨(`talk_ui_localization.dart`)과 맞춘다.
// ====================================================================

import 'dart:ui' show PlatformDispatcher;

import 'duo_original_voice_help.dart';
import 'duo_invite_localization.dart';
import 'system_ui_language.dart';

class IntroFaqCopy {
  const IntroFaqCopy._(this.title, this.items);

  final String title;

  /// [질문, 답] 순서. 화면에 이 순서대로 펼쳐 쓴다.
  final List<List<String>> items;

  static IntroFaqCopy forSystemLocale() =>
      forLanguageCode(PlatformDispatcher.instance.locale.languageCode);

  static IntroFaqCopy forLanguageCode(String languageCode) {
    final code = languageCode.toLowerCase();
    final copy = _copies[code] ?? _copies['en']!;
    final voiceHelp =
        DuoOriginalVoiceHelp.forLanguage(systemUiLanguageNameForCode(code));
    final inviteHelp = DuoInviteCopy.forLocaleCode(code);
    return IntroFaqCopy._(copy.title, [
      ...copy.items,
      [inviteHelp.privateManualTitle, inviteHelp.privateManualAnswer],
      [voiceHelp.question, voiceHelp.answer],
    ]);
  }

  static const Map<String, IntroFaqCopy> _copies = {
    'en': IntroFaqCopy._('FAQ', [
      [
        'What is StealthVox?',
        'A practice room where you learn a language from your own words. If you can’t say a word yet, you talk in your native language and learn from it; if you already talk freely, Free Talk lets you speak the language you are learning from the start. You can even call a friend who speaks another language — each of you speaks your own, and you pick up theirs.',
      ],
      [
        'Can I try it without signing up?',
        'Yes. Tap [Try it free] on the first screen to use the chat rooms, Duo and the Study Room for 1 hour (once per phone). Trial conversations are deleted when you leave. If you sign up, your conversation history and remaining time carry over.',
      ],
      [
        'I can’t speak the language at all. Is that OK?',
        'Yes. After signing in or starting the preview, choose your native language as the conversation language and the language you want to learn as the learning language. Speak comfortably in your native language, and the AI will talk with you in it too. That conversation is then turned into sentences in the language you’re learning in the Study Room. Switch to Step 2 during a conversation and only the AI will speak the language you’re learning, giving you listening practice.',
      ],
      [
        'You can also chat in a foreign language.',
        'Each time you enter Circle Talk or Scenario Talk, you choose whether to use Free Talk. If you choose Free Talk, you start chatting in the language you’re learning in the lobby; otherwise, you chat using your lobby settings as they are.',
      ],
      [
        'I have no one to talk to.',
        'No problem. In Circle Talk, you can chat with several AI friends about topics you enjoy. In Scenario Talk, you can practice real-life situations with the AI, like being at an airport or a restaurant.',
      ],
      [
        'Can I talk with a friend who speaks another language?',
        'Invite them with Duo. You can each speak your own language, and the AI interprets. If you both use the same language, the call switches to a direct call where you can hear each other’s voices. Membership doesn’t affect how time is deducted: if both people have time left, they split the cost equally. If only one person has time left, the full cost is deducted from that person’s balance.',
      ],
      [
        'Build a foundation in everyday language with Duo direct calls.',
        'Ask a family member or close friend if they’re comfortable, then try calling them on Duo instead of by phone. Invite them through the social apps you already use and start talking right away. The more calls you have, the more your own conversation patterns take shape from the words you actually use.',
      ],
      [
        'What happens after a conversation?',
        'It’s saved in the Study Room (SR). Correct any sentences that were misheard, then tap [Finish final edits] to unlock tutoring, Practice, and shadowing based on that conversation. You can finalize it only once, so review everything carefully before tapping.',
      ],
      [
        'How does pricing work?',
        'You’re charged only for the time you use, deducted from your remaining time. You get 1 free hour once per phone, through the trial or your first sign-up. Top up more time in the Store. Time is based on HD voice; choose the basic voice in the lobby to make the same amount last twice as long.',
      ],
      [
        'Can I practice with English conversation Shorts myself?',
        'Yes. Tap [Shorts link] in the top-right corner of the conversation mode selection screen, paste a YouTube Shorts link, and tap [Generate Shorts conversation]. The scene from the video will be turned into a conversation between two people and added as a new room in your study space. Put the expressions you’ve only watched others use into practice yourself with Practice, role swapping, and Shadowing. Available only to users aged 18 or older and for public videos (the first 3 minutes are used). Each link uses 1 minute of your time. For personal practice only.',
      ],
    ]),
    'ko': IntroFaqCopy._('자주 묻는 질문', [
      [
        'StealthVox는 어떤 앱인가요?',
        '내 말로 연습하는 외국어 연습장입니다. 외국어를 한마디도 못 해도 모국어로 대화하며 배울 수 있고, 이미 대화가 되는 분은 Free Talk으로 배우는 언어로 바로 대화할 수 있습니다. 서로 다른 언어를 쓰는 친구와도 각자 모국어로 통화하며 상대의 언어를 배울 수 있습니다.',
      ],
      [
        '가입하지 않고도 써 볼 수 있나요?',
        '네. 첫 화면의 [무료 체험]를 누르면 대화방·Duo·공부방을 1시간 써 볼 수 있습니다(폰 한 대당 한 번). 무료 체험 대화는 나가면 삭제됩니다. 새로 가입하시면 대화 내용과 남은 시간이 이어집니다.',
      ],
      [
        '외국어를 전혀 못 해도 되나요?',
        '네. 로그인하거나 무료 체험을 시작한 뒤 대화 언어에 모국어를, 배울 언어에 배우고 싶은 언어를 고르세요. 모국어로 편하게 말하면 AI도 모국어로 대화하고, 그 대화가 공부방에서 배우는 언어의 문장으로 바뀝니다. 대화 중 Step 2로 바꾸면 AI만 배우는 언어로 말해 듣기 연습이 됩니다.',
      ],
      [
        '외국어로 대화할 수도 있어요.',
        '서클톡이나 시나리오톡에 들어갈 때마다 Free Talk으로 할지 고릅니다. Free Talk을 고르면 로비의 배울 언어로 처음부터 대화하고, 고르지 않으면 로비 설정 그대로 대화합니다.',
      ],
      [
        '말할 상대가 없어요.',
        '괜찮습니다. 서클톡에서는 AI 친구 여럿과 좋아하는 주제로 이야기하고, 시나리오톡에서는 공항·식당 같은 실제 상황을 AI와 역할을 나눠 연습합니다.',
      ],
      [
        '다른 언어를 쓰는 친구와도 대화할 수 있나요?',
        'Duo로 친구를 초대하면 각자 자기 언어로 말하고 AI가 통역합니다. 두 사람의 대화 언어가 같으면 서로의 목소리를 직접 듣는 직접 통화로 바뀝니다. 회원 여부와 상관없이, 두 사람 모두 잔여시간이 있으면 통화 요금이 각자의 잔여시간에서 절반씩 차감됩니다. 한 사람만 잔여시간이 있으면 그 사람의 잔여시간에서 전부 차감됩니다.',
      ],
      [
        'Duo 직접 통화로 나만의 생활 외국어 기초를 만드세요.',
        '가족이나 가까운 친구에게 양해를 구하고, 전화 대신 Duo로 통화해 보세요. 쓰고 있는 SNS로 초대해 바로 통화할 수 있고, 통화가 쌓일수록 내가 실제로 쓰는 말로 나만의 대화 패턴이 만들어집니다.',
      ],
      [
        '대화가 끝나면 무엇을 하나요?',
        '대화는 공부방(SR)에 저장됩니다. 잘못 들린 문장을 고치고 [최종 수정 완료]를 누르면, 그 대화로 실전 튜터링·Practice·쉐도잉 연습이 열립니다. 확정은 한 번뿐이니 꼼꼼히 확인한 뒤 눌러 주세요.',
      ],
      [
        '요금은 어떻게 되나요?',
        '쓴 시간만큼만 남은 시간에서 차감됩니다. 무료 체험이나 첫 가입으로 폰 한 대당 한 번 1시간이 무료로 충전되고, 이후 시간은 Store에서 충전합니다. 시간은 HD 음성 기준이며, 로비에서 기본 음성을 고르면 같은 시간으로 2배 오래 씁니다.',
      ],
      [
        '본 영어회화 쇼츠로 직접 연습할 수 있나요?',
        '네. 대화 모드 선택 화면 오른쪽 위의 [쇼츠 링크]를 눌러 유튜브 쇼츠 링크를 붙여 넣고 [쇼츠 대화 생성]을 누르면, 영상 속 장면이 두 사람의 대화로 정리되어 공부방에 새 방으로 들어갑니다. 보기만 하던 표현을 Practice·역할 교환·쉐도잉으로 내 입으로 연습해 보세요. 만 18세 이상, 공개 영상만 가능하고(앞 3분 사용) 링크 한 번에 시간이 1분 쓰이며, 개인 연습용으로만 써 주세요.',
      ],
    ]),
    'ja': IntroFaqCopy._('よくある質問', [
      [
        'StealthVox はどんなアプリですか?',
        '自分の言葉で練習する外国語の練習場です。外国語がまったく話せなくても母語で会話しながら学べ、すでに会話できる人は Free Talk で学ぶ言語のまますぐに話せます。違う言語を話す友だちとも、それぞれ母語で通話しながら相手の言語を学べます。',
      ],
      [
        '登録せずに試せますか？',
        'はい。最初の画面の［お試し］をタップすると、会話ルーム・Duo・学習ルームを1時間使えます（端末1台につき1回）。お試しの会話は退出すると削除されます。新規登録すると、会話の内容と残り時間が引き継がれます。',
      ],
      [
        '外国語がまったく話せなくても大丈夫？',
        'はい。ログインするかプレビューを始めたあと、会話する言語に母語、学ぶ言語に学びたい言語を選んでください。母語で気軽に話すと、AIも母語で会話します。その会話は学習ルームで、学ぶ言語の文に変わります。会話中に Step 2 に切り替えると、AIだけが学ぶ言語で話すので、リスニング練習になります。',
      ],
      [
        '外国語で会話することもできます。',
        'Circle TalkやScenario Talkに入るたびに、Free Talkを使うかどうかを選びます。Free Talkを選ぶと、ロビーで学習中の言語で最初から会話し、選ばなければロビーの設定のまま会話します。',
      ],
      [
        '話し相手がいません。',
        '大丈夫です。Circle Talkでは複数のAIの友だちと好きなテーマについて話せます。Scenario Talkでは空港やレストランなど、実際の場面をAIと役割を演じながら練習できます。',
      ],
      [
        '違う言語を話す友だちとも会話できますか？',
        'Duo で友だちを招待すると、それぞれ自分の言語で話し、AI が通訳します。二人が同じ言語で会話する場合は、お互いの声を直接聞ける通話に切り替わります。会員かどうかに関係なく、二人とも利用時間が残っていれば、通話分はそれぞれの残り時間から半分ずつ差し引かれます。一人だけに残り時間がある場合は、その人の残り時間から通話分のすべてが差し引かれます。',
      ],
      [
        'Duoの直接通話で、自分らしい日常会話の基礎を作りましょう。',
        '家族や親しい友だちに頼んで、いつもの電話の代わりにDuoで通話してみましょう。普段使っているSNSから招待してすぐに通話できます。通話を重ねるほど、実際に自分が使う言葉で、自分だけの会話パターンができていきます。',
      ],
      [
        '会話が終わったら何をしますか？',
        '会話は学習ルーム（SR）に保存されます。聞き間違えた文を修正して［最終編集を完了］をタップすると、その会話をもとにした実践チュータリング・Practice・シャドーイングの練習が開きます。確定できるのは一度だけなので、よく確認してからタップしてください。',
      ],
      [
        '料金はどうなりますか？',
        '使った時間分だけ残り時間から差し引かれます。お試しまたは初回登録で、端末1台につき1回、1時間が無料でチャージされます。その後は Store で時間をチャージできます。時間はHD音声を基準にしています。ロビーでベーシック音声を選ぶと、同じ時間で2倍長く使えます。',
      ],
      [
        '英会話のショート動画を使って、自分でも練習できますか？',
        'はい。会話モード選択画面の右上にある［ショート動画のリンク］をタップし、YouTubeショートのリンクを貼り付けて［ショート動画の会話を生成］をタップしてください。動画の場面が2人の会話にまとめられ、学習スペースに新しいルームとして追加されます。見ているだけだった表現を、Practice・役割交代・Shadowingで自分の口から練習してみましょう。18歳以上の方が、公開動画のみ利用できます（冒頭3分を使用）。リンク1件につき時間を1分消費します。個人練習のためにご利用ください。',
      ],
    ]),
    'zh': IntroFaqCopy._('常见问题', [
      [
        'StealthVox 是什么应用?',
        '用自己的话练习外语的练习场。一句外语都不会说,也能用母语对话来学习;已经能对话的人,可以用 Free Talk 直接用所学语言交谈。还能和说另一种语言的朋友各自用母语通话,学习对方的语言。',
      ],
      [
        '不注册也可以试用吗？',
        '可以。在首页点击【免费试用】，即可使用对话房间、Duo 和学习室 1 小时（每部手机仅限一次）。离开后，试用期间的对话会被删除。注册账号后，对话内容和剩余时间会保留并转入新账号。',
      ],
      [
        '完全不会说外语也可以吗？',
        '可以。登录或开始体验后，在对话语言中选择母语，在学习语言中选择想学的语言。用母语轻松地说，AI 也会用母语和你对话，这段对话会在学习室里变成所学语言的句子。对话中切换到 Step 2 后，只有 AI 会用所学语言说话，可以练习听力。',
      ],
      [
        '也可以用外语聊天。',
        '每次进入 Circle Talk 或 Scenario Talk 时，都可以选择是否使用 Free Talk。选择 Free Talk 后，就会从一开始用大厅中正在学习的语言聊天；不选择则按大厅设置聊天。',
      ],
      [
        '我没有说话的对象。',
        '没关系。在 Circle Talk，你可以和多位 AI 朋友聊喜欢的话题；在 Scenario Talk，你可以和 AI 分角色练习机场、餐厅等真实场景。',
      ],
      [
        '能和说其他语言的朋友对话吗？',
        '用 Duo 邀请朋友后，你们可以各自说自己的语言，由 AI 口译。如果两人使用相同的语言交谈，就会切换为能直接听到彼此声音的通话。扣除时长与是否为会员无关：如果双方都有剩余时长，则各扣一半；如果只有一方有剩余时长，则全部从该方扣除。',
      ],
      [
        '通过 Duo 直接通话，打下属于自己的日常外语基础。',
        '先征求家人或好友的同意，试着用 Duo 通话代替普通电话。你可以通过常用的社交软件邀请对方，马上开始通话。通话越多，就越能用自己实际会说的话，形成专属的对话模式。',
      ],
      [
        '对话结束后该做什么？',
        '对话会保存在学习室（SR）中。修改听错的句子后，点击 [完成最终修改]，即可开启基于这段对话的实战辅导、Practice 和跟读练习。只能确认一次，请仔细检查后再点击。',
      ],
      [
        '如何收费？',
        '只扣除实际使用的时间。通过试用或首次注册，每部手机可免费获得一次 1 小时，之后可在 Store 充值。时长按 HD 语音计算；在大厅选择基础语音，同样的时长可使用 2 倍时间。',
      ],
      [
        '可以用英语会话短视频亲自练习吗？',
        '可以。在会话模式选择界面的右上角点击【短视频链接】，粘贴 YouTube Shorts 链接，再点击【生成短视频对话】。视频中的场景会整理成两个人的对话，并作为新房间添加到学习空间。通过 Practice、角色互换和 Shadowing，亲口练习那些原本只能看着别人说的表达吧。仅限18岁及以上用户使用公开视频（使用视频开头3分钟）。每个链接会消耗1分钟时长。仅供个人练习。',
      ],
    ]),
    'es': IntroFaqCopy._('Preguntas frecuentes', [
      [
        '¿Qué es StealthVox?',
        'Una sala de práctica donde aprendes un idioma a partir de tus propias palabras. Si aún no sabes decir nada, conversas en tu idioma nativo y aprendes de ello; si ya conversas con soltura, Free Talk te deja hablar desde el principio en el idioma que aprendes. Incluso puedes llamar a un amigo que habla otro idioma: cada uno habla el suyo y aprendes el del otro.',
      ],
      [
        '¿Puedo probarla sin registrarme?',
        'Sí. Pulsa [Pruébalo gratis] en la primera pantalla para usar las salas de conversación, Duo y la sala de estudio durante 1 hora (una vez por teléfono). Las conversaciones de prueba se borran al salir. Si te registras, se conservarán tu historial de conversación y el tiempo restante.',
      ],
      [
        'No hablo nada del idioma. ¿Puedo usarla?',
        'Sí. Después de iniciar sesión o empezar la vista previa, elige tu idioma nativo como idioma de conversación y el que quieres aprender como idioma de aprendizaje. Habla con tranquilidad en tu idioma y la IA también conversará contigo en él. Después, la sala de estudio convierte esa conversación en frases del idioma que estás aprendiendo. Si cambias a Step 2 durante la charla, solo la IA hablará en ese idioma: así practicas la comprensión auditiva.',
      ],
      [
        'También puedes conversar en un idioma extranjero.',
        'Cada vez que entras en Circle Talk o Scenario Talk, eliges si usar Free Talk. Si lo eliges, empiezas a conversar en el idioma que estás aprendiendo en el lobby; si no, conversas con la configuración del lobby tal cual.',
      ],
      [
        'No tengo con quién hablar.',
        'No pasa nada. En Circle Talk puedes charlar con varios amigos de IA sobre temas que te gustan. En Scenario Talk puedes practicar con la IA situaciones reales, como estar en un aeropuerto o en un restaurante.',
      ],
      [
        '¿Puedo hablar con un amigo que habla otro idioma?',
        'Invítalo con Duo. Cada uno habla su propio idioma y la IA interpreta. Si habláis el mismo idioma, la llamada cambia a una llamada directa en la que podéis oíros. La deducción de tiempo no depende de si sois miembros. Si a ambos os queda tiempo, se descuenta la mitad del coste de la llamada del saldo de cada uno. Si solo a uno le queda tiempo, se descuenta todo de su saldo.',
      ],
      [
        'Crea tus propias bases para desenvolverte en el día a día con las llamadas directas de Duo.',
        'Pide permiso a un familiar o a un amigo cercano y prueba a llamar por Duo en vez de por teléfono. Puedes invitarle desde las redes sociales que ya usas y empezar a hablar enseguida. Cuantas más llamadas hagas, más se irán formando tus propios patrones de conversación con las palabras que usas de verdad.',
      ],
      [
        '¿Qué hago cuando termina una conversación?',
        'Se guarda en la sala de estudio (SR). Corrige las frases que se hayan entendido mal y pulsa [Terminar la edición final] para acceder a la tutoría práctica, Practice y shadowing basados en esa conversación. Solo puedes confirmar una vez, así que revísalo todo bien antes de pulsar.',
      ],
      [
        '¿Cómo se cobra?',
        'Solo se descuenta de tu tiempo restante el tiempo que usas. Recibes 1 hora gratis una vez por teléfono, con la prueba o con tu primer registro. Después, puedes recargar tiempo en la Store. El tiempo se calcula según el uso de la voz HD; si eliges la voz básica en el lobby, la misma cantidad te durará el doble.',
      ],
      [
        '¿Puedo practicar por mi cuenta con Shorts de conversaciones en inglés?',
        'Sí. Pulsa [Enlace de Shorts] en la esquina superior derecha de la pantalla de selección del modo de conversación, pega un enlace de YouTube Shorts y pulsa [Generar diálogo de Shorts]. La escena del vídeo se convertirá en un diálogo entre dos personas y se añadirá como una nueva sala a tu espacio de estudio. Practica en voz alta las expresiones que antes solo veías usar a otras personas con Practice, el intercambio de roles y Shadowing. Solo para mayores de 18 años y vídeos públicos (se usan los 3 primeros minutos). Cada enlace consume 1 minuto de tiempo. Úsalo únicamente para practicar de forma personal.',
      ],
    ]),
    'fr': IntroFaqCopy._('Questions fréquentes', [
      [
        'Qu’est-ce que StealthVox ?',
        'Une salle d’entraînement où vous apprenez une langue à partir de vos propres mots. Si vous ne savez encore rien dire, vous parlez dans votre langue maternelle et apprenez à partir de là ; si vous parlez déjà librement, Free Talk vous fait parler dès le début dans la langue apprise. Vous pouvez même appeler un ami qui parle une autre langue : chacun parle la sienne et vous apprenez celle de l’autre.',
      ],
      [
        'Puis-je essayer sans m’inscrire ?',
        'Oui. Touchez [Essayer gratuitement] sur le premier écran pour utiliser les salons de conversation, Duo et la salle d’étude pendant 1 heure (une fois par téléphone). Les conversations d’essai sont supprimées quand vous quittez. En vous inscrivant, vous retrouverez votre historique de conversation et le temps restant.',
      ],
      [
        'Je ne parle pas du tout la langue. Est-ce possible ?',
        'Oui. Une fois connecté ou l’aperçu lancé, choisissez votre langue maternelle comme langue de conversation et la langue que vous souhaitez apprendre comme langue d’apprentissage. Parlez tranquillement dans votre langue maternelle : l’IA vous répondra aussi dans cette langue. La salle d’étude transforme ensuite cette conversation en phrases dans la langue que vous apprenez. Passez en Step 2 pendant la conversation et seule l’IA parlera cette langue : vous pourrez ainsi vous entraîner à la compréhension orale.',
      ],
      [
        'Vous pouvez aussi converser dans une langue étrangère.',
        'À chaque entrée dans Circle Talk ou Scenario Talk, vous choisissez d’utiliser ou non Free Talk. Si vous choisissez Free Talk, vous commencez à parler dans la langue que vous apprenez dans le lobby ; sinon, vous gardez les réglages du lobby.',
      ],
      [
        'Je n’ai personne avec qui parler.',
        'Aucun souci. Dans Circle Talk, vous discutez avec plusieurs amis IA de sujets qui vous plaisent. Dans Scenario Talk, vous vous entraînez avec l’IA à des situations réelles, comme à l’aéroport ou au restaurant.',
      ],
      [
        'Puis-je parler avec un ami qui parle une autre langue ?',
        'Invitez-le avec Duo. Chacun parle sa propre langue et l’IA interprète. Si vous utilisez la même langue pour discuter, l’appel passe en appel direct et vous pouvez entendre vos voix respectives. Le temps est décompté de la même façon pour les membres et les non-membres. Si vous avez tous les deux du temps restant, la moitié du coût de l’appel est déduite du solde de chacun. Si une seule personne a du temps restant, la totalité est déduite de son solde.',
      ],
      [
        'Posez les bases de votre langue du quotidien avec les appels directs Duo.',
        'Demandez à un membre de votre famille ou à un ami proche s’il est d’accord, puis essayez de l’appeler avec Duo plutôt que par téléphone. Vous pouvez l’inviter depuis les réseaux sociaux que vous utilisez déjà et commencer à parler tout de suite. Plus vous aurez d’appels, plus vos propres habitudes de conversation se formeront à partir des mots que vous utilisez vraiment.',
      ],
      [
        'Que faire à la fin d’une conversation ?',
        'Elle est enregistrée dans la salle d’étude (SR). Corrigez les phrases mal entendues, puis touchez [Terminer les modifications finales] pour accéder au tutorat pratique, à Practice et au shadowing à partir de cette conversation. La validation est définitive et ne peut se faire qu’une fois : vérifiez tout attentivement avant de confirmer.',
      ],
      [
        'Comment est-ce facturé ?',
        'Seul le temps utilisé est déduit de votre temps restant. Vous recevez 1 heure gratuite une fois par téléphone, via l’essai ou votre première inscription. Vous pouvez ensuite recharger du temps dans le Store. Le temps est calculé sur la base de la voix HD ; choisissez la voix de base dans le lobby pour que le même crédit dure 2 fois plus longtemps.',
      ],
      [
        'Puis-je m’entraîner moi-même avec des Shorts de conversation en anglais ?',
        'Oui. Appuyez sur [Lien Shorts] en haut à droite de l’écran de sélection du mode de conversation, collez un lien YouTube Shorts, puis appuyez sur [Générer une conversation à partir d’un Short]. La scène de la vidéo sera transformée en dialogue entre deux personnes et ajoutée comme nouvelle salle dans votre espace d’étude. Entraînez-vous à dire vous-même les expressions que vous ne faisiez jusque-là que regarder, avec Practice, l’échange des rôles et Shadowing. Réservé aux personnes de 18 ans et plus et aux vidéos publiques (les 3 premières minutes sont utilisées). Chaque lien consomme 1 minute de temps. À utiliser uniquement pour un entraînement personnel.',
      ],
    ]),
    'de': IntroFaqCopy._('Häufige Fragen', [
      [
        'Was ist StealthVox?',
        'Ein Übungsraum, in dem du eine Sprache aus deinen eigenen Worten lernst. Kannst du noch kein Wort sagen, sprichst du in deiner Muttersprache und lernst daraus; sprichst du schon frei, lässt dich Free Talk von Anfang an in der Lernsprache reden. Du kannst sogar mit einem Freund telefonieren, der eine andere Sprache spricht – jeder spricht seine eigene, und du lernst die des anderen.',
      ],
      [
        'Kann ich es ohne Registrierung ausprobieren?',
        'Ja. Tippe auf dem ersten Bildschirm auf [Kostenlos testen], um Chaträume, Duo und den Lernraum 1 Stunde lang zu nutzen (einmal pro Telefon). Testgespräche werden beim Verlassen gelöscht. Wenn du dich anschließend registrierst, werden dein Gesprächsverlauf und die verbleibende Zeit übernommen.',
      ],
      [
        'Ich spreche die Sprache gar nicht. Geht das?',
        'Ja. Wähle nach dem Anmelden oder dem Start der Vorschau deine Muttersprache als Gesprächssprache und die Sprache, die du lernen möchtest, als Lernsprache aus. Sprich ganz entspannt in deiner Muttersprache, und die KI unterhält sich ebenfalls mit dir darin. Im Lernraum wird das Gespräch dann in Sätze in der Sprache umgewandelt, die du lernst. Wechselst du während des Gesprächs zu Step 2, spricht nur die KI in der Lernsprache – so kannst du das Hörverstehen üben.',
      ],
      [
        'Du kannst dich auch in einer Fremdsprache unterhalten.',
        'Jedes Mal, wenn du Circle Talk oder Scenario Talk betrittst, wählst du, ob du Free Talk nutzt. Wenn du Free Talk auswählst, sprichst du von Anfang an in der Sprache, die du in der Lobby lernst; andernfalls gelten die Lobby-Einstellungen.',
      ],
      [
        'Ich habe niemanden zum Reden.',
        'Kein Problem. In Circle Talk plauderst du mit mehreren KI-Freunden über Themen, die dich interessieren. In Scenario Talk übst du mit der KI echte Situationen wie am Flughafen oder im Restaurant.',
      ],
      [
        'Kann ich mit einem Freund sprechen, der eine andere Sprache spricht?',
        'Lade ihn mit Duo ein. Jeder spricht seine eigene Sprache, die KI dolmetscht. Sprecht ihr dieselbe Sprache, wechselt der Anruf zu einem Direktanruf, bei dem ihr euch gegenseitig hört. Ob ihr Mitglieder seid, spielt keine Rolle. Habt ihr beide noch Zeitguthaben, wird die Hälfte der Gesprächskosten vom jeweiligen Guthaben abgezogen. Hat nur eine Person noch Zeitguthaben, wird der gesamte Betrag von ihrem Guthaben abgezogen.',
      ],
      [
        'Leg mit Duo-Direktanrufen den Grundstein für deine eigene Alltagssprache.',
        'Frag ein Familienmitglied oder einen engen Freund, ob es für ihn passt, und telefoniere zum Ausprobieren über Duo statt über das normale Telefon. Du kannst die Person über die sozialen Apps einladen, die du ohnehin nutzt, und sofort lossprechen. Je mehr Gespräche dazukommen, desto mehr bilden sich deine eigenen Gesprächsmuster aus den Worten, die du wirklich verwendest.',
      ],
      [
        'Was mache ich nach einem Gespräch?',
        'Es wird im Lernraum (SR) gespeichert. Korrigiere falsch verstandene Sätze und tippe auf [Endbearbeitung abschließen]. Danach kannst du mit diesem Gespräch Tutoring, Practice und Shadowing üben. Du kannst es nur einmal bestätigen – prüfe also vorher alles sorgfältig.',
      ],
      [
        'Wie wird abgerechnet?',
        'Es wird nur die tatsächlich genutzte Zeit von deiner Restzeit abgezogen. Du erhältst einmal pro Telefon 1 Stunde gratis – beim Test oder bei der ersten Registrierung. Weitere Zeit kannst du im Store aufladen. Die Zeitangaben basieren auf der HD-Stimme. Wählst du in der Lobby die Basis-Stimme, reicht dein Guthaben doppelt so lange.',
      ],
      [
        'Kann ich mit englischen Gesprächs-Shorts selbst üben?',
        'Ja. Tippe oben rechts auf dem Bildschirm zur Auswahl des Gesprächsmodus auf [Shorts-Link], füge einen YouTube-Shorts-Link ein und tippe auf [Shorts-Dialog erstellen]. Die Szene aus dem Video wird zu einem Dialog zwischen zwei Personen zusammengefasst und als neuer Raum zu deinem Lernbereich hinzugefügt. Sprich die Ausdrücke, die du bisher nur andere hast verwenden sehen, mit Practice, Rollentausch und Shadowing selbst nach. Nur für Personen ab 18 Jahren und öffentliche Videos (die ersten 3 Minuten werden verwendet). Jeder Link kostet 1 Minute. Nur zum persönlichen Üben.',
      ],
    ]),
    'hi': IntroFaqCopy._('अक्सर पूछे जाने वाले सवाल', [
      [
        'StealthVox क्या है?',
        'अपनी ही बातों से विदेशी भाषा का अभ्यास करने की जगह। अगर अभी एक शब्द भी नहीं बोल पाते, तो मातृभाषा में बात करके सीखते हैं; अगर पहले से खुलकर बात करते हैं, तो Free Talk से शुरू से ही सीखी जा रही भाषा में बोल सकते हैं। दूसरी भाषा बोलने वाले दोस्त से भी हर कोई अपनी भाषा में बात कर सकता है और आप उसकी भाषा सीखते हैं।',
      ],
      [
        'क्या बिना साइन अप किए आज़मा सकते हैं?',
        'हाँ। पहली स्क्रीन पर [मुफ़्त आज़माएँ] दबाकर आप चैट रूम, Duo और अध्ययन कक्ष 1 घंटे तक इस्तेमाल कर सकते हैं (हर फ़ोन पर एक बार)। बाहर निकलने पर ट्रायल की बातचीत हटा दी जाती है। साइन अप करने पर बातचीत का इतिहास और बचा हुआ समय आपके खाते में आ जाएगा।',
      ],
      [
        'मुझे वह भाषा बिल्कुल नहीं आती। क्या चलेगा?',
        'हाँ। लॉग इन करने या प्रीव्यू शुरू करने के बाद, बातचीत की भाषा के रूप में अपनी मातृभाषा और सीखने की भाषा के रूप में वह भाषा चुनें जिसे आप सीखना चाहते हैं। अपनी मातृभाषा में आराम से बोलें; AI भी आपसे उसी भाषा में बात करेगा। फिर अध्ययन कक्ष उस बातचीत को सीखी जा रही भाषा के वाक्यों में बदल देगा। बातचीत के बीच Step 2 चुनें, तो सिर्फ़ AI सीखी जा रही भाषा में बोलेगा और आप सुनने का अभ्यास कर सकेंगे।',
      ],
      [
        'आप किसी विदेशी भाषा में बातचीत भी कर सकते हैं।',
        'हर बार Circle Talk या Scenario Talk में जाने पर आप चुनते हैं कि Free Talk इस्तेमाल करना है या नहीं। Free Talk चुनने पर आप शुरू से ही लॉबी में सीखी जा रही भाषा में बात करते हैं; नहीं चुनने पर लॉबी की सेटिंग के अनुसार बात करते हैं।',
      ],
      [
        'मेरे पास बात करने के लिए कोई नहीं है।',
        'कोई बात नहीं। Circle Talk में आप कई AI दोस्तों से अपनी पसंद के विषयों पर बात कर सकते हैं। Scenario Talk में आप AI के साथ हवाई अड्डे या रेस्टोरेंट जैसी असली स्थितियों का अभ्यास कर सकते हैं।',
      ],
      [
        'क्या दूसरी भाषा बोलने वाले दोस्त से बात कर सकते हैं?',
        'Duo से दोस्त को आमंत्रित करें। आप दोनों अपनी-अपनी भाषा में बोल सकते हैं और AI अनुवाद करता है। अगर आप दोनों एक ही भाषा में बात करते हैं, तो कॉल सीधे कॉल में बदल जाती है, जिसमें आप एक-दूसरे की आवाज़ सुन सकते हैं। समय की कटौती सदस्यता पर निर्भर नहीं करती। अगर दोनों के पास समय बचा है, तो कॉल का आधा शुल्क हर व्यक्ति के बचे हुए समय से कटता है। अगर सिर्फ़ एक के पास समय बचा है, तो पूरा शुल्क उसी के बचे हुए समय से कटता है।',
      ],
      [
        'Duo डायरेक्ट कॉल के साथ रोज़मर्रा की भाषा में अपनी मज़बूत नींव बनाइए।',
        'परिवार के किसी सदस्य या करीबी दोस्त से पूछ लें कि उन्हें ठीक लगेगा, फिर सामान्य फ़ोन कॉल की जगह Duo पर बात करके देखें। जिन सोशल ऐप्स का आप पहले से इस्तेमाल करते हैं, उनसे उन्हें आमंत्रित करके तुरंत कॉल कर सकते हैं। जितनी ज़्यादा कॉल होंगी, आपके असल में इस्तेमाल किए जाने वाले शब्दों से आपके अपने बातचीत के तरीके उतने ही विकसित होंगे।',
      ],
      [
        'बातचीत खत्म होने के बाद क्या करना है?',
        'बातचीत स्टडी रूम (SR) में सेव हो जाती है। गलत सुने गए वाक्यों को ठीक करें और [अंतिम संपादन पूरा करें] पर टैप करें। इसके बाद उसी बातचीत पर आधारित ट्यूटरिंग, Practice और शैडोइंग अभ्यास खुलेंगे। इसे सिर्फ़ एक बार अंतिम रूप दिया जा सकता है, इसलिए टैप करने से पहले सब कुछ ध्यान से जाँच लें।',
      ],
      [
        'शुल्क कैसे लगता है?',
        'आपके बचे हुए समय में से सिर्फ़ इस्तेमाल किया गया समय घटता है। ट्रायल या पहली बार साइन अप करने पर हर फ़ोन को एक बार 1 घंटा मुफ़्त मिलता है। इसके बाद Store में समय रिचार्ज करें। समय की गणना HD वॉइस के आधार पर होती है। लॉबी में बेसिक आवाज़ चुनने पर उतना ही समय दोगुना ज़्यादा चलेगा।',
      ],
      [
        'क्या मैं अंग्रेज़ी बातचीत वाले Shorts से खुद अभ्यास कर सकता/सकती हूँ?',
        'हाँ। बातचीत मोड चुनने वाली स्क्रीन के ऊपर दाईं ओर [Shorts लिंक] पर टैप करें, YouTube Shorts का लिंक पेस्ट करें और [Shorts बातचीत बनाएँ] पर टैप करें। वीडियो का दृश्य दो लोगों की बातचीत में बदलकर आपके स्टडी स्पेस में नए रूम के रूप में जुड़ जाएगा। जिन वाक्यांशों को अब तक सिर्फ़ दूसरों को बोलते देखा है, उन्हें Practice, भूमिका बदलकर और Shadowing के ज़रिए खुद बोलकर अभ्यास करें। यह सुविधा केवल 18 वर्ष या उससे अधिक उम्र के लोगों और सार्वजनिक वीडियो के लिए है (शुरुआती 3 मिनट इस्तेमाल होते हैं)। हर लिंक पर 1 मिनट का समय खर्च होता है। सिर्फ़ निजी अभ्यास के लिए इस्तेमाल करें।',
      ],
    ]),
    'ru': IntroFaqCopy._('Частые вопросы', [
      [
        'Что такое StealthVox?',
        'Площадка, где вы учите язык на своих собственных словах. Если пока не можете сказать ни слова, вы говорите на родном языке и учитесь на этом; если уже говорите свободно, Free Talk позволяет с самого начала говорить на изучаемом языке. Можно даже созвониться с другом, говорящим на другом языке: каждый говорит на своём, а вы учите его язык.',
      ],
      [
        'Можно попробовать без регистрации?',
        'Да. Нажмите [Попробовать бесплатно] на первом экране, чтобы 1 час пользоваться комнатами общения, Duo и учебной комнатой (один раз на телефон). Пробные разговоры удаляются при выходе. После регистрации история разговоров и оставшееся время сохранятся.',
      ],
      [
        'Я совсем не говорю на этом языке. Можно?',
        'Да. После входа или запуска предварительного просмотра выберите родной язык в качестве языка общения, а язык, который хотите изучать, — в качестве изучаемого языка. Говорите спокойно на родном языке, и ИИ будет общаться с вами на нём. Затем учебная комната превратит этот разговор в фразы на изучаемом языке. Переключитесь на Step 2 во время разговора — и только ИИ будет говорить на изучаемом языке, чтобы вы могли потренировать аудирование.',
      ],
      [
        'Вы также можете общаться на иностранном языке.',
        'Каждый раз, заходя в Circle Talk или Scenario Talk, вы выбираете, использовать ли Free Talk. Если выбрать Free Talk, вы с самого начала общаетесь на языке, который изучаете в лобби; если не выбирать — согласно настройкам лобби.',
      ],
      [
        'Мне не с кем поговорить.',
        'Ничего страшного. В Circle Talk вы общаетесь с несколькими ИИ-друзьями на любимые темы. В Scenario Talk вы разыгрываете с ИИ реальные ситуации, например в аэропорту или ресторане.',
      ],
      [
        'Можно ли говорить с другом, который говорит на другом языке?',
        'Пригласите его через Duo. Каждый говорит на своём языке, а ИИ переводит. Если вы оба общаетесь на одном языке, звонок переключается на прямой, и вы слышите голоса друг друга. Списание времени не зависит от того, являются ли собеседники участниками. Если время осталось у обоих, стоимость звонка в минутах делится пополам. Если время осталось только у одного, вся стоимость списывается с его остатка.',
      ],
      [
        'Заложите основу для повседневного общения на иностранном языке с помощью прямых звонков Duo.',
        'Спросите родных или близкого друга, не будут ли они против, и попробуйте звонить через Duo вместо обычного телефона. Пригласить собеседника можно через привычные вам соцсети и сразу начать разговор. Чем больше звонков, тем лучше складываются ваши собственные речевые шаблоны из слов, которые вы действительно используете.',
      ],
      [
        'Что делать после разговора?',
        'Разговор сохранится в учебной комнате (SR). Исправьте фразы, которые расслышали неправильно, и нажмите [Завершить финальную правку] — после этого откроются занятия по разговору: репетиторство, Practice и шэдоуинг. Завершить правки можно только один раз, поэтому внимательно всё проверьте перед нажатием.',
      ],
      [
        'Как устроена оплата?',
        'Из остатка списывается только фактически использованное время. 1 бесплатный час начисляется один раз на телефон — в пробном режиме или при первой регистрации. Затем время можно пополнить в Store. Расчёт времени ведётся для HD-голоса. Выберите базовый голос в лобби, и того же запаса времени хватит в 2 раза дольше.',
      ],
      [
        'Можно ли самостоятельно заниматься по Shorts с диалогами на английском?',
        'Да. Нажмите [Ссылка на Shorts] в правом верхнем углу экрана выбора режима диалога, вставьте ссылку на YouTube Shorts и нажмите [Создать диалог по Shorts]. Сцена из видео будет оформлена как диалог двух людей и добавлена в учебное пространство в виде новой комнаты. Практикуйте вслух выражения, которые раньше только слышали, с помощью Practice, смены ролей и Shadowing. Доступно только пользователям от 18 лет и для общедоступных видео (используются первые 3 минуты). Каждая ссылка расходует 1 минуту. Используйте только для личных занятий.',
      ],
    ]),
    'pt': IntroFaqCopy._('Perguntas frequentes', [
      [
        'O que é o StealthVox?',
        'Uma sala de prática onde você aprende um idioma a partir das suas próprias palavras. Se ainda não sabe dizer nada, você conversa no seu idioma nativo e aprende com isso; se já conversa com facilidade, o Free Talk deixa você falar desde o início no idioma que aprende. Você pode até ligar para um amigo que fala outro idioma: cada um fala o seu e você aprende o dele.',
      ],
      [
        'Posso experimentar sem me cadastrar?',
        'Sim. Toque em [Experimente grátis] na primeira tela para usar as salas de conversa, o Duo e a sala de estudo por 1 hora (uma vez por telefone). As conversas de teste são apagadas quando você sai. Ao se cadastrar, seu histórico de conversas e o tempo restante serão mantidos.',
      ],
      [
        'Não falo nada do idioma. Tudo bem?',
        'Sim. Depois de entrar ou iniciar a prévia, escolha seu idioma nativo como idioma da conversa e o idioma que quer aprender como idioma de estudo. Fale à vontade no seu idioma, e a IA também vai conversar com você nele. Depois, a sala de estudo transforma essa conversa em frases no idioma que você está aprendendo. Mude para Step 2 durante a conversa e só a IA falará no idioma que você está aprendendo, para você praticar a compreensão oral.',
      ],
      [
        'Você também pode conversar em um idioma estrangeiro.',
        'Toda vez que entra no Circle Talk ou no Scenario Talk, você escolhe se vai usar o Free Talk. Se escolher o Free Talk, começa a conversar no idioma que está aprendendo no lobby; se não, conversa de acordo com as configurações do lobby.',
      ],
      [
        'Não tenho com quem conversar.',
        'Sem problema. No Circle Talk, você conversa com vários amigos de IA sobre temas de que gosta. No Scenario Talk, pratica com a IA situações reais, como estar em um aeroporto ou restaurante.',
      ],
      [
        'Posso conversar com um amigo que fala outro idioma?',
        'Convide-o pelo Duo. Cada um fala o próprio idioma e a IA interpreta. Se vocês conversarem no mesmo idioma, a chamada muda para uma chamada direta, em que podem ouvir a voz um do outro. O tempo descontado não depende de vocês serem membros. Se os dois ainda tiverem tempo, metade do custo da chamada será descontada do saldo de cada um. Se só uma pessoa tiver tempo, o custo total será descontado do saldo dela.',
      ],
      [
        'Crie uma base para se comunicar no dia a dia com as chamadas diretas do Duo.',
        'Peça a um familiar ou amigo próximo se ele topa e experimente ligar pelo Duo em vez de fazer uma chamada comum. Você pode convidá-lo pelas redes sociais que já usa e começar a conversar na hora. Quanto mais chamadas vocês fizerem, mais seus próprios padrões de conversa vão se formar a partir das palavras que você realmente usa.',
      ],
      [
        'O que fazer quando a conversa terminar?',
        'Ela fica salva na sala de estudos (SR). Corrija as frases que foram entendidas errado e toque em [Concluir edição final] para acessar a tutoria prática, o Practice e o shadowing baseados nessa conversa. Só é possível confirmar uma vez, então confira tudo com atenção antes de tocar.',
      ],
      [
        'Como funciona a cobrança?',
        'Só o tempo que você usa é descontado do seu tempo restante. Você ganha 1 hora grátis uma vez por telefone, no teste ou no primeiro cadastro. Depois, você pode recarregar na Store. O tempo é calculado com base na voz HD. Escolha a voz básica no lobby para o mesmo tempo durar o dobro.',
      ],
      [
        'Posso praticar por conta própria com Shorts de conversação em inglês?',
        'Sim. Toque em [Link do Shorts] no canto superior direito da tela de seleção do modo de conversa, cole um link do YouTube Shorts e toque em [Gerar conversa do Shorts]. A cena do vídeo será transformada em um diálogo entre duas pessoas e adicionada como uma nova sala ao seu espaço de estudos. Pratique falando as expressões que antes você só via outras pessoas usando, com Practice, troca de papéis e Shadowing. Disponível apenas para maiores de 18 anos e vídeos públicos (são usados os 3 primeiros minutos). Cada link consome 1 minuto. Use somente para prática pessoal.',
      ],
    ]),
    'it': IntroFaqCopy._('Domande frequenti', [
      [
        'Che cos’è StealthVox?',
        'Una palestra in cui impari una lingua partendo dalle tue parole. Se non sai ancora dire nulla, parli nella tua lingua madre e impari da lì; se parli già liberamente, Free Talk ti fa parlare fin dall’inizio nella lingua che stai imparando. Puoi perfino chiamare un amico che parla un’altra lingua: ognuno parla la propria e tu impari la sua.',
      ],
      [
        'Posso provarla senza registrarmi?',
        'Sì. Tocca [Prova gratis] nella prima schermata per usare le stanze di conversazione, Duo e la sala studio per 1 ora (una volta per telefono). Le conversazioni di prova vengono eliminate quando esci. Se ti registri, la cronologia delle conversazioni e il tempo rimanente verranno mantenuti.',
      ],
      [
        'Non parlo affatto la lingua. Va bene lo stesso?',
        'Sì. Dopo l’accesso o l’avvio dell’anteprima, scegli la tua lingua madre come lingua della conversazione e la lingua che vuoi imparare come lingua di studio. Parla tranquillamente nella tua lingua e anche l’IA converserà con te in quella lingua. Poi la sala studio trasformerà la conversazione in frasi nella lingua che stai imparando. Passa a Step 2 durante la conversazione e solo l’IA parlerà nella lingua che stai imparando, così potrai allenare l’ascolto.',
      ],
      [
        'Puoi anche conversare in una lingua straniera.',
        'Ogni volta che entri in Circle Talk o Scenario Talk, scegli se usare Free Talk. Se scegli Free Talk, inizi a conversare nella lingua che stai imparando nella lobby; altrimenti, conversi secondo le impostazioni della lobby.',
      ],
      [
        'Non ho nessuno con cui parlare.',
        'Nessun problema. In Circle Talk chiacchieri con diversi amici IA dei temi che ti piacciono. In Scenario Talk ti eserciti con l’IA in situazioni reali, come in aeroporto o al ristorante.',
      ],
      [
        'Posso parlare con un amico che parla un’altra lingua?',
        'Invitalo con Duo. Ognuno parla la propria lingua e l’IA fa da interprete. Se parlate la stessa lingua, la chiamata passa a una chiamata diretta in cui potete sentirvi. La detrazione del tempo non dipende dal fatto che siate membri. Se entrambi avete tempo residuo, metà del costo della chiamata viene detratta dal saldo di ciascuno. Se solo una persona ha tempo residuo, l’intero costo viene detratto dal suo saldo.',
      ],
      [
        'Crea le basi per parlare ogni giorno con le chiamate dirette di Duo.',
        'Chiedi a un familiare o a un amico stretto se gli va, poi prova a chiamarlo con Duo invece che con una telefonata normale. Puoi invitarlo dai social che usi già e iniziare subito a parlare. Più chiamate fate, più si formeranno i tuoi schemi di conversazione personali, basati sulle parole che usi davvero.',
      ],
      [
        'Cosa fare al termine di una conversazione?',
        'La conversazione viene salvata nella sala studio (SR). Correggi le frasi capite male e tocca [Completa le modifiche finali] per accedere al tutoring pratico, a Practice e allo shadowing basati su quella conversazione. Puoi confermare una sola volta, quindi controlla tutto con attenzione prima di toccare.',
      ],
      [
        'Come funziona il pagamento?',
        'Dal tempo rimanente viene scalato solo quello che usi. Ricevi 1 ora gratis una volta per telefono, con la prova o con la prima registrazione. In seguito, puoi ricaricare nello Store. Il tempo è calcolato in base alla voce HD. Scegli la voce base nella lobby per far durare il credito il doppio.',
      ],
      [
        'Posso esercitarmi direttamente con gli Shorts di conversazione in inglese?',
        'Sì. Tocca [Link Shorts] in alto a destra nella schermata di selezione della modalità di conversazione, incolla un link di YouTube Shorts e tocca [Genera conversazione da Shorts]. La scena del video verrà trasformata in un dialogo tra due persone e aggiunta come nuova stanza nel tuo spazio di studio. Prova a dire ad alta voce le espressioni che finora hai solo guardato, con Practice, lo scambio dei ruoli e Shadowing. Disponibile solo per chi ha almeno 18 anni e per i video pubblici (vengono usati i primi 3 minuti). Ogni link consuma 1 minuto. Da usare esclusivamente per esercitarsi personalmente.',
      ],
    ]),
    'nl': IntroFaqCopy._('Veelgestelde vragen', [
      [
        'Wat is StealthVox?',
        'Een oefenruimte waar je een taal leert vanuit je eigen woorden. Kun je nog geen woord zeggen, dan praat je in je moedertaal en leer je daarvan; praat je al vrij, dan laat Free Talk je vanaf het begin in de leertaal praten. Je kunt zelfs bellen met een vriend die een andere taal spreekt: ieder spreekt de eigen taal en jij leert die van de ander.',
      ],
      [
        'Kan ik het proberen zonder me aan te melden?',
        'Ja. Tik op het eerste scherm op [Gratis proberen] om 1 uur lang de gespreksruimtes, Duo en de leerruimte te gebruiken (één keer per telefoon). Proefgesprekken worden verwijderd als je weggaat. Als je je registreert, worden je gespreksgeschiedenis en resterende tijd overgezet.',
      ],
      [
        'Ik spreek de taal helemaal niet. Kan dat?',
        'Ja. Kies na het inloggen of het starten van de preview je moedertaal als gesprekstaal en de taal die je wilt leren als leertaal. Praat ontspannen in je eigen taal; de AI praat dan ook met je in die taal. Daarna zet de leerruimte het gesprek om in zinnen in de taal die je leert. Schakel tijdens het gesprek over naar Step 2 en alleen de AI spreekt de leertaal, zodat je kunt oefenen met luisteren.',
      ],
      [
        'Je kunt ook in een vreemde taal praten.',
        'Elke keer dat je Circle Talk of Scenario Talk binnengaat, kies je of je Free Talk gebruikt. Als je Free Talk kiest, begin je meteen te praten in de taal die je in de lobby leert; anders houd je de lobby-instellingen aan.',
      ],
      [
        'Ik heb niemand om mee te praten.',
        'Geen probleem. In Circle Talk klets je met meerdere AI-vrienden over onderwerpen die je leuk vindt. In Scenario Talk oefen je met de AI echte situaties, zoals op het vliegveld of in een restaurant.',
      ],
      [
        'Kan ik praten met een vriend die een andere taal spreekt?',
        'Nodig die uit met Duo. Ieder spreekt de eigen taal en de AI tolkt. Spreken jullie tijdens het gesprek dezelfde taal, dan schakelt het gesprek over op een direct gesprek waarin je elkaars stem hoort. Of jullie lid zijn, maakt niet uit. Hebben jullie allebei nog tijd over, dan wordt bij ieder de helft van de gesprekskosten van het tijdtegoed afgetrokken. Heeft maar één persoon tijd over, dan wordt het hele bedrag van diens tijdtegoed afgetrokken.',
      ],
      [
        'Leg met directe Duo-gesprekken de basis voor je eigen dagelijkse taalgebruik.',
        'Vraag een familielid of goede vriend of die het goed vindt, en probeer dan eens via Duo te bellen in plaats van gewoon te telefoneren. Je kunt diegene uitnodigen via de sociale apps die je al gebruikt en meteen met elkaar praten. Hoe meer gesprekken je voert, hoe meer je eigen gesprekspatronen ontstaan uit de woorden die je echt gebruikt.',
      ],
      [
        'Wat doe je nadat een gesprek is afgelopen?',
        'Het wordt opgeslagen in de studieruimte (SR). Verbeter zinnen die verkeerd zijn verstaan en tik op [Laatste bewerkingen afronden]. Daarna kun je met dat gesprek tutoring, Practice en shadowing oefenen. Je kunt dit maar één keer afronden, dus controleer alles zorgvuldig voordat je tikt.',
      ],
      [
        'Hoe werkt betalen?',
        'Alleen de tijd die je gebruikt, wordt van je resterende tijd afgetrokken. Je krijgt één keer per telefoon 1 uur gratis, via de proef of je eerste aanmelding. Daarna kun je tijd opwaarderen in de Store. De tijd is gebaseerd op HD-stem. Kies de basisstem in de lobby, dan doe je twee keer zo lang met dezelfde hoeveelheid tijd.',
      ],
      [
        'Kan ik zelf oefenen met Shorts met Engelse gesprekken?',
        'Ja. Tik rechtsboven op het scherm voor het kiezen van de gespreksmodus op [Shorts-link], plak een YouTube Shorts-link en tik op [Shorts-gesprek genereren]. De scène uit de video wordt omgezet in een gesprek tussen twee personen en als nieuwe ruimte aan je studieruimte toegevoegd. Oefen de uitdrukkingen die je eerst alleen anderen hoorde gebruiken zelf hardop met Practice, rolwissel en Shadowing. Alleen voor gebruikers van 18 jaar en ouder en openbare video’s (de eerste 3 minuten worden gebruikt). Elke link kost 1 minuut. Alleen bedoeld voor persoonlijk oefenen.',
      ],
    ]),
  };
}
