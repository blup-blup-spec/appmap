import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class FlowchartScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const FlowchartScreen({super.key, required this.data});

  @override
  State<FlowchartScreen> createState() => _FlowchartScreenState();
}

class _FlowchartScreenState extends State<FlowchartScreen> {
  final GlobalKey _repaintKey = GlobalKey();

  List<_FlowNode> _nodes = [];
  List<_FlowEdge> _edges = [];
  Size _canvasSize = const Size(500, 800);

  @override
  void initState() {
    super.initState();
    _parseAndLayout();
  }

  void _parseAndLayout() {
    final rawNodes = widget.data['nodes'] as List<dynamic>? ?? [];
    final rawEdges = widget.data['edges'] as List<dynamic>? ?? [];

    final Map<String, _FlowNode> nodeMap = {};
    for (var n in rawNodes) {
      nodeMap[n['id'].toString()] = _FlowNode(
        id: n['id'].toString(),
        type: n['type']?.toString() ?? 'process',
        text: n['text']?.toString() ?? '',
      );
    }

    final edges = <_FlowEdge>[];
    for (var e in rawEdges) {
      edges.add(_FlowEdge(
        fromId: e['from']?.toString() ?? '',
        toId: e['to']?.toString() ?? '',
        label: e['label']?.toString() ?? '',
      ));
    }

    // Build adjacency
    final Map<String, List<String>> children = {};
    final Set<String> hasParent = {};
    for (var e in edges) {
      children.putIfAbsent(e.fromId, () => []);
      children[e.fromId]!.add(e.toId);
      hasParent.add(e.toId);
    }

    // Find root
    String rootId = nodeMap.keys.first;
    for (var id in nodeMap.keys) {
      if (!hasParent.contains(id)) { rootId = id; break; }
    }

    // BFS to assign levels
    final Map<String, int> levels = {};
    final Map<int, List<String>> levelNodes = {};
    final queue = <String>[rootId];
    levels[rootId] = 0;

    while (queue.isNotEmpty) {
      final id = queue.removeAt(0);
      final level = levels[id]!;
      levelNodes.putIfAbsent(level, () => []);
      if (!levelNodes[level]!.contains(id)) levelNodes[level]!.add(id);

      for (var childId in (children[id] ?? [])) {
        if (!levels.containsKey(childId)) {
          levels[childId] = level + 1;
          queue.add(childId);
        }
      }
    }

    // Add orphan nodes
    for (var id in nodeMap.keys) {
      if (!levels.containsKey(id)) {
        final maxLevel = levelNodes.keys.fold(0, (a, b) => a > b ? a : b) + 1;
        levels[id] = maxLevel;
        levelNodes.putIfAbsent(maxLevel, () => []);
        levelNodes[maxLevel]!.add(id);
      }
    }

    // Layout
    const double nodeW = 140;
    const double nodeH = 50;
    const double hGap = 35;
    const double vGap = 70;
    const double padX = 50;
    const double padY = 80; // Space for title

    // Find widest level
    int widestCount = 0;
    for (var ids in levelNodes.values) {
      if (ids.length > widestCount) widestCount = ids.length;
    }
    final totalWidth = padX * 2 + widestCount * nodeW + (widestCount - 1) * hGap;

    // Position nodes centered per level
    for (var level in levelNodes.keys) {
      final ids = levelNodes[level]!;
      final levelWidth = ids.length * nodeW + (ids.length - 1) * hGap;
      final offsetX = (totalWidth - levelWidth) / 2;

      for (var i = 0; i < ids.length; i++) {
        final node = nodeMap[ids[i]];
        if (node == null) continue;
        node.w = nodeW;
        node.h = nodeH;
        node.x = offsetX + i * (nodeW + hGap);
        node.y = padY + level * (nodeH + vGap);
      }
    }

    // Calculate canvas size — generous bottom padding so last node isn't cut off
    double maxX = totalWidth;
    double maxY = 0;
    for (var n in nodeMap.values) {
      if (n.y + n.h + 150 > maxY) maxY = n.y + n.h + 150;
    }

    setState(() {
      _nodes = nodeMap.values.toList();
      _edges = edges;
      _canvasSize = Size(maxX.clamp(400, 2000), maxY.clamp(400, 3000));
    });
  }

  Future<void> _exportImage() async {
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final Uint8List pngBytes = byteData.buffer.asUint8List();

      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/medico_flowchart_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(pngBytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: 'Medical Flowchart by Medico AI'));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.data['title']?.toString() ?? 'Medical Flowchart';
    final disclaimer = widget.data['disclaimer']?.toString() ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFE8F0FE),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white), overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(icon: const Icon(Icons.share, color: Colors.white), onPressed: _exportImage),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RepaintBoundary(
              key: _repaintKey,
              child: InteractiveViewer(
                boundaryMargin: const EdgeInsets.all(100),
                minScale: 0.4,
                maxScale: 4.0,
                child: Container(
                  width: _canvasSize.width,
                  height: _canvasSize.height,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF43A047), Color(0xFF2196F3), Color(0xFFE3F2FD)],
                      stops: [0.0, 0.08, 0.2],
                    ),
                  ),
                  child: CustomPaint(
                    size: _canvasSize,
                    painter: _FlowchartPainter(
                      nodes: _nodes,
                      edges: _edges,
                      title: title,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (disclaimer.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.white,
              child: Text(disclaimer, style: TextStyle(fontSize: 11, color: Colors.grey.shade600), textAlign: TextAlign.center),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1565C0),
        onPressed: _exportImage,
        child: const Icon(Icons.download_rounded, color: Colors.white),
      ),
    );
  }
}

// ---- Models ----

class _FlowNode {
  final String id, type, text;
  double x, y, w, h;
  _FlowNode({required this.id, required this.type, required this.text, this.x = 0, this.y = 0, this.w = 140, this.h = 50});

  Offset get center => Offset(x + w / 2, y + h / 2);
  Offset get top => Offset(x + w / 2, y);
  Offset get bottom => Offset(x + w / 2, y + h);
  Offset get left => Offset(x, y + h / 2);
  Offset get right => Offset(x + w, y + h / 2);
}

class _FlowEdge {
  final String fromId, toId, label;
  _FlowEdge({required this.fromId, required this.toId, this.label = ''});
}

// ---- Painter ----

class _FlowchartPainter extends CustomPainter {
  final List<_FlowNode> nodes;
  final List<_FlowEdge> edges;
  final String title;

  _FlowchartPainter({required this.nodes, required this.edges, required this.title});

  // Color palette matching reference
  static const Color _titleColor = Color(0xFFFF6F00);     // Orange title
  static const Color _startColor = Color(0xFF2E7D32);     // Dark green
  static const Color _processColor = Color(0xFF1565C0);   // Blue
  static const Color _decisionColor = Color(0xFFE65100);   // Deep orange
  static const Color _endColor = Color(0xFFC62828);        // Red
  static const Color _borderColor = Color(0xFF424242);     // Dark gray border
  static const Color _arrowColor = Color(0xFF616161);      // Gray arrows
  static const Color _nodeFill = Color(0xFFFFFFFF);        // White fill

  @override
  void paint(Canvas canvas, Size size) {
    // Title
    _drawTitle(canvas, size);

    // Edges (behind nodes)
    for (var edge in edges) {
      final from = nodes.where((n) => n.id == edge.fromId).firstOrNull;
      final to = nodes.where((n) => n.id == edge.toId).firstOrNull;
      if (from != null && to != null) _drawEdge(canvas, from, to, edge.label);
    }

    // Nodes
    for (var node in nodes) {
      _drawNode(canvas, node);
    }
  }

  void _drawTitle(Canvas canvas, Size size) {
    final tp = TextPainter(
      text: TextSpan(
        text: title.toUpperCase(),
        style: const TextStyle(
          color: _titleColor,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: size.width - 40);
    tp.paint(canvas, Offset((size.width - tp.width) / 2, 25));
  }

  void _drawNode(Canvas canvas, _FlowNode node) {
    switch (node.type) {
      case 'start':
        _drawBoxNode(canvas, node, _startColor);
      case 'end':
        _drawBoxNode(canvas, node, _endColor);
      case 'decision':
        _drawDiamondNode(canvas, node);
      default:
        _drawBoxNode(canvas, node, _processColor);
    }
  }

  void _drawBoxNode(Canvas canvas, _FlowNode node, Color textColor) {
    final rect = Rect.fromLTWH(node.x, node.y, node.w, node.h);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));

    // White fill
    canvas.drawRRect(rrect, Paint()..color = _nodeFill);
    // Border
    canvas.drawRRect(rrect, Paint()..color = _borderColor..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // Text
    final tp = TextPainter(
      text: TextSpan(
        text: node.text,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 1.3,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 3,
      ellipsis: '...',
    )..layout(maxWidth: node.w - 16);
    tp.paint(canvas, Offset(node.center.dx - tp.width / 2, node.center.dy - tp.height / 2));
  }

  void _drawDiamondNode(Canvas canvas, _FlowNode node) {
    final cx = node.center.dx;
    final cy = node.center.dy;
    final dx = node.w / 2;
    final dy = node.h / 2;

    final path = Path()
      ..moveTo(cx, cy - dy)
      ..lineTo(cx + dx, cy)
      ..lineTo(cx, cy + dy)
      ..lineTo(cx - dx, cy)
      ..close();

    // White fill
    canvas.drawPath(path, Paint()..color = _nodeFill);
    // Border
    canvas.drawPath(path, Paint()..color = _borderColor..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // Text inside diamond
    final tp = TextPainter(
      text: TextSpan(
        text: node.text,
        style: const TextStyle(color: _decisionColor, fontSize: 11, fontWeight: FontWeight.w600, height: 1.2),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 2,
      ellipsis: '...',
    )..layout(maxWidth: node.w * 0.55);
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
  }

  void _drawEdge(Canvas canvas, _FlowNode from, _FlowNode to, String label) {
    Offset fromPt;
    Offset toPt;

    // Smart connection points
    final dx = (to.center.dx - from.center.dx).abs();
    final dy = (to.center.dy - from.center.dy).abs();

    if (dy > dx) {
      // Vertical connection
      fromPt = from.center.dy < to.center.dy ? from.bottom : from.top;
      toPt = from.center.dy < to.center.dy ? to.top : to.bottom;
    } else {
      // Horizontal connection
      fromPt = from.center.dx < to.center.dx ? from.right : from.left;
      toPt = from.center.dx < to.center.dx ? to.left : to.right;
    }

    final linePaint = Paint()
      ..color = _arrowColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // Draw line
    if (dx < 10) {
      // Straight vertical
      canvas.drawLine(fromPt, toPt, linePaint);
    } else if (dy < 10) {
      // Straight horizontal
      canvas.drawLine(fromPt, toPt, linePaint);
    } else {
      // L-shaped or curved
      final midY = (fromPt.dy + toPt.dy) / 2;
      final path = Path()
        ..moveTo(fromPt.dx, fromPt.dy)
        ..lineTo(fromPt.dx, midY)
        ..lineTo(toPt.dx, midY)
        ..lineTo(toPt.dx, toPt.dy);
      canvas.drawPath(path, linePaint);
    }

    // Arrowhead
    final arrowPaint = Paint()..color = _arrowColor..style = PaintingStyle.fill;
    if (dy > dx) {
      // Vertical arrow
      final dir = toPt.dy > fromPt.dy ? 1.0 : -1.0;
      canvas.drawPath(Path()
        ..moveTo(toPt.dx, toPt.dy)
        ..lineTo(toPt.dx - 5, toPt.dy - 8 * dir)
        ..lineTo(toPt.dx + 5, toPt.dy - 8 * dir)
        ..close(), arrowPaint);
    } else {
      // Horizontal arrow
      final dir = toPt.dx > fromPt.dx ? 1.0 : -1.0;
      canvas.drawPath(Path()
        ..moveTo(toPt.dx, toPt.dy)
        ..lineTo(toPt.dx - 8 * dir, toPt.dy - 5)
        ..lineTo(toPt.dx - 8 * dir, toPt.dy + 5)
        ..close(), arrowPaint);
    }

    // Label
    if (label.isNotEmpty) {
      final midX = (fromPt.dx + toPt.dx) / 2;
      final midY = (fromPt.dy + toPt.dy) / 2;

      // White pill behind label
      final tp = TextPainter(
        text: TextSpan(text: label, style: const TextStyle(fontSize: 10, color: _decisionColor, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      final bgRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(midX, midY), width: tp.width + 10, height: tp.height + 4),
        const Radius.circular(6),
      );
      canvas.drawRRect(bgRect, Paint()..color = Colors.white);
      canvas.drawRRect(bgRect, Paint()..color = _decisionColor.withValues(alpha: 0.3)..style = PaintingStyle.stroke..strokeWidth = 1);
      tp.paint(canvas, Offset(midX - tp.width / 2, midY - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
