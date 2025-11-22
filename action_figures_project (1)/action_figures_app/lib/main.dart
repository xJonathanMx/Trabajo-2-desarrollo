import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;

void main() {
  runApp(const MyApp());
}

/// ======================= CONFIG =======================
const String kApiBase = "http://10.0.2.2:5000"; // Android emu -> host
// iOS Simulator o Web: http://localhost:5000  (ajústalo según tu entorno)
const String kUser = "admin";
const String kPass = "secret";

String _basicHeader() => "Basic ${base64Encode(utf8.encode("$kUser:$kPass"))}";

/// ======================= MODELOS =======================
class Figure {
  final int id;
  final String name;
  final String description;
  final String imageUrl;
  final DateTime createdAt;

  Figure({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.createdAt,
  });

  factory Figure.fromJson(Map<String, dynamic> j) => Figure(
        id: j['id'],
        name: j['name'],
        description: j['description'],
        imageUrl: j['image_url'],
        createdAt: DateTime.parse(j['created_at']),
      );
}

/// ======================= API SERVICE =======================
class Api {
  static Future<List<Figure>> listFigures() async {
    final r = await http.get(
      Uri.parse("$kApiBase/api/figures"),
      headers: {"Authorization": _basicHeader()},
    );
    if (r.statusCode != 200) {
      throw Exception("Error listando: ${r.statusCode} ${r.body}");
    }
    final data = jsonDecode(r.body) as List;
    return data.map((e) => Figure.fromJson(e)).toList();
  }

  /// [optimize] si true, redimensiona (máx 1280 px lado mayor) y comprime JPEG calidad 80
  static Future<void> createFigure({
    required String name,
    required String description,
    required XFile photo,
    bool optimize = true,
  }) async {
    // Lee bytes originales
    Uint8List bytes = await photo.readAsBytes();

    // Optimización opcional (puro Dart vía paquete `image`)
    if (optimize) {
      final decoded = img.decodeImage(bytes);
      if (decoded != null) {
        final maxSide = 1280;
        img.Image processed = decoded;
        final w = decoded.width, h = decoded.height;
        if (w > maxSide || h > maxSide) {
          final scale = (w > h) ? maxSide / w : maxSide / h; // mantén aspecto
          processed = img.copyResize(decoded,
              width: (w * scale).round(), height: (h * scale).round());
        }
        // JPEG calidad 80
        bytes = Uint8List.fromList(img.encodeJpg(processed, quality: 80));
      }
    }

    final payload = {
      "name": name,
      "description": description,
      "image_base64": base64Encode(bytes),
      "image_filename": photo.name.isNotEmpty ? photo.name : "photo.jpg",
    };

    final r = await http.post(
      Uri.parse("$kApiBase/api/figures"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": _basicHeader(),
      },
      body: jsonEncode(payload),
    );

    if (r.statusCode != 201) {
      throw Exception("Error creando: ${r.statusCode} ${r.body}");
    }
  }
}

/// ======================= APP =======================
class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Action Figures',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      routes: {
        "/": (_) => const FiguresListPage(),
        "/create": (_) => const CreateFigurePage(),
      },
    );
  }
}

/// ======================= LISTADO =======================
class FiguresListPage extends StatefulWidget {
  const FiguresListPage({super.key});
  @override
  State<FiguresListPage> createState() => _FiguresListPageState();
}

class _FiguresListPageState extends State<FiguresListPage> {
  late Future<List<Figure>> _future;

  @override
  void initState() {
    super.initState();
    _future = Api.listFigures();
  }

  Future<void> _reload() async {
    setState(() {
      _future = Api.listFigures();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Figuras subidas"),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, "/create").then((_) => _reload()),
        label: const Text("Nueva"),
        icon: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Figure>>(
        future: _future,
        builder: (c, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text("Error: ${snap.error}"));
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return const Center(child: Text("Sin registros aún."));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (c, i) {
              final f = items[i];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: Image.network(
                        f.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.broken_image),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 6),
                            Text(f.description, maxLines: 3, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 6),
                            Text("Creado: ${f.createdAt}", style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// ======================= CREAR =======================
class CreateFigurePage extends StatefulWidget {
  const CreateFigurePage({super.key});
  @override
  State<CreateFigurePage> createState() => _CreateFigurePageState();
}

class _CreateFigurePageState extends State<CreateFigurePage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  XFile? _photo;
  bool _optimize = true;
  bool _sending = false;

  Future<void> _pick(ImageSource source) async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: source, imageQuality: 100); // calidad original
    if (x != null) {
      setState(() => _photo = x);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Debe seleccionar/tomar una foto")),
      );
      return;
    }
    try {
      setState(() => _sending = true);
      await Api.createFigure(
        name: _name.text.trim(),
        description: _desc.text.trim(),
        photo: _photo!,
        optimize: _optimize,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Registro enviado")),
      );
      Navigator.pop(context);
    } catch (e) {
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Widget _preview() {
    if (_photo == null) {
      return Container(
        height: 220,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400, width: 1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(child: Text("Sin foto. Usa Cámara o Galería para añadir.")),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        File(_photo!.path),
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSend = !_sending;

    return Scaffold(
      appBar: AppBar(title: const Text("Nueva figura")),
      body: AbsorbPointer(
        absorbing: _sending,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: "Nombre de la figura",
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? "Requerido" : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _desc,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: "Descripción",
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? "Requerido" : null,
                ),
                const SizedBox(height: 16),
                _preview(),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: canSend ? () => _pick(ImageSource.camera) : null,
                      icon: const Icon(Icons.photo_camera),
                      label: const Text("Cámara"),
                    ),
                    OutlinedButton.icon(
                      onPressed: canSend ? () => _pick(ImageSource.gallery) : null,
                      icon: const Icon(Icons.photo_library),
                      label: const Text("Galería"),
                    ),
                    if (_photo != null)
                      TextButton.icon(
                        onPressed: canSend ? () => setState(() => _photo = null) : null,
                        icon: const Icon(Icons.refresh),
                        label: const Text("Reemplazar (limpiar)"),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: _optimize,
                  onChanged: canSend ? (v) => setState(() => _optimize = v) : null,
                  title: const Text("Optimizar imagen antes de enviar"),
                  subtitle: const Text("Redimensiona máx 1280px y comprime JPEG 80%"),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: canSend ? _save : null,
                  icon: _sending
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.cloud_upload),
                  label: const Text("Enviar"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
