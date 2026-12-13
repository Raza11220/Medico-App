import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';

class AppointmentChatScreen extends StatefulWidget {
  const AppointmentChatScreen({
    super.key,
    required this.appointmentId,
    required this.title,
  });

  final String appointmentId;
  final String title;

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
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.chat_bubble_outline,
              size: 40,
              color: AppColors.teal,
            ),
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
    final rawTime = data['createdAt'];
    final date = rawTime is Timestamp ? rawTime.toDate().toLocal() : null;
    final time = date == null
        ? ''
        : '${MaterialLocalizations.of(context).formatMediumDate(date)} · '
              '${TimeOfDay.fromDateTime(date).format(context)}';
    final pending = document.metadata.hasPendingWrites;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: 0.86,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: mine ? const Color(0xFFDDF3F3) : AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                data['text'] is String ? data['text'] as String : '',
                style: const TextStyle(color: AppColors.navy, height: 1.4),
              ),
              const SizedBox(height: 8),
              Text(
                '$time${mine ? (pending
                          ? ' · Sending'
                          : data['readAt'] != null
                          ? ' · Read'
                          : ' · Sent') : ''}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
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
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: const Color(0xFFE1F5F4),
              child: Text(
                writable
                    ? 'Consultation messages · Replies may take time.'
                    : 'Consultation completed · Chat is read-only.',
                style: const TextStyle(color: AppColors.navy, fontSize: 12),
              ),
            ),
            Expanded(child: _messages()),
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
                          border: OutlineInputBorder(),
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
                            icon: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                            ),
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
          title: Text(widget.title),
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
