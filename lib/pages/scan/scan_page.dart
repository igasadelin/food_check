import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'scan_preview_page.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _thumbBytes(String? b64) {
    if (b64 == null || b64.isEmpty) return null;
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  Future<void> _pick(ImageSource source) async {
    final XFile? photo = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 92,
    );
    if (photo == null) return;
    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ScanPreviewPage(imageFile: File(photo.path))),
    );
  }

  Future<void> _openPickerSheet() async {
    final scheme = Theme.of(context).colorScheme;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.92),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFFE9ECF5)),
              boxShadow: [
                BoxShadow(
                  blurRadius: 30,
                  offset: const Offset(0, 18),
                  color: Colors.black.withOpacity(0.14),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: const Color(0xFFE5E8F2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: scheme.primary.withOpacity(0.10),
                        ),
                        child: Icon(Icons.center_focus_strong_rounded, color: scheme.primary),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          "Scan",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _ActionTile(
                    icon: Icons.camera_alt_rounded,
                    title: "Camera",
                    subtitle: "Take a fresh photo",
                    onTap: () async {
                      Navigator.pop(context);
                      await _pick(ImageSource.camera);
                    },
                  ),
                  const SizedBox(height: 10),
                  _ActionTile(
                    icon: Icons.photo_library_rounded,
                    title: "Upload",
                    subtitle: "Pick from gallery",
                    onTap: () async {
                      Navigator.pop(context);
                      await _pick(ImageSource.gallery);
                    },
                  ),

                  const SizedBox(height: 12),
                  Text(
                    "Tip: good light + one ingredient.",
                    style: TextStyle(color: Colors.black.withOpacity(0.55)),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE9ECF5)),
        boxShadow: [
          BoxShadow(
            blurRadius: 20,
            offset: const Offset(0, 12),
            color: Colors.black.withOpacity(0.08),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = FirebaseAuth.instance.currentUser;

    final lastScanQuery = (user == null)
        ? null
        : FirebaseFirestore.instance
        .collection('scans')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .limit(1);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan"),
        actions: [
          IconButton(
            onPressed: _openPickerSheet,
            icon: const Icon(Icons.add_photo_alternate_rounded),
            tooltip: "Upload",
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
        children: [
          // HERO
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.primary.withOpacity(0.98),
                  const Color(0xFF62B0FF),
                  const Color(0xFF8AD0FF),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 28,
                  offset: const Offset(0, 16),
                  color: scheme.primary.withOpacity(0.25),
                ),
              ],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Scan ingredient",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  "Camera or upload. Confirm the shot and get recipes instantly.",
                  style: TextStyle(color: Colors.white70, height: 1.35),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // START
          _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Start", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 74,
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _openPickerSheet,
                    icon: const Icon(Icons.center_focus_strong_rounded),
                    label: const Text("Scan now"),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pick(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_rounded),
                        label: const Text("Camera"),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_rounded),
                        label: const Text("Upload"),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // GUIDELINES (premium filler that actually helps)
          _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text("Guidelines", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                SizedBox(height: 12),
                _GuideRow(icon: Icons.wb_sunny_rounded, title: "Good light", sub: "Avoid shadows for better results."),
                SizedBox(height: 10),
                _GuideRow(icon: Icons.center_focus_strong_rounded, title: "One ingredient", sub: "Keep the shot clean."),
                SizedBox(height: 10),
                _GuideRow(icon: Icons.blur_off_rounded, title: "No blur", sub: "Retake if it looks soft."),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // LAST SCAN (feels premium)
          if (lastScanQuery != null)
            StreamBuilder<QuerySnapshot>(
              stream: lastScanQuery.snapshots(),
              builder: (context, snap) {
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) return const SizedBox.shrink();

                final data = (docs.first.data() as Map).cast<String, dynamic>();
                final title = (data['ingredientNameRo'] ?? data['ingredientName'] ?? 'Unknown').toString();
                final thumb = _thumbBytes((data["thumbBase64"] ?? "").toString());

                return _glassCard(
                  child: Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: scheme.primary.withOpacity(0.10),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: thumb != null
                            ? Image.memory(thumb, fit: BoxFit.cover)
                            : Icon(Icons.fastfood_rounded, color: scheme.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Last scan", style: TextStyle(fontWeight: FontWeight.w900)),
                            const SizedBox(height: 4),
                            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: _openPickerSheet,
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text("Scan again"),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: const Color(0xFFF6F7FB),
          border: Border.all(color: const Color(0xFFE9ECF5)),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: scheme.primary.withOpacity(0.10),
              ),
              child: Icon(icon, color: scheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: Colors.black.withOpacity(0.55))),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.black45),
          ],
        ),
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;

  const _GuideRow({required this.icon, required this.title, required this.sub});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFFF6F7FB),
        border: Border.all(color: const Color(0xFFE9ECF5)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: scheme.primary.withOpacity(0.10),
            ),
            child: Icon(icon, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text(sub, style: TextStyle(color: Colors.black.withOpacity(0.55))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
