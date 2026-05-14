import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'core/api_endpoints.dart';
import 'features/complaints/data/complaints_api_service.dart';
import 'features/complaints/data/complaint_model.dart';

void main() {
  runApp(const ComplaintApp());
}

class ComplaintApp extends StatelessWidget {
  const ComplaintApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Complaint System',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF4F46E5),
        scaffoldBackgroundColor: const Color(0xFFF3F4FF),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white.withValues(alpha: 0.94),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: const Color(0xFF4F46E5).withValues(alpha: 0.12),
            ),
          ),
        ),
      ),
      home: const ComplaintsPage(),
    );
  }
}

class ComplaintsPage extends StatefulWidget {
  const ComplaintsPage({super.key});

  @override
  State<ComplaintsPage> createState() => _ComplaintsPageState();
}

class _ComplaintsPageState extends State<ComplaintsPage> {
  final ComplaintsApiService _api = ComplaintsApiService();
  late Future<List<ComplaintModel>> _complaintsFuture;
  Map<String, String> _categories = const {};
  Map<String, String> _statuses = const {};
  String? _selectedCategory;
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _complaintsFuture = _loadComplaints();
    _loadLookups();
  }

  Future<List<ComplaintModel>> _loadComplaints() {
    return _api.fetchComplaints(
      category: _selectedCategory,
      status: _selectedStatus,
    );
  }

  Future<void> _loadLookups() async {
    try {
      final categories = await _api.fetchCategories();
      final statuses = await _api.fetchStatuses();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _statuses = statuses;
      });
    } catch (_) {
      // Complaints list may still be rendered even if lookup requests fail.
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _complaintsFuture = _loadComplaints();
    });
    await _loadLookups();
    await _complaintsFuture;
  }

  void _applyFilters({String? category, String? status}) {
    setState(() {
      _selectedCategory = category;
      _selectedStatus = status;
      _complaintsFuture = _loadComplaints();
    });
  }

  Future<void> _openCreateComplaint() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ComplaintCreatePage(
          api: _api,
          categories: _categories,
        ),
      ),
    );
    if (created == true) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sikayetler'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4338CA), Color(0xFF0EA5E9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<ComplaintModel>>(
        future: _complaintsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _PageBackground(
              child: const Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return _PageBackground(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Hata: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }

          final complaints = snapshot.data ?? [];
          return _PageBackground(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  _DashboardHeader(
                    totalCount: complaints.length,
                    selectedCategoryLabel: _selectedCategory == null
                        ? null
                        : (_categories[_selectedCategory] ?? _selectedCategory!),
                    selectedStatusLabel: _selectedStatus == null
                        ? null
                        : (_statuses[_selectedStatus] ?? _selectedStatus!),
                  ),
                  const SizedBox(height: 12),
                  _FiltersCard(
                    categories: _categories,
                    statuses: _statuses,
                    selectedCategory: _selectedCategory,
                    selectedStatus: _selectedStatus,
                    onApply: _applyFilters,
                  ),
                  const SizedBox(height: 12),
                  if (complaints.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: Text('Kayit bulunamadi')),
                    )
                  else
                    ...complaints.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ComplaintCard(complaint: c),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateComplaint,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Sikayet Ekle'),
      ),
    );
  }
}

class _PageBackground extends StatelessWidget {
  final Widget child;

  const _PageBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF5F7FF), Color(0xFFE0F2FE)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: child,
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final int totalCount;
  final String? selectedCategoryLabel;
  final String? selectedStatusLabel;

  const _DashboardHeader({
    required this.totalCount,
    required this.selectedCategoryLabel,
    required this.selectedStatusLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFF312E81), Color(0xFF1D4ED8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Canli Izleme',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$totalCount kayit listeleniyor',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterPill(
                  label: selectedCategoryLabel ?? 'Tum kategoriler',
                  color: const Color(0xFF22D3EE),
                ),
                _FilterPill(
                  label: selectedStatusLabel ?? 'Tum durumlar',
                  color: const Color(0xFFA78BFA),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final Color color;

  const _FilterPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _FiltersCard extends StatelessWidget {
  final Map<String, String> categories;
  final Map<String, String> statuses;
  final String? selectedCategory;
  final String? selectedStatus;
  final void Function({String? category, String? status}) onApply;

  const _FiltersCard({
    required this.categories,
    required this.statuses,
    required this.selectedCategory,
    required this.selectedStatus,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    String? draftCategory = selectedCategory;
    String? draftStatus = selectedStatus;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filtreler',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: draftCategory,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Tum kategoriler')),
                ...categories.entries.map(
                  (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                ),
              ],
              onChanged: (value) => draftCategory = value,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: draftStatus,
              decoration: const InputDecoration(labelText: 'Durum'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Tum durumlar')),
                ...statuses.entries.map(
                  (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                ),
              ],
              onChanged: (value) => draftStatus = value,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => onApply(category: null, status: null),
                    child: const Text('Temizle'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () =>
                        onApply(category: draftCategory, status: draftStatus),
                    child: const Text('Filtrele'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  final ComplaintModel complaint;

  const _ComplaintCard({required this.complaint});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusToColor(complaint.status);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        title: Text(complaint.description),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MetaChip(
                label: complaint.categoryLabel,
                color: const Color(0xFF2563EB),
              ),
              _MetaChip(label: complaint.statusLabel, color: statusColor),
            ],
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE0E7FF),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text('#${complaint.id}'),
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ComplaintDetailPage(complaint: complaint),
            ),
          );
        },
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MetaChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

Color _statusToColor(String status) {
  switch (status.toLowerCase()) {
    case 'resolved':
    case 'done':
    case 'completed':
      return const Color(0xFF16A34A);
    case 'pending':
    case 'new':
      return const Color(0xFFD97706);
    case 'rejected':
    case 'cancelled':
      return const Color(0xFFDC2626);
    default:
      return const Color(0xFF7C3AED);
  }
}

class ComplaintCreatePage extends StatefulWidget {
  final ComplaintsApiService api;
  final Map<String, String> categories;

  const ComplaintCreatePage({
    super.key,
    required this.api,
    required this.categories,
  });

  @override
  State<ComplaintCreatePage> createState() => _ComplaintCreatePageState();
}

class _ComplaintCreatePageState extends State<ComplaintCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  XFile? _pickedImage;
  String? _selectedCategory;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final image = await _picker.pickImage(source: source, imageQuality: 85);
    if (image == null) return;
    setState(() {
      _pickedImage = image;
    });
  }

  Future<Position> _resolveCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Konum servisi kapali. Lutfen aktif edin.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Konum izni verilmedi.');
    }
    return Geolocator.getCurrentPosition();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickedImage == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lutfen bir fotograf cekin.')));
      return;
    }
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lutfen kategori secin.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    try {
      final position = await _resolveCurrentPosition();
      await widget.api.createComplaint(
        imageFile: File(_pickedImage!.path),
        description: _descriptionController.text.trim(),
        category: _selectedCategory!,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sikayet basariyla olusturuldu.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gonderim basarisiz: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yeni Sikayet'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4338CA), Color(0xFF0EA5E9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: _PageBackground(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Aciklama',
                          hintText: 'Sikayet detayini yazin',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Aciklama zorunlu';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCategory,
                        decoration: const InputDecoration(labelText: 'Kategori'),
                        items: widget.categories.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => _selectedCategory = value,
                        validator: (value) =>
                            value == null ? 'Kategori secin' : null,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: const Text('Kamera'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Galeri'),
                          ),
                        ],
                      ),
                      if (_pickedImage != null) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(
                            File(_pickedImage!.path),
                            height: 220,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _submit,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(_isSubmitting ? 'Gonderiliyor...' : 'Sikayeti Gonder'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ComplaintDetailPage extends StatelessWidget {
  final ComplaintModel complaint;

  const ComplaintDetailPage({super.key, required this.complaint});

  @override
  Widget build(BuildContext context) {
    final imageUrl = complaint.imageUrl.isEmpty
        ? ''
        : ApiEndpoints.resolveMediaUrl(complaint.imageUrl);

    return Scaffold(
      appBar: AppBar(
        title: Text('Sikayet #${complaint.id}'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4338CA), Color(0xFF0EA5E9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: _PageBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  imageUrl,
                  height: 220,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const SizedBox(
                      height: 100,
                      child: Center(child: Text('Gorsel yuklenemedi')),
                    );
                  },
                ),
              ),
            if (imageUrl.isNotEmpty) const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      complaint.description,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(label: 'Kategori', value: complaint.categoryLabel),
                    _DetailRow(label: 'Durum', value: complaint.statusLabel),
                    _DetailRow(
                      label: 'Konum',
                      value: '${complaint.latitude}, ${complaint.longitude}',
                    ),
                    _DetailRow(
                      label: 'Olusturulma',
                      value: complaint.createdAt.toLocal().toString(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text(label)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
