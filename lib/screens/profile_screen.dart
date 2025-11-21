import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  String? _photoUrl;          // URL distante (FirebaseAuth photoURL)
  File? _localImage;          // Fichier local choisi dans la galerie
  bool _saving = false;

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    final u = _user;
    _nameCtrl.text = u?.displayName ?? '';
    _photoUrl = u?.photoURL;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 90,
    );
    if (x != null) {
      setState(() {
        _localImage = File(x.path);
        // on affiche localement; l’upload se fait au "Enregistrer"
      });
    }
  }

  Future<void> _changePhotoDialog() async {
    final urlCtrl = TextEditingController(text: _photoUrl ?? '');
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Changer la photo (URL)'),
        content: TextField(
          controller: urlCtrl,
          decoration: const InputDecoration(
            labelText: 'URL de l’image (https://...)',
            hintText: 'Colle un lien d’image accessible',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, urlCtrl.text.trim()), child: const Text('Valider')),
        ],
      ),
    );

    if (r != null) {
      setState(() {
        _photoUrl = r.isEmpty ? null : r;
        _localImage = null; // si URL définie, on retire l’aperçu local
      });
    }
  }

  Future<String?> _uploadLocalImage() async {
    final u = _user;
    if (u == null || _localImage == null) return null;

    final uid = u.uid;
    final file = File(_localImage!.path);
    final ref = FirebaseStorage.instance.ref().child('users/$uid/profile/profile.jpg');

    final metadata = SettableMetadata(contentType: 'image/jpeg');
    await ref.putFile(file, metadata);
    final url = await ref.getDownloadURL();
    return url;
  }

  Future<void> _save() async {
    final u = _user;
    if (u == null) return;

    final newName = _nameCtrl.text.trim();
    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom ne peut pas être vide.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await u.updateDisplayName(newName);

      if (_localImage != null) {
        // Upload Storage -> récupère une URL publique -> set photoURL
        final uploadedUrl = await _uploadLocalImage();
        if (uploadedUrl != null) {
          await u.updatePhotoURL(uploadedUrl);
          _photoUrl = uploadedUrl;
          _localImage = null;
        }
      } else {
        // URL manuelle (si fournie)
        await u.updatePhotoURL(_photoUrl);
      }

      await u.reload();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil mis à jour')),
        );
        setState(() {}); // refresh
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final u = _user;

    ImageProvider? avatarImage;
    if (_localImage != null) {
      avatarImage = FileImage(_localImage!);
    } else if (_photoUrl != null && _photoUrl!.isNotEmpty) {
      avatarImage = NetworkImage(_photoUrl!);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            // Avatar + nom + email
            Row(
              children: [
                GestureDetector(
                  onTap: _pickFromGallery,
                  child: CircleAvatar(
                    radius: 36,
                    backgroundImage: avatarImage,
                    child: avatarImage == null ? const Icon(Icons.person, size: 36) : null,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u?.displayName ?? 'Utilisateur', style: theme.textTheme.titleLarge),
                      Text(
                        u?.email ?? '',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<int>(
                  tooltip: 'Photo de profil',
                  itemBuilder: (ctx) => const [
                    PopupMenuItem(value: 1, child: Text('Depuis la galerie')),
                    PopupMenuItem(value: 2, child: Text('Depuis une URL')),
                    PopupMenuItem(value: 3, child: Text('Enlever la photo')),
                  ],
                  onSelected: (v) async {
                    if (v == 1) {
                      await _pickFromGallery();
                    } else if (v == 2) {
                      await _changePhotoDialog();
                    } else if (v == 3) {
                      setState(() {
                        _localImage = null;
                        _photoUrl = null;
                      });
                    }
                  },
                  child: const Icon(Icons.edit),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Nom
            Text('Display', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'Ton nom à afficher',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Source actuelle
            Text('Photo (source actuelle)', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            InputDecorator(
              decoration: const InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _localImage != null
                          ? '(image locale en attente d’upload)'
                          : (_photoUrl?.isNotEmpty == true ? _photoUrl! : 'Aucune URL définie'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _changePhotoDialog,
                    icon: const Icon(Icons.link),
                    label: const Text('URL'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
