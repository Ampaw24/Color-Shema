import 'package:colorschema/Presentation/results_screen.dart';
import 'package:colorschema/core/models/palette.dart';
import 'package:colorschema/core/storage/palette_store.dart';
import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:colorschema/module/slectordata.dart';
import 'package:colorschema/widget/app_feedback.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palettes saved on this device. Opens offline: no network needed.
class SavedPalettesPage extends StatefulWidget {
  const SavedPalettesPage({super.key});

  @override
  State<SavedPalettesPage> createState() => _SavedPalettesPageState();
}

class _SavedPalettesPageState extends State<SavedPalettesPage> {
  List<Palette>? _palettes;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final palettes = await PaletteStore.load();
    if (mounted) setState(() => _palettes = palettes);
  }

  Future<void> _delete(Palette palette, int index) async {
    setState(() => _palettes!.removeAt(index));
    await PaletteStore.remove(palette);
    if (!mounted) return;
    showAppMessage(
      context,
      'Palette deleted',
      action: SnackBarAction(
        label: 'Undo',
        textColor: SECONDARY,
        onPressed: () async {
          await PaletteStore.restore(palette, index);
          _reload();
        },
      ),
    );
  }

  Future<void> _open(Palette palette) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => ResultPage(palette: palette)));
    _reload(); // The user may have unsaved it from the results screen.
  }

  @override
  Widget build(BuildContext context) {
    final palettes = _palettes;
    return Scaffold(
      backgroundColor: SURFACE,
      appBar: AppBar(
        backgroundColor: SURFACE,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: PRIMARY),
        ),
        titleSpacing: 0,
        title: Text(
          'Saved palettes',
          style: GoogleFonts.inter(
            color: PRIMARY,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: palettes == null
          ? const Center(child: CircularProgressIndicator(color: PRIMARY))
          : palettes.isEmpty
          ? const _EmptyState()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: palettes.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Text(
                        'Stored on this device. Swipe left to delete.',
                        style: GoogleFonts.inter(color: MUTED, fontSize: 12),
                      );
                    }
                    final p = palettes[i - 1];
                    return Dismissible(
                      key: ValueKey(p.signature),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => _delete(p, i - 1),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFB91C1C),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                        ),
                      ),
                      child: _PaletteTile(palette: p, onTap: () => _open(p)),
                    );
                  },
                ),
              ),
            ),
    );
  }
}

class _PaletteTile extends StatelessWidget {
  const _PaletteTile({required this.palette, required this.onTap});

  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mode = schemeModes
        .firstWhere(
          (m) => m.apiValue == palette.mode,
          orElse: () => schemeModes.first,
        )
        .label;
    final local = palette.createdAt.toLocal();
    final date =
        '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';

    return Semantics(
      button: true,
      label: '$mode palette from ${palette.seedHex}, saved $date',
      excludeSemantics: true,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: BORDER),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 64,
                    child: Row(
                      children: [
                        for (final c in palette.colors)
                          Expanded(child: ColoredBox(color: c.color)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        palette.title != null
                            ? '\u201c${palette.title}\u201d · $mode'
                            : '$mode · #${palette.seedHex}',
                        style: GoogleFonts.inter(
                          color: PRIMARY,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      date,
                      style: GoogleFonts.inter(color: MUTED, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bookmarks_outlined, size: 48, color: MUTED),
            const SizedBox(height: 12),
            Text(
              'No saved palettes yet',
              style: GoogleFonts.inter(
                color: PRIMARY,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Generate a palette and tap Save to keep it here, even offline.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: MUTED, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
