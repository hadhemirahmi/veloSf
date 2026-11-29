import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

class AppNavbar extends StatelessWidget implements PreferredSizeWidget {
  final String activeRoute;

  const AppNavbar({super.key, this.activeRoute = ''});

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;
    final isAdmin = user?.isAdmin ?? false;

    return Container(
      color: const Color(0xFF0F2A5C),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      height: 60,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Logo & Nom du système
          InkWell(
            onTap: () {
              Navigator.pushReplacementNamed(context, '/');
            },
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEA6A10),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.pedal_bike, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 10),
                const Text(
                  'VELOSF',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),

          // Menu de navigation
          if (user == null)
            Row(
              children: [
                _navItem(context, 'Accueil', '/'),
                _separator(),
                _navItem(context, 'Connexion (Sprint 1)', '/login'),
              ],
            )
          else if (isAdmin)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _navItem(context, 'Tableau de bord', '/'),
                  _separator(),
                  _navItem(context, 'Vélos (S1)', '/velos'),
                  _separator(),
                  _navItem(context, 'Fournisseurs (S1)', '/fournisseurs'),
                  _separator(),
                  _navItem(context, 'Stations (S1)', '/stations'),
                  _separator(),
                  TextButton(
                    onPressed: () async {
                      await authService.seDeconnecter();
                      if (context.mounted) {
                        Navigator.pushReplacementNamed(context, '/login');
                      }
                    },
                    child: const Text(
                      'Déconnexion',
                      style: TextStyle(color: Color(0xFFEA6A10), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: [
                _navItem(context, 'Tableau de bord', '/'),
                _separator(),
                _navItem(context, 'Stations', '/stations'),
                _separator(),
                TextButton(
                  onPressed: () async {
                    await authService.seDeconnecter();
                    if (context.mounted) {
                      Navigator.pushReplacementNamed(context, '/login');
                    }
                  },
                  child: const Text(
                    'Déconnexion',
                    style: TextStyle(color: Color(0xFFEA6A10), fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _navItem(BuildContext context, String title, String route) {
    final isSelected = activeRoute == route;
    return TextButton(
      onPressed: () {
        if (!isSelected) {
          Navigator.pushReplacementNamed(context, route);
        }
      },
      child: Text(
        title,
        style: TextStyle(
          color: isSelected ? const Color(0xFFEA6A10) : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _separator() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Text('|', style: TextStyle(color: Colors.white38, fontSize: 13)),
    );
  }
}
