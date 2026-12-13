import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/doctor_directory/screens/doctor_profile_screen.dart';
import 'package:medico/features/doctor_directory/screens/search_filters_screen.dart';
import 'package:medico/features/doctor_directory/utils/doctor_fields.dart';

class DoctorSearchScreen extends StatefulWidget {
  const DoctorSearchScreen({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  State<DoctorSearchScreen> createState() => _DoctorSearchScreenState();
}

class _DoctorSearchScreenState extends State<DoctorSearchScreen> {
  final _searchController = TextEditingController();

  late Stream<QuerySnapshot<Map<String, dynamic>>> _doctorsStream;

  int? maximum;
  String _query = '';
  bool _sortByFee = false;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery.toLowerCase();
    _searchController.text = widget.initialQuery;
    _loadDoctors();
  }

  void _loadDoctors() {
    _doctorsStream = FirebaseFirestore.instance
        .collection('doctors')
        .where('isPublished', isEqualTo: true)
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
        actions: [
          IconButton(
            tooltip: 'Fee filters',
            icon: Icon(maximum == null ? Icons.tune : Icons.filter_alt),
            onPressed: () async {
              final fee = await Navigator.push<int>(
                context,
                MaterialPageRoute(builder: (_) => SearchFiltersScreen(maximum)),
              );
              if (mounted && fee != null) {
                setState(() => maximum = fee < 0 ? null : fee);
              }
            },
          ),
        ],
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
                      prefixIcon: const MedicoIcon(MedicoGlyph.search),
                      filled: true,
                      fillColor: AppColors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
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
                        final denied =
                            error is FirebaseException &&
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
                        return const Center(child: CircularProgressIndicator());
                      }

                      final doctors = snapshot.data!.docs.where((doc) {
                        final data = doc.data();
                        final searchable =
                            ('${doctorText(data, 'name', '')} '
                                    '${doctorText(data, 'specialty', '')}')
                                .toLowerCase();

                        return searchable.contains(_query) &&
                            (maximum == null ||
                                (doctorNumber(data, 'consultationFee') ??
                                        double.infinity) <=
                                    maximum!);
                      }).toList();

                      doctors.sort((a, b) {
                        if (_sortByFee) {
                          final aFee = doctorNumber(
                            a.data(),
                            'consultationFee',
                          );
                          final bFee = doctorNumber(
                            b.data(),
                            'consultationFee',
                          );

                          return (aFee ?? double.infinity).compareTo(
                            bFee ?? double.infinity,
                          );
                        }

                        return doctorText(
                          a.data(),
                          'name',
                        ).compareTo(doctorText(b.data(), 'name'));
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
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: DoctorAvatar(
                                demo: data['isDemo'] == true,
                                photo: DoctorPhoto.directory,
                              ),
                              title: Text(
                                doctorText(data, 'name'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  '${doctorText(data, 'specialty')}\n'
                                  '${doctorFee(data)}'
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
