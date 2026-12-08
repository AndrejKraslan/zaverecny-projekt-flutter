import 'package:material_ui/material_ui.dart';

class UserLocationMarker extends StatelessWidget {
  const UserLocationMarker({super.key, this.isLive = true});

  final bool isLive;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isLive ? const Color(0xFF1E88E5) : const Color(0xFF9E9E9E),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );
  }
}
