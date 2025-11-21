import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sweatly/theme_controller.dart';
import 'profile_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    final email = _user?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Email (non modifiable)
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 320),
                child: TextField(
                  controller: TextEditingController(text: email),
                  readOnly: true,
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            _Item(
              title: 'Profile',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
            ),
            const _Divider(),

            _Item(
              title: 'App Settings',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AppSettingsScreen()),
              ),
            ),
            const _Divider(),

            _Item(
              title: 'Security',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SecurityScreen()),
              ),
            ),
            const _Divider(),

            _Item(
              title: 'Privacy',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrivacyScreen()),
              ),
            ),
            const _Divider(),

            _Item(
              title: 'About us',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              ),
            ),
            const _Divider(),

            _Item(
              title: 'Contact us',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ContactScreen()),
              ),
            ),

            const SizedBox(height: 30),
            const Divider(height: 1),

            // Déconnexion en bas
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Se déconnecter',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
              ),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                // Redirige vers la page de connexion (assure-toi que la route existe)
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Déconnecté.')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  const _Item({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0),
      title: Text(title, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => const Divider(height: 1);
}

/// =============== Ecrans secondaires ===============

class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});
  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  bool _dark = ThemeController.instance.themeMode.value == ThemeMode.dark;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('App Settings')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Dark mode'),
            subtitle: const Text('Activer le thème sombre'),
            value: _dark,
            onChanged: (v) {
              setState(() => _dark = v);
              ThemeController.instance.toggleDark(v); // persist Firestore si branché
            },
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

/// Security — 2FA placeholder
class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    bool twoFA = false;
    return Scaffold(
      appBar: AppBar(title: const Text('Security')),
      body: StatefulBuilder(
        builder: (context, setState) => ListView(
          children: [
            SwitchListTile(
              title: const Text('Two-step verification (2FA)'),
              subtitle: const Text('Non configuré — à implémenter'),
              value: twoFA,
              onChanged: (v) {
                setState(() => twoFA = v);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('2FA : à venir')),
                );
              },
            ),
            const Divider(height: 1),
          ],
        ),
      ),
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text('Politique de confidentialité'),
          SizedBox(height: 8),
          Text(
            'Ici, détaille comment sont gérées les données, la collecte analytics, '
            'la conservation, etc. (contenu à compléter selon ton produit).',
          ),
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About us')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text('Developpers :'),
          SizedBox(height: 8),
          Text('• Ethan'),
          Text('• Souleymane'),
          Text('• Mahin'),
          Text('• Khinchan'),
        ],
      ),
    );
  }
}

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contact us')),
      body: const SizedBox.shrink(), // volontairement vide
    );
  }
}
