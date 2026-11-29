import 'package:flutter/material.dart';
import '../../models/velo_model.dart';
import '../../models/station_model.dart';
import '../../models/fournisseur_model.dart';
import '../../services/velo_service.dart';
import '../../services/station_service.dart';
import '../../services/fournisseur_service.dart';
import '../../widgets/app_shell.dart';
import '../../utils/validators.dart';

class GestionVelosScreen extends StatefulWidget {
  const GestionVelosScreen({super.key});

  @override
  State<GestionVelosScreen> createState() => _GestionVelosScreenState();
}

class _GestionVelosScreenState extends State<GestionVelosScreen> {
  final VeloService _veloService = VeloService();
  final StationService _stationService = StationService();
  final FournisseurService _fournisseurService = FournisseurService();

  VeloModel? _selectedVelo;
  List<StationModel> _stations = [];
  List<FournisseurModel> _fournisseurs = [];

  @override
  void initState() {
    super.initState();
    _chargerDonneesAssociees();
  }

  void _chargerDonneesAssociees() {
    _stationService.getStationsStream().listen((stations) {
      if (mounted) setState(() => _stations = stations);
    });
    _fournisseurService.getFournisseursStream().listen((fournisseurs) {
      if (mounted) setState(() => _fournisseurs = fournisseurs);
    });
  }

  // Dialog d'ajout de vélo (Figure 3.13)
  void _ouvrirDialogueAjouterVelo() {
    final serieController = TextEditingController();
    final couleurController = TextEditingController();
    final typeController = TextEditingController(text: 'Ville');
    String? selectedStationId = _stations.isNotEmpty ? _stations.first.id : null;
    String? selectedFournisseurId =
        _fournisseurs.isNotEmpty ? _fournisseurs.first.id : null;
    String? dialogError;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Ajouter un vélo',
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Numéro de série
                      const Text('Numéro de série *',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: serieController,
                        decoration: const InputDecoration(
                          hintText: 'ex. VL-001',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Couleur
                      const Text('Couleur *',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: couleurController,
                        decoration: const InputDecoration(
                          hintText: 'ex. Bleu, Rouge, Vert',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Type de vélo
                      const Text('Type de vélo *',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: typeController.text,
                        items: const [
                          DropdownMenuItem(value: 'Ville', child: Text('Ville')),
                          DropdownMenuItem(value: 'VTT', child: Text('VTT')),
                          DropdownMenuItem(
                              value: 'Électrique', child: Text('Électrique')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => typeController.text = val);
                          }
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Fournisseur lié (US 5)
                      const Text('Fournisseur *',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      _fournisseurs.isEmpty
                          ? const Text(
                              'Aucun fournisseur trouvé. Veuillez d\'abord ajouter un fournisseur.',
                              style: TextStyle(color: Colors.red, fontSize: 12),
                            )
                          : DropdownButtonFormField<String>(
                              initialValue: selectedFournisseurId,
                              items: _fournisseurs.map((f) {
                                return DropdownMenuItem(
                                  value: f.id,
                                  child: Text(f.nom),
                                );
                              }).toList(),
                              onChanged: (val) {
                                setDialogState(() => selectedFournisseurId = val);
                              },
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                      const SizedBox(height: 14),

                      // Station d'affectation (US 3)
                      const Text('Station d\'affectation *',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      _stations.isEmpty
                          ? const Text(
                              'Aucune station trouvée. Chargement des stations...',
                              style: TextStyle(color: Colors.orange, fontSize: 12),
                            )
                          : DropdownButtonFormField<String>(
                              initialValue: selectedStationId,
                              items: _stations.map((s) {
                                return DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.nom),
                                );
                              }).toList(),
                              onChanged: (val) {
                                setDialogState(() => selectedStationId = val);
                              },
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),

                      if (dialogError != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          dialogError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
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
                    final serieErr = Validators.validateBikeSerial(serieController.text);
                    if (serieErr != null) {
                      setDialogState(() => dialogError = serieErr);
                      return;
                    }
                    final couleurErr = Validators.validateRequired(couleurController.text, "La couleur");
                    if (couleurErr != null) {
                      setDialogState(() => dialogError = couleurErr);
                      return;
                    }

                    if (selectedStationId == null ||
                        selectedFournisseurId == null) {
                      setDialogState(() => dialogError =
                          "Veuillez sélectionner une station et un fournisseur.");
                      return;
                    }

                    final stationNom = _stations
                        .firstWhere((s) => s.id == selectedStationId)
                        .nom;
                    final fournNom = _fournisseurs
                        .firstWhere((f) => f.id == selectedFournisseurId)
                        .nom;

                    final err = await _veloService.ajouterVelo(
                      numeroSerie: serieController.text,
                      couleur: couleurController.text,
                      type: typeController.text,
                      stationId: selectedStationId!,
                      stationNom: stationNom,
                      fournisseurId: selectedFournisseurId!,
                      fournisseurNom: fournNom,
                    );

                    if (err != null) {
                      setDialogState(() => dialogError = err);
                    } else {
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Vélo ajouté avec succès !'),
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

  // Modification d'un vélo
  void _ouvrirDialogueModifierVelo(VeloModel velo) {
    final serieController = TextEditingController(text: velo.numeroSerie);
    final couleurController = TextEditingController(text: velo.couleur);
    String selectedType = velo.type;
    String selectedEtat = velo.etat;
    String selectedStationId = velo.stationId;
    String selectedFournisseurId = velo.fournisseurId;
    String? dialogError;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'Modifier le vélo (${velo.numeroSerie})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 450,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: serieController,
                        decoration: const InputDecoration(
                          labelText: 'Numéro de série',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: couleurController,
                        decoration: const InputDecoration(
                          labelText: 'Couleur',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedType,
                        items: const [
                          DropdownMenuItem(value: 'Ville', child: Text('Ville')),
                          DropdownMenuItem(value: 'VTT', child: Text('VTT')),
                          DropdownMenuItem(
                              value: 'Électrique', child: Text('Électrique')),
                        ],
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedType = val);
                        },
                        decoration: const InputDecoration(
                          labelText: 'Type',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedEtat,
                        items: const [
                          DropdownMenuItem(
                              value: 'disponible', child: Text('disponible')),
                          DropdownMenuItem(value: 'loué', child: Text('loué')),
                          DropdownMenuItem(
                              value: 'en panne', child: Text('en panne')),
                          DropdownMenuItem(
                              value: 'hors service', child: Text('hors service')),
                        ],
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedEtat = val);
                        },
                        decoration: const InputDecoration(
                          labelText: 'État du vélo',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedStationId.isNotEmpty &&
                                _stations.any((s) => s.id == selectedStationId)
                            ? selectedStationId
                            : (_stations.isNotEmpty ? _stations.first.id : null),
                        items: _stations.map((s) {
                          return DropdownMenuItem(value: s.id, child: Text(s.nom));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedStationId = val);
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: 'Station',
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
                    final serieErr = Validators.validateBikeSerial(serieController.text);
                    if (serieErr != null) {
                      setDialogState(() => dialogError = serieErr);
                      return;
                    }
                    final couleurErr = Validators.validateRequired(couleurController.text, "La couleur");
                    if (couleurErr != null) {
                      setDialogState(() => dialogError = couleurErr);
                      return;
                    }

                    final stationNom = _stations
                        .firstWhere((s) => s.id == selectedStationId,
                            orElse: () => StationModel(
                                id: '', nom: 'Centre', adresse: '', capacite: 0))
                        .nom;
                    final fournNom = _fournisseurs
                        .firstWhere((f) => f.id == selectedFournisseurId,
                            orElse: () => FournisseurModel(
                                id: '',
                                nom: 'Fourn. A',
                                adresse: '',
                                telephone: '',
                                email: ''))
                        .nom;

                    final err = await _veloService.modifierVelo(
                      id: velo.id,
                      numeroSerie: serieController.text,
                      couleur: couleurController.text,
                      type: selectedType,
                      etat: selectedEtat,
                      stationId: selectedStationId,
                      stationNom: stationNom,
                      fournisseurId: selectedFournisseurId,
                      fournisseurNom: fournNom,
                    );

                    if (err != null) {
                      setDialogState(() => dialogError = err);
                    } else {
                      if (context.mounted) {
                        Navigator.pop(context);
                        setState(() => _selectedVelo = null);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Vélo mis à jour avec succès.'),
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

  // Confirmation de suppression
  void _confirmerSuppression(VeloModel velo) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmation de suppression'),
          content: Text(
              'Êtes-vous sûr de vouloir supprimer le vélo N° ${velo.numeroSerie} ?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                await _veloService.supprimerVelo(velo.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  setState(() => _selectedVelo = null);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Vélo supprimé avec succès.')),
                  );
                }
              },
              child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // Déclarer un vélo hors service (US 28)
  void _declarerHorsService(VeloModel velo) {
    String motif = 'amorti';
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Mise hors service du vélo'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Vélo sélectionné : ${velo.numeroSerie}'),
                  const SizedBox(height: 12),
                  const Text('Motif de mise hors service :'),
                  DropdownButton<String>(
                    value: motif,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'amorti', child: Text('Amorti')),
                      DropdownMenuItem(value: 'accidenté', child: Text('Accidenté')),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => motif = val);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                  onPressed: () async {
                    await _veloService.declarerHorsService(velo.id, motif);
                    if (context.mounted) {
                      Navigator.pop(context);
                      setState(() => _selectedVelo = null);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Vélo ${velo.numeroSerie} déclaré hors service ($motif).'),
                        ),
                      );
                    }
                  },
                  child: const Text('Valider',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Générateur de données de démonstration conformes Figure 3.3
  Future<void> _injecterDonneesExemple() async {
    // 1. Assurer la présence des stations
    await _stationService.initialiserStationsParDefaut();

    // 2. Assurer la présence des fournisseurs
    await _fournisseurService.ajouterFournisseur(
      nom: 'Fourn. A',
      adresse: 'Sfax',
      telephone: '70 000 000',
      email: 'a@exemple.tn',
    );
    await _fournisseurService.ajouterFournisseur(
      nom: 'Fourn. B',
      adresse: 'Tunis',
      telephone: '71 000 000',
      email: 'b@exemple.tn',
    );

    // 3. Injecter les vélos de la Figure 3.3
    await _veloService.ajouterVelo(
      numeroSerie: 'VL-001',
      couleur: 'Bleu',
      type: 'Ville',
      stationId: 'centre',
      stationNom: 'Centre',
      fournisseurId: 'f1',
      fournisseurNom: 'Fourn. A',
    );
    await _veloService.ajouterVelo(
      numeroSerie: 'VL-002',
      couleur: 'Rouge',
      type: 'VTT',
      stationId: 'gare',
      stationNom: 'Gare',
      fournisseurId: 'f2',
      fournisseurNom: 'Fourn. B',
    );
    await _veloService.ajouterVelo(
      numeroSerie: 'VL-003',
      couleur: 'Vert',
      type: 'Ville',
      stationId: 'port',
      stationNom: 'Port',
      fournisseurId: 'f1',
      fournisseurNom: 'Fourn. A',
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Données d\'exemple Figure 3.3 générées !'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return AppShell(
      activeRoute: '/velos',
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
              // En-tête conforme Figure 3.3 & 3.12 (Responsive)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  const Text(
                    'Gestion des vélos',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F2A5C),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _injecterDonneesExemple,
                    icon: const Icon(Icons.dataset, size: 16),
                    label: const Text('Remplir données Figure 3.3'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Tableau des vélos
              StreamBuilder<List<VeloModel>>(
                stream: _veloService.getVelosStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  final velos = snapshot.data ?? [];

                  if (velos.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      color: const Color(0xFFF8FAFC),
                      child: Center(
                        child: Column(
                          children: [
                            const Text('Aucun vélo dans le parc.'),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _injecterDonneesExemple,
                              child: const Text('Générer les vélos de test'),
                            ),
                          ],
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
                            'N° série',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'Couleur',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'Type',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'État',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'Station',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataColumn(
                          label: Text(
                            'Fournisseur',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      rows: velos.map((velo) {
                        final isSelected = _selectedVelo?.id == velo.id;
                        return DataRow(
                          selected: isSelected,
                          onSelectChanged: (selected) {
                            setState(() {
                              _selectedVelo = (selected == true) ? velo : null;
                            });
                          },
                          cells: [
                            DataCell(Text(velo.numeroSerie,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600))),
                            DataCell(Text(velo.couleur)),
                            DataCell(Text(velo.type)),
                            DataCell(_buildEtatBadge(velo.etat)),
                            DataCell(Text(velo.stationNom.isEmpty
                                ? 'Non affecté'
                                : velo.stationNom)),
                            DataCell(Text(velo.fournisseurNom.isEmpty
                                ? 'Aucun'
                                : velo.fournisseurNom)),
                          ],
                        );
                      }).toList(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Boutons d'action (Figure 3.3)
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ElevatedButton(
                    onPressed: _ouvrirDialogueAjouterVelo,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Ajouter un vélo'),
                  ),
                  OutlinedButton(
                    onPressed: _selectedVelo == null
                        ? null
                        : () => _ouvrirDialogueModifierVelo(_selectedVelo!),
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
                    onPressed: _selectedVelo == null
                        ? null
                        : () => _confirmerSuppression(_selectedVelo!),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Supprimer'),
                  ),
                  OutlinedButton(
                    onPressed: _selectedVelo == null
                        ? null
                        : () => _declarerHorsService(_selectedVelo!),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange.shade800,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Hors service'),
                  ),
                ],
              ),
              if (_selectedVelo != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Vélo sélectionné : ${_selectedVelo!.numeroSerie} (${_selectedVelo!.type}, ${_selectedVelo!.couleur})',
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

  Widget _buildEtatBadge(String etat) {
    Color color;
    switch (etat.toLowerCase()) {
      case 'disponible':
        color = Colors.green;
        break;
      case 'loué':
        color = Colors.blue;
        break;
      case 'en panne':
        color = Colors.orange;
        break;
      case 'hors service':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        etat,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
