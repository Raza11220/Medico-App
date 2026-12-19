import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/medico_icon.dart';

import 'package:medico/features/appointments/widgets/visit_participant.dart';
import 'package:medico/features/chat/screens/appointment_chat_screen.dart';

class VideoCallScreen extends StatefulWidget {
  const VideoCallScreen({super.key, required this.appointmentId});

  final String appointmentId;

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  RtcEngine? _engine;
  late final Future<void> _setupTask;

  StreamSubscription<User?>? _authSubscription;
  Timer? _joinTimer;

  String? _accountId;
  String? _channel;
  String? _error;

  int? _remoteUid;
  int? _localUid;

  bool _ready = false;
  bool _joined = false;
  bool _muted = false;
  bool _cameraOff = false;
  bool _renewing = false;
  bool _controlBusy = false;
  bool _closing = false;
  bool _disposed = false;
  bool _permissionDenied = false;
  bool _retryToken = false;

  String _status = 'Preparing consultation…';

  bool get _active => mounted && !_disposed && !_closing;

  @override
  void initState() {
    super.initState();

    _accountId = FirebaseAuth.instance.currentUser?.uid;
    _setupTask = _prepare();

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user?.uid != _accountId && _active) {
        _fail('Your session changed. Please sign in again.');
      }
    });
  }

  Future<Map<String, dynamic>> _fetchToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != _accountId) {
      throw StateError('Please sign in again.');
    }

    await user.getIdToken();

    final callable = FirebaseFunctions.instanceFor(region: 'us-central1')
        .httpsCallable(
          'getAgoraToken',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 40)),
        );

    final result = await callable.call({'appointmentId': widget.appointmentId});

    if (result.data is! Map) {
      throw StateError('Invalid response from the call server.');
    }

    final data = Map<String, dynamic>.from(result.data as Map);

    for (final field in ['appId', 'channelName', 'token']) {
      if (data[field] is! String || (data[field] as String).isEmpty) {
        throw StateError('The call server returned incomplete details.');
      }
    }

    if (data['uid'] is! num || ![1, 2].contains((data['uid'] as num).toInt())) {
      throw StateError('Invalid call identity.');
    }

    return data;
  }

  String _errorText(Object error) {
    if (error is AgoraRtcException) {
      return 'Video call setup failed (Agora ${error.code}). '
          'Go back and rejoin the call.';
    }

    if (error is FirebaseFunctionsException) {
      if (error.code == 'unavailable' || error.code == 'deadline-exceeded') {
        final detail = error.message?.trim() ?? '';
        if (detail.isNotEmpty &&
            detail.toLowerCase().replaceAll('_', '-') != error.code) {
          return detail;
        }
        if (kDebugMode &&
            !kIsWeb &&
            const String.fromEnvironment('FUNCTIONS_HOST') == '127.0.0.1') {
          return 'Cannot reach the local call server. Check the Functions '
              'emulator and USB forwarding on port 5001, then retry.';
        }
        return 'Cannot reach the call server. Check your connection and retry.';
      }

      return error.message ?? 'Call error: ${error.code}';
    }

    if (error is StateError) {
      return error.message.toString();
    }

    return 'Could not start the call. Go back and try again.';
  }

  Future<void> _prepare() async {
    try {
      final permissions = await [
        Permission.camera,
        Permission.microphone,
      ].request();

      if (!_active) return;

      if (permissions[Permission.camera] != PermissionStatus.granted ||
          permissions[Permission.microphone] != PermissionStatus.granted) {
        _permissionDenied = true;
        throw StateError(
          'Camera and microphone permissions are required. '
          'Allow them in app settings, then reopen this screen.',
        );
      }

      setState(() => _status = 'Checking your appointment…');

      final Map<String, dynamic> details;
      try {
        details = await _fetchToken();
      } on FirebaseFunctionsException catch (error) {
        _retryToken =
            error.code == 'unavailable' || error.code == 'deadline-exceeded';
        rethrow;
      }

      if (!_active) return;

      _channel = details['channelName'] as String;
      _localUid = (details['uid'] as num).toInt();

      final engine = createAgoraRtcEngine();
      _engine = engine;

      await engine.initialize(
        RtcEngineContext(
          appId: details['appId'] as String,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );

      if (!_active) return;

      engine.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (connection, elapsed) {
            if (!_active) return;

            _joinTimer?.cancel();

            setState(() {
              _joined = true;
              _status = _remoteUid == null
                  ? 'Waiting for the other participant…'
                  : 'Connected';
            });
          },
          onUserJoined: (connection, remoteUid, elapsed) {
            if (!_active) return;

            // The backend assigns patient=1 and doctor=2.
            final expectedUid = _localUid == 1 ? 2 : 1;
            if (remoteUid != expectedUid) return;

            setState(() {
              _remoteUid = remoteUid;
              _status = 'Connected';
            });
          },
          onUserOffline: (connection, remoteUid, reason) {
            if (!_active || _remoteUid != remoteUid) return;

            setState(() {
              _remoteUid = null;
              _status = 'The other participant has left.';
            });
          },
          onConnectionStateChanged: (connection, state, reason) {
            if (!_active) return;

            if (state == ConnectionStateType.connectionStateReconnecting) {
              setState(() => _status = 'Reconnecting…');
            } else if (state == ConnectionStateType.connectionStateConnected) {
              setState(() {
                _status = _remoteUid == null
                    ? 'Waiting for the other participant…'
                    : 'Connected';
              });
            } else if (state == ConnectionStateType.connectionStateFailed) {
              _fail('Connection failed. Go back and rejoin the call.');
            }
          },
          onTokenPrivilegeWillExpire: (connection, token) {
            unawaited(_renewToken());
          },
          onRequestToken: (connection) {
            unawaited(_renewToken());
          },
          onError: (code, message) {
            _fail(
              'Video call error: ${code.name}. '
              'Go back and try again.',
            );
          },
        ),
      );

      await engine.enableVideo();
      if (!_active) return;

      await engine.enableAudio();
      if (!_active) return;

      // Use Agora's default video audio route. Forcing the current channel's
      // speaker before joining can abort Android setup with Agora error -3.
      await engine.startPreview();
      if (!_active) return;

      setState(() {
        _ready = true;
        _status = 'Joining consultation…';
      });

      _joinTimer = Timer(const Duration(seconds: 30), () {
        if (_active && !_joined) {
          _fail('Joining timed out. Check your connection and retry.');
        }
      });

      await engine.joinChannel(
        token: details['token'] as String,
        channelId: _channel!,
        uid: _localUid!,
        options: const ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileCommunication,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );
    } catch (error) {
      _fail(_errorText(error));
    }
  }

  Future<void> _renewToken() async {
    if (!_active || _renewing || _engine == null) return;

    _renewing = true;

    try {
      final details = await _fetchToken();

      if (!_active) return;

      if (details['channelName'] != _channel ||
          (details['uid'] as num).toInt() != _localUid) {
        throw StateError('Call identity changed. Please rejoin.');
      }

      await _engine!.renewToken(details['token'] as String);
    } catch (error) {
      _fail(_errorText(error));
    } finally {
      _renewing = false;
    }
  }

  void _fail(String message) {
    if (!_active) return;

    _joinTimer?.cancel();

    setState(() {
      _error = message;
      _closing = true;
      _ready = false;
      _joined = false;
    });

    // Wait for setup before releasing native resources.
    unawaited(_setupTask.then((_) => _release()));
  }

  Future<void> _release() async {
    final engine = _engine;
    _engine = null;

    if (engine == null) return;

    try {
      await engine.stopPreview();
    } catch (_) {}

    try {
      await engine.leaveChannel();
    } catch (_) {}

    try {
      await engine.release();
    } catch (_) {}
  }

  Future<void> _control(Future<void> Function(RtcEngine) action) async {
    final engine = _engine;

    if (!_active || !_ready || _controlBusy || engine == null) return;

    setState(() => _controlBusy = true);

    try {
      await action(engine);
    } catch (_) {
      if (mounted && _active) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not change this control.')),
        );
      }
    } finally {
      if (_active) setState(() => _controlBusy = false);
    }
  }

  Future<void> _toggleMic() async {
    await _control((engine) async {
      final next = !_muted;
      await engine.muteLocalAudioStream(next);
      if (_active) setState(() => _muted = next);
    });
  }

  Future<void> _toggleCamera() async {
    await _control((engine) async {
      final next = !_cameraOff;
      await engine.enableLocalVideo(!next);
      if (_active) setState(() => _cameraOff = next);
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _closing = true;
    _joinTimer?.cancel();
    _authSubscription?.cancel();

    unawaited(_setupTask.then((_) => _release()));

    super.dispose();
  }

  Widget _message(String text) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            height: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _videoArea() {
    final engine = _engine;

    if (_error != null) return _message(_error!);

    if (!_ready || engine == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return ConsultationStage(
      remote: _remoteUid == null
          ? _message(_status)
          : AgoraVideoView(
              controller: VideoViewController.remote(
                rtcEngine: engine,
                canvas: VideoCanvas(uid: _remoteUid),
                connection: RtcConnection(channelId: _channel),
              ),
            ),
      local: _cameraOff
          ? const Icon(Icons.videocam_off, color: Colors.white)
          : AgoraVideoView(
              controller: VideoViewController(
                rtcEngine: engine,
                canvas: const VideoCanvas(uid: 0),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controlsEnabled = _ready && !_closing && !_controlBusy;
    return Scaffold(
      backgroundColor: AppColors.navy,
      appBar: AppBar(
        title: VisitParticipant(
          appointmentId: widget.appointmentId,
          fallback: 'Video consultation',
        ),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        actions: [
          if (!kIsWeb && _ready)
            IconButton(
              tooltip: 'Switch camera',
              onPressed: controlsEnabled && !_cameraOff
                  ? () => _control((engine) => engine.switchCamera())
                  : null,
              icon: const Icon(Icons.cameraswitch),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _videoArea(),
              ),
            ),
            if (_error != null || !_ready || _remoteUid != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  _error != null ? 'Call unavailable' : _status,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            if (_error != null && _retryToken)
              FilledButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        VideoCallScreen(appointmentId: widget.appointmentId),
                  ),
                ),
                child: const Text('Retry connection'),
              ),
            if (_error != null && _permissionDenied && !kIsWeb)
              TextButton(
                onPressed: () async {
                  await openAppSettings();
                },
                child: const Text(
                  'Open app settings',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            CallControls(
              muted: _muted,
              cameraOff: _cameraOff,
              mic: controlsEnabled ? _toggleMic : null,
              camera: controlsEnabled ? _toggleCamera : null,
              chat: _ready && !_closing
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AppointmentChatScreen(
                          appointmentId: widget.appointmentId,
                          title: 'Consultation chat',
                          inCall: true,
                        ),
                      ),
                    )
                  : null,
              leave: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class ConsultationStage extends StatelessWidget {
  const ConsultationStage({
    super.key,
    required this.remote,
    required this.local,
  });
  final Widget remote, local;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final compact = size.maxHeight < 280;
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            remote,
            if (!compact)
              Positioned(
                top: 14,
                left: 14,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: const Row(
                    children: [
                      MedicoIcon(MedicoGlyph.shieldWhite, size: 16),
                      SizedBox(width: 6),
                      Text(
                        'Private consultation',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              right: 12,
              bottom: 12,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: compact ? 62 : 88,
                  height: compact ? 78 : 124,
                  child: ColoredBox(
                    color: const Color(0xFF173E62),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        local,
                        const Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: ColoredBox(
                            color: Colors.black54,
                            child: Text(
                              'You',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class CallControls extends StatelessWidget {
  const CallControls({
    super.key,
    required this.muted,
    required this.cameraOff,
    required this.mic,
    required this.camera,
    required this.chat,
    required this.leave,
  });
  final bool muted, cameraOff;
  final VoidCallback? mic, camera, chat;
  final VoidCallback leave;

  @override
  Widget build(BuildContext context) {
    Widget action(
      String label,
      String tooltip,
      Widget icon,
      VoidCallback? tap, {
      bool danger = false,
    }) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filled(
            tooltip: tooltip,
            onPressed: tap,
            style: IconButton.styleFrom(
              minimumSize: const Size(56, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: danger
                  ? const Color(0xFFD93848)
                  : const Color(0xFF193F61),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.white12,
            ),
            icon: Opacity(opacity: tap == null ? 0.45 : 1, child: icon),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tap == null ? Colors.white54 : Colors.white,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Row(
          children: [
            action(
              muted ? 'Unmute' : 'Mute',
              muted ? 'Unmute microphone' : 'Mute microphone',
              muted
                  ? const Icon(Icons.mic_off)
                  : const MedicoIcon(MedicoGlyph.mic),
              mic,
            ),
            action(
              'Camera',
              cameraOff ? 'Turn camera on' : 'Turn camera off',
              cameraOff
                  ? const Icon(Icons.videocam_off)
                  : const MedicoIcon(MedicoGlyph.videoWhite),
              camera,
            ),
            action(
              'Chat',
              'Open consultation chat',
              const MedicoIcon(MedicoGlyph.chat),
              chat,
            ),
            action(
              'End call',
              'Leave call',
              const MedicoIcon(MedicoGlyph.phone),
              leave,
              danger: true,
            ),
          ],
        ),
      ),
    );
  }
}
