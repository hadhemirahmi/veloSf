import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../models/velo_model.dart';
import '../../models/fournisseur_model.dart';
import '../../services/data_service.dart';
import '../../services/velo_service.dart';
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
  final FournisseurService _fournisseurService = FournisseurService();

  VeloModel? _selectedVelo;
  List<FournisseurModel> _fournisseurs = [];

  @override
  void initState() {
    super.initState();
    _chargerDonneesAssociees();
  }

  void _chargerDonneesAssociees() {
    final data = VeloSfDataService.instance;
    if (data.stations.isEmpty && !data.isLoadingStations) {
      data.loadFromFirestore();
    }
    _fournisseurService.getFournisseursStream().listen((fournisseurs) {
      if (mounted) setState(() => _fournisseurs = fournisseurs);
    });
  }

  // Dialog d'ajout de vélo (Figure 3.13)
  void _ouvrirDialogueAjouterVelo() {
    final stations = VeloSfDataService.instance.stations;
    final serieController = TextEditingController();
    final couleurController = TextEditingController();
    final bikeTypes = VeloSfDataService.instance.bikeTypes.isNotEmpty
        ? VeloSfDataService.instance.bikeTypes
        : TypeVeloModel.defaultTypes;
    TypeVeloModel selectedTypeModel = bikeTypes.first;
    DateTime selectedAcquisitionDate = DateTime.now();
    String? selectedStationId = stations.isNotEmpty ? stations.first.id : null;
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

                      // Type de vélo (Diagramme : TypeVélo.codeType & libellé)
                      const Text('Type de vélo *',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: selectedTypeModel.codeType,
                        items: bikeTypes.map((t) {
                          return DropdownMenuItem(
                            value: t.codeType,
                            child: Text('${t.libelle} (${t.codeType})'),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedTypeModel = bikeTypes.firstWhere(
                                (t) => t.codeType == val,
                                orElse: () => bikeTypes.first,
                              );
                            });
                          }
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Date d'acquisition (Diagramme : Vélo.dateAcquisition)
                      const Text('Date d\'acquisition *',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedAcquisitionDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 30)),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedAcquisitionDate = picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          '${selectedAcquisitionDate.day.toString().padLeft(2, '0')}/${selectedAcquisitionDate.month.toString().padLeft(2, '0')}/${selectedAcquisitionDate.year}',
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
                      stations.isEmpty
                          ? const Text(
                              'Aucune station trouvée dans Firestore.',
                              style: TextStyle(color: Colors.orange, fontSize: 12),
                            )
                          : DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: selectedStationId,
                              items: stations.map((s) {
                                return DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.name, overflow: TextOverflow.ellipsis),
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

                    final stationNom = stations
                        .firstWhere((s) => s.id == selectedStationId)
                        .name;
                    final fournNom = _fournisseurs
                        .firstWhere((f) => f.id == selectedFournisseurId)
                        .nom;

                    final err = await _veloService.ajouterVelo(
                      numeroSerie: serieController.text,
                      couleur: couleurController.text,
                      codeType: selectedTypeModel.codeType,
                      type: selectedTypeModel.libelle,
                      dateAcquisition: selectedAcquisitionDate,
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
    final bikeTypes = VeloSfDataService.instance.bikeTypes.isNotEmpty
        ? VeloSfDataService.instance.bikeTypes
        : TypeVeloModel.defaultTypes;
    String selectedType = bikeTypes.any((t) => t.libelle == velo.type)
        ? velo.type
        : bikeTypes.first.libelle;
    DateTime selectedAcquisitionDate = velo.dateAcquisition;
    String selectedEtat = _normalizeEtat(velo.etat);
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
                        items: bikeTypes
                            .map((t) => DropdownMenuItem(
                                  value: t.libelle,
                                  child: Text('${t.libelle} (${t.codeType})'),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedType = val);
                        },
                        decoration: const InputDecoration(
                          labelText: 'Type de vélo',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedAcquisitionDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(const Duration(days: 30)),
                            );
                            if (picked != null) {
                              setDialogState(() => selectedAcquisitionDate = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(
                            'Acquisition : ${selectedAcquisitionDate.day.toString().padLeft(2, '0')}/${selectedAcquisitionDate.month.toString().padLeft(2, '0')}/${selectedAcquisitionDate.year}',
                          ),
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
                              value: 'en réparation',
                              child: Text('en réparation')),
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
                        isExpanded: true,
                        initialValue: selectedStationId.isNotEmpty &&
                                VeloSfDataService.instance.stations.any((s) => s.id == selectedStationId)
                            ? selectedStationId
                            : (VeloSfDataService.instance.stations.isNotEmpty ? VeloSfDataService.instance.stations.first.id : null),
                        items: VeloSfDataService.instance.stations.map((s) {
                          return DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis));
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

                    final stationsList = VeloSfDataService.instance.stations;
                    final stationNom = stationsList
                        .where((s) => s.id == selectedStationId)
                        .map((s) => s.name)
                        .firstOrNull ?? '';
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
                      codeType: TypeVeloModel.inferCodeType(selectedType),
                      type: selectedType,
                      etat: selectedEtat,
                      dateAcquisition: selectedAcquisitionDate,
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

  @override
  Widget build(BuildContext context) {
    context.watch<VeloSfDataService>();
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
                      child: const Center(
                        child: Text('Aucun vélo dans le parc (Firestore).'),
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

  static String _normalizeEtat(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'loue':
      case 'loué':
        return 'loué';
      case 'enpanne':
      case 'en panne':
      case 'en_panne':
        return 'en panne';
      case 'enreparation':
      case 'en réparation':
      case 'en reparation':
      case 'en_reparation':
        return 'en réparation';
      case 'horsservice':
      case 'hors service':
      case 'hors_service':
        return 'hors service';
      case 'disponible':
      default:
        return 'disponible';
    }
  }

  Widget _buildEtatBadge(String etat) {
    final normalized = _normalizeEtat(etat);
    Color color;
    switch (normalized) {
      case 'disponible':
        color = Colors.green;
        break;
      case 'loué':
        color = Colors.blue;
        break;
      case 'en panne':
        color = Colors.orange;
        break;
      case 'en réparation':
        color = Colors.amber.shade700;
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
        normalized,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
