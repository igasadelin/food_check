import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../utils/ai_service.dart' as api;
import 'scan_result_page.dart';

class ScanPreviewPage extends StatefulWidget {
  final File imageFile;
  const ScanPreviewPage({super.key, required this.imageFile});

  @override
  State<ScanPreviewPage> createState() => _ScanPreviewPageState();
}

class _ScanPreviewPageState extends State<ScanPreviewPage> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _runAnalysis();
  }

  Future<String> _saveToFirestore(Map<String, dynamic> result) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception("Not authenticated");

    final ingredient = (result["ingredient"] as Map?)?.cast<String, dynamic>() ?? {};
    final recipes = (result["recipes"] as List?) ?? [];

    final ingredientName = (ingredient["name"] ?? "unknown").toString();
    final ingredientNameRo = (ingredient["nameRo"] ?? ingredientName).toString();

    // thumbnail base64 (mic, dar ok)
    final bytes = await widget.imageFile.readAsBytes();
    final thumbBase64 = base64Encode(bytes);

    final normalizedRecipes = recipes.map((r) {
      final m = (r as Map).cast<String, dynamic>();
      return {
        "name": (m["name"] ?? "").toString(),
        "nameRo": (m["nameRo"] ?? "").toString(),
        "shortReason": (m["shortReason"] ?? "").toString(),
      };
    }).toList();

    final doc = await FirebaseFirestore.instance.collection("scans").add({
      "userId": user.uid,
      "createdAt": FieldValue.serverTimestamp(),
      "ingredientName": ingredientName,
      "ingredientNameRo": ingredientNameRo,
      "confidence": ingredient["confidence"],
      "recipes": normalizedRecipes,
      "thumbBase64": thumbBase64,
      "isFavorite": false,
    });

    return doc.id;
  }

  Future<void> _runAnalysis() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      final data = await api.analyzeIngredientWithBackend(imageFile: widget.imageFile);

      // salvăm scan-ul aici (o singură dată)
      final docId = await _saveToFirestore(data);

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ScanResultPage(
            imageFile: widget.imageFile,
            result: data,
            scanDocId: docId,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Analyzing...")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _loading
              ? const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text("Se analizează imaginea..."),
            ],
          )
              : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? "Unknown error", textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _runAnalysis,
                child: const Text("Retry"),
              )
            ],
          ),
        ),
      ),
    );
  }
}
