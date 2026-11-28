import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wger/core/network/network_provider.dart';
import 'package:wger/features/exercises/models/exercise.dart';
import 'package:wger/features/exercises/providers/exercise_filters_notifier.dart';
import 'package:wger/features/exercises/providers/exercises_notifier.dart';
import 'package:wger/features/exercises/screens/add_exercise_screen.dart';
import 'package:wger/features/exercises/screens/exercise_screen.dart';
import 'package:wger/features/exercises/widgets/filter_modal.dart';
import 'package:wger/features/rpgenda/theme.dart';
import 'package:wger/features/rpgenda/widgets/pixel_button.dart';
import 'package:wger/l10n/generated/app_localizations.dart';

/// Selection returns data to the calling route, preserving creation/edit context.
/// Browsing opens the existing Wger detail page without selecting anything.
class ExerciseCatalogueScreen extends ConsumerStatefulWidget {
  const ExerciseCatalogueScreen({
    this.selecting = false,
    this.initialSelection = const [],
    super.key,
  });

  final bool selecting;
  final List<Exercise> initialSelection;

  @override
  ConsumerState<ExerciseCatalogueScreen> createState() => _ExerciseCatalogueScreenState();
}

class _ExerciseCatalogueScreenState extends ConsumerState<ExerciseCatalogueScreen> {
  late final TextEditingController _search;
  late final Map<int, Exercise> _selected;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: ref.read(exerciseListFiltersProvider).filters.searchTerm,
    );
    _selected = {for (final exercise in widget.initialSelection) exercise.id: exercise};
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(String query) {
    final filters = ref.read(exerciseListFiltersProvider).filters;
    ref
        .read(exerciseListFiltersProvider.notifier)
        .setFilters(
          filters.copyWith(searchTerm: query),
          Localizations.localeOf(context).languageCode,
        );
  }

  void _open(Exercise exercise) {
    if (widget.selecting) {
      setState(() {
        if (_selected.containsKey(exercise.id)) {
          _selected.remove(exercise.id);
        } else {
          _selected[exercise.id] = exercise;
        }
      });
    } else {
      Navigator.of(context).pushNamed(ExerciseDetailScreen.routeName, arguments: exercise);
    }
  }

  Widget _selectionActions(BuildContext context, bool enabled, List<Exercise> selection) {
    final i18n = AppLocalizations.of(context);
    final confirm = PixelButton(
      onPressed: enabled ? () => Navigator.of(context).pop<List<Exercise>>(selection) : null,
      child: Text(i18n.rpgendaAddSelected, textAlign: TextAlign.center),
    );
    final cancel = SizedBox(
      width: 56,
      child: PixelButton(
        tone: PixelButtonTone.danger,
        semanticLabel: i18n.rpgendaCancel,
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('×'),
      ),
    );
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(18) > 24) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      confirm,
                      const SizedBox(height: 12),
                      Align(alignment: Alignment.centerRight, child: cancel),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: confirm),
                    const SizedBox(width: 24),
                    cancel,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final i18n = AppLocalizations.of(context);
    final state = ref.watch(exerciseListFiltersProvider);
    final exercises = ref.watch(exercisesProvider);
    final equipment = ref.watch(exerciseEquipmentProvider);
    final categories = ref.watch(exerciseCategoriesProvider);
    final hasError = exercises.hasError || equipment.hasError || categories.hasError;
    final isOnline = ref.watch(networkStatusProvider);

    // Resolve selected IDs against the current catalogue. Search/filter changes
    // retain selection; a remotely deleted exercise cannot be returned to a quest.
    final available = {for (final exercise in state.exercises) exercise.id: exercise};
    final selection = [
      for (final id in _selected.keys)
        if (available[id] case final Exercise exercise) exercise,
    ];

    return Theme(
      data: rpgendaTheme(Theme.of(context)),
      child: Builder(
        builder: (context) => Scaffold(
          bottomNavigationBar: widget.selecting
              ? _selectionActions(
                  context,
                  !state.isLoading && !hasError && selection.isNotEmpty,
                  selection,
                )
              : null,
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: CustomScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PixelButton(
                              tone: PixelButtonTone.action,
                              semanticLabel: i18n.back,
                              onPressed: () => Navigator.of(context).maybePop(),
                              child: SvgPicture.asset('assets/rpgenda/back.svg'),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              i18n.rpgendaAllExercises,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 24),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                Text(
                                  widget.selecting
                                      ? i18n.rpgendaSelectedExercises(selection.length)
                                      : i18n.exercises,
                                  style: const TextStyle(fontFamily: 'PixelifySans', fontSize: 11),
                                ),
                                PixelButton(
                                  tone: PixelButtonTone.action,
                                  semanticLabel: i18n.addExercise,
                                  onPressed: isOnline
                                      ? () => Navigator.of(
                                          context,
                                        ).pushNamed(AddExerciseScreen.routeName)
                                      : null,
                                  child: Text('+ ${i18n.add}'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Positioned.fill(
                                  child: SvgPicture.asset(
                                    'assets/rpgenda/input-border.svg',
                                    fit: BoxFit.fill,
                                  ),
                                ),
                                TextField(
                                  key: const Key('rpgenda-exercise-search'),
                                  controller: _search,
                                  onChanged: _setQuery,
                                  style: const TextStyle(fontFamily: 'PixelifySans'),
                                  decoration: InputDecoration(
                                    hintText: i18n.exerciseName,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    suffixIcon: IconButton(
                                      tooltip: i18n.filter,
                                      color: rpgendaText,
                                      onPressed: () => showModalBottomSheet<void>(
                                        context: context,
                                        isScrollControlled: true,
                                        useSafeArea: true,
                                        builder: (_) => const ExerciseFilterModalBody(),
                                      ),
                                      icon: const Icon(Icons.filter_alt_outlined),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                    if (state.isLoading)
                      const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()))
                    else if (hasError)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Text(i18n.rpgendaCatalogueError),
                              TextButton(
                                onPressed: () {
                                  ref.invalidate(exercisesProvider);
                                  ref.invalidate(exerciseEquipmentProvider);
                                  ref.invalidate(exerciseCategoriesProvider);
                                },
                                child: Text(i18n.rpgendaRetry),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (state.filteredExercises.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(i18n.rpgendaNoExercises),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        sliver: SliverList.builder(
                          itemCount: state.filteredExercises.length,
                          itemBuilder: (context, index) {
                            final exercise = state.filteredExercises[index];
                            final selected = _selected.containsKey(exercise.id);
                            final name = exercise
                                .getTranslation(Localizations.localeOf(context).languageCode)
                                .name;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Semantics(
                                selected: widget.selecting ? selected : null,
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(color: Color(0xFF060606)),
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: Material(
                                      color: rpgendaSurface,
                                      shape: Border.all(
                                        color: selected && widget.selecting
                                            ? rpgendaOrange
                                            : rpgendaSurfaceBorder,
                                        width: 2,
                                      ),
                                      child: InkWell(
                                        onTap: () => _open(exercise),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 24,
                                            vertical: 12,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(child: Text(name)),
                                              if (widget.selecting && selected)
                                                const Icon(Icons.check, size: 20),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
