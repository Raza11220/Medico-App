import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_colors.dart';

class VideoCallScreen extends StatefulWidget {
  const VideoCallScreen({
    super.key,
    required this.appointmentId,
  });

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

  String _status = 'Preparing consultation…';

  bool get _active => mounted && !_disposed && !_closing;

  @override
  void initState() {
    super.initState();

    _accountId = FirebaseAuth.instance.currentUser?.uid;
    _setupTask = _prepare();

    _authSubscription =
        FirebaseAuth.instance.authStateChanges().listen((user) {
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

    final callable = FirebaseFunctions.instanceFor(
      region: 'us-central1',
    ).httpsCallable(
      'getAgoraToken',
      options: HttpsCallableOptions(
        timeout: const Duration(seconds: 40),
      ),
    );

    final result = await callable.call({
      'appointmentId': widget.appointmentId,
    });

    if (result.data is! Map) {
      throw StateError('Invalid response from the call server.');
    }

    final data = Map<String, dynamic>.from(result.data as Map);

    for (final field in ['appId', 'channelName', 'token']) {
      if (data[field] is! String ||
          (data[field] as String).isEmpty) {
        throw StateError('The call server returned incomplete details.');
      }
    }

    if (data['uid'] is! num ||
        ![1, 2].contains((data['uid'] as num).toInt())) {
      throw StateError('Invalid call identity.');
    }

    return data;
  }

  String _errorText(Object error) {
    if (error is FirebaseFunctionsException) {
      if (error.code == 'unavailable' ||
          error.code == 'deadline-exceeded') {
        return error.message ??
            'Cannot reach the call server. Check the running '
                'Functions terminal and your internet connection.';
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
        throw StateError(
          'Camera and microphone permissions are required. '
              'Allow them in app settings, then reopen this screen.',
        );
      }

      setState(() => _status = 'Checking your appointment…');

      final details = await _fetchToken();

      if (!_active) return;

      _channel = details['channelName'] as String;
      _localUid = (details['uid'] as num).toInt();

      final engine = createAgoraRtcEngine();
      _engine = engine;

      await engine.initialize(
        RtcEngineContext(
          appId: details['appId'] as String,
          channelProfile:
          ChannelProfileType.channelProfileCommunication,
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

            if (state ==
                ConnectionStateType.connectionStateReconnecting) {
              setState(() => _status = 'Reconnecting…');
            } else if (state ==
                ConnectionStateType.connectionStateConnected) {
              setState(() {
                _status = _remoteUid == null
                    ? 'Waiting for the other participant…'
                    : 'Connected';
              });
            } else if (state ==
                ConnectionStateType.connectionStateFailed) {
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
            _fail('Video call error: ${code.name}. '
                'Go back and try again.');
          },
        ),
      );

      await engine.enableVideo();
      if (!_active) return;

      await engine.enableAudio();
      if (!_active) return;

      await engine.setEnableSpeakerphone(true);
      if (!_active) return;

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
          channelProfile:
          ChannelProfileType.channelProfileCommunication,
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
      if (_active) {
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
      child: Padding(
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

    return Stack(
      children: [
        Positioned.fill(
          child: _remoteUid == null
              ? _message(_status)
              : AgoraVideoView(
            controller: VideoViewController.remote(
              rtcEngine: engine,
              canvas: VideoCanvas(uid: _remoteUid),
              connection: RtcConnection(channelId: _channel),
            ),
          ),
        ),
        Positioned(
          top: 16,
          right: 16,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 110,
              height: 155,
              child: ColoredBox(
                color: const Color(0xFF173E62),
                child: _cameraOff
                    ? const Icon(
                  Icons.videocam_off,
                  color: Colors.white,
                )
                    : AgoraVideoView(
                  controller: VideoViewController(
                    rtcEngine: engine,
                    canvas: const VideoCanvas(uid: 0),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controlsEnabled =
        _ready && !_closing && !_controlBusy;

    return Scaffold(
      backgroundColor: AppColors.navy,
      appBar: AppBar(
        title: const Text('Video consultation'),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _error == null ? _status : 'Call unavailable',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
            Expanded(child: _videoArea()),
            if (_error != null)
              TextButton(
                onPressed: () async {
                  await openAppSettings();
                },
                child: const Text(
                  'Open app settings',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 20,
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  IconButton.filled(
                    tooltip: _muted ? 'Unmute microphone' : 'Mute microphone',
                    onPressed: controlsEnabled ? _toggleMic : null,
                    icon: Icon(_muted ? Icons.mic_off : Icons.mic),
                  ),
                  IconButton.filled(
                    tooltip: _cameraOff ? 'Turn camera on' : 'Turn camera off',
                    onPressed: controlsEnabled ? _toggleCamera : null,
                    icon: Icon(
                      _cameraOff ? Icons.videocam_off : Icons.videocam,
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'Switch camera',
                    onPressed: controlsEnabled && !_cameraOff
                        ? () => _control((engine) => engine.switchCamera())
                        : null,
                    icon: const Icon(Icons.cameraswitch),
                  ),
                  IconButton.filled(
                    tooltip: 'Leave call',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFD93838),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.call_end),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}