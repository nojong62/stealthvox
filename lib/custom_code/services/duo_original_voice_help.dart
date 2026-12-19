import 'system_ui_language.dart';

class DuoOriginalVoiceHelp {
  const DuoOriginalVoiceHelp(this.question, this.answer);

  final String question;
  final String answer;

  static DuoOriginalVoiceHelp forSystemLocale() =>
      forLanguage(systemUiLanguageName());

  static DuoOriginalVoiceHelp forLanguage(String language) =>
      _copies[language] ?? _copies['English']!;

  static const _copies = <String, DuoOriginalVoiceHelp>{
    'Korean': DuoOriginalVoiceHelp(
      '듀오 통화 후 상대방의 실제 목소리로 연습할 수 있나요?',
      '원음 저장 안내가 나오는 듀오 통역 통화에서 두 회원이 모두 동의해야 원음이 저장됩니다. 서버에서는 30일 동안 내려받을 수 있고, 휴대폰에 받은 원음은 통화일부터 최대 6개월 동안 연습에 쓸 수 있습니다. 기한이 지나면 AI 음성으로 연습하며, 공부방을 먼저 삭제하면 원음도 함께 지워집니다. 상대 목소리는 개인 어학 연습에만 사용하고, 다른 사람에게 보내거나 외부에 게시·공유하지 마세요.\n\n'
          '서로 다른 언어로 듀오 통역 통화를 했다면, 공부방에서 [최종 수정 완료]를 누른 뒤 Practice(역할 교환)를 열고 사람 아이콘을 누르세요. 상대가 내 배울 언어로 말했고 두 사람의 동의로 저장한 원음을 재생할 수 있으면, 연습을 시작할 때마다 팝업에서 [AI 목소리] 또는 [실제 상대 목소리]를 고를 수 있어요. 예를 들어 내가 한국어로, 상대가 영어로 통화했고 내가 영어를 배우는 경우예요. 같은 언어로 한 통화나 직접 통화, 원음을 재생할 수 없는 경우에는 선택창 없이 AI 목소리로 시작합니다. 수정했거나 원음이 없는 대사도 AI가 읽습니다.',
    ),
    'English': DuoOriginalVoiceHelp(
      'Can I practice with my Duo partner’s real voice after a call?',
      'Both members must agree before voices are saved on an interpreted Duo call. Recordings can be downloaded for 30 days and played on the phone for up to six months from the call date. After that, Practice uses AI voice. Deleting the Study Room removes its recordings sooner. Use your partner’s voice only for personal language practice. Do not forward, post, or share it outside the app.\n\n'
          'After a Duo call with interpretation between two different languages, finish editing in the Study Room, open Practice (role swapping), and tap the person icon. If your partner spoke the language you’re learning and a recording saved with both participants’ consent is playable, a pop-up lets you choose [AI voice] or [Original voice] each time you start. Direct or same-language calls, or calls without playable recordings, start with AI voice and no pop-up. AI also reads edited lines and lines without a recording.',
    ),
    'Japanese': DuoOriginalVoiceHelp(
      'Duo通話のあと、相手の実際の声で練習できますか？',
      '通訳付きDuo通話で会員の双方が同意した場合に音声を保存します。サーバーからダウンロードできるのは30日間です。端末に保存した録音は、通話日から最長6か月間使えます。期限を過ぎるとAI音声に切り替わります。学習ルームを先に削除すると録音も削除されます。相手の音声は個人の語学練習だけに使い、転送・公開・外部共有はしないでください。\n\n'
          '異なる言語でDuo通訳通話をしたら、学習ルームで編集を確定し、Practice（役割交代）を開いて人物アイコンをタップします。相手が自分の学習言語で話し、双方の同意で保存した録音を再生できる場合は、練習を始めるたびにポップアップで [AI voice] または [Original voice] を選べます。同じ言語での通話、直接通話、再生できる録音がない場合は選択画面なしでAI音声を使います。編集したセリフや録音のないセリフもAIが読み上げます。',
    ),
    'Chinese': DuoOriginalVoiceHelp(
      'Duo 通话结束后，可以用对方的真实声音练习吗？',
      'Duo 口译通话须双方会员同意才会保存原声。录音可在 30 天内从服务器下载。保存到手机的录音自通话日起最多可练习 6 个月。到期后使用 AI 语音，提前删除学习室也会删除录音。对方的录音仅限个人语言练习，请勿转发、公开发布或在应用外分享。\n\n'
          '用不同语言进行 Duo 口译通话后，在学习室完成编辑，打开 Practice（角色互换），点击人物图标。如果对方说的是你正在学习的语言，且经双方同意保存的原声可以播放，每次开始练习时都可在弹窗中选择 [AI voice] 或 [Original voice]。同语言通话、直接通话或没有可播放录音时，将跳过弹窗，直接使用 AI 语音。修改过或没有录音的台词也由 AI 朗读。',
    ),
    'Spanish': DuoOriginalVoiceHelp(
      '¿Puedo practicar con la voz real de mi interlocutor después de una llamada Duo?',
      'En las llamadas Duo con interpretación, ambos miembros deben aceptar que se guarden las voces. Las grabaciones se pueden descargar durante 30 días y usar en el teléfono hasta seis meses después de la llamada. Después, se usa la voz de IA. Si eliminas antes la sala de estudio, también se eliminan sus grabaciones. Usa la voz de tu interlocutor solo para practicar el idioma en privado. No la reenvíes, publiques ni compartas fuera de la app.\n\n'
          'Después de una llamada Duo con interpretación entre dos idiomas, confirma tus cambios en la sala de estudio, abre Practice (intercambio de roles) y toca el icono de persona. Si tu interlocutor habló el idioma que aprendes y puedes reproducir la grabación guardada con el consentimiento de ambos, cada vez que empieces podrás elegir [AI voice] u [Original voice] en una ventana emergente. Las llamadas directas, en el mismo idioma o sin grabación disponible empiezan con la voz de IA sin mostrar la ventana. La IA también lee las frases editadas o sin grabación.',
    ),
    'French': DuoOriginalVoiceHelp(
      'Puis-je m’entraîner avec la vraie voix de mon partenaire après un appel Duo ?',
      'Les voix sont enregistrées lors d’un appel Duo avec interprétation si les deux membres donnent leur accord. Les enregistrements sont téléchargeables pendant 30 jours et restent utilisables sur le téléphone pendant six mois au maximum à compter de l’appel. Ensuite, la voix de l’IA prend le relais. La suppression de la salle d’étude efface les enregistrements plus tôt. Réservez la voix de votre partenaire à votre pratique personnelle de la langue. Ne la transférez, ne la publiez et ne la partagez pas en dehors de l’application.\n\n'
          'Après un appel Duo avec interprétation entre deux langues, validez vos modifications dans la salle d’étude, ouvrez Practice (échange de rôles), puis touchez l’icône de personne. Si votre partenaire a parlé la langue que vous apprenez et que l’enregistrement conservé avec votre accord à tous les deux est lisible, une fenêtre vous propose [AI voice] ou [Original voice] à chaque début d’exercice. Après un appel direct, dans la même langue ou sans enregistrement lisible, la voix IA démarre sans fenêtre. L’IA lit aussi les répliques modifiées ou sans enregistrement.',
    ),
    'German': DuoOriginalVoiceHelp(
      'Kann ich nach einem Duo-Anruf mit der echten Stimme meines Gesprächspartners üben?',
      'Bei gedolmetschten Duo-Anrufen werden Stimmen gespeichert, wenn beide Mitglieder zustimmen. Die Aufnahmen lassen sich 30 Tage lang herunterladen. Auf dem Handy gespeicherte Aufnahmen kannst du ab dem Gespräch bis zu sechs Monate lang verwenden. Danach liest die KI vor. Löschst du den Lernraum früher, werden die Aufnahmen ebenfalls gelöscht. Nutze die Stimme deines Gegenübers nur zum persönlichen Sprachtraining. Leite sie nicht weiter und veröffentliche oder teile sie nicht außerhalb der App.\n\n'
          'Schließe nach einem Duo-Anruf mit Dolmetschen zwischen zwei Sprachen die Bearbeitung im Lernraum ab. Öffne Practice (Rollentausch) und tippe auf das Personensymbol. Wenn dein Gegenüber in deiner Lernsprache gesprochen hat und eine mit beiderseitiger Zustimmung gespeicherte Aufnahme abspielbar ist, kannst du bei jedem Start im Dialog [AI voice] oder [Original voice] wählen. Bei direkten oder gleichsprachigen Anrufen sowie ohne abspielbare Aufnahme startet die Übung ohne Dialog mit der KI-Stimme. Die KI liest auch bearbeitete Zeilen und Zeilen ohne Aufnahme.',
    ),
    'Hindi': DuoOriginalVoiceHelp(
      'क्या Duo कॉल के बाद मैं अपने साथी की असली आवाज़ के साथ अभ्यास कर सकता हूँ?',
      'अनुवाद वाली Duo कॉल में रिकॉर्डिंग दोनों सदस्यों की सहमति से ही सहेजी जाती है। रिकॉर्डिंग 30 दिनों तक डाउनलोड की जा सकती है। फ़ोन में सहेजी गई रिकॉर्डिंग कॉल की तारीख से अधिकतम छह महीने तक सुनी जा सकती है। उसके बाद AI की आवाज़ इस्तेमाल होती है। अध्ययन कक्ष पहले हटाने पर उसकी रिकॉर्डिंग भी हट जाती है। साथी की आवाज़ का उपयोग केवल निजी भाषा अभ्यास के लिए करें। उसे आगे न भेजें, प्रकाशित न करें और ऐप से बाहर साझा न करें।\n\n'
          'दो अलग-अलग भाषाओं में अनुवाद वाली Duo कॉल के बाद अध्ययन कक्ष में संपादन पूरा करें, Practice (भूमिकाओं की अदला-बदली) खोलें और व्यक्ति के आइकन पर टैप करें। अगर साथी ने वही भाषा बोली है जो आप सीख रहे हैं और दोनों की सहमति से सहेजी गई रिकॉर्डिंग चलाई जा सकती है, तो हर बार अभ्यास शुरू करते समय पॉप-अप में [AI voice] या [Original voice] चुनें। सीधे कॉल, एक ही भाषा में हुई कॉल या रिकॉर्डिंग न चल पाने पर अभ्यास बिना पॉप-अप के AI की आवाज़ से शुरू होता है। बदली गई या बिना रिकॉर्डिंग वाली पंक्तियाँ भी AI पढ़ता है।',
    ),
    'Russian': DuoOriginalVoiceHelp(
      'Можно ли после звонка Duo тренироваться с настоящим голосом собеседника?',
      'В звонке Duo с переводом голоса сохраняются с согласия обоих зарегистрированных участников. Записи можно скачать в течение 30 дней. Записи на телефоне доступны до шести месяцев с даты звонка. Затем используется голос ИИ. Если удалить учебную комнату раньше, её записи тоже удалятся. Используйте голос собеседника только для личных языковых занятий. Не пересылайте и не публикуйте записи и не делитесь ими за пределами приложения.\n\n'
          'После звонка Duo с переводом между двумя языками завершите правки в учебной комнате, откройте Practice (обмен ролями) и нажмите значок человека. Если собеседник говорил на языке, который вы изучаете, и запись, сохранённую с согласия обоих участников, можно воспроизвести, при каждом запуске появится окно выбора [AI voice] или [Original voice]. После прямого звонка, звонка на одном языке или без доступной записи упражнение начинается с голоса ИИ без окна выбора. ИИ также озвучивает изменённые реплики и реплики без записи.',
    ),
    'Portuguese': DuoOriginalVoiceHelp(
      'Posso praticar com a voz real do meu parceiro depois de uma chamada Duo?',
      'Nas chamadas Duo com interpretação, as vozes só são gravadas se os dois membros concordarem. As gravações podem ser baixadas por 30 dias e usadas no telefone por até seis meses a partir da chamada. Depois, a prática usa a voz da IA. Excluir a sala de estudos antes disso também remove as gravações. Use a voz do parceiro apenas para praticar o idioma em particular. Não encaminhe, publique nem compartilhe a gravação fora do app.\n\n'
          'Depois de uma chamada Duo com interpretação entre idiomas diferentes, conclua a edição na sala de estudos, abra Practice (troca de papéis) e toque no ícone de pessoa. Se seu parceiro falou o idioma que você está aprendendo e a gravação salva com o consentimento de ambos puder ser reproduzida, uma janela oferece [AI voice] ou [Original voice] a cada início de prática. Chamadas diretas, no mesmo idioma ou sem gravação disponível começam com a voz da IA, sem janela. A IA também lê falas editadas ou sem gravação.',
    ),
    'Italian': DuoOriginalVoiceHelp(
      'Posso esercitarmi con la voce reale del mio interlocutore dopo una chiamata Duo?',
      'Nelle chiamate Duo con interpretazione, le voci vengono salvate con il consenso di entrambi gli iscritti. Le registrazioni si possono scaricare per 30 giorni. Sul telefono restano utilizzabili per un massimo di sei mesi dalla chiamata. Poi si usa la voce dell’IA. Eliminare prima la sala studio rimuove anche le sue registrazioni. Usa la voce dell’altra persona solo per esercitarti con la lingua in privato. Non inoltrare, pubblicare o condividere le registrazioni fuori dall’app.\n\n'
          'Dopo una chiamata Duo con interpretazione tra due lingue, conferma le modifiche nella sala studio, apri Practice (scambio dei ruoli) e tocca l’icona della persona. Se il tuo interlocutore ha parlato nella lingua che stai imparando e la registrazione salvata con il consenso di entrambi è riproducibile, a ogni avvio puoi scegliere [AI voice] o [Original voice] nella finestra di scelta. Dopo chiamate dirette, nella stessa lingua o senza una registrazione riproducibile, si usa la voce dell’IA senza mostrare la finestra. L’IA legge anche le battute modificate o senza registrazione.',
    ),
    'Dutch': DuoOriginalVoiceHelp(
      'Kan ik na een Duo-gesprek oefenen met de echte stem van mijn gesprekspartner?',
      'Tijdens een Duo-gesprek met tolk worden stemmen alleen opgeslagen als beide leden instemmen. Je kunt opnamen 30 dagen lang downloaden en op je telefoon gebruiken tot zes maanden na het gesprek. Daarna gebruikt Practice de AI-stem. Als je de studieruimte eerder verwijdert, worden de opnamen ook verwijderd. Gebruik de stem van je gesprekspartner uitsluitend voor persoonlijke taaloefening. Stuur opnamen niet door en publiceer of deel ze niet buiten de app.\n\n'
          'Rond na een Duo-gesprek met vertaling tussen twee talen de bewerkingen in de studieruimte af, open Practice (rollen wisselen) en tik op het persoonspictogram. Als je partner de taal sprak die jij leert en de opname met toestemming van jullie beiden kan worden afgespeeld, kies je bij iedere start in een pop-up [AI voice] of [Original voice]. Na een direct gesprek, een gesprek in dezelfde taal of zonder afspeelbare opname start de oefening zonder pop-up met de AI-stem. De AI leest ook aangepaste zinnen en zinnen zonder opname voor.',
    ),
  };
}
