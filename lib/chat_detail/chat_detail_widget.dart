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

  Future<void> _leaveTasteStudyRoom() async {
    if (_leavingTaste) return;
    _leavingTaste = true;
    final ref = widget.historyRef;
    final kept = await TasteTrial.askKeepOnStudyLeave(context);
    if (!kept && ref != null) await TasteTrial.deleteRoom(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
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
