import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:async';
import 'dart:ui';
import '/custom_code/services/taste_trial.dart';
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'chat_detail_model.dart';
export 'chat_detail_model.dart';

class ChatDetailWidget extends StatefulWidget {
  const ChatDetailWidget({
    super.key,
    this.historyRef,
  });

  final DocumentReference? historyRef;

  static String routeName = 'ChatDetail';
  static String routePath = '/chatDetail';

  @override
  State<ChatDetailWidget> createState() => _ChatDetailWidgetState();
}

class _ChatDetailWidgetState extends State<ChatDetailWidget> {
  late ChatDetailModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _entryCheck = TasteTrial.active ? _canEnterTasteStudy() : null;
    _model = createModel(context, () => ChatDetailModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// 🍬 [TASTE] 맛보기 공부방을 나갈 때: 안내 → 로그인(새로 가입)하면 남고,
  ///   나가면 이 방을 지운다(`services/taste_trial.dart`).
  bool _leavingTaste = false;
  Future<bool>? _entryCheck;

  Future<bool> _canEnterTasteStudy() async {
    final ref = widget.historyRef;
    if (ref == null) return false;
    try {
      return await FirebaseFirestore.instance.runTransaction((tx) async {
        final snapshot = await tx.get(ref);
        if (!snapshot.exists) return false;
        final data = snapshot.data() as Map<String, dynamic>;
        final endedAt = data[TasteTrial.duoEndedAtField];
        if (endedAt == null) return true; // other trial modes
        if (!TasteTrial.canOpenDuoStudy(endedAt, DateTime.now())) return false;
        if (data[TasteTrial.duoOpenedAtField] == null) {
          tx.update(ref, {TasteTrial.duoOpenedAtField: FieldValue.serverTimestamp()});
        }
        return true;
      });
    } catch (_) {
      return false;
    }
  }

  Future<void> _leaveTasteStudyRoom() async {
    if (_leavingTaste) return;
    _leavingTaste = true;
    final ref = widget.historyRef;
    final kept = await TasteTrial.askKeepOnStudyLeave(context);
    if (ref != null && !kept) await TasteTrial.deleteRoom(ref);
    if (ref != null && kept) {
      try {
        await ref.update({
          TasteTrial.duoEndedAtField: FieldValue.delete(),
          TasteTrial.duoOpenedAtField: FieldValue.delete(),
        });
      } catch (_) {
        // The server cleanup also preserves rooms whose owner has signed up.
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entryCheck;
    if (entry != null) {
      return FutureBuilder<bool>(
        future: entry,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.data != true) {
            final ko = View.of(context).platformDispatcher.locale.languageCode == 'ko';
            return Scaffold(
              appBar: AppBar(),
              body: Center(child: Text(ko
                  ? '\uc774 \ub300\ud654\ub97c \uc5f4 \uc218 \uc5c6\uc5b4\uc694. \ud1b5\ud654 \uc885\ub8cc \ud6c4 72\uc2dc\uac04 \uc774\ub0b4\uc778\uc9c0 \ud655\uc778\ud574 \uc8fc\uc138\uc694.'
                  : 'This conversation is unavailable. Study Room opens within 72 hours of the call.')),
            );
          }
          return _buildStudyScope(context);
        },
      );
    }
    return _buildStudyScope(context);
  }

  Widget _buildStudyScope(BuildContext context) {
    return PopScope(
      canPop: !TasteTrial.active,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_leaveTasteStudyRoom());
      },
      child: _buildPage(context),
    );
  }

  Widget _buildPage(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: SafeArea(
          top: true,
          bottom: true,
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              Expanded(
                child: Container(
                  width: MediaQuery.sizeOf(context).width * 1.0,
                  child: custom_widgets.ChatHistoryMaster(
                    width: MediaQuery.sizeOf(context).width * 1.0,
                    height: MediaQuery.sizeOf(context).height * 1.0,
                    historyDoc: widget!.historyRef!,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
