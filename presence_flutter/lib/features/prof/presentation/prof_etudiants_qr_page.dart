import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/qr/qr_public_link.dart';
import '../../../core/utils/text_encoding.dart';
import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/presence_timeline_by_module.dart';

/// Liste des étudiants : clic sur une carte → QR + détail + historique par module.
class ProfEtudiantsQrPage extends ConsumerStatefulWidget {
  const ProfEtudiantsQrPage({super.key});

  @override
  ConsumerState<ProfEtudiantsQrPage> createState() => _ProfEtudiantsQrPageState();
}

class _ProfEtudiantsQrPageState extends ConsumerState<ProfEtudiantsQrPage> {
  List<EtudiantQrDto>? _items;
  Object? _err;
  bool _loading = true;
  MobileScannerController? _cam;
  bool _scanBusy = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _cam = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
    }
    _load();
  }

  /// Ouvre la même fiche « bloc-notes » que après scan du QR (route publique).
  void _openPublicFicheFromSheet(BuildContext sheetContext, String token) {
    Navigator.of(sheetContext).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.push('/public/etudiant-qr?token=${Uri.encodeComponent(token)}');
    });
  }

  @override
  void dispose() {
    _cam?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final list = await ref.read(appDataSourceProvider).profEtudiantsAvecQr();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e;
        _loading = false;
      });
    }
  }

  Future<void> _openEtudiantDetail(EtudiantQrDto e) async {
    final ds = ref.read(appDataSourceProvider);
    List<PresenceLigneDto> lignes = [];
    try {
      final pres = await ds.presencesByEtudiant(e.idEtudiant);
      lignes = pres.map(PresenceLigneDto.fromPresenceDto).toList();
    } catch (_) {}
    if (!mounted) return;
    final qrData = publicEtudiantQrUrl(e.token);
    final df = DateFormat.yMMMd('fr_FR').add_Hm();
    final exp = DateTime.fromMillisecondsSinceEpoch(e.expiresAt * 1000);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.88,
            minChildSize: 0.45,
            maxChildSize: 0.95,
            builder: (context, scroll) => SingleChildScrollView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Taux global : ${e.tauxPresencePct.toStringAsFixed(1)} %',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Valide jusqu’au ${df.format(exp)}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.outline),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: QrImageView(
                          data: qrData,
                          version: QrVersions.auto,
                          size: 200,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Scan avec un téléphone : ouvre la fiche publique avec le même historique.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => _openPublicFicheFromSheet(ctx, e.token),
                    icon: const Icon(Icons.article_outlined),
                    label: const Text('Voir la fiche de présence'),
                  ),
                  const SizedBox(height: 20),
                  PresenceTimelineByModule(lignes: lignes),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _onScan(String raw) async {
    final t = extractTokenFromScanPayload(raw);
    if (t.isEmpty || _scanBusy) return;
    setState(() => _scanBusy = true);
    try {
      final ds = ref.read(appDataSourceProvider);
      final info = await ds.etudiantInfosParQrToken(t);
      List<PresenceLigneDto> lignes = [];
      try {
        lignes = await ds.etudiantPresencesParQrToken(t);
      } catch (_) {}
      if (!mounted) return;
      final qrData = publicEtudiantQrUrl(t);
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (ctx) {
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.85,
              minChildSize: 0.4,
              maxChildSize: 0.95,
              builder: (context, scroll) => SingleChildScrollView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Taux global : ${info.tauxPresencePct.toStringAsFixed(1)} %',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: QrImageView(data: qrData, version: QrVersions.auto, size: 160, backgroundColor: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Scan avec un téléphone : ouvre la fiche publique avec le même historique.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: () => _openPublicFicheFromSheet(ctx, t),
                      icon: const Icon(Icons.article_outlined),
                      label: const Text('Voir la fiche de présence'),
                    ),
                    const SizedBox(height: 20),
                    PresenceTimelineByModule(lignes: lignes),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _scanBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_err != null) {
      return Center(child: Text('$_err', style: TextStyle(color: cs.error)));
    }
    final items = _items ?? [];
    final df = DateFormat.yMMMd('fr_FR').add_Hm();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Text(
            'QR profil étudiants',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        if (!kIsWeb && _cam != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Scanner un QR', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 1.2,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _cam!,
                      onDetect: (cap) {
                        for (final b in cap.barcodes) {
                          final v = b.rawValue;
                          if (v != null && v.isNotEmpty) {
                            _onScan(v);
                            return;
                          }
                        }
                      },
                    ),
                    if (_scanBusy) Container(color: Colors.black26, child: const Center(child: CircularProgressIndicator())),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final e = items[i];
                final exp = DateTime.fromMillisecondsSinceEpoch(e.expiresAt * 1000);
                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: cs.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openEtudiantDetail(e),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${e.prenom} ${e.nom}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                                ),
                              ),
                              Icon(Icons.qr_code_2_rounded, color: cs.primary),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            fixLikelyMojibake(e.nomFiliere ?? '—'),
                            style: TextStyle(color: cs.onSurfaceVariant),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Présences enregistrées : ${e.nbPresencesEnregistrees} · '
                            'Présent ${e.nbPresent} · Absent ${e.nbAbsent} · Retard ${e.nbRetard} · Justifié ${e.nbJustifie}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Taux global : ${e.tauxPresencePct.toStringAsFixed(1)} %',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: cs.primary,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Valide jusqu’au ${df.format(exp)}',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.outline),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Appuyer pour le QR et l’historique par module',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: cs.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
