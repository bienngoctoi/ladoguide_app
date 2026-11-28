import 'package:flutter/material.dart';

import '../../../../core/base/api_payload.dart';
import '../../../../core/design/app_design.dart';
import '../bloc/profile_query_event.dart';
import '../bloc/profile_query_state.dart';
import '../widgets/account_widgets.dart';

class PublicProfilePage extends StatelessWidget {
  const PublicProfilePage({super.key, required this.username});
  final String username;
  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Hồ sơ công khai',
    child: ProfileQueryView(
      query: ProfileQuery(ProfileQueryKind.publicProfile, value: username),
      builder: (context, state, retry) {
        if (state.status == ProfileQueryStatus.loading ||
            state.status == ProfileQueryStatus.initial) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.status == ProfileQueryStatus.failure) {
          return LadoEmpty(
            title: 'Chưa tải được hồ sơ',
            message: state.message ?? 'Vui lòng thử lại.',
            onRetry: retry,
          );
        }
        final profile = ApiPayload.object(state.data);
        final interests = profile['interests'];
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (accountText(profile, [
              'cover_image_url',
              'cover_image',
            ]).isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LadoImage(
                  url: accountText(profile, ['cover_image_url', 'cover_image']),
                  height: 200,
                ),
              ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 76,
                  height: 76,
                  child: ClipOval(
                    child: LadoImage(
                      url: accountText(profile, ['avatar_url', 'avatar']),
                      height: 76,
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        accountText(profile, ['name'], username),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        '@${accountText(profile, ['username'], username)}',
                        style: const TextStyle(color: LadoColors.muted),
                      ),
                      if (profile['headline'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text('${profile['headline']}'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (profile['bio'] != null)
              Text('${profile['bio']}', style: const TextStyle(height: 1.6)),
            const SizedBox(height: 16),
            if (profile['city'] != null || profile['country'] != null)
              Text(
                [profile['city'], profile['country']]
                    .where((value) => value != null && '$value'.isNotEmpty)
                    .join(' · '),
                style: const TextStyle(color: LadoColors.muted),
              ),
            if (profile['public_contact_email'] != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SelectableText('${profile['public_contact_email']}'),
              ),
            if (interests is List)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: interests
                    .map((interest) => Chip(label: Text('$interest')))
                    .toList(),
              ),
            for (final section in const {
              'reviews': 'Những trải nghiệm đã chia sẻ',
              'favorites': 'Địa điểm yêu thích',
              'locations': 'Địa điểm đã khám phá',
            }.entries)
              if (ApiPayload.items(profile[section.key]).isNotEmpty) ...[
                const SizedBox(height: 28),
                LadoSection(title: section.value),
                ...ApiPayload.items(profile[section.key]).map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: LadoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            accountText(nestedAccountObject(entry, 'place'), [
                              'title',
                              'name',
                            ], 'Trải nghiệm'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (entry['content'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text('${entry['content']}'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
          ],
        );
      },
    ),
  );
}
