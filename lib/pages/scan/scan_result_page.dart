import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ScanResultPage extends StatefulWidget {
  final File imageFile;
  final Map<String, dynamic> result;
  final String scanDocId;

  const ScanResultPage({
    super.key,
    required this.imageFile,
    required this.result,
    required this.scanDocId,
  });

  @override
  State<ScanResultPage> createState() => _ScanResultPageState();
}

class _ScanResultPageState extends State<ScanResultPage> {
  bool _savingFav = false;
  bool _isFavorite = false;

  Map<String, dynamic> get _ingredient =>
      (widget.result["ingredient"] as Map?)?.cast<String, dynamic>() ?? {};

  List<dynamic> get _recipes => (widget.result["recipes"] as List?) ?? [];

  String get _name => (_ingredient["name"] ?? "").toString();
  String get _nameRo => (_ingredient["nameRo"] ?? "").toString();

  double get _confidence {
    final c = _ingredient["confidence"];
    if (c is num) return c.toDouble().clamp(0.0, 1.0);
    return 0.0;
  }

  @override
  void initState() {
    super.initState();
    _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection("scans")
          .doc(widget.scanDocId)
          .get();
      final data = snap.data();
      if (data != null && mounted) {
        setState(() => _isFavorite = (data["isFavorite"] == true));
      }
    } catch (_) {
      // nu blocăm UI-ul pentru asta
    }
  }

  Future<void> _toggleFavorite() async {
    if (_savingFav) return;
    setState(() => _savingFav = true);

    try {
      final newVal = !_isFavorite;
      await FirebaseFirestore.instance.collection("scans").doc(widget.scanDocId).set(
        {"isFavorite": newVal},
        SetOptions(merge: true),
      );
      if (mounted) setState(() => _isFavorite = newVal);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Favorite failed: $e")),
      );
    } finally {
      if (mounted) setState(() => _savingFav = false);
    }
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
    final title = _nameRo.isNotEmpty ? _nameRo : (_name.isNotEmpty ? _name : "Unknown");

    return Scaffold(
      appBar: AppBar(
        title: const Text("Result"),
        actions: [
          IconButton(
            onPressed: _toggleFavorite,
            tooltip: _isFavorite ? "Unfavorite" : "Favorite",
            icon: _savingFav
                ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : Icon(_isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
        children: [
          // Image
          Container(
            height: 280,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  blurRadius: 26,
                  offset: const Offset(0, 18),
                  color: Colors.black.withOpacity(0.16),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.file(widget.imageFile, fit: BoxFit.cover),
          ),

          const SizedBox(height: 14),

          // Ingredient card
          _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Ingredient", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 10),
                Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                if (_name.isNotEmpty && _nameRo.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(_name, style: TextStyle(color: Colors.black.withOpacity(0.55), fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(value: _confidence, minHeight: 10),
                ),
                const SizedBox(height: 8),
                Text("Confidence: ${(_confidence * 100).toStringAsFixed(0)}%"),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Recipes
          _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Recipe ideas", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 12),
                if (_recipes.isEmpty)
                  Text(
                    "No recipe ideas returned. Try a clearer photo.",
                    style: TextStyle(color: Colors.black.withOpacity(0.55)),
                  )
                else
                  ..._recipes.map((r) {
                    final m = (r as Map).cast<String, dynamic>();
                    final rNameRo = (m["nameRo"] ?? "").toString();
                    final rName = (m["name"] ?? "").toString();
                    final reason = (m["shortReason"] ?? "").toString();
                    final recipeTitle = rNameRo.isNotEmpty ? rNameRo : rName;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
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
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.10),
                            ),
                            child: Icon(Icons.restaurant_menu_rounded,
                                color: Theme.of(context).colorScheme.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(recipeTitle, style: const TextStyle(fontWeight: FontWeight.w900)),
                                if (reason.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(reason, style: TextStyle(color: Colors.black.withOpacity(0.55))),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
              ],
            ),
          ),

          const SizedBox(height: 14),

          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text("Scan again"),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
          ),
        ],
      ),
    );
  }
}
