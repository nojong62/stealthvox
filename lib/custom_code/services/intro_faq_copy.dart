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

class IntroFaqCopy {
  const IntroFaqCopy._(this.title, this.items);

  final String title;

  /// [질문, 답] 순서. 화면에 이 순서대로 펼쳐 쓴다.
  final List<List<String>> items;

  static IntroFaqCopy forSystemLocale() {
    final code = PlatformDispatcher.instance.locale.languageCode.toLowerCase();
    return _copies[code] ?? _copies['en']!;
  }

  static const Map<String, IntroFaqCopy> _copies = {
    'en': IntroFaqCopy._('FAQ', [
      [
        'What is StealthVox?',
        'A practice room where you learn a language from your own words. If you can’t say a word yet, you talk in your native language and learn from it; if you already talk freely, Free Talk lets you speak the language you are learning from the start. You can even call a friend who speaks another language — each of you speaks your own, and you pick up theirs.',
      ],
      [
        'I can’t speak the language at all. Is that OK?',
        'Yes. After signing in, choose your native language as the conversation language and the language you want to learn as the language you’re learning. Speak comfortably in your native language and the AI will talk with you in it too. That conversation is then turned into sentences in the language you’re learning in the Study Room. Switch to Step 2 during a conversation and only the AI will speak the language you’re learning, giving you listening practice.',
      ],
      [
        'I can also chat in a foreign language.',
        'Each time you enter Circle Talk or Scenario Talk, you choose whether to use Free Talk. With Free Talk, you start chatting in the language you’re learning in the lobby; otherwise, you chat using your lobby settings as they are.',
      ],
      [
        'I have no one to talk to.',
        'No problem. In Circle Talk you chat with several AI friends about topics you like, and in Scenario Talk you act out real situations, like an airport or a restaurant, with the AI.',
      ],
      [
        'Can I talk with a friend who speaks another language?',
        'Invite them with Duo. Each of you speaks your own language and the AI interprets. If you both speak the same language, Duo switches to a direct call where you hear each other’s voices. If you’re both members, you each pay your own fees. If your friend isn’t a member, the inviting member pays for both.',
      ],
      [
        'Build your own everyday language with Duo direct calls.',
        'Ask your family or a close friend, then use Duo instead of a regular phone call. You can invite them through the social apps you already use, and as your calls pile up, you build your own conversation patterns from the words you really use.',
      ],
      [
        'What happens after a conversation?',
        'It is saved in the Study Room (SR). Fix any lines that were misheard, then tap [Finish final edits] to open tutoring, Practice and shadowing built from that conversation. You can finalize only once, so check everything first.',
      ],
      [
        'How does pricing work?',
        'You’re charged only for the time you use, deducted from your remaining time. When you sign up, 1 hour is added automatically (once per phone). Top up more time in the Store. Time is based on HD voice; choose the basic voice in the lobby to get twice as much use from the same amount of time.',
      ],
      [
        'Can I practice directly with English conversation Shorts?',
        'Yes. Tap [Shorts link] in the top-right corner of the conversation mode selection screen, paste a YouTube Shorts link, and tap [Generate Shorts conversation]. The scene from the video will be turned into a conversation between two people and added as a new room in your study space. Practice the expressions you’ve only watched others use with Practice, role swapping, and Shadowing. Available only to users aged 18 or older and for public videos (the first 3 minutes are used). Each link uses 1 minute of your time. For personal practice only.',
      ],
    ]),
    'ko': IntroFaqCopy._('자주 묻는 질문', [
      [
        'StealthVox는 어떤 앱인가요?',
        '내 말로 연습하는 외국어 연습장입니다. 외국어를 한마디도 못 해도 모국어로 대화하며 배울 수 있고, 이미 대화가 되는 분은 Free Talk으로 배우는 언어로 바로 대화할 수 있습니다. 서로 다른 언어를 쓰는 친구와도 각자 모국어로 통화하며 상대의 언어를 배울 수 있습니다.',
      ],
      [
        '외국어를 전혀 못 해도 되나요?',
        '네. 로그인한 뒤 대화 언어에 모국어를, 배울 언어에 배우고 싶은 언어를 고르세요. 모국어로 편하게 말하면 AI도 모국어로 대화하고, 그 대화가 공부방에서 배우는 언어의 문장으로 바뀝니다. 대화 중 Step 2로 바꾸면 AI만 배우는 언어로 말해 듣기 연습이 됩니다.',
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
        'Duo로 친구를 초대하면 각자 자기 언어로 말하고 AI가 통역합니다. 두 사람의 대화 언어가 같으면 서로의 목소리를 직접 듣는 직접 통화로 바뀝니다. 요금은 회원끼리면 각자 내고, 상대가 비회원이면 초대한 회원이 함께 냅니다.',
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
        '쓴 시간만큼만 남은 시간에서 차감됩니다. 처음 가입하면 1시간이 자동으로 충전되고(폰 한 대당 한 번), 이후 시간은 Store에서 충전합니다. 시간은 HD 음성 기준이며, 로비에서 기본 음성을 고르면 같은 시간으로 2배 오래 씁니다.',
      ],
      [
        '재미있게 본 쇼츠나 영상으로 직접 연습할 수 있나요?',
        '네. 대화 모드 선택 화면 오른쪽 위의 [쇼츠 링크]를 눌러 유튜브 쇼츠 링크를 붙여 넣고 [쇼츠 대화 생성]을 누르면(영어회화 쇼츠뿐 아니라 재미있게 본 영상이면 무엇이든 괜찮아요), 영상 속 장면이 두 사람의 대화로 정리되어 공부방에 새 방으로 들어갑니다. 보기만 하던 표현을 Practice·역할 교환·쉐도잉으로 내 입으로 연습해 보세요. 만 18세 이상, 공개 영상만 가능하고(앞 3분 사용) 링크 한 번에 시간이 1분 쓰이며, 개인 연습용으로만 써 주세요.',
      ],
    ]),
    'ja': IntroFaqCopy._('よくある質問', [
      [
        'StealthVox はどんなアプリですか?',
        '自分の言葉で練習する外国語の練習場です。外国語がまったく話せなくても母語で会話しながら学べ、すでに会話できる人は Free Talk で学ぶ言語のまますぐに話せます。違う言語を話す友だちとも、それぞれ母語で通話しながら相手の言語を学べます。',
      ],
      [
        '外国語がまったく話せなくても大丈夫？',
        'はい。ログイン後、会話する言語に母語、学ぶ言語に学びたい言語を選んでください。母語で気軽に話すと、AIも母語で会話します。その会話は学習ルームで、学ぶ言語の文に変わります。会話中に Step 2 に切り替えると、AIだけが学ぶ言語で話すので、リスニング練習になります。',
      ],
      [
        '外国語で会話することもできます。',
        'Circle TalkやScenario Talkに入るたびに、Free Talkを使うかどうかを選びます。Free Talkを選ぶと、ロビーで学習中の言語で最初から会話し、選ばなければロビーの設定のまま会話します。',
      ],
      [
        '話し相手がいません。',
        '大丈夫です。サークルトークでは複数の AI の友だちと好きなテーマで話し、シナリオトークでは空港やレストランのような実際の場面を AI と役を分けて練習します。',
      ],
      [
        '違う言語を話す友だちとも会話できますか？',
        'Duo で友だちを招待すると、それぞれ自分の言語で話し、AI が通訳します。二人の会話言語が同じなら、お互いの声を直接聞ける通話に切り替わります。二人とも会員なら、それぞれ自分の分を支払います。相手が非会員なら、招待した会員が二人分を支払います。',
      ],
      [
        'Duo の直接通話で、自分だけの生活外国語の土台を作りましょう。',
        '家族や親しい友だちに了解をもらい、電話の代わりに Duo で通話してみてください。普段使っている SNS から招待して通話でき、会話が積み重なるほど、自分が実際に使う言葉で自分だけの会話パターンができていきます。',
      ],
      [
        '会話が終わったら何をしますか?',
        '会話は学習ルーム(SR)に保存されます。聞き間違えた文を直して[最終編集を完了]を押すと、その会話から実践チュータリング・Practice・シャドーイングの練習が開きます。確定は一度きりなので、よく確認してから押してください。',
      ],
      [
        '料金はどうなりますか？',
        '使った時間分だけ残り時間から差し引かれます。初めて登録すると1時間が自動でチャージされます（端末1台につき1回）。その後は Store で時間をチャージできます。時間はHD音声を基準にしています。ロビーでベーシック音声を選ぶと、同じ時間で2倍長く使えます。',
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
        '完全不会说外语也可以吗？',
        '可以。登录后，在对话语言中选择母语，在学习语言中选择想学的语言。用母语轻松地说，AI 也会用母语和你对话，这段对话会在学习室里变成所学语言的句子。对话中切换到 Step 2 后，只有 AI 会用所学语言说话，可以练习听力。',
      ],
      [
        '我也可以用外语聊天。',
        '每次进入 Circle Talk 或 Scenario Talk 时，都可以选择是否使用 Free Talk。选择 Free Talk 后，会从一开始就用大厅中正在学习的语言聊天；不选择则按大厅设置聊天。',
      ],
      [
        '我没有说话的对象。',
        '没关系。在社群对话里,你可以和多位 AI 朋友聊喜欢的话题;在情景对话里,可以和 AI 分角色练习机场、餐厅等真实场景。',
      ],
      [
        '能和说其他语言的朋友对话吗？',
        '用 Duo 邀请朋友后，你们可以各自说自己的语言，由 AI 口译。如果两人交谈时使用的语言相同，就会切换为能直接听到彼此声音的通话。如果两人都是会员，各自支付自己的费用；如果对方不是会员，则由邀请方会员支付两人费用。',
      ],
      [
        '用 Duo 直接通话,打下属于你的生活外语基础。',
        '先征得家人或好友的同意,用 Duo 代替普通电话。可以通过常用的社交软件邀请对方通话,对话积累得越多,就越能用自己真正说的话形成属于你的对话模式。',
      ],
      [
        '对话结束后做什么?',
        '对话会保存在学习室(SR)。修改听错的句子后点 [完成最终修改],就会开启用这段对话做的实战辅导、Practice 和跟读练习。确认只能进行一次,请仔细检查后再点。',
      ],
      [
        '如何收费？',
        '只扣除实际使用的时间。首次注册时会自动充值 1 小时（每部手机仅限一次），之后可在 Store 充值。时长按 HD 语音计算；在大厅选择基础语音，同样的时长可使用 2 倍时间。',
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
        'No hablo nada del idioma. ¿Puedo usarla?',
        'Sí. Después de iniciar sesión, elige tu idioma nativo como idioma de conversación y el que quieres aprender como idioma de aprendizaje. Habla con tranquilidad en tu idioma y la IA también conversará contigo en él. Después, la sala de estudio convierte esa conversación en frases del idioma que estás aprendiendo. Si cambias a Step 2 durante la charla, solo la IA hablará en ese idioma: así practicas la comprensión auditiva.',
      ],
      [
        'También puedo conversar en un idioma extranjero.',
        'Cada vez que entras en Circle Talk o Scenario Talk, eliges si usar Free Talk. Con Free Talk, empiezas a conversar en el idioma que estás aprendiendo en el lobby; si no, conversas con la configuración del lobby tal cual.',
      ],
      [
        'No tengo con quién hablar.',
        'No pasa nada. En Conversación de círculo charlas con varios amigos IA sobre temas que te gustan, y en Conversación de escenario practicas situaciones reales, como un aeropuerto o un restaurante, repartiendo papeles con la IA.',
      ],
      [
        '¿Puedo hablar con un amigo que habla otro idioma?',
        'Invítalo con Duo. Cada uno habla su idioma y la IA interpreta. Si habláis el mismo idioma, Duo cambia a una llamada directa en la que podéis oíros. Si ambos sois miembros, cada uno paga lo suyo. Si tu amigo no es miembro, el miembro que lo invitó paga por los dos.',
      ],
      [
        'Construye la base de tu idioma cotidiano con las llamadas directas de Duo.',
        'Pide permiso a tu familia o a un amigo cercano y usa Duo en lugar de una llamada normal. Puedes invitarlos desde las redes sociales que ya usas y, a medida que se acumulan las llamadas, construyes tus propios patrones de conversación con las palabras que de verdad usas.',
      ],
      [
        '¿Qué hago al terminar una conversación?',
        'Se guarda en la sala de estudio (SR). Corrige las frases que se entendieron mal y pulsa [Terminar la edición final] para abrir la tutoría, Practice y el shadowing creados con esa conversación. Solo puedes confirmar una vez, así que revísalo todo antes.',
      ],
      [
        '¿Cómo se cobra?',
        'Solo se descuenta de tu tiempo restante el tiempo que usas. Al registrarte por primera vez, se añade 1 hora automáticamente (una vez por teléfono). Después, puedes recargar tiempo en la Store. El tiempo se calcula según el uso de la voz HD; si eliges la voz básica en el lobby, podrás usarla el doble de tiempo con la misma cantidad.',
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
        'Je ne parle pas du tout la langue. Est-ce possible ?',
        'Oui. Une fois connecté, choisissez votre langue maternelle comme langue de conversation et la langue que vous souhaitez apprendre comme langue d’apprentissage. Parlez tranquillement dans votre langue maternelle : l’IA vous répondra aussi dans cette langue. La salle d’étude transforme ensuite cette conversation en phrases dans la langue que vous apprenez. Passez en Step 2 pendant la conversation et seule l’IA parlera cette langue : vous pourrez ainsi vous entraîner à la compréhension orale.',
      ],
      [
        'Je peux aussi converser dans une langue étrangère.',
        'À chaque entrée dans Circle Talk ou Scenario Talk, vous choisissez d’utiliser ou non Free Talk. Avec Free Talk, vous commencez à parler dans la langue que vous apprenez dans le lobby ; sinon, vous gardez les réglages du lobby.',
      ],
      [
        'Je n’ai personne avec qui parler.',
        'Aucun souci. Dans Dialogue de groupe, vous discutez avec plusieurs amis IA de sujets qui vous plaisent ; dans Dialogue de scénario, vous jouez avec l’IA des situations réelles, comme un aéroport ou un restaurant.',
      ],
      [
        'Puis-je parler avec un ami qui parle une autre langue ?',
        'Invitez-le avec Duo. Chacun parle sa langue et l’IA interprète. Si vous parlez la même langue, Duo passe à un appel direct où vous pouvez vous entendre. Si vous êtes tous les deux membres, chacun paie sa part. Si votre ami n’est pas membre, le membre qui l’a invité paie pour vous deux.',
      ],
      [
        'Posez les bases de votre langue du quotidien avec les appels directs Duo.',
        'Demandez l’accord de votre famille ou d’un ami proche et utilisez Duo à la place d’un appel classique. Vous pouvez les inviter depuis les réseaux sociaux que vous utilisez déjà ; plus les appels s’accumulent, plus vous construisez vos propres modèles de conversation avec les mots que vous employez vraiment.',
      ],
      [
        'Que faire après une conversation ?',
        'Elle est enregistrée dans la salle d’étude (SR). Corrigez les phrases mal entendues puis touchez [Terminer les modifications] pour ouvrir le tutorat, Practice et le shadowing tirés de cette conversation. La validation ne se fait qu’une fois : vérifiez tout avant.',
      ],
      [
        'Comment est-ce facturé ?',
        'Seul le temps utilisé est déduit de votre temps restant. Lors de votre première inscription, 1 heure est ajoutée automatiquement (une fois par téléphone). Vous pouvez ensuite recharger du temps dans le Store. Le temps est calculé sur la base de la voix HD ; choisissez la voix de base dans le lobby pour en profiter 2 fois plus longtemps avec le même crédit.',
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
        'Ich spreche die Sprache gar nicht. Geht das?',
        'Ja. Wähle nach dem Anmelden deine Muttersprache als Gesprächssprache und die Sprache, die du lernen möchtest, als Lernsprache aus. Sprich ganz entspannt in deiner Muttersprache, und die KI unterhält sich ebenfalls mit dir darin. Im Lernraum wird das Gespräch dann in Sätze in der Sprache umgewandelt, die du lernst. Wechselst du während des Gesprächs zu Step 2, spricht nur die KI in der Lernsprache – so kannst du das Hörverstehen üben.',
      ],
      [
        'Ich kann mich auch in einer Fremdsprache unterhalten.',
        'Jedes Mal, wenn du Circle Talk oder Scenario Talk betrittst, wählst du, ob du Free Talk nutzt. Mit Free Talk sprichst du von Anfang an in der Sprache, die du in der Lobby lernst; andernfalls gelten die Lobby-Einstellungen.',
      ],
      [
        'Ich habe niemanden zum Reden.',
        'Kein Problem. Im Gruppengespräch plauderst du mit mehreren KI-Freunden über Themen, die dich interessieren, und im Szenario-Gespräch spielst du mit der KI echte Situationen wie Flughafen oder Restaurant durch.',
      ],
      [
        'Kann ich mit einem Freund sprechen, der eine andere Sprache spricht?',
        'Lade ihn mit Duo ein. Jeder spricht seine eigene Sprache, die KI dolmetscht. Sprecht ihr dieselbe Sprache, wechselt Duo zu einem Direktanruf, bei dem ihr euch gegenseitig hört. Seid ihr beide Mitglieder, zahlt jeder selbst. Ist dein Freund kein Mitglied, zahlt das einladende Mitglied für euch beide.',
      ],
      [
        'Leg mit Duo-Direktanrufen die Grundlage für deine eigene Alltagssprache.',
        'Frag deine Familie oder einen guten Freund und telefoniere statt normal einfach über Duo. Einladen kannst du über die sozialen Netzwerke, die du schon nutzt, und je mehr Gespräche sich ansammeln, desto mehr entstehen aus deinen echten Worten deine eigenen Gesprächsmuster.',
      ],
      [
        'Was passiert nach einem Gespräch?',
        'Es wird im Lernraum (SR) gespeichert. Korrigiere falsch verstandene Sätze und tippe auf [Endbearbeitung abschließen], dann öffnen sich Tutoring, Practice und Shadowing aus diesem Gespräch. Abschließen geht nur einmal – prüfe vorher alles.',
      ],
      [
        'Wie wird abgerechnet?',
        'Es wird nur die tatsächlich genutzte Zeit von deiner Restzeit abgezogen. Bei deiner ersten Registrierung wird automatisch 1 Stunde gutgeschrieben (einmal pro Telefon). Weitere Zeit kannst du im Store aufladen. Die Zeitangaben basieren auf der HD-Stimme. Wählst du in der Lobby die Basis-Stimme, kannst du dein Guthaben doppelt so lange nutzen.',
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
        'मुझे वह भाषा बिल्कुल नहीं आती। क्या चलेगा?',
        'हाँ। लॉग इन करने के बाद, बातचीत की भाषा के रूप में अपनी मातृभाषा और सीखने की भाषा के रूप में वह भाषा चुनें जिसे आप सीखना चाहते हैं। अपनी मातृभाषा में आराम से बोलें; AI भी आपसे उसी भाषा में बात करेगा। फिर अध्ययन कक्ष उस बातचीत को सीखी जा रही भाषा के वाक्यों में बदल देगा। बातचीत के बीच Step 2 चुनें, तो सिर्फ़ AI सीखी जा रही भाषा में बोलेगा और आप सुनने का अभ्यास कर सकेंगे।',
      ],
      [
        'मैं किसी विदेशी भाषा में बातचीत भी कर सकता/सकती हूँ।',
        'हर बार Circle Talk या Scenario Talk में जाने पर आप चुनते हैं कि Free Talk इस्तेमाल करना है या नहीं। Free Talk चुनने पर आप शुरू से ही लॉबी में सीखी जा रही भाषा में बात करते हैं; नहीं चुनने पर लॉबी की सेटिंग के अनुसार बात करते हैं।',
      ],
      [
        'मेरे पास बात करने के लिए कोई नहीं है।',
        'कोई बात नहीं। समूह वार्ता में आप कई AI दोस्तों से पसंदीदा विषयों पर बात करते हैं, और परिदृश्य वार्ता में हवाई अड्डे या रेस्टोरेंट जैसी असली स्थितियों का AI के साथ अभ्यास करते हैं।',
      ],
      [
        'क्या दूसरी भाषा बोलने वाले दोस्त से बात कर सकते हैं?',
        'Duo से दोस्त को आमंत्रित करें। हर कोई अपनी भाषा में बोलता है और AI अनुवाद करता है। अगर आप दोनों बातचीत में एक ही भाषा बोलते हैं, तो Duo सीधे कॉल में बदल जाता है, जिसमें आप एक-दूसरे की आवाज़ सुन सकते हैं। अगर आप दोनों सदस्य हैं, तो हर कोई अपना शुल्क देता है। अगर आपका दोस्त सदस्य नहीं है, तो आमंत्रित करने वाला सदस्य दोनों का शुल्क देता है।',
      ],
      [
        'Duo सीधी कॉल से अपनी रोज़मर्रा की भाषा की नींव बनाइए।',
        'परिवार या किसी करीबी दोस्त की सहमति लें और सामान्य फ़ोन की जगह Duo से कॉल करें। जिस सोशल ऐप का आप पहले से इस्तेमाल करते हैं, उसी से आमंत्रित करके बात कर सकते हैं, और जितनी बातचीत जमा होती है, आपके असली शब्दों से उतना ही आपका अपना बातचीत का पैटर्न बनता है।',
      ],
      [
        'बातचीत के बाद क्या करें?',
        'बातचीत अध्ययन कक्ष (SR) में सेव होती है। गलत सुने गए वाक्य ठीक करें और [अंतिम संपादन पूरा करें] दबाएँ, फिर उसी बातचीत से ट्यूटरिंग, Practice और शैडोइंग अभ्यास खुलते हैं। पुष्टि सिर्फ़ एक बार होती है, इसलिए पहले सब जाँच लें।',
      ],
      [
        'शुल्क कैसे लगता है?',
        'आपके बचे हुए समय में से सिर्फ़ इस्तेमाल किया गया समय घटता है। पहली बार साइन अप करने पर 1 घंटा अपने आप जुड़ जाता है (हर फ़ोन पर एक बार)। इसके बाद Store में समय रिचार्ज करें। समय की गणना HD वॉइस के आधार पर होती है। लॉबी में बेसिक आवाज़ चुनने पर उतने ही समय में 2 गुना ज़्यादा देर तक इस्तेमाल कर सकते हैं।',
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
        'Я совсем не говорю на этом языке. Можно?',
        'Да. После входа выберите родной язык в качестве языка общения, а язык, который хотите изучать, — в качестве изучаемого языка. Говорите спокойно на родном языке, и ИИ будет общаться с вами на нём. Затем учебная комната превратит этот разговор в фразы на изучаемом языке. Переключитесь на Step 2 во время разговора — и только ИИ будет говорить на изучаемом языке, чтобы вы могли потренировать аудирование.',
      ],
      [
        'Я могу общаться и на иностранном языке.',
        'Каждый раз, заходя в Circle Talk или Scenario Talk, вы выбираете, использовать ли Free Talk. С Free Talk вы с самого начала общаетесь на языке, который изучаете в лобби; без него — согласно настройкам лобби.',
      ],
      [
        'Мне не с кем поговорить.',
        'Не страшно. В Групповом разговоре вы болтаете с несколькими ИИ-друзьями на любимые темы, а в Сценарном разговоре разыгрываете с ИИ реальные ситуации — аэропорт, ресторан.',
      ],
      [
        'Можно ли говорить с другом, который говорит на другом языке?',
        'Пригласите его через Duo. Каждый говорит на своём языке, а ИИ переводит. Если вы оба говорите на одном языке, Duo переключается на прямой звонок, где вы слышите голоса друг друга. Если вы оба участники, каждый платит за себя. Если друг не участник, пригласивший его участник платит за двоих.',
      ],
      [
        'Заложите основу своего повседневного языка с прямыми звонками Duo.',
        'Договоритесь с родными или близким другом и звоните через Duo вместо обычного телефона. Пригласить можно через соцсети, которыми вы уже пользуетесь, а чем больше разговоров накопится, тем яснее из ваших настоящих слов сложатся ваши собственные речевые шаблоны.',
      ],
      [
        'Что делать после разговора?',
        'Разговор сохраняется в учебной комнате (SR). Исправьте неверно распознанные фразы и нажмите [Завершить правки] — откроются репетиторство, Practice и шэдоуинг по этому разговору. Подтвердить можно только один раз, поэтому сначала всё проверьте.',
      ],
      [
        'Как устроена оплата?',
        'Из остатка списывается только фактически использованное время. При первой регистрации автоматически начисляется 1 час (один раз на телефон). Затем время можно пополнить в Store. Расчёт времени ведётся для HD-голоса. Выберите базовый голос в лобби, и того же запаса времени хватит в 2 раза дольше.',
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
        'Não falo nada do idioma. Tudo bem?',
        'Sim. Depois de entrar, escolha seu idioma nativo como idioma da conversa e o idioma que quer aprender como idioma de estudo. Fale à vontade no seu idioma, e a IA também vai conversar com você nele. Depois, a sala de estudo transforma essa conversa em frases no idioma que você está aprendendo. Mude para Step 2 durante a conversa e só a IA falará no idioma que você está aprendendo, para você praticar a compreensão oral.',
      ],
      [
        'Também consigo conversar em um idioma estrangeiro.',
        'Toda vez que entra no Circle Talk ou no Scenario Talk, você escolhe se vai usar o Free Talk. Com o Free Talk, você começa a conversar no idioma que está aprendendo no lobby; sem ele, conversa de acordo com as configurações do lobby.',
      ],
      [
        'Não tenho com quem conversar.',
        'Sem problema. Na Conversa em grupo você bate papo com vários amigos de IA sobre temas de que gosta, e na Conversa de cenário pratica situações reais, como aeroporto ou restaurante, dividindo papéis com a IA.',
      ],
      [
        'Posso conversar com um amigo que fala outro idioma?',
        'Convide-o pelo Duo. Cada um fala o próprio idioma e a IA interpreta. Se vocês falam o mesmo idioma, o Duo muda para uma chamada direta em que ouvem a voz um do outro. Se ambos forem membros, cada um paga o próprio uso. Se a outra pessoa não for membro, o membro que a convidou paga pelos dois.',
      ],
      [
        'Crie a base do seu idioma do dia a dia com as chamadas diretas do Duo.',
        'Peça à sua família ou a um amigo próximo e use o Duo no lugar de uma ligação comum. Você pode convidá-los pelas redes sociais que já usa e, conforme as chamadas se acumulam, constrói seus próprios padrões de conversa com as palavras que você realmente usa.',
      ],
      [
        'O que fazer depois de uma conversa?',
        'Ela fica salva na sala de estudo (SR). Corrija as frases que foram mal entendidas e toque em [Concluir edição final] para abrir a tutoria, o Practice e o shadowing feitos com essa conversa. Só dá para confirmar uma vez, então revise tudo antes.',
      ],
      [
        'Como funciona a cobrança?',
        'Só o tempo que você usa é descontado do seu tempo restante. Ao se cadastrar pela primeira vez, 1 hora é adicionada automaticamente (uma vez por telefone). Depois, você pode recarregar na Store. O tempo é calculado com base na voz HD. Escolha a voz básica no lobby para usar o mesmo tempo pelo dobro da duração.',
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
        'Non parlo affatto la lingua. Va bene lo stesso?',
        'Sì. Dopo l’accesso, scegli la tua lingua madre come lingua della conversazione e la lingua che vuoi imparare come lingua di studio. Parla tranquillamente nella tua lingua e anche l’IA converserà con te in quella lingua. Poi la sala studio trasformerà la conversazione in frasi nella lingua che stai imparando. Passa a Step 2 durante la conversazione e solo l’IA parlerà nella lingua che stai imparando, così potrai allenare l’ascolto.',
      ],
      [
        'Posso anche conversare in una lingua straniera.',
        'Ogni volta che entri in Circle Talk o Scenario Talk, scegli se usare Free Talk. Con Free Talk inizi a conversare nella lingua che stai imparando nella lobby; altrimenti, conversi secondo le impostazioni della lobby.',
      ],
      [
        'Non ho nessuno con cui parlare.',
        'Nessun problema. Nel Dialogo di gruppo chiacchieri con diversi amici IA sui temi che ti piacciono, e nel Dialogo di scenario reciti con l’IA situazioni reali, come un aeroporto o un ristorante.',
      ],
      [
        'Posso parlare con un amico che parla un’altra lingua?',
        'Invitalo con Duo. Ognuno parla la propria lingua e l’IA fa da interprete. Se parlate la stessa lingua, Duo passa a una chiamata diretta in cui potete sentirvi. Se siete entrambi membri, ognuno paga per sé. Se l’altra persona non è membro, il membro che l’ha invitata paga per entrambi.',
      ],
      [
        'Costruisci le basi della tua lingua di tutti i giorni con le chiamate dirette Duo.',
        'Chiedi il permesso alla tua famiglia o a un amico stretto e usa Duo al posto di una normale telefonata. Puoi invitarli dai social che usi già e, man mano che le chiamate si accumulano, costruisci i tuoi schemi di conversazione con le parole che usi davvero.',
      ],
      [
        'Cosa succede dopo una conversazione?',
        'Viene salvata nella sala studio (SR). Correggi le frasi capite male e tocca [Completa le modifiche finali] per aprire tutoring, Practice e shadowing creati da quella conversazione. Puoi confermare una sola volta, quindi controlla tutto prima.',
      ],
      [
        'Come funziona il pagamento?',
        'Dal tempo rimanente viene scalato solo quello che usi. Al primo accesso, ti viene aggiunta automaticamente 1 ora (una volta per telefono). In seguito, puoi ricaricare nello Store. Il tempo è calcolato in base alla voce HD. Scegli la voce base nella lobby per usare lo stesso credito per 2 volte più a lungo.',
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
        'Ik spreek de taal helemaal niet. Kan dat?',
        'Ja. Kies na het inloggen je moedertaal als gesprekstaal en de taal die je wilt leren als leertaal. Praat ontspannen in je eigen taal; de AI praat dan ook met je in die taal. Daarna zet de leerruimte het gesprek om in zinnen in de taal die je leert. Schakel tijdens het gesprek over naar Step 2 en alleen de AI spreekt de leertaal, zodat je kunt oefenen met luisteren.',
      ],
      [
        'Ik kan ook in een vreemde taal praten.',
        'Elke keer dat je Circle Talk of Scenario Talk binnengaat, kies je of je Free Talk gebruikt. Met Free Talk begin je meteen te praten in de taal die je in de lobby leert; zonder Free Talk houd je de lobby-instellingen aan.',
      ],
      [
        'Ik heb niemand om mee te praten.',
        'Geen probleem. In Groepsgesprek klets je met meerdere AI-vrienden over onderwerpen die je leuk vindt, en in Scenariogesprek speel je met de AI echte situaties na, zoals een vliegveld of een restaurant.',
      ],
      [
        'Kan ik praten met een vriend die een andere taal spreekt?',
        'Nodig die uit met Duo. Ieder spreekt de eigen taal en de AI tolkt. Spreken jullie tijdens het gesprek dezelfde taal, dan schakelt Duo over op een direct gesprek waarin je elkaars stem hoort. Zijn jullie allebei lid, dan betaalt ieder voor zichzelf. Is de ander geen lid, dan betaalt het uitnodigende lid voor jullie allebei.',
      ],
      [
        'Leg met directe Duo-gesprekken de basis voor je eigen dagelijkse taal.',
        'Vraag je familie of een goede vriend om toestemming en bel via Duo in plaats van gewoon te bellen. Je kunt ze uitnodigen via de sociale apps die je al gebruikt, en hoe meer gesprekken zich opstapelen, hoe meer je eigen gesprekspatronen ontstaan uit de woorden die je echt gebruikt.',
      ],
      [
        'Wat gebeurt er na een gesprek?',
        'Het wordt bewaard in de leerruimte (SR). Verbeter zinnen die verkeerd zijn verstaan en tik op [Laatste bewerkingen afronden]; dan openen tutoring, Practice en shadowing uit dat gesprek. Afronden kan maar één keer, dus controleer alles eerst.',
      ],
      [
        'Hoe werkt betalen?',
        'Alleen de tijd die je gebruikt, wordt van je resterende tijd afgetrokken. Wanneer je je voor het eerst aanmeldt, krijg je automatisch 1 uur tegoed (één keer per telefoon). Daarna kun je tijd opwaarderen in de Store. De tijd is gebaseerd op HD-stem. Kies de basisstem in de lobby en je doet 2 keer zo lang met dezelfde hoeveelheid tijd.',
      ],
      [
        'Kan ik zelf oefenen met Shorts met Engelse gesprekken?',
        'Ja. Tik rechtsboven op het scherm voor het kiezen van de gespreksmodus op [Shorts-link], plak een YouTube Shorts-link en tik op [Shorts-gesprek genereren]. De scène uit de video wordt omgezet in een gesprek tussen twee personen en als nieuwe ruimte aan je studieruimte toegevoegd. Oefen de uitdrukkingen die je eerst alleen anderen hoorde gebruiken zelf hardop met Practice, rolwissel en Shadowing. Alleen voor gebruikers van 18 jaar en ouder en openbare video’s (de eerste 3 minuten worden gebruikt). Elke link kost 1 minuut. Alleen bedoeld voor persoonlijk oefenen.',
      ],
    ]),
  };
}
