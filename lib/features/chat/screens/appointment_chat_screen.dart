import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/medico_icon.dart';

import 'package:medico/core/utils/date_format.dart';
import 'package:medico/features/appointments/widgets/visit_participant.dart';
import 'package:medico/features/video_call/screens/video_lobby_screen.dart';

class AppointmentChatScreen extends StatefulWidget {
  const AppointmentChatScreen({
    super.key,
    required this.appointmentId,
    required this.title,
    this.inCall = false,
  });

  final String appointmentId;
  final String title;
  final bool inCall;

  @override
  State<AppointmentChatScreen> createState() => _AppointmentChatScreenState();
}

class _AppointmentChatScreenState extends State<AppointmentChatScreen> {
  final _controller = TextEditingController();
  late final String? _uid;
  late final Stream<User?> _authStream;
  late final DocumentReference<Map<String, dynamic>> _appointment;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _appointmentStream;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _messagesStream;
  int _limit = 50;
  bool _sending = false;
  String? _sendError;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    _authStream = FirebaseAuth.instance.authStateChanges();
    _appointment = FirebaseFirestore.instance
        .collection('appointments')
        .doc(widget.appointmentId);
    _appointmentStream = _appointment.snapshots();
    _loadMessages();
  }

  void _loadMessages() {
    _messagesStream = _appointment
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(_limit)
        .snapshots(includeMetadataChanges: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (text.length > 2000) {
      setState(() => _sendError = 'Use 2,000 characters or fewer.');
      return;
    }
    if (_uid == null || FirebaseAuth.instance.currentUser?.uid != _uid) {
      setState(() => _sendError = 'Your session changed. Go back and sign in.');
      return;
    }
    setState(() {
      _sending = true;
      _sendError = null;
    });
    final message = _appointment.collection('messages').doc();
    try {
      // Online transaction checks current appointment state before writing.
      // The document ID is allocated outside the retryable callback.
      await FirebaseFirestore.instance.runTransaction<void>((
        transaction,
      ) async {
        final snapshot = await transaction.get(_appointment);
        final booking = snapshot.data();
        if (booking == null || booking['status'] != 'confirmed') {
          throw StateError(
            'Messaging is available for confirmed appointments only.',
          );
        }
        transaction.set(message, {
          'senderId': _uid,
          'text': text,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (!mounted) return;
      _controller.clear();
    } on StateError catch (error) {
      if (mounted) setState(() => _sendError = error.message.toString());
    } on FirebaseException catch (error) {
      if (mounted) {
        setState(
          () => _sendError = error.code == 'permission-denied'
              ? 'Message not sent. Check whether this visit is still active.'
              : 'Message not sent (${error.code}). Check your connection and tap Send to retry.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _sendError =
              'Message not sent. Your text is kept below; tap Send to retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _notice(String text, {VoidCallback? retry}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MedicoIcon(MedicoGlyph.chat, color: AppColors.teal, size: 40),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center),
            if (retry != null)
              TextButton(onPressed: retry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }

  final _marking = <String>{};
  void _read(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    if (!_marking.add(document.id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) {
        _marking.remove(document.id);
        return;
      }
      try {
        await document.reference.update({
          'readAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        _marking.remove(document.id);
      }
    });
  }

  Widget _bubble(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();
    final mine = data['senderId'] == _uid;
    if (!mine && data['readAt'] == null) _read(document);
    return ConsultationBubble(
      mine: mine,
      text: data['text'] is String ? data['text'] : '',
      time: data['createdAt'] is Timestamp
          ? formatVisitTime(context, data['createdAt'])
          : '',
      pending: document.metadata.hasPendingWrites,
      read: data['readAt'] != null,
    );
  }

  Widget _messages() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _messagesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _notice(
            'Could not load messages. Check your connection and try again.',
            retry: () => setState(_loadMessages),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        final more = docs.length >= _limit;
        return Column(
          children: [
            if (snapshot.data!.metadata.isFromCache)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Showing saved messages. Connecting to server…',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            Expanded(
              child: docs.isEmpty
                  ? _notice('No messages yet. Start your conversation below.')
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length + (more ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == docs.length) {
                          return TextButton(
                            onPressed: () => setState(() {
                              _limit += 50;
                              _loadMessages();
                            }),
                            child: const Text('Load earlier messages'),
                          );
                        }
                        return _bubble(docs[index]);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _conversation() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _appointmentStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _notice(
            'Chat is unavailable. Check your connection and account access.',
            retry: () =>
                setState(() => _appointmentStream = _appointment.snapshots()),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final booking = snapshot.data!.data();
        if (booking == null) return _notice('Appointment not found.');
        final status = booking['status'];
        if (status != 'confirmed' && status != 'completed') {
          return _notice(
            'Chat opens after the doctor confirms this appointment.',
          );
        }
        final writable = status == 'confirmed';
        return Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE1F5F4),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const MedicoIcon(MedicoGlyph.shield, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      writable
                          ? 'Your consultation messages'
                          : 'Consultation completed. Chat is read-only.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _messages()),
            if (writable &&
                !widget.inCall &&
                MediaQuery.viewInsetsOf(context).bottom == 0)
              Card.outlined(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: ListTile(
                  leading: const MedicoIcon(MedicoGlyph.video),
                  title: const Text('Video consultation'),
                  subtitle: Text(formatVisitTime(context, booking['startAt'])),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          VideoLobbyScreen(appointmentId: widget.appointmentId),
                    ),
                  ),
                ),
              ),
            if (_sendError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  _sendError!,
                  style: const TextStyle(color: Color(0xFFB3261E)),
                ),
              ),
            if (writable)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        enabled: !_sending,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 2000,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Write a message…',
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(26)),
                          ),
                          filled: true,
                          fillColor: AppColors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _sending
                        ? const SizedBox(
                            width: 48,
                            height: 48,
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton.filled(
                            tooltip: 'Send message',
                            onPressed: _send,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.teal,
                            ),
                            icon: const MedicoIcon(MedicoGlyph.send),
                          ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_sending,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: VisitParticipant(
            appointmentId: widget.appointmentId,
            fallback: widget.title,
          ),
          backgroundColor: AppColors.background,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: StreamBuilder<User?>(
                stream: _authStream,
                initialData: FirebaseAuth.instance.currentUser,
                builder: (context, snapshot) {
                  if (snapshot.hasError ||
                      _uid == null ||
                      snapshot.data?.uid != _uid) {
                    return _notice(
                      'Your session changed. Go back and sign in again.',
                    );
                  }
                  return _conversation();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ConsultationBubble extends StatelessWidget {
  const ConsultationBubble({
    super.key,
    required this.mine,
    required this.text,
    required this.time,
    this.pending = false,
    this.read = false,
  });
  final bool mine, pending, read;
  final String text, time;

  @override
  Widget build(BuildContext context) {
    final meta = [
      if (time.isNotEmpty) time,
      if (mine)
        pending
            ? 'Sending'
            : read
            ? 'Read'
            : 'Sent',
    ];
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .78 < 520
              ? MediaQuery.sizeOf(context).width * .78
              : 520,
        ),
        margin: const EdgeInsets.symmetric(vertical: 7),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: mine ? const Color(0xFFDDF3F3) : AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: mine ? null : Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SelectableText(
              text,
              style: const TextStyle(color: AppColors.navy, height: 1.4),
            ),
            if (meta.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                meta.join('  \u2022  '),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
