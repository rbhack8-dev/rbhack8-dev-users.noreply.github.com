import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/lesson_technique_repository.dart';
import '../data/technique_models.dart';

final techniqueDetailProvider = FutureProvider.family<TechniqueDetail?, String>(
  (ref, techniqueId) {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    return ref
        .watch(lessonTechniqueRepositoryProvider)
        .fetchTechniqueDetail(techniqueId);
  },
);

final savedItemKeyProvider =
    FutureProvider.family<
      SavedItemState,
      ({String itemType, String itemId, String? therapyDayId})
    >((ref, args) {
      ref.watch(authControllerProvider.select((s) => s.user?.id));
      return ref
          .watch(lessonTechniqueRepositoryProvider)
          .fetchSavedState(
            itemType: args.itemType,
            itemId: args.itemId,
            therapyDayId: args.therapyDayId,
          );
    });
