import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/app_data_source_provider.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/etudiant_notepad_view.dart';

/// Page publique (sans login) : ouverte dans le navigateur après scan du QR — rendu type bloc-notes.
class PublicEtudiantQrPage extends ConsumerStatefulWidget {
  const PublicEtudiantQrPage({super.key, this.initialToken});

  final String? initialToken;

  @override
  ConsumerState<PublicEtudiantQrPage> createState() => _PublicEtudiantQrPageState();
}

class _PublicEtudiantQrPageState extends ConsumerState<PublicEtudiantQrPage> {
  EtudiantPublicScanDto? _data;
  List<PresenceLigneDto> _lignes = [];
  Object? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = widget.initialToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _err = 'Lien incomplet : paramètre token manquant.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final ds = ref.read(appDataSourceProvider);
      final info = await ds.etudiantInfosParQrToken(token);
      List<PresenceLigneDto> lignes = [];
      try {
        lignes = await ds.etudiantPresencesParQrToken(token);
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _data = info;
        _lignes = lignes;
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

  String? _plainBody() {
    final d = _data;
    if (d == null) return null;
    return buildEtudiantNotepadPlain(
      prenom: d.prenom,
      nom: d.nom,
      filiere: d.nomFiliere,
      nbPresencesEnregistrees: d.nbPresencesEnregistrees,
      nbPresent: d.nbPresent,
      nbAbsent: d.nbAbsent,
      nbRetard: d.nbRetard,
      nbJustifie: d.nbJustifie,
      tauxPresencePct: d.tauxPresencePct,
      lignes: _lignes,
    );
  }

  Future<void> _copy() async {
    final t = _plainBody();
    if (t == null || t.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: t));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Texte copié dans le presse-papiers'), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const accent = Color(0xFF0F766E);
    const bgTop = Color(0xFFE8F4F2);
    const bgBottom = Color(0xFFF7F2E8);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bgTop, bgBottom],
            stops: [0.0, 0.45],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    if (Navigator.of(context).canPop())
                      IconButton(
                        tooltip: 'Fermer',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: const Color(0xFF374151),
                      )
                    else
                      const SizedBox(width: 48),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Fiche de présence',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF111827),
                                ),
                          ),
                          Text(
                            'Lecture seule · même contenu qu’après scan du QR',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.outline),
                          ),
                        ],
                      ),
                    ),
                    if (_data != null && !_loading && _err == null)
                      IconButton.filledTonal(
                        tooltip: 'Copier tout le texte',
                        onPressed: _copy,
                        icon: const Icon(Icons.copy_rounded),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: accent))
                    : _err != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.error_outline_rounded, size: 48, color: cs.error),
                                  const SizedBox(height: 16),
                                  SelectableText(
                                    '$_err',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: cs.onSurface),
                                  ),
                                  const SizedBox(height: 24),
                                  FilledButton.icon(
                                    onPressed: _load,
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Réessayer'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : _data == null
                            ? const SizedBox.shrink()
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final pad = constraints.maxWidth > 720 ? 32.0 : 16.0;
                                  return SingleChildScrollView(
                                    padding: EdgeInsets.fromLTRB(pad, 8, pad, 32),
                                    child: Center(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 640),
                                        child: EtudiantNotepadView(
                                          text: _plainBody() ?? '',
                                          borderRadius: 14,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
