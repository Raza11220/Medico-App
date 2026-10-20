import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../chat/appointment_chat_screen.dart';
import 'doctor_search_screen.dart';
import '../video_call/video_call_screen.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key, required this.user});

  final User user;

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  int _selectedIndex = 0;
  bool _signingOut = false;

  late Stream<QuerySnapshot<Map<String, dynamic>>> _appointmentsStream;

  final Map<String, Future<DocumentSnapshot<Map<String, dynamic>>>>
  _doctorRequests = {};

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  @override
  void didUpdateWidget(covariant PatientHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.user.uid != widget.user.uid) {
      _doctorRequests.clear();
      _loadAppointments();
    }
  }

  void _loadAppointments() {
    _appointmentsStream = FirebaseFirestore.instance
        .collection('appointments')
        .where('patientId', isEqualTo: widget.user.uid)
        .snapshots();
  }

  void _retryAppointments() {
    setState(() {
      _doctorRequests.clear();
      _loadAppointments();
    });
  }

  String get _name {
    final name = widget.user.displayName?.trim() ?? '';
    return name.isEmpty ? 'Patient' : name;
  }

  String _readText(
      Map<String, dynamic> data,
      String field, [
        String fallback = '',
      ]) {
    final value = data[field];
    return value is String && value.trim().isNotEmpty
        ? value.trim()
        : fallback;
  }

  DateTime? _readDate(Map<String, dynamic> data, String field) {
    final value = data[field];
    return value is Timestamp ? value.toDate().toLocal() : null;
  }

  Future<void> _signOut() async {
    if (_signingOut) return;

    setState(() => _signingOut = true);

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not sign out. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
  }

  void _findDoctor() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const DoctorSearchScreen(),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: AppColors.navy,
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.teal),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _home() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hello,',
          style: TextStyle(
            fontSize: 16,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _name,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE1F5F4),
                Color(0xFFEDF2FF),
              ],
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your care,\nin one place.',
                style: TextStyle(
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'A simpler way to manage your health journey.',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Image.asset(
                  'assets/images/medical-kit-3d.png',
                  height: 150,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        _navigationCard(
          icon: Icons.person_search_outlined,
          title: 'Find a doctor',
          subtitle: 'Search specialties and consultation fees',
          onTap: _findDoctor,
        ),
        const SizedBox(height: 24),
        _sectionTitle('Your health space'),
        const SizedBox(height: 14),
        _navigationCard(
          icon: Icons.calendar_month_outlined,
          title: 'My appointments',
          subtitle: 'Keep track of your consultations',
          onTap: () => setState(() => _selectedIndex = 1),
        ),
        const SizedBox(height: 12),
        _navigationCard(
          icon: Icons.folder_outlined,
          title: 'Health records',
          subtitle: 'Prescriptions and reports together',
          onTap: () => setState(() => _selectedIndex = 2),
        ),
      ],
    );
  }

  Widget _navigationCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: Icon(icon, color: AppColors.teal, size: 28),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _appointments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('My appointments'),
        const SizedBox(height: 8),
        const Text(
          'Your booking requests and consultation history.\n'
              'Times are shown in your device timezone.',
          style: TextStyle(
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          key: ValueKey(widget.user.uid),
          stream: _appointmentsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final error = snapshot.error;
              final denied = error is FirebaseException &&
                  error.code == 'permission-denied';

              return Column(
                children: [
                  _emptyState(
                    icon: Icons.error_outline,
                    title: 'Could not load appointments',
                    message: denied
                        ? 'Access was denied. Check the appointment '
                        'read rule in Firebase.'
                        : 'Check your internet connection and try again.',
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _retryAppointments,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                ],
              );
            }

            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final appointments = snapshot.data!.docs.toList();

            // Sort locally to avoid needing a composite Firestore index.
            // Latest appointment date appears first.
            appointments.sort((a, b) {
              final aDate = _readDate(a.data(), 'startAt');
              final bDate = _readDate(b.data(), 'startAt');

              if (aDate == null && bDate == null) return 0;
              if (aDate == null) return 1;
              if (bDate == null) return -1;

              return bDate.compareTo(aDate);
            });

            if (appointments.isEmpty) {
              return Column(
                children: [
                  _emptyState(
                    icon: Icons.calendar_month_outlined,
                    title: 'No appointments yet',
                    message: 'Find a doctor and choose an available '
                        'slot to make your first booking.',
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _findDoctor,
                    child: const Text('Find a doctor'),
                  ),
                ],
              );
            }

            // The parent already scrolls, so this list must not scroll.
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: appointments.length,
              separatorBuilder: (context, index) =>
              const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final appointment = appointments[index];
                return _appointmentCard(
                  appointment.id,
                  appointment.data(),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _doctorHeading(String doctorId) {
    if (doctorId.isEmpty || doctorId.contains('/')) {
      return const Text('Doctor details unavailable');
    }

    final request = _doctorRequests.putIfAbsent(
      doctorId,
          () => FirebaseFirestore.instance
          .collection('doctors')
          .doc(doctorId)
          .get(),
    );

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: request,
      builder: (context, snapshot) {
        final doctor = snapshot.data?.data();

        if (snapshot.hasError ||
            (snapshot.connectionState == ConnectionState.done &&
                doctor == null)) {
          return const Text(
            'Doctor details unavailable',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.navy,
            ),
          );
        }

        if (doctor == null) {
          return const Text(
            'Loading doctor…',
            style: TextStyle(color: AppColors.textSecondary),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _readText(doctor, 'name', 'Doctor'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _readText(doctor, 'specialty', 'Specialty not provided'),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (doctor['isDemo'] == true) ...[
              const SizedBox(height: 8),
              const Text(
                'Demo booking · No real consultation',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.teal,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _statusBadge(String status) {
    String label;
    Color color;
    Color background;

    switch (status) {
      case 'requested':
        label = 'Awaiting approval';
        color = const Color(0xFF8A5800);
        background = const Color(0xFFFFF3D6);
        break;
      case 'accepted':
      case 'confirmed':
        label = 'Confirmed';
        color = const Color(0xFF087C65);
        background = const Color(0xFFE0F5ED);
        break;
      case 'completed':
        label = 'Completed';
        color = AppColors.navy;
        background = const Color(0xFFE8EEFA);
        break;
      case 'cancelled':
      case 'canceled':
        label = 'Cancelled';
        color = AppColors.textSecondary;
        background = const Color(0xFFF0F2F5);
        break;
      case 'rejected':
        label = 'Declined';
        color = const Color(0xFFB3261E);
        background = const Color(0xFFFCE9E7);
        break;
      default:
        label = 'Status unavailable';
        color = AppColors.textSecondary;
        background = const Color(0xFFF0F2F5);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.teal),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.navy,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _appointmentCard(String id, Map<String, dynamic> data) {
    final start = _readDate(data, 'startAt');
    final end = _readDate(data, 'endAt');
    final status = _readText(data, 'status');
    final doctorId = _readText(data, 'doctorId');
    final localizations = MaterialLocalizations.of(context);

    final dateLabel = start == null
        ? 'Date unavailable'
        : localizations.formatFullDate(start);

    String timeLabel = 'Time unavailable';

    if (start != null) {
      timeLabel = TimeOfDay.fromDateTime(start).format(context);

      if (end != null) {
        final endTime = TimeOfDay.fromDateTime(end).format(context);
        final sameDay = start.year == end.year &&
            start.month == end.month &&
            start.day == end.day;

        timeLabel += sameDay
            ? ' – $endTime'
            : ' – ${localizations.formatMediumDate(end)}, $endTime';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFE1F5F4),
                child: Icon(
                  Icons.medical_services_outlined,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _doctorHeading(doctorId)),
            ],
          ),
          const SizedBox(height: 16),
          _statusBadge(status),
          const SizedBox(height: 6),
          _detailRow(Icons.calendar_today_outlined, dateLabel),
          _detailRow(Icons.access_time, timeLabel),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border),
          const SizedBox(height: 8),
          const Text(
            'Booking reference',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(
            id,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.navy,
            ),
          ),
          if (status == 'confirmed' || status == 'completed') ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _signingOut ? null : () {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => AppointmentChatScreen(
                    appointmentId: id,
                    title: 'Chat with doctor',
                  ),
                ));
              },
              icon: const Icon(Icons.chat_bubble_outline),
              label: Text(status == 'completed' ? 'View chat' : 'Chat with doctor'),
            ),
          ],
          if (status == 'confirmed') ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _signingOut
                  ? null
                  : () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => VideoCallScreen(
                      appointmentId: id,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.video_call_outlined),
              label: const Text('Join video call'),
            ),
          ],
          if (status == 'requested') ...[
            const SizedBox(height: 12),
            const Text(
              'Request saved. Doctor approval is pending.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _profile() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('My profile'),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 36,
                backgroundColor: Color(0xFFE1F5F4),
                child: Icon(
                  Icons.person_outline,
                  size: 36,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.user.email ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _signingOut ? null : _signOut,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
            ),
            child: Text(_signingOut ? 'Signing out…' : 'Sign out'),
          ),
        ),
      ],
    );
  }

  Widget _selectedPage() {
    switch (_selectedIndex) {
      case 1:
        return _appointments();
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Health records'),
            const SizedBox(height: 24),
            _emptyState(
              icon: Icons.folder_outlined,
              title: 'Your health documents',
              message: 'Keep prescriptions and medical reports together.',
            ),
          ],
        );
      case 3:
        return _profile();
      default:
        return _home();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: Image.asset(
          'assets/images/medico-logo.png',
          width: 120,
          height: 40,
          fit: BoxFit.contain,
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              key: ValueKey(_selectedIndex),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
              child: _selectedPage(),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        backgroundColor: AppColors.white,
        indicatorColor: const Color(0xFFDDF3F3),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Visits',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Records',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
