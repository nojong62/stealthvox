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
          '공부방에서 [최종 수정 완료]를 누른 뒤 Practice(역할 교환)를 여세요. 상대가 통화에서 말한 언어가 내 배울 언어와 같고 녹음이 있으면, [상대방 목소리]에서 로봇 아이콘의 [AI 목소리]와 말하는 사람 아이콘의 [실제 상대 목소리] 중 하나를 고를 수 있습니다. 예를 들어 상대가 영어로 말했고 내가 영어를 배우면 실제 목소리로 연습할 수 있습니다. 두 언어가 다르면 선택 버튼 없이 AI 음성으로 연습하며, 수정한 대사나 녹음이 없는 대사도 AI가 읽습니다.',
    ),
    'English': DuoOriginalVoiceHelp(
      'Can I practice with my Duo partner’s real voice after a call?',
      'Both members must agree before voices are saved on an interpreted Duo call. Recordings can be downloaded for 30 days and played on the phone for up to six months from the call date. After that, Practice uses AI voice. Deleting the Study Room removes its recordings sooner. Use your partner’s voice only for personal language practice. Do not forward, post, or share it outside the app.\n\n'
          'Finish your edits in the Study Room and open Practice (role swapping). If your partner spoke the language you’re learning and recordings are available, choose [AI voice] (robot icon) or [Original voice] (speaking person icon) under [Partner voice]. If the languages differ, Practice uses AI voice. AI also reads edited lines and lines without a recording.',
    ),
    'Japanese': DuoOriginalVoiceHelp(
      'Duo通話のあと、相手の実際の声で練習できますか？',
      '通訳付きDuo通話で会員の双方が同意した場合に音声を保存します。サーバーからダウンロードできるのは30日間です。端末に保存した録音は、通話日から最長6か月間使えます。期限を過ぎるとAI音声に切り替わります。学習ルームを先に削除すると録音も削除されます。相手の音声は個人の語学練習だけに使い、転送・公開・外部共有はしないでください。\n\n'
          '学習ルームで編集を確定し、Practice（役割交代）を開きます。相手が通話で話した言語と自分の学習言語が同じで録音がある場合は、[Partner voice]でロボットの[AI voice]か、話す人の[Original voice]を選べます。言語が異なる場合や、編集したセリフ・録音のないセリフにはAI音声を使います。',
    ),
    'Chinese': DuoOriginalVoiceHelp(
      'Duo 通话结束后，可以用对方的真实声音练习吗？',
      'Duo 口译通话须双方会员同意才会保存原声。录音可在 30 天内从服务器下载。保存到手机的录音自通话日起最多可练习 6 个月。到期后使用 AI 语音，提前删除学习室也会删除录音。对方的录音仅限个人语言练习，请勿转发、公开发布或在应用外分享。\n\n'
          '在学习室完成最终编辑后，打开 Practice（角色互换）。如果对方在通话中说的语言与你要学的语言相同，并且有录音，可以在 [Partner voice] 中选择机器人图标的 [AI voice]，或说话人物图标的 [Original voice]。两种语言不同时，系统会使用 AI 语音。修改过的台词或没有录音的台词也由 AI 朗读。',
    ),
    'Spanish': DuoOriginalVoiceHelp(
      '¿Puedo practicar con la voz real de mi interlocutor después de una llamada Duo?',
      'En las llamadas Duo con interpretación, ambos miembros deben aceptar que se guarden las voces. Las grabaciones se pueden descargar durante 30 días y usar en el teléfono hasta seis meses después de la llamada. Después, se usa la voz de IA. Si eliminas antes la sala de estudio, también se eliminan sus grabaciones. Usa la voz de tu interlocutor solo para practicar el idioma en privado. No la reenvíes, publiques ni compartas fuera de la app.\n\n'
          'Confirma tus ediciones y abre Practice (intercambio de roles). Si tu interlocutor habló el idioma que estás aprendiendo y hay grabaciones, en [Partner voice] puedes elegir [AI voice] (icono de robot) u [Original voice] (icono de una persona hablando). Si los idiomas son distintos, Practice utiliza la voz de IA. La IA también lee las frases editadas o sin grabación.',
    ),
    'French': DuoOriginalVoiceHelp(
      'Puis-je m’entraîner avec la vraie voix de mon partenaire après un appel Duo ?',
      'Les voix sont enregistrées lors d’un appel Duo avec interprétation si les deux membres donnent leur accord. Les enregistrements sont téléchargeables pendant 30 jours et restent utilisables sur le téléphone pendant six mois au maximum à compter de l’appel. Ensuite, la voix de l’IA prend le relais. La suppression de la salle d’étude efface les enregistrements plus tôt. Réservez la voix de votre partenaire à votre pratique personnelle de la langue. Ne la transférez, ne la publiez et ne la partagez pas en dehors de l’application.\n\n'
          'Validez vos modifications, puis ouvrez Practice (échange de rôles). Si votre partenaire a parlé la langue que vous apprenez et que des enregistrements sont disponibles, choisissez [AI voice] (icône de robot) ou [Original voice] (icône d’une personne qui parle) dans [Partner voice]. Si les langues diffèrent, Practice utilise la voix de l’IA. L’IA lit aussi les répliques modifiées ou sans enregistrement.',
    ),
    'German': DuoOriginalVoiceHelp(
      'Kann ich nach einem Duo-Anruf mit der echten Stimme meines Gesprächspartners üben?',
      'Bei gedolmetschten Duo-Anrufen werden Stimmen gespeichert, wenn beide Mitglieder zustimmen. Die Aufnahmen lassen sich 30 Tage lang herunterladen. Auf dem Handy gespeicherte Aufnahmen kannst du ab dem Gespräch bis zu sechs Monate lang verwenden. Danach liest die KI vor. Löschst du den Lernraum früher, werden die Aufnahmen ebenfalls gelöscht. Nutze die Stimme deines Gegenübers nur zum persönlichen Sprachtraining. Leite sie nicht weiter und veröffentliche oder teile sie nicht außerhalb der App.\n\n'
          'Schließe die Bearbeitung im Lernraum ab und öffne Practice (Rollentausch). Wenn dein Gegenüber in deiner Lernsprache gesprochen hat und Aufnahmen vorliegen, kannst du unter [Partner voice] zwischen [AI voice] (Robotersymbol) und [Original voice] (Symbol einer sprechenden Person) wählen. Bei unterschiedlichen Sprachen, bearbeiteten Zeilen oder fehlenden Aufnahmen liest die KI vor.',
    ),
    'Hindi': DuoOriginalVoiceHelp(
      'क्या Duo कॉल के बाद मैं अपने साथी की असली आवाज़ के साथ अभ्यास कर सकता हूँ?',
      'अनुवाद वाली Duo कॉल में रिकॉर्डिंग दोनों सदस्यों की सहमति से ही सहेजी जाती है। रिकॉर्डिंग 30 दिनों तक डाउनलोड की जा सकती है। फ़ोन में सहेजी गई रिकॉर्डिंग कॉल की तारीख से अधिकतम छह महीने तक सुनी जा सकती है। उसके बाद AI की आवाज़ इस्तेमाल होती है। अध्ययन कक्ष पहले हटाने पर उसकी रिकॉर्डिंग भी हट जाती है। साथी की आवाज़ का उपयोग केवल निजी भाषा अभ्यास के लिए करें। उसे आगे न भेजें, प्रकाशित न करें और ऐप से बाहर साझा न करें।\n\n'
          'अध्ययन कक्ष में संपादन पूरा करें और Practice (भूमिकाओं की अदला-बदली) खोलें। अगर साथी ने वही भाषा बोली है जो आप सीख रहे हैं और रिकॉर्डिंग उपलब्ध है, तो [Partner voice] में [AI voice] (रोबोट का आइकन) या [Original voice] (बोलते हुए व्यक्ति का आइकन) चुनें। भाषा अलग होने पर, या किसी पंक्ति को बदलने या उसकी रिकॉर्डिंग न होने पर, उसे AI पढ़ता है।',
    ),
    'Russian': DuoOriginalVoiceHelp(
      'Можно ли после звонка Duo тренироваться с настоящим голосом собеседника?',
      'В звонке Duo с переводом голоса сохраняются с согласия обоих зарегистрированных участников. Записи можно скачать в течение 30 дней. Записи на телефоне доступны до шести месяцев с даты звонка. Затем используется голос ИИ. Если удалить учебную комнату раньше, её записи тоже удалятся. Используйте голос собеседника только для личных языковых занятий. Не пересылайте и не публикуйте записи и не делитесь ими за пределами приложения.\n\n'
          'Завершите правки в учебной комнате и откройте Practice (обмен ролями). Если собеседник говорил на языке, который вы изучаете, и записи доступны, в разделе [Partner voice] можно выбрать [AI voice] (значок робота) или [Original voice] (значок говорящего человека). Если языки различаются, используется голос ИИ. ИИ также озвучивает исправленные реплики и реплики без записи.',
    ),
    'Portuguese': DuoOriginalVoiceHelp(
      'Posso praticar com a voz real do meu parceiro depois de uma chamada Duo?',
      'Nas chamadas Duo com interpretação, as vozes só são gravadas se os dois membros concordarem. As gravações podem ser baixadas por 30 dias e usadas no telefone por até seis meses a partir da chamada. Depois, a prática usa a voz da IA. Excluir a sala de estudos antes disso também remove as gravações. Use a voz do parceiro apenas para praticar o idioma em particular. Não encaminhe, publique nem compartilhe a gravação fora do app.\n\n'
          'Conclua a edição na sala de estudos e abra Practice (troca de papéis). Se o parceiro falou o idioma que você está aprendendo e há gravações disponíveis, escolha [AI voice] (ícone de robô) ou [Original voice] (ícone de uma pessoa falando) em [Partner voice]. Se os idiomas forem diferentes, a voz usada será a da IA. A IA também lê as falas editadas ou sem gravação.',
    ),
    'Italian': DuoOriginalVoiceHelp(
      'Posso esercitarmi con la voce reale del mio interlocutore dopo una chiamata Duo?',
      'Nelle chiamate Duo con interpretazione, le voci vengono salvate con il consenso di entrambi gli iscritti. Le registrazioni si possono scaricare per 30 giorni. Sul telefono restano utilizzabili per un massimo di sei mesi dalla chiamata. Poi si usa la voce dell’IA. Eliminare prima la sala studio rimuove anche le sue registrazioni. Usa la voce dell’altra persona solo per esercitarti con la lingua in privato. Non inoltrare, pubblicare o condividere le registrazioni fuori dall’app.\n\n'
          'Conferma le modifiche e apri Practice (scambio dei ruoli). Se il tuo interlocutore ha parlato nella lingua che stai imparando e ci sono registrazioni, sotto [Partner voice] puoi scegliere [AI voice] (icona del robot) o [Original voice] (icona di una persona che parla). Se le lingue sono diverse, viene usata la voce dell’IA. L’IA legge anche le battute modificate o prive di registrazione.',
    ),
    'Dutch': DuoOriginalVoiceHelp(
      'Kan ik na een Duo-gesprek oefenen met de echte stem van mijn gesprekspartner?',
      'Tijdens een Duo-gesprek met tolk worden stemmen alleen opgeslagen als beide leden instemmen. Je kunt opnamen 30 dagen lang downloaden en op je telefoon gebruiken tot zes maanden na het gesprek. Daarna gebruikt Practice de AI-stem. Als je de studieruimte eerder verwijdert, worden de opnamen ook verwijderd. Gebruik de stem van je gesprekspartner uitsluitend voor persoonlijke taaloefening. Stuur opnamen niet door en publiceer of deel ze niet buiten de app.\n\n'
          'Rond de bewerkingen af en open Practice (rollen wisselen). Heeft je gesprekspartner gesproken in de taal die jij leert en zijn er opnamen beschikbaar, dan kun je onder [Partner voice] kiezen tussen [AI voice] (roboticoon) en [Original voice] (icoon van een sprekende persoon). Bij verschillende talen gebruikt Practice de AI-stem. De AI leest ook aangepaste zinnen en zinnen zonder opname voor.',
    ),
  };
}
