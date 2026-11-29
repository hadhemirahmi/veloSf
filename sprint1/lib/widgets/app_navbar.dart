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
      color: const Color(0xFF1B365D),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      height: 60,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Logo & Nom du système
          InkWell(
            onTap: () {
              if (isAdmin) {
                Navigator.pushReplacementNamed(context, '/admin');
              } else if (user != null) {
                Navigator.pushReplacementNamed(context, '/client');
              } else {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
            child: const Row(
              children: [
                Icon(Icons.pedal_bike, color: Colors.white, size: 28),
                SizedBox(width: 10),
                Text(
                  'VELOSF',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),

          // Menu de navigation selon le rôle (Figure 3.3, 3.4, 3.5)
          if (user == null)
            TextButton(
              onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
              child: const Text('Accueil', style: TextStyle(color: Colors.white)),
            )
          else if (isAdmin)
            Row(
              children: [
                _navItem(context, 'Vélos', '/velos'),
                _separator(),
                _navItem(context, 'Fournisseurs', '/fournisseurs'),
                _separator(),
                _navItem(context, 'Stations', '/stations'),
                _separator(),
                _navDisabledItem('Maintenance'),
                _separator(),
                _navDisabledItem('Itinéraires'),
                _separator(),
                _navDisabledItem('Abonnements'),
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
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                _navItem(context, 'Stations', '/stations'),
                _separator(),
                _navDisabledItem('Louer'),
                _separator(),
                _navDisabledItem('Déposer'),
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
                    style: TextStyle(color: Colors.white70, fontSize: 13),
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
          color: isSelected ? Colors.white : Colors.white70,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _navDisabledItem(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white38,
        fontSize: 13,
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
