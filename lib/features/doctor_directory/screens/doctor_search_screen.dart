import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/doctor_directory/screens/doctor_profile_screen.dart';
import 'package:medico/features/doctor_directory/screens/search_filters_screen.dart';
import 'package:medico/features/doctor_directory/utils/doctor_fields.dart';

class DoctorSearchScreen extends StatefulWidget {
  const DoctorSearchScreen({super.key, this.initialQuery = '', this.directory});
  final String initialQuery;
  final Stream<Map<String, Map<String, dynamic>>>? directory;

  @override
  State<DoctorSearchScreen> createState() => _DoctorSearchScreenState();
}

class _DoctorSearchScreenState extends State<DoctorSearchScreen> {
  final _searchController = TextEditingController();

  late Stream<Map<String, Map<String, dynamic>>> _doctorsStream;

  static const _specialties = {
    'All': '',
    'General': 'general',
    'Heart': 'cardio',
    'Skin': 'dermat',
  };
  String _specialty = '';
  int? maximum;
  String _query = '';
  bool _sortByFee = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQuery.trim().toLowerCase();
    if (_specialties.containsValue(initial)) {
      _specialty = initial;
    } else {
      _query = initial;
      _searchController.text = widget.initialQuery;
    }
    _loadDoctors();
  }

  void _loadDoctors() {
    _doctorsStream =
        widget.directory ??
        FirebaseFirestore.instance
            .collection('doctors')
            .where('isPublished', isEqualTo: true)
            .snapshots()
            .map(
              (snapshot) => {
                for (final doc in snapshot.docs) doc.id: doc.data(),
              },
            );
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
        title: const Text('Find your doctor'),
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
                      hintText: 'Search doctors or specialties',
                      hintStyle: const TextStyle(fontSize: 14),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close),
                            ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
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
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    spacing: 8,
                    children: [
                      for (final entry in _specialties.entries)
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(entry.key),
                          labelStyle: TextStyle(
                            color: _specialty == entry.value
                                ? Colors.white
                                : AppColors.navy,
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          selectedColor: Theme.of(context).colorScheme.primary,
                          backgroundColor: const Color(0xffe1f4f8),
                          selected: _specialty == entry.value,
                          onSelected: (_) =>
                              setState(() => _specialty = entry.value),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            alignment: Alignment.centerLeft,
                          ),
                          icon: Icon(
                            _sortByFee ? Icons.check : Icons.sort,
                            size: 18,
                          ),
                          label: const Text('Lowest fee first'),
                          onPressed: () =>
                              setState(() => _sortByFee = !_sortByFee),
                        ),
                      ),
                      if (maximum != null)
                        Flexible(
                          child: InputChip(
                            label: Text('Up to $maximum'),
                            onDeleted: () => setState(() => maximum = null),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<Map<String, Map<String, dynamic>>>(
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

                      final doctors = snapshot.data!.entries.where((doc) {
                        final data = doc.value;
                        final searchable =
                            ('${doctorText(data, 'name', '')} '
                                    '${doctorText(data, 'specialty', '')}')
                                .toLowerCase();

                        final specialty = doctorText(
                          data,
                          'specialty',
                          '',
                        ).toLowerCase();
                        final matches =
                            specialty.contains(_specialty) ||
                            (_specialty == 'general' &&
                                specialty.contains('family medicine')) ||
                            (_specialty == 'cardio' &&
                                specialty.contains('heart')) ||
                            (_specialty == 'dermat' &&
                                specialty.contains('skin'));
                        return matches &&
                            searchable.contains(_query) &&
                            (maximum == null ||
                                (doctorNumber(data, 'consultationFee') ??
                                        double.infinity) <=
                                    maximum!);
                      }).toList();

                      doctors.sort((a, b) {
                        if (_sortByFee) {
                          final aFee = doctorNumber(a.value, 'consultationFee');
                          final bFee = doctorNumber(b.value, 'consultationFee');

                          return (aFee ?? double.infinity).compareTo(
                            bFee ?? double.infinity,
                          );
                        }

                        return doctorText(
                          a.value,
                          'name',
                        ).compareTo(doctorText(b.value, 'name'));
                      });

                      if (doctors.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              snapshot.data!.isEmpty
                                  ? 'No published doctors available yet.'
                                  : 'No matching doctors. Try another search.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: doctors.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final doc = doctors[index];
                          final data = doc.value;

                          void openProfile() => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DoctorProfileScreen(
                                doctorId: doc.key,
                                data: data,
                              ),
                            ),
                          );
                          return Card(
                            margin: EdgeInsets.zero,
                            color: Colors.white,
                            elevation: 0,
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  InkWell(
                                    onTap: openProfile,
                                    child: Row(
                                      children: [
                                        DoctorAvatar(
                                          demo: data['isDemo'] == true,
                                          photo: DoctorPhoto.directory,
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                doctorText(data, 'name'),
                                                style: const TextStyle(
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                doctorText(data, 'specialty'),
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                doctorFee(data),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              if (data['isDemo'] == true)
                                                const Text('Demo profile'),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  OutlinedButton(
                                    onPressed: openProfile,
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 46),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      side: const BorderSide(
                                        color: AppColors.teal,
                                      ),
                                    ),
                                    child: const Text('View profile'),
                                  ),
                                ],
                              ),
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
