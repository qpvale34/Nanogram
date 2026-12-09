import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import '../viewer/glb_3d_viewer.dart';

class ShowcaseScreen extends StatefulWidget {
  const ShowcaseScreen({
    super.key,
    required this.puzzles,
    required this.solvedIds,
    required this.initialPuzzleId,
  });

  final List<NonogramPuzzle> puzzles;
  final Set<String> solvedIds;
  final String? initialPuzzleId;

  @override
  State<ShowcaseScreen> createState() => _ShowcaseScreenState();
}

class _ShowcaseScreenState extends State<ShowcaseScreen> {
  final GlobalKey<Glb3DViewerState> _viewerKey = GlobalKey<Glb3DViewerState>();
  late int _selectedIndex;
  bool _autoRotate = false;
  bool _showWireframe = false;
  bool _showStudioPng = false;
  double _zoomSlider = 1.0;
  GlbMeshData? _telemetry;

  @override
  void initState() {
    super.initState();
    _selectedIndex = 0;
    if (widget.initialPuzzleId != null) {
      final int idx = widget.puzzles.indexWhere(
        (NonogramPuzzle p) => p.id == widget.initialPuzzleId,
      );
      if (idx >= 0) _selectedIndex = idx;
    }
  }

  @override
  void didUpdateWidget(covariant ShowcaseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPuzzleId != null &&
        widget.initialPuzzleId != oldWidget.initialPuzzleId) {
      final int idx = widget.puzzles.indexWhere(
        (NonogramPuzzle p) => p.id == widget.initialPuzzleId,
      );
      if (idx >= 0) {
        setState(() {
          _selectedIndex = idx;
          _telemetry = null;
        });
      }
    }
  }

  NonogramPuzzle get _puzzle => widget.puzzles[_selectedIndex];

  @override
  Widget build(BuildContext context) {
    final bool isUnlocked = widget.solvedIds.contains(_puzzle.id);

    return SafeArea(
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.puzzles.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (BuildContext context, int i) {
                  final NonogramPuzzle p = widget.puzzles[i];
                  final bool selected = i == _selectedIndex;
                  final bool solved = widget.solvedIds.contains(p.id);
                  return ChoiceChip(
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedIndex = i;
                        _telemetry = null;
                      });
                    },
                    avatar: Icon(
                      solved
                          ? Icons.lock_open_rounded
                          : Icons.lock_outline_rounded,
                      size: 16,
                      color: solved
                          ? const Color(0xFF17BF63)
                          : const Color(0xFF9AA3B8),
                    ),
                    label: Text(p.title),
                    selectedColor: p.accentColor.withValues(alpha: 0.25),
                    backgroundColor: const Color(0xFF171A24),
                    side: BorderSide(
                      color: selected
                          ? p.accentColor
                          : Colors.white.withValues(alpha: 0.1),
                    ),
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : const Color(0xFFB0B7C8),
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  center: Alignment(0, -0.15),
                  radius: 0.95,
                  colors: <Color>[Color(0xFF23283A), Color(0xFF10131C)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _puzzle.accentColor.withValues(alpha: 0.28),
                ),
              ),
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: _showStudioPng
                          ? Image.asset(
                              _puzzle.pngAssetPath,
                              fit: BoxFit.contain,
                            )
                          : Glb3DViewer(
                              key: _viewerKey,
                              assetPath: _puzzle.glbAssetPath,
                              autoRotate: _autoRotate,
                              showWireframe: _showWireframe,
                              onTelemetry: (GlbMeshData mesh) {
                                if (mounted) {
                                  setState(() {
                                    _telemetry = mesh;
                                  });
                                }
                              },
                            ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            isUnlocked
                                ? Icons.verified_rounded
                                : Icons.visibility_rounded,
                            size: 14,
                            color: isUnlocked
                                ? const Color(0xFF17BF63)
                                : _puzzle.accentColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isUnlocked
                                ? _puzzle.gemLabel
                                : '${_puzzle.gemLabel} (Önizleme)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    right: 14,
                    child: SegmentedButton<bool>(
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        backgroundColor:
                            WidgetStateProperty.resolveWith<Color?>(
                              (Set<WidgetState> states) =>
                                  states.contains(WidgetState.selected)
                                  ? _puzzle.accentColor.withValues(alpha: 0.35)
                                  : Colors.black.withValues(alpha: 0.55),
                            ),
                      ),
                      segments: const <ButtonSegment<bool>>[
                        ButtonSegment<bool>(
                          value: false,
                          label: Text('3D GLB', style: TextStyle(fontSize: 11)),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          label: Text('PNG', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                      selected: <bool>{_showStudioPng},
                      onSelectionChanged: (Set<bool> val) {
                        setState(() {
                          _showStudioPng = val.first;
                        });
                      },
                    ),
                  ),
                  if (_telemetry != null && !_showStudioPng)
                    Positioned(
                      bottom: 12,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${_telemetry!.vertexCount} köşe • ${_telemetry!.triangleCount} üçgen • ${_telemetry!.materialCount} materyal',
                          style: const TextStyle(
                            color: Color(0xFFB0B7C8),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: <Widget>[
                if (!_showStudioPng)
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.zoom_in_rounded,
                        size: 18,
                        color: Color(0xFF9AA3B8),
                      ),
                      Expanded(
                        child: Slider(
                          value: _zoomSlider,
                          min: 0.65,
                          max: 2.2,
                          activeColor: _puzzle.accentColor,
                          onChanged: (double v) {
                            setState(() {
                              _zoomSlider = v;
                            });
                            _viewerKey.currentState?.setZoom(v);
                          },
                        ),
                      ),
                      IconButton(
                        tooltip: 'Kamerayı Sıfırla',
                        onPressed: () {
                          setState(() {
                            _zoomSlider = 1.0;
                          });
                          _viewerKey.currentState?.resetCamera();
                        },
                        icon: const Icon(Icons.center_focus_strong_rounded),
                      ),
                    ],
                  ),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilterChip(
                        selected: _autoRotate,
                        onSelected: (bool v) {
                          setState(() {
                            _autoRotate = v;
                          });
                        },
                        avatar: const Icon(
                          Icons.rotate_right_rounded,
                          size: 16,
                        ),
                        label: const Text('Otomatik Döndür'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilterChip(
                        selected: _showWireframe,
                        onSelected: (bool v) {
                          setState(() {
                            _showWireframe = v;
                          });
                        },
                        avatar: const Icon(Icons.grid_4x4_rounded, size: 16),
                        label: const Text('Tel Kafes'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
