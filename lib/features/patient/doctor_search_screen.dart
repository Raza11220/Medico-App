import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../appointments/book_appointment_screen.dart';

String _text(
    Map<String, dynamic> data,
    String field, [
      String fallback = 'Not provided',
    ]) {
  final value = data[field];

  return value is String && value.trim().isNotEmpty
      ? value.trim()
      : fallback;
}

num? _number(Map<String, dynamic> data, String field) {
  final value = data[field];
  return value is num ? value : null;
}

String _fee(Map<String, dynamic> data) {
  final amount = _number(data, 'consultationFee');

  if (amount == null) return 'Fee not provided';

  return '${_text(data, 'currency', 'PKR')} '
      '${amount.toStringAsFixed(0)}';
}

class DoctorSearchScreen extends StatefulWidget {
  const DoctorSearchScreen({super.key});

  @override
  State<DoctorSearchScreen> createState() => _DoctorSearchScreenState();
}

class _DoctorSearchScreenState extends State<DoctorSearchScreen> {
  final _searchController = TextEditingController();

  late Stream<QuerySnapshot<Map<String, dynamic>>> _doctorsStream;

  String _query = '';
  bool _sortByFee = false;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  void _loadDoctors() {
    _doctorsStream = FirebaseFirestore.instance
        .collection('doctors')
        .where('isPublished', isEqualTo: true)
        .limit(100)
        .snapshots();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find a doctor'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _query = value.trim().toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search name or specialty',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppColors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.border,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilterChip(
                      label: const Text('Lowest fee first'),
                      selected: _sortByFee,
                      onSelected: (selected) {
                        setState(() => _sortByFee = selected);
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _doctorsStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        final error = snapshot.error;
                        final denied = error is FirebaseException &&
                            error.code == 'permission-denied';

                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  denied
                                      ? 'Doctor list access is unavailable.'
                                      : 'Could not load doctors. '
                                      'Check your connection.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: () {
                                    setState(_loadDoctors);
                                  },
                                  child: const Text('Try again'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      final doctors = snapshot.data!.docs.where((doc) {
                        final data = doc.data();
                        final searchable = (
                            '${_text(data, 'name', '')} '
                                '${_text(data, 'specialty', '')}'
                        ).toLowerCase();

                        return searchable.contains(_query);
                      }).toList();

                      doctors.sort((a, b) {
                        if (_sortByFee) {
                          final aFee = _number(a.data(), 'consultationFee');
                          final bFee = _number(b.data(), 'consultationFee');

                          return (aFee ?? double.infinity)
                              .compareTo(bFee ?? double.infinity);
                        }

                        return _text(a.data(), 'name')
                            .compareTo(_text(b.data(), 'name'));
                      });

                      if (doctors.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _query.isEmpty
                                  ? 'No published doctors available yet.'
                                  : 'No matching doctors. Try another search.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(24),
                        itemCount: doctors.length,
                        separatorBuilder: (context, index) =>
                        const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final doc = doctors[index];
                          final data = doc.data();

                          return Card(
                            margin: EdgeInsets.zero,
                            color: AppColors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFFE1F5F4),
                                child: Icon(
                                  Icons.medical_services_outlined,
                                  color: AppColors.teal,
                                ),
                              ),
                              title: Text(
                                _text(data, 'name'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  '${_text(data, 'specialty')}\n'
                                      '${_fee(data)}'
                                      '${data['isDemo'] == true ? '\nDemo profile' : ''}',
                                  style: const TextStyle(height: 1.6),
                                ),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => DoctorProfileScreen(
                                      doctorId: doc.id,
                                      data: data,
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DoctorProfileScreen extends StatelessWidget {
  const DoctorProfileScreen({
    super.key,
    required this.doctorId,
    required this.data,
  });

  final String doctorId;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final experience = _number(data, 'experienceYears');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctor profile'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(24),
        child: ElevatedButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BookAppointmentScreen(
                  doctorId: doctorId,
                  doctorName: _text(data, 'name'),
                  isDemo: data['isDemo'] == true,
                ),
              ),
            );
          },
          child: const Text('View available slots'),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const CircleAvatar(
                        radius: 44,
                        backgroundColor: Color(0xFFE1F5F4),
                        child: Icon(
                          Icons.medical_services_outlined,
                          size: 40,
                          color: AppColors.teal,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        _text(data, 'name'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _text(data, 'specialty'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.teal,
                        ),
                      ),
                      if (data['isDemo'] == true) ...[
                        const SizedBox(height: 16),
                        const Chip(label: Text('Demo profile')),
                        const Text(
                          'Fictional profile for app testing.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: const Text('Qualification'),
                  subtitle: Text(_text(data, 'qualification')),
                ),
                ListTile(
                  leading: const Icon(Icons.work_outline),
                  title: const Text('Experience'),
                  subtitle: Text(
                    experience == null
                        ? 'Not provided'
                        : '${experience.toStringAsFixed(0)} years',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Consultation fee'),
                  subtitle: Text(_fee(data)),
                ),
                const SizedBox(height: 24),
                const Text(
                  'About',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _text(data, 'about', 'No introduction provided yet.'),
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}