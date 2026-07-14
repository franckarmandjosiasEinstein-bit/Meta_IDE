//seia_ide/lib/widgets/draggable_part.dart
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:math' as math;
import '../models/diagram_models.dart';
import '../state/schematic_state.dart';
import '../data/hardware_catalog.dart';

class DraggablePart extends StatefulWidget {
  final DiagramPart part;
  final SchematicState schematicState;
  final double unitScale;

  const DraggablePart({
    super.key,
    required this.part,
    required this.schematicState,
    this.unitScale = 6.0,
  });

  @override
  State<DraggablePart> createState() => _DraggablePartState();
}

class _DraggablePartState extends State<DraggablePart> {
  late Offset _dragStart;
  late Offset _initialPosition;

  @override
  Widget build(BuildContext context) {
    final pinData = ComponentPinDatabase.get(widget.part.type);
    if (pinData == null) return const SizedBox.shrink();

    final renderWidth = pinData.size.width * widget.unitScale;
    final renderHeight = pinData.size.height * widget.unitScale;

    return Positioned(
      left: widget.part.left,
      top: widget.part.top,
      child: RepaintBoundary(
        child: GestureDetector(
          onPanStart: (details) {
            _dragStart = details.localPosition;
            _initialPosition = Offset(widget.part.left, widget.part.top);
            widget.schematicState.setDraggedPart(widget.part.id);
          },
          onPanUpdate: (details) {
            final newLeft =
                _initialPosition.dx + details.localPosition.dx - _dragStart.dx;
            final newTop =
                _initialPosition.dy + details.localPosition.dy - _dragStart.dy;

            widget.schematicState.updatePartPosition(
              widget.part.id,
              newLeft,
              newTop,
            );
          },
          onPanEnd: (details) {
            widget.schematicState.setDraggedPart(null);
          },
          onDoubleTap: () {
            widget.schematicState.updatePartRotation(
              widget.part.id,
              (widget.part.rotate + 90) % 360,
            );
          },
          child: Transform.rotate(
            angle: widget.part.rotate * (math.pi / 180),
            child: SizedBox(
              width: renderWidth,
              height: renderHeight,
              child: _buildSvg(widget.part.type),
            ),
          ),
        ),
      ),
    );
  }

  // CORRIGÉ : plus de table SVG locale, source unique via HardwareCatalog.
  Widget _buildSvg(String type) {
    final svgPath = HardwareCatalog().getSvgAssetPath(type);
    return SvgPicture.asset(
      svgPath,
      fit: BoxFit.fill,
      placeholderBuilder: (_) => Container(color: Colors.grey[200]),
    );
  }
}

