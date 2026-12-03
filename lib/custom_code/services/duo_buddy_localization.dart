import 'system_ui_language.dart';

/// Duo 버디(서버 이름 talk host)와 푸시 받기 시간 문구. 폰 언어로 고르고,
/// 없는 키는 영어로 떨어진다. `{n}`·`{t}`·`{topic}`은 부르는 쪽이 채운다.
class DuoBuddyCopy {
  const DuoBuddyCopy._(this._values);

  final Map<String, String> _values;

  String operator [](String key) => _values[key] ?? _english[key] ?? key;

  String fill(String key, Map<String, String> values) {
    var out = this[key];
    values.forEach((k, v) => out = out.replaceAll('{$k}', v));
    return out;
  }

  String hours(int n) => n <= 0 ? this['pushOff'] : fill('hoursN', {'n': '$n'});

  static DuoBuddyCopy forSystemLocale() =>
      DuoBuddyCopy._(_copies[systemUiLanguageName().trim()] ?? _english);

  static const _english = <String, String>{
    'guestPostedPush':
        'Your invitation stays on the board for {n} h, even with the app closed. When someone taps it you get a notification. Accept it and a 3-minute interpreted call starts.',
    'pushFor': 'Get notified for',
    'pushOff': 'Off',
    'hoursN': '{n} h',
    'pushHint':
        'Even with the app closed, you get a notification when someone taps your invitation.',
    'pushDenied':
        'Notifications are off for StealthVox. Turn them on in your phone settings to get requests while the app is closed.',
    'pushLeft': 'Notifications · {t} left',
    'pushSent':
        'We notified the host. Waiting up to a minute while they open the app…',
    'requesterNoTime':
        'You have no remaining time. Charge time to talk with this person.',
  };

  static const _copies = <String, Map<String, String>>{
    'Korean': {
      'guestPostedPush':
          '앱을 닫아도 {n}시간 동안 초대글이 게시판에 남아요. 누군가 누르면 알림이 오고, 수락하면 3분 통역 대화가 시작돼요.',
      'pushFor': '푸시 받기',
      'pushOff': '끄기',
      'hoursN': '{n}시간',
      'pushHint': '앱을 닫아도 누가 내 초대글을 누르면 알림이 와요.',
      'pushDenied':
          'StealthVox 알림이 꺼져 있어요. 앱을 닫은 동안 요청을 받으려면 폰 설정에서 알림을 켜 주세요.',
      'pushLeft': '푸시 · {t} 남음',
      'pushSent': '초대자에게 알림을 보냈어요. 앱을 열 때까지 최대 1분 기다려요…',
      'requesterNoTime': '남은 이용 시간이 없어요. 시간을 충전하면 이분과 대화할 수 있어요.',
    },
    'Japanese': {
      'guestPostedPush':
          'アプリを閉じても{n}時間、招待が掲示板に残ります。誰かがタップすると通知が届き、応答すると3分間の通訳会話が始まります。',
      'pushFor': '通知を受け取る',
      'pushOff': 'オフ',
      'hoursN': '{n}時間',
      'pushHint': 'アプリを閉じていても、誰かが招待をタップすると通知が届きます。',
      'pushDenied':
          'StealthVoxの通知がオフです。アプリを閉じている間もリクエストを受けるには、端末の設定で通知をオンにしてください。',
      'pushLeft': '通知 · 残り{t}',
      'pushSent': '招待者に通知しました。アプリを開くまで最大1分待ちます…',
      'requesterNoTime': '残り時間がありません。チャージするとこの方と話せます。',
    },
    'Chinese': {
      'guestPostedPush': '即使关闭应用，邀请也会在公告板保留{n}小时。有人点击时你会收到通知，接听后开始3分钟翻译对话。',
      'pushFor': '接收通知',
      'pushOff': '关闭',
      'hoursN': '{n}小时',
      'pushHint': '即使关闭应用，有人点击你的邀请时也会收到通知。',
      'pushDenied': 'StealthVox 的通知已关闭。要在关闭应用时接收请求，请在手机设置中开启通知。',
      'pushLeft': '通知 · 剩余{t}',
      'pushSent': '已通知邀请者。等待对方打开应用，最多1分钟…',
      'requesterNoTime': '你没有剩余时间。充值后即可与此人对话。',
    },
    'Spanish': {
      'guestPostedPush':
          'Tu invitación se queda en el tablón {n} h, aunque cierres la app. Cuando alguien la toque recibirás un aviso; acepta y empieza una llamada interpretada de 3 minutos.',
      'pushFor': 'Recibir avisos durante',
      'pushOff': 'No',
      'hoursN': '{n} h',
      'pushHint':
          'Aunque cierres la app, te avisamos cuando alguien toque tu invitación.',
      'pushDenied':
          'Las notificaciones de StealthVox están desactivadas. Actívalas en los ajustes del teléfono para recibir solicitudes con la app cerrada.',
      'pushLeft': 'Avisos · quedan {t}',
      'pushSent':
          'Avisamos al anfitrión. Esperamos hasta un minuto a que abra la app…',
      'requesterNoTime':
          'No te queda tiempo. Recarga tiempo para hablar con esta persona.',
    },
    'French': {
      'guestPostedPush':
          'Votre invitation reste sur le tableau {n} h, même app fermée. Quand quelqu’un la touche, vous recevez une notification ; acceptez et un appel interprété de 3 minutes démarre.',
      'pushFor': 'Recevoir les notifications pendant',
      'pushOff': 'Non',
      'hoursN': '{n} h',
      'pushHint':
          'Même app fermée, vous êtes averti quand quelqu’un touche votre invitation.',
      'pushDenied':
          'Les notifications de StealthVox sont désactivées. Activez-les dans les réglages du téléphone pour recevoir des demandes app fermée.',
      'pushLeft': 'Notifications · encore {t}',
      'pushSent':
          'L’hôte a été averti. On attend jusqu’à une minute qu’il ouvre l’app…',
      'requesterNoTime':
          'Il ne vous reste plus de temps. Rechargez pour parler avec cette personne.',
    },
    'German': {
      'guestPostedPush':
          'Deine Einladung bleibt {n} Std. auf dem Board, auch bei geschlossener App. Tippt jemand darauf, bekommst du eine Benachrichtigung; nimm an und ein 3-minütiges Dolmetschgespräch beginnt.',
      'pushFor': 'Benachrichtigungen für',
      'pushOff': 'Aus',
      'hoursN': '{n} Std.',
      'pushHint':
          'Auch bei geschlossener App wirst du benachrichtigt, wenn jemand deine Einladung antippt.',
      'pushDenied':
          'Benachrichtigungen für StealthVox sind aus. Schalte sie in den Telefoneinstellungen ein, um Anfragen bei geschlossener App zu erhalten.',
      'pushLeft': 'Benachrichtigungen · noch {t}',
      'pushSent':
          'Der Gastgeber wurde benachrichtigt. Wir warten bis zu einer Minute, bis er die App öffnet…',
      'requesterNoTime':
          'Du hast keine Zeit mehr. Lade Zeit auf, um mit dieser Person zu sprechen.',
    },
    'Hindi': {
      'guestPostedPush':
          'ऐप बंद होने पर भी आपका निमंत्रण {n} घंटे बोर्ड पर रहेगा। कोई टैप करे तो सूचना आएगी; स्वीकार करते ही 3 मिनट की अनुवादित बातचीत शुरू होगी।',
      'pushFor': 'सूचना पाएँ',
      'pushOff': 'बंद',
      'hoursN': '{n} घंटे',
      'pushHint': 'ऐप बंद होने पर भी कोई आपका निमंत्रण टैप करे तो सूचना आएगी।',
      'pushDenied':
          'StealthVox की सूचनाएँ बंद हैं। ऐप बंद रहते अनुरोध पाने के लिए फ़ोन सेटिंग में सूचनाएँ चालू करें।',
      'pushLeft': 'सूचना · {t} बाकी',
      'pushSent': 'होस्ट को सूचना भेज दी। ऐप खुलने तक एक मिनट तक इंतज़ार…',
      'requesterNoTime':
          'आपका समय खत्म है। इस व्यक्ति से बात करने के लिए समय रिचार्ज करें।',
    },
    'Russian': {
      'guestPostedPush':
          'Ваше приглашение останется на доске {n} ч, даже при закрытом приложении. Когда кто-то нажмёт, придёт уведомление; примите, и начнётся 3-минутный переводной разговор.',
      'pushFor': 'Уведомления на',
      'pushOff': 'Выкл.',
      'hoursN': '{n} ч',
      'pushHint':
          'Даже при закрытом приложении вы получите уведомление, когда кто-то нажмёт на ваше приглашение.',
      'pushDenied':
          'Уведомления StealthVox выключены. Включите их в настройках телефона, чтобы получать запросы при закрытом приложении.',
      'pushLeft': 'Уведомления · осталось {t}',
      'pushSent':
          'Мы уведомили хозяина. Ждём до минуты, пока он откроет приложение…',
      'requesterNoTime':
          'У вас не осталось времени. Пополните время, чтобы поговорить с этим человеком.',
    },
    'Portuguese': {
      'guestPostedPush':
          'Seu convite fica no mural por {n} h, mesmo com o app fechado. Quando alguém tocar, você recebe um aviso; aceite e começa uma chamada interpretada de 3 minutos.',
      'pushFor': 'Receber avisos por',
      'pushOff': 'Não',
      'hoursN': '{n} h',
      'pushHint':
          'Mesmo com o app fechado, você recebe um aviso quando alguém toca no seu convite.',
      'pushDenied':
          'As notificações do StealthVox estão desligadas. Ative-as nas configurações do telefone para receber pedidos com o app fechado.',
      'pushLeft': 'Avisos · faltam {t}',
      'pushSent':
          'Avisamos o anfitrião. Esperando até um minuto ele abrir o app…',
      'requesterNoTime':
          'Você não tem tempo restante. Recarregue para conversar com esta pessoa.',
    },
    'Italian': {
      'guestPostedPush':
          'Il tuo invito resta in bacheca per {n} h, anche con l’app chiusa. Quando qualcuno lo tocca ricevi una notifica; accetta e parte una chiamata interpretata di 3 minuti.',
      'pushFor': 'Ricevi notifiche per',
      'pushOff': 'No',
      'hoursN': '{n} h',
      'pushHint':
          'Anche con l’app chiusa ricevi una notifica quando qualcuno tocca il tuo invito.',
      'pushDenied':
          'Le notifiche di StealthVox sono disattivate. Attivale nelle impostazioni del telefono per ricevere richieste ad app chiusa.',
      'pushLeft': 'Notifiche · ancora {t}',
      'pushSent':
          'Abbiamo avvisato l’host. Aspettiamo fino a un minuto che apra l’app…',
      'requesterNoTime':
          'Non hai più tempo. Ricarica per parlare con questa persona.',
    },
    'Dutch': {
      'guestPostedPush':
          'Je uitnodiging blijft {n} u op het bord staan, ook met gesloten app. Tikt iemand erop, dan krijg je een melding; accepteer en een tolkgesprek van 3 minuten begint.',
      'pushFor': 'Meldingen voor',
      'pushOff': 'Uit',
      'hoursN': '{n} u',
      'pushHint':
          'Ook als de app dicht is krijg je een melding wanneer iemand op je uitnodiging tikt.',
      'pushDenied':
          'Meldingen van StealthVox staan uit. Zet ze aan in je telefooninstellingen om verzoeken te krijgen als de app dicht is.',
      'pushLeft': 'Meldingen · nog {t}',
      'pushSent':
          'We hebben de gastheer gemeld. We wachten tot een minuut tot de app opent…',
      'requesterNoTime':
          'Je hebt geen tijd meer. Laad tijd op om met deze persoon te praten.',
    },
  };
}
