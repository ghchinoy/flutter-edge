import 'package:flutter/material.dart';

/// Dialog to add a new vision class or rename an existing one with Light/Dark theme support.
class AddClassDialog extends StatefulWidget {
  final String? initialName;
  final Color? initialColor;
  final bool isEditing;

  const AddClassDialog({
    super.key,
    this.initialName,
    this.initialColor,
    this.isEditing = false,
  });

  @override
  State<AddClassDialog> createState() => _AddClassDialogState();
}

class _AddClassDialogState extends State<AddClassDialog> {
  late final TextEditingController _nameController;
  late Color _selectedColor;

  static const List<Color> _palette = [
    Color(0xFF10B981), // Emerald
    Color(0xFF38BDF8), // Sky Blue
    Color(0xFF6366F1), // Indigo
    Color(0xFFA855F7), // Purple
    Color(0xFFEC4899), // Pink
    Color(0xFFF43F5E), // Rose
    Color(0xFFF59E0B), // Amber
    Color(0xFF14B8A6), // Teal
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _selectedColor = widget.initialColor ?? _palette[0];
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final dialogBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final inputTextColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final inputFill = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final labelColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final cancelColor = isDark ? Colors.white60 : const Color(0xFF64748B);

    return AlertDialog(
      backgroundColor: dialogBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.isEditing ? 'Rename Class' : 'Add New Vision Class',
        style: TextStyle(color: titleColor, fontWeight: FontWeight.bold),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            style: TextStyle(color: inputTextColor),
            decoration: InputDecoration(
              labelText: 'Class Name',
              labelStyle: TextStyle(color: labelColor),
              hintText: 'e.g. Water Bottle, Gesture Up',
              hintStyle: TextStyle(
                color: isDark ? Colors.white.withValues(alpha: 0.3) : const Color(0xFF94A3B8),
              ),
              filled: true,
              fillColor: inputFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _selectedColor, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Accent Color',
            style: TextStyle(color: labelColor, fontSize: 13, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _palette.map((color) {
              final isSelected = color.toARGB32() == _selectedColor.toARGB32();
              return GestureDetector(
                onTap: () => setState(() => _selectedColor = color),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? (isDark ? Colors.white : const Color(0xFF0F172A)) : Colors.transparent,
                      width: 3,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: color.withValues(alpha: 0.6),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: TextStyle(color: cancelColor)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _selectedColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            final name = _nameController.text.trim();
            if (name.isNotEmpty) {
              Navigator.of(context).pop({'name': name, 'color': _selectedColor});
            }
          },
          child: Text(widget.isEditing ? 'Save' : 'Add Class'),
        ),
      ],
    );
  }
}
