import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../root/root_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Uint8List? _thumbBytes(String? b64) {
    if (b64 == null || b64.isEmpty) return null;
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  String _prettyDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.$y  $hh:$mm';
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

  Widget _pill({required IconData icon, required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.black.withOpacity(0.75),
            ),
          ),
        ],
      ),
    );
  }

  void _openRecentBottomSheet(BuildContext context, Map<String, dynamic> data) {
    final ingredientName = (data['ingredientNameRo'] ?? data['ingredientName'] ?? 'Unknown').toString();
    final recipes = (data['recipes'] as List?) ?? [];
    final thumb = _thumbBytes((data['thumbBase64'] ?? '').toString());

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.94),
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
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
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
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: const Color(0xFFF6F7FB),
                          border: Border.all(color: const Color(0xFFE9ECF5)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: thumb != null
                            ? Image.memory(thumb, fit: BoxFit.cover)
                            : const Icon(Icons.fastfood_rounded, color: Colors.black45),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          ingredientName,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (recipes.isEmpty)
                    Text(
                      "No recipes saved for this scan.",
                      style: TextStyle(color: Colors.black.withOpacity(0.55)),
                    )
                  else
                    ...recipes.take(4).map((r) {
                      final m = (r as Map).cast<String, dynamic>();
                      final title = ((m["nameRo"] ?? "").toString().isNotEmpty)
                          ? (m["nameRo"] ?? "").toString()
                          : (m["name"] ?? "").toString();
                      final reason = (m["shortReason"] ?? "").toString();

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: const Color(0xFFF6F7FB),
                          border: Border.all(color: const Color(0xFFE9ECF5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.restaurant_menu_rounded, color: Colors.black54),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                                  if (reason.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(reason, style: TextStyle(color: Colors.black.withOpacity(0.55))),
                                  ]
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        RootPage.goToTab(context, 2);
                      },
                      icon: const Icon(Icons.history_rounded),
                      label: const Text("Open full history"),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = FirebaseAuth.instance.currentUser;

    final scansQuery = (user == null)
        ? null
        : FirebaseFirestore.instance
        .collection('scans')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .limit(6);

    return Scaffold(
      appBar: AppBar(
        title: const Text("FoodCheck"),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: scheme.primary.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: scheme.primary.withOpacity(0.15)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_rounded, size: 16, color: scheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        (user.email ?? "Logged in"),
                        style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black.withOpacity(0.70)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
            child: Stack(
              children: [
                Positioned(
                  right: -50,
                  top: -60,
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(60),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Smart ingredient scans",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Scan, confirm, get recipe ideas. Clean history. Premium feel.",
                      style: TextStyle(color: Colors.white70, height: 1.35),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => RootPage.goToTab(context, 1),
                            icon: const Icon(Icons.center_focus_strong_rounded),
                            label: const Text("Scan now"),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.filled(
                          onPressed: () => RootPage.goToTab(context, 2),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withOpacity(0.18),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          ),
                          icon: const Icon(Icons.history_rounded),
                          tooltip: "History",
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // QUICK INSIGHTS + RECENTS
          if (scansQuery != null)
            StreamBuilder<QuerySnapshot>(
              stream: scansQuery.snapshots(),
              builder: (context, snap) {
                final docs = snap.data?.docs ?? [];
                final last = docs.isNotEmpty ? (docs.first.data() as Map).cast<String, dynamic>() : null;

                // Count scans "today" (client-side, cheap, ok pt proiect)
                int todayCount = 0;
                final now = DateTime.now();
                for (final d in docs) {
                  final m = (d.data() as Map).cast<String, dynamic>();
                  final ts = m['createdAt'] as Timestamp?;
                  final dt = ts?.toDate();
                  if (dt != null &&
                      dt.year == now.year &&
                      dt.month == now.month &&
                      dt.day == now.day) {
                    todayCount++;
                  }
                }

                final lastIngredient = last == null
                    ? null
                    : (last['ingredientNameRo'] ?? last['ingredientName'] ?? 'Unknown').toString();

                return Column(
                  children: [
                    _glassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Today", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              _pill(icon: Icons.auto_awesome_rounded, text: "$todayCount scans", color: scheme.primary),
                              const SizedBox(width: 8),
                              _pill(icon: Icons.lock_rounded, text: "Private", color: Colors.green.shade700),
                              const SizedBox(width: 8),
                              _pill(icon: Icons.bolt_rounded, text: "Fast", color: Colors.orange.shade700),
                            ],
                          ),

                          const SizedBox(height: 12),
                          if (lastIngredient != null) ...[
                            Text(
                              "Last ingredient",
                              style: TextStyle(color: Colors.black.withOpacity(0.55), fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              lastIngredient,
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                            ),
                          ] else
                            Text(
                              "No scans yet. Start with your first scan 👇",
                              style: TextStyle(color: Colors.black.withOpacity(0.55)),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // RECENTS
                    _glassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text("Recent scans", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                              ),
                              TextButton(
                                onPressed: () => RootPage.goToTab(context, 2),
                                child: const Text("See all"),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          if (docs.isEmpty)
                            Text(
                              "Your recent scans will appear here.",
                              style: TextStyle(color: Colors.black.withOpacity(0.55)),
                            )
                          else
                            ...docs.take(4).map((doc) {
                              final data = (doc.data() as Map).cast<String, dynamic>();
                              final title = (data['ingredientNameRo'] ?? data['ingredientName'] ?? 'Unknown').toString();
                              final ts = data['createdAt'] as Timestamp?;
                              final dt = ts?.toDate();
                              final sub = dt != null ? _prettyDate(dt) : "—";

                              final thumb = _thumbBytes((data["thumbBase64"] ?? "").toString());

                              return InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => _openRecentBottomSheet(context, data),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    color: const Color(0xFFF6F7FB),
                                    border: Border.all(color: const Color(0xFFE9ECF5)),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(16),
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
                                            Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                                            const SizedBox(height: 3),
                                            Text(sub, style: TextStyle(color: Colors.black.withOpacity(0.55))),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right_rounded, color: Colors.black45),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),

          const SizedBox(height: 14),

          // TIPS (premium filler that looks real)
          _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Pro tips", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 12),
                _TipTile(
                  icon: Icons.wb_sunny_rounded,
                  title: "Good light",
                  subtitle: "Natural light improves accuracy a lot.",
                ),
                const SizedBox(height: 10),
                _TipTile(
                  icon: Icons.center_focus_strong_rounded,
                  title: "One ingredient",
                  subtitle: "Keep the photo clean: 1 item per scan.",
                ),
                const SizedBox(height: 10),
                _TipTile(
                  icon: Icons.blur_off_rounded,
                  title: "No blur",
                  subtitle: "Hold steady. Retake if it looks soft.",
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // LOGOUT small & premium
          if (user != null)
            _glassCard(
              child: Row(
                children: [
                  const Icon(Icons.logout_rounded, color: Colors.black54),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      "Sign out",
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                    },
                    child: const Text("Logout"),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TipTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _TipTile({required this.icon, required this.title, required this.subtitle});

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
                Text(subtitle, style: TextStyle(color: Colors.black.withOpacity(0.55))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
