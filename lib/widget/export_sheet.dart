import 'package:colorschema/core/models/palette.dart';
import 'package:colorschema/core/utils/color_tools.dart';
import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:colorschema/widget/app_feedback.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Bottom sheet that renders a palette as code and copies it.
Future<void> showExportSheet(BuildContext context, Palette palette) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: SURFACE,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _ExportSheet(palette: palette),
  );
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.palette});

  final Palette palette;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  ExportFormat _format = ExportFormat.css;

  @override
  Widget build(BuildContext context) {
    final code = exportPalette(widget.palette, _format);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Export palette',
            style: GoogleFonts.inter(
              color: PRIMARY,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Copy ready-to-use tokens into your project.',
            style: GoogleFonts.inter(color: MUTED, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in ExportFormat.values)
                ChoiceChip(
                  label: Text(f.label),
                  selected: f == _format,
                  showCheckmark: false,
                  labelStyle: GoogleFonts.inter(
                    color: f == _format ? Colors.white : INK,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  selectedColor: PRIMARY,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: f == _format ? PRIMARY : BORDER),
                  shape: const StadiumBorder(),
                  onSelected: (_) => setState(() => _format = f),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.4,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: PRIMARY,
                borderRadius: BorderRadius.circular(16),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SelectableText(
                    code,
                    style: GoogleFonts.robotoMono(
                      color: const Color(0xFFE2E8F0),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: () => copyToClipboard(
                context,
                code,
                label: '${_format.label} code',
              ),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: Text('Copy ${_format.label}'),
              style: FilledButton.styleFrom(
                backgroundColor: SECONDARY,
                foregroundColor: PRIMARY,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
