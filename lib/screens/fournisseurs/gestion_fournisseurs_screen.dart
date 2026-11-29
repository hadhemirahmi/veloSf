import 'package:flutter/material.dart';
import '../../models/fournisseur_model.dart';
import '../../services/fournisseur_service.dart';
import '../../widgets/app_shell.dart';
import '../../utils/validators.dart';

class GestionFournisseursScreen extends StatefulWidget {
  const GestionFournisseursScreen({super.key});

  @override
  State<GestionFournisseursScreen> createState() =>
      _GestionFournisseursScreenState();
}

class _GestionFournisseursScreenState extends State<GestionFournisseursScreen> {
  final FournisseurService _fournisseurService = FournisseurService();
  FournisseurModel? _selectedFournisseur;

  void _ouvrirDialogueAjouter() {
    final nomController = TextEditingController();
    final adresseController = TextEditingController();
    final telController = TextEditingController();
    final emailController = TextEditingController();
    String? dialogError;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Ajouter un fournisseur',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B365D),
                ),
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 450,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nomController,
                        decoration: const InputDecoration(
                          labelText: 'Nom *',
                          hintText: 'ex. Fourn. A',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: adresseController,
                        decoration: const InputDecoration(
                          labelText: 'Adresse *',
                          hintText: 'ex. Sfax',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: telController,
                        decoration: const InputDecoration(
                          labelText: 'Téléphone *',
                          hintText: 'ex. 70 000 000',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emailController,
                        decoration: const InputDecoration(
                          labelText: 'E-mail *',
                          hintText: 'ex. a@exemple.tn',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          dialogError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final nomErr = Validators.validateRequired(nomController.text, "Le nom du fournisseur");
                    if (nomErr != null) {
                      setDialogState(() => dialogError = nomErr);
                      return;
                    }
                    final telErr = Validators.validatePhone(telController.text);
                    if (telErr != null) {
                      setDialogState(() => dialogError = telErr);
                      return;
                    }
                    final emailErr = Validators.validateEmail(emailController.text);
                    if (emailErr != null) {
                      setDialogState(() => dialogError = emailErr);
                      return;
                    }

                    final err = await _fournisseurService.ajouterFournisseur(
                      nom: nomController.text,
                      adresse: adresseController.text,
                      telephone: telController.text,
                      email: emailController.text,
                    );

                    if (err != null) {
                      setDialogState(() => dialogError = err);
                    } else {
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Fournisseur ajouté avec succès !'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Ajouter'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _ouvrirDialogueModifier(FournisseurModel fourn) {
    final nomController = TextEditingController(text: fourn.nom);
    final adresseController = TextEditingController(text: fourn.adresse);
    final telController = TextEditingController(text: fourn.telephone);
    final emailController = TextEditingController(text: fourn.email);
    String? dialogError;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'Modifier le fournisseur (${fourn.nom})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 450,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nomController,
                        decoration: const InputDecoration(
                          labelText: 'Nom',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: adresseController,
                        decoration: const InputDecoration(
                          labelText: 'Adresse',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: telController,
                        decoration: const InputDecoration(
                          labelText: 'Téléphone',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emailController,
                        decoration: const InputDecoration(
                          labelText: 'E-mail',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 12),
                        Text(dialogError!,
                            style: const TextStyle(color: Colors.red)),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final nomErr = Validators.validateRequired(nomController.text, "Le nom du fournisseur");
                    if (nomErr != null) {
                      setDialogState(() => dialogError = nomErr);
                      return;
                    }
                    final telErr = Validators.validatePhone(telController.text);
                    if (telErr != null) {
                      setDialogState(() => dialogError = telErr);
                      return;
                    }
                    final emailErr = Validators.validateEmail(emailController.text);
                    if (emailErr != null) {
                      setDialogState(() => dialogError = emailErr);
                      return;
                    }

                    final err = await _fournisseurService.modifierFournisseur(
                      id: fourn.id,
                      nom: nomController.text,
                      adresse: adresseController.text,
                      telephone: telController.text,
                      email: emailController.text,
                    );

                    if (err != null) {
                      setDialogState(() => dialogError = err);
                    } else {
                      if (context.mounted) {
                        Navigator.pop(context);
                        setState(() => _selectedFournisseur = null);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Fournisseur modifié avec succès.'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmerSuppression(FournisseurModel fourn) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmation de suppression'),
          content: Text(
              'Êtes-vous sûr de vouloir supprimer le fournisseur « ${fourn.nom} » ?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                await _fournisseurService.supprimerFournisseur(fourn.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  setState(() => _selectedFournisseur = null);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Fournisseur supprimé avec succès.')),
                  );
                }
              },
              child:
                  const Text('Supprimer', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return AppShell(
      activeRoute: '/fournisseurs',
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 12.0 : 24.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Titre conforme Figure 3.4 & 3.14
              const Text(
                'Gestion des fournisseurs',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F2A5C),
                ),
              ),
              const SizedBox(height: 20),

              // Tableau des fournisseurs
              StreamBuilder<List<FournisseurModel>>(
                stream: _fournisseurService.getFournisseursStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  final fournisseurs = snapshot.data ?? [];

                  if (fournisseurs.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      color: const Color(0xFFF8FAFC),
                      child: const Center(
                        child: Text(
                          'Aucun fournisseur enregistré. Cliquez sur « Ajouter un fournisseur ».',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    );
                  }

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(
                        const Color(0xFFF1F5F9),
                      ),
                      columns: const [
                        DataColumn(
                          label: Text(
                            'Nom',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'Adresse',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'Téléphone',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'E-mail',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      rows: fournisseurs.map((fourn) {
                        final isSelected =
                            _selectedFournisseur?.id == fourn.id;
                        return DataRow(
                          selected: isSelected,
                          onSelectChanged: (selected) {
                            setState(() {
                              _selectedFournisseur =
                                  (selected == true) ? fourn : null;
                            });
                          },
                          cells: [
                            DataCell(Text(fourn.nom,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600))),
                            DataCell(Text(fourn.adresse)),
                            DataCell(Text(fourn.telephone)),
                            DataCell(Text(fourn.email)),
                          ],
                        );
                      }).toList(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Boutons d'action (Figure 3.4)
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ElevatedButton(
                    onPressed: _ouvrirDialogueAjouter,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Ajouter un fournisseur'),
                  ),
                  OutlinedButton(
                    onPressed: _selectedFournisseur == null
                        ? null
                        : () => _ouvrirDialogueModifier(_selectedFournisseur!),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF2563EB),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Modifier'),
                  ),
                  OutlinedButton(
                    onPressed: _selectedFournisseur == null
                        ? null
                        : () => _confirmerSuppression(_selectedFournisseur!),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Supprimer'),
                  ),
                ],
              ),
              if (_selectedFournisseur != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Fournisseur sélectionné : ${_selectedFournisseur!.nom}',
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
