import 'package:flutter/material.dart';
import 'package:latihan_firebase_mobile/api/api_service.dart';
import 'package:latihan_firebase_mobile/models/user_profile.dart';

class ProfileScreen extends StatefulWidget {
  final UserProfile profile;

  const ProfileScreen({super.key, required this.profile});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _nimCtrl;
  late final TextEditingController _angkatanCtrl;
  late final TextEditingController _phoneCtrl;

  String? _selectedProdi;
  List<String> _prodiOptions = const [
    'Teknik Informatika',
    'Sistem Informasi',
    'Manajemen Informatika',
  ];
  bool _loadingProdi = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.name ?? '');
    _nimCtrl = TextEditingController(text: widget.profile.nim ?? '');
    _angkatanCtrl = TextEditingController(
      text: widget.profile.angkatan?.toString() ?? '',
    );
    _phoneCtrl = TextEditingController(text: widget.profile.phone ?? '');
    _selectedProdi = widget.profile.prodi;
    _loadProdi();
  }

  Future<void> _loadProdi() async {
    setState(() => _loadingProdi = true);
    try {
      final list = await ApiService.getProdiList();
      if (mounted && list.isNotEmpty) {
        setState(() {
          _prodiOptions = list;
          if (_selectedProdi != null &&
              !_prodiOptions.contains(_selectedProdi)) {
            _prodiOptions = [_selectedProdi!, ..._prodiOptions];
          }
        });
      }
    } catch (_) {
      // Fallback ke daftar default jika endpoint belum aktif
    } finally {
      if (mounted) setState(() => _loadingProdi = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nimCtrl.dispose();
    _angkatanCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final angkatanInt = int.tryParse(_angkatanCtrl.text.trim());
      final updated = await ApiService.updateProfile(
        name: _nameCtrl.text.trim(),
        nim: _nimCtrl.text.trim(),
        prodi: _selectedProdi ?? '',
        angkatan: angkatanInt,
        phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Profil')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nimCtrl,
              decoration: const InputDecoration(
                labelText: 'NIM',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'NIM wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedProdi,
              decoration: InputDecoration(
                labelText: 'Program Studi',
                border: const OutlineInputBorder(),
                suffixIcon: _loadingProdi
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
              items: _prodiOptions
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedProdi = val),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Pilih program studi' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _angkatanCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Angkatan (misal: 2024)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'No. HP',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan Profil'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
