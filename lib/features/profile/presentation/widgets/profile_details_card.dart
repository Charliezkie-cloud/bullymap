import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:material_ui/material_ui.dart';

class ProfileDetailsCard extends StatelessWidget {
  const ProfileDetailsCard({super.key, required this.profile});

  final ProfileViewData profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phone = profile.displayPhone;
    final birthDate = profile.displayBirthDate;
    final location = profile.displayLocation;

    if (phone == null && birthDate == null && location == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(
              'Details',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (phone != null)
                  _DetailTile(
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: phone,
                  ),
                if (birthDate != null)
                  _DetailTile(
                    icon: Icons.cake_outlined,
                    label: 'Birth date',
                    value: birthDate,
                  ),
                if (location != null)
                  _DetailTile(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value: location,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
