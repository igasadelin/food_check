import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  bool _onlyFavorites = false;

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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Nu ești autentificat.")),
      );
    }

    // IMPORTANT: fără where(isFavorite) ca să nu ceară composite index.
    final scansQuery = FirebaseFirestore.instance
        .collection('scans')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(title: const Text("History")),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
        children: [
          // Toggle All / Favorites
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.92),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE9ECF5)),
              boxShadow: [
                BoxShadow(
                  blurRadius: 18,
                  offset: const Offset(0, 12),
                  color: Colors.black.withOpacity(0.06),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SegButton(
                    selected: !_onlyFavorites,
                    text: "All",
                    icon: Icons.history_rounded,
                    onTap: () => setState(() => _onlyFavorites = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SegButton(
                    selected: _onlyFavorites,
                    text: "Favorites",
                    icon: Icons.favorite_rounded,
                    onTap: () => setState(() => _onlyFavorites = true),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          StreamBuilder<QuerySnapshot>(
            stream: scansQuery.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text("Eroare: ${snapshot.error}"));
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final rawDocs = snapshot.data?.docs ?? [];
              final docs = _onlyFavorites
                  ? rawDocs.where((d) {
                final data = (d.data() as Map).cast<String, dynamic>();
                return data['isFavorite'] == true;
              }).toList()
                  : rawDocs;

              if (docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Center(
                    child: Text(
                      _onlyFavorites ? "No favorites yet." : "No scans yet.",
                      style: TextStyle(color: Colors.black.withOpacity(0.55)),
                    ),
                  ),
                );
              }

              return Column(
                children: docs.map((doc) {
                  final data = (doc.data() as Map).cast<String, dynamic>();

                  final ingredientName = (data['ingredientNameRo'] ??
                      data['ingredientName'] ??
                      'Unknown')
                      .toString();

                  final Timestamp? ts = data['createdAt'] as Timestamp?;
                  final DateTime? dt = ts?.toDate();

                  final isFav = (data['isFavorite'] == true);
                  final thumb = _thumbBytes((data['thumbBase64'] ?? '').toString());

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE9ECF5)),
                      boxShadow: [
                        BoxShadow(
                          blurRadius: 18,
                          offset: const Offset(0, 12),
                          color: Colors.black.withOpacity(0.06),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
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
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ingredientName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (isFav)
                                    const Icon(Icons.favorite_rounded, color: Colors.pink),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                dt != null ? _prettyDate(dt) : "—",
                                style: TextStyle(color: Colors.black.withOpacity(0.55)),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            await FirebaseFirestore.instance
                                .collection('scans')
                                .doc(doc.id)
                                .set({"isFavorite": !isFav}, SetOptions(merge: true));
                          },
                          icon: Icon(isFav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded),
                          color: isFav ? Colors.pink : Colors.black45,
                          tooltip: isFav ? "Unfavorite" : "Favorite",
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SegButton extends StatelessWidget {
  final bool selected;
  final String text;
  final IconData icon;
  final VoidCallback onTap;

  const _SegButton({
    required this.selected,
    required this.text,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? scheme.primary.withOpacity(0.14) : const Color(0xFFF6F7FB),
          border: Border.all(
            color: selected ? scheme.primary.withOpacity(0.22) : const Color(0xFFE9ECF5),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? scheme.primary : Colors.black54),
            const SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: selected ? scheme.primary : Colors.black.withOpacity(0.70),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
