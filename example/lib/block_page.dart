import 'package:arabic_text_justification/arabic_text_justification.dart';
import 'package:flutter/material.dart';

import 'constants/constants.dart';
import 'constants/tajweed.dart';
import 'main.dart';
import 'mixins/debounced_slider_mixin.dart';
import 'mixins/playback_mixin.dart';
import 'widgets/labeled_switch_row.dart';
import 'widgets/playback_controls.dart';
import 'widgets/scrollable_page.dart';
import 'widgets/slider_header.dart';
import 'widgets/tajweed_legend.dart';

class BlockPage extends StatefulWidget {
  const BlockPage({super.key});

  @override
  State<BlockPage> createState() => _BlockPageState();
}

class _BlockPageState extends State<BlockPage>
    with TickerProviderStateMixin<BlockPage>, PlaybackMixin<BlockPage> {
  late final TabController _tabs = TabController(length: 5, vsync: this);

  // Block data — falls back to page 3 when page 5 is empty.
  @override
  List<PageLine> get dataLines =>
      page5Lines.isNotEmpty ? page5Lines : page3Lines;

  // Reveal tab state
  bool _showAll = false;

  // Tajweed tab state
  bool _tajweedOn = true;
  late final List<List<WordColorSpan>> _spansByLine =
      buildTajweedSpans(dataLines);

  // Size tab state
  bool _autoFit = false;
  bool _staticMarker = false;
  late final _fontSize = DebouncedValue<double>(20, onChange: _markDirty);
  late final _lineSpacing = DebouncedValue<double>(4, onChange: _markDirty);

  // Line-height tab state
  double _lhFontSize = 22;
  bool _preserveLineHeight = true;

  // Bundled font shared across tabs.
  JustificationFont _font = JustificationFont.defaultFont;

  Widget _fontSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SegmentedButton<JustificationFont>(
        segments: const [
          ButtonSegment(
            value: JustificationFont.madinah,
            label: Text('Madinah'),
          ),
          ButtonSegment(
            value: JustificationFont.digitalKhatt,
            label: Text('DigitalKhatt'),
          ),
        ],
        selected: {_font},
        onSelectionChanged: (s) => setState(() => _font = s.first),
      ),
    );
  }

  void _markDirty() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tabs.dispose();
    _fontSize.dispose();
    _lineSpacing.dispose();
    super.dispose();
  }

  AlignmentGeometry? _alignFor(PageLine line) =>
      line.justify ? null : Alignment.center;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabs,
          labelColor: appGreen,
          indicatorColor: appGreen,
          tabs: const [
            Tab(text: 'Size'),
            Tab(text: 'Line height'),
            Tab(text: 'Progress'),
            Tab(text: 'Reveal'),
            Tab(text: 'Tajweed'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _buildSizeTab(),
              _buildLineHeightTab(),
              _buildProgressTab(),
              _buildRevealTab(),
              _buildTajweedTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressTab() {
    return ScrollablePage(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      header: PlaybackControls(
        position: position,
        total: total,
        isPlaying: isPlaying,
        onTogglePlay: togglePlay,
        onReset: reset,
        onSeek: seek,
      ),
      child: ValueListenableBuilder<Duration>(
        valueListenable: position,
        builder: (_, pos, __) {
          final states = statesAt(pos);
          return JustifiedArabicBlock(
            fontSize: 20,
            lineSpacing: 4,
            lines: [
              for (var i = 0; i < dataLines.length; i++)
                JustifiedArabicLineSpec(
                  words: dataLines[i].words,
                  justify: dataLines[i].justify,
                  alignment: _alignFor(dataLines[i]),
                  wordProgress: wholeGreyProgress(states[i]),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRevealTab() {
    return ScrollablePage(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      header: PlaybackControls(
        position: position,
        total: total,
        isPlaying: isPlaying,
        onTogglePlay: togglePlay,
        onReset: reset,
        onSeek: seek,
      ),
      extras: [
        LabeledSwitchRow(
          label: 'Show all words',
          value: _showAll,
          onChanged: (v) => setState(() => _showAll = v),
          leading: Icon(
            _showAll ? Icons.visibility : Icons.visibility_off,
            size: 20,
            color: appGreen,
          ),
        ),
      ],
      child: ValueListenableBuilder<Duration>(
        valueListenable: position,
        builder: (_, pos, __) {
          final states = statesAt(pos);
          return JustifiedArabicBlock(
            fontSize: 20,
            lineSpacing: 4,
            lines: [
              for (var i = 0; i < dataLines.length; i++)
                JustifiedArabicLineSpec(
                  words: dataLines[i].words,
                  justify: dataLines[i].justify,
                  alignment: _alignFor(dataLines[i]),
                  wordProgress: revealProgress(states[i], showAll: _showAll),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTajweedTab() {
    return ScrollablePage(
      padding: scrollablePagePadding,
      header: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: LabeledSwitchRow(
          label: 'Tajweed',
          value: _tajweedOn,
          onChanged: (v) => setState(() => _tajweedOn = v),
        ),
      ),
      extras: [
        if (_tajweedOn) const TajweedLegend(),
      ],
      child: JustifiedArabicBlock(
        fontSize: 20,
        lineSpacing: 4,
        lines: [
          for (var i = 0; i < dataLines.length; i++)
            JustifiedArabicLineSpec(
              words: dataLines[i].words,
              justify: dataLines[i].justify,
              alignment: _alignFor(dataLines[i]),
              colorSpans: _tajweedOn ? _spansByLine[i] : null,
            ),
        ],
      ),
    );
  }

  Widget _buildSizeTab() {
    return ScrollablePage(
      padding: scrollablePagePadding,
      header: SliderHeader(
        label: 'Font size',
        value: _fontSize.current,
        min: 8,
        max: 64,
        onChanged: _autoFit ? (_) {} : _fontSize.set,
      ),
      extras: [
        SliderHeader(
          label: 'Line spacing',
          unit: 'px',
          value: _lineSpacing.current,
          min: 0,
          max: 32,
          onChanged: _lineSpacing.set,
        ),
        LabeledSwitchRow(
          label: 'Auto-fit width',
          value: _autoFit,
          onChanged: (v) => setState(() => _autoFit = v),
        ),
        LabeledSwitchRow(
          label: 'Static marker (۝ stays fixed on resize)',
          value: _staticMarker,
          onChanged: (v) => setState(() => _staticMarker = v),
        ),
        _fontSelector(),
      ],
      child: JustifiedArabicBlock(
        font: _font,
        fontSize: _autoFit ? null : _fontSize.rendered,
        lineSpacing: _lineSpacing.rendered,
        marker: ayahMarker,
        staticMarker: _staticMarker,
        lines: [
          for (var i = 0; i < dataLines.length; i++)
            JustifiedArabicLineSpec(
              words: dataLines[i].words,
              justify: dataLines[i].justify,
              alignment: _alignFor(dataLines[i]),
            ),
        ],
      ),
    );
  }

  // Demonstrates JustifiedArabicBlock.preserveLineHeight. The block sits in a
  // fixed-height "page" so it has a bounded grid to lock to. With the toggle
  // on, dragging the font size keeps every line pinned to its grid slot (the
  // glyphs just shrink/grow in place); with it off, the block grows with the
  // font and spills past the page, so it's wrapped in a scroll view.
  Widget _buildLineHeightTab() {
    final block = JustifiedArabicBlock(
      font: _font,
      lineSpacing: 2,
      fontSize: _lhFontSize,
      preserveLineHeight: _preserveLineHeight,
      lines: [
        for (var i = 0; i < dataLines.length; i++)
          JustifiedArabicLineSpec(
            words: dataLines[i].words,
            justify: dataLines[i].justify,
            alignment: _alignFor(dataLines[i]),
          ),
      ],
    );

    return Column(
      children: [
        SliderHeader(
          label: 'Font size',
          value: _lhFontSize,
          min: 8,
          max: 40,
          onChanged: (v) => setState(() => _lhFontSize = v),
        ),
        LabeledSwitchRow(
          label: 'Preserve line height',
          value: _preserveLineHeight,
          onChanged: (v) => setState(() => _preserveLineHeight = v),
        ),
        _fontSelector(),
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFDF5E6),
              border: Border.all(color: appGreen.withValues(alpha: 0.4)),
              borderRadius: BorderRadius.circular(6),
            ),
            // preserveLineHeight only applies under a bounded height. When it's
            // on, give the block the full page (bounded) so it locks to the
            // grid; when off, let it grow and scroll.
            child: _preserveLineHeight
                ? block
                : SingleChildScrollView(child: block),
          ),
        ),
      ],
    );
  }
}
