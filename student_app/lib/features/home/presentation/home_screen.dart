/// Landing tab (S01-v3, "Manuscript"): the paper top bar carries the balance
/// chip, then a Naskh greeting, one maroon resume card, four quiet actions, the
/// subject books and the editorial paper list. Pull to refresh reloads
/// everything.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/failure.dart';
import '../../../shared/labels.dart';
import '../../../shared/manuscript/library_top_bar.dart';
import '../../../shared/widgets/motion.dart';
import '../../activities/domain/activity_models.dart';
import '../../exams/domain/exam_models.dart';
import '../../exams/domain/exam_repository.dart';
import '../data/home_progress.dart';
import 'balance_chip.dart';
import 'home_actions.dart';
import 'home_greeting.dart';
import 'paper_list.dart';
import 'resume_card.dart';
import 'subject_shelf.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<SubjectShelfState> _shelfKey = GlobalKey<SubjectShelfState>();
  late Future<ExamPage> _papers = _loadPapers();
  late Future<HomeProgress> _progress = _loadProgress();

  @override
  void initState() {
    super.initState();
    unawaited(_warnIfNewPhone());
  }

  /// One account works on one approved phone. When this sign-in comes from a
  /// different phone, say so once and leave the move to support.
  Future<void> _warnIfNewPhone() async {
    try {
      final String? userId = context.services.scope.userId;
      if (userId == null || userId.isEmpty) return;
      final ActivityDeviceRegistration registration =
          await context.services.activitiesRepository.ensureDevice();
      if (!mounted || registration.active) return;
      await showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(context.l10n.newPhoneTitle),
          content: Text(context.l10n.newPhoneBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(context.l10n.ok),
            ),
          ],
        ),
      );
    } on Object {
      // A phone check never blocks the landing tab.
    }
  }

  Future<ExamPage> _loadPapers() => context.services.examRepository.list(
    const ExamFilter(),
    limit: 4,
  );

  Future<HomeProgress> _loadProgress() {
    final services = context.services;
    if (services.scope.userId == null) {
      return Future<HomeProgress>.value(HomeProgress.empty);
    }
    return HomeProgressLoader(
      database: services.database,
      scope: services.scope,
      practice: services.practiceRepository,
      exams: services.examRepository,
    ).load();
  }

  Future<void> _refresh() async {
    setState(() {
      _papers = _loadPapers();
      _progress = _loadProgress();
    });
    await Future.wait<void>(<Future<void>>[
      _settle(_papers),
      _settle(_progress),
      _settle(context.walletController.refresh()),
      _settle(_shelfKey.currentState?.refresh() ?? Future<void>.value()),
    ]);
  }

  Future<void> _settle(Future<Object?> future) async {
    try {
      await future;
    } on Object {
      // Each section shows its own failure; the refresh itself still finishes.
    }
  }

  @override
  Widget build(BuildContext context) {
    final String name = context.auth.user?.name ?? '';
    final String? classText = classLabel(
      context,
      context.auth.profile?.classLevel,
    );
    final String? streamText = streamLabel(
      context,
      context.auth.profile?.stream,
    );
    final String? classLine = classText == null
        ? null
        : streamText == null
        ? classText
        : '$classText · $streamText';
    final DateTime now = DateTime.now();
    final int dayOfYear = now.difference(DateTime(now.year)).inDays;
    final List<String> mottos = <String>[
      context.l10n.homeMottoA,
      context.l10n.homeMottoB,
      context.l10n.homeMottoC,
    ];
    final String motto = mottos[dayOfYear % mottos.length];
    return LibraryPage(
      menu: true,
      actions: <Widget>[
        BalanceChip(onTopUp: () => context.push(Routes.packages)),
      ],
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    FutureBuilder<HomeProgress>(
                      future: _progress,
                      builder:
                          (
                            BuildContext context,
                            AsyncSnapshot<HomeProgress> snapshot,
                          ) {
                            final HomeProgress progress = snapshot.hasError
                                ? HomeProgress.empty
                                : snapshot.data ?? HomeProgress.empty;
                            final bool loading =
                                snapshot.connectionState ==
                                ConnectionState.waiting;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                EntranceFade(
                                  child: HomeGreeting(
                                    name: name,
                                    streakDays: progress.streakDays,
                                    classLine: classLine,
                                    motto: motto,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                EntranceFade(
                                  delay: const Duration(milliseconds: 60),
                                  child: loading
                                      ? const ResumeCardPlaceholder()
                                      : ResumeCard(
                                          resume: progress.resume,
                                          motto: motto,
                                          onResume: () {
                                            final HomeResume? resume =
                                                progress.resume;
                                            if (resume == null) return;
                                            context.push(
                                              Routes.sessionOf(
                                                resume.attemptId,
                                              ),
                                            );
                                          },
                                          onStart: () =>
                                              context.go(Routes.practice),
                                        ),
                                ),
                              ],
                            );
                          },
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 16, 14, 0),
              sliver: SliverToBoxAdapter(
                child: EntranceFade(
                  delay: const Duration(milliseconds: 120),
                  child: HomeActions(
                    onActivities: () => context.push(Routes.activities),
                    onAdaptive: () => context.push(Routes.adaptive),
                    onMaterials: () => context.push(Routes.materials),
                    onExams: () => context.go(Routes.exams),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.only(top: 16),
              sliver: SliverToBoxAdapter(
                child: EntranceFade(
                  delay: const Duration(milliseconds: 180),
                  child: SubjectShelf(key: _shelfKey),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 24),
              sliver: SliverToBoxAdapter(
                child: EntranceFade(
                  delay: const Duration(milliseconds: 240),
                  child: FutureBuilder<ExamPage>(
                    future: _papers,
                    builder:
                        (
                          BuildContext context,
                          AsyncSnapshot<ExamPage> snapshot,
                        ) {
                          final bool loading =
                              snapshot.connectionState ==
                              ConnectionState.waiting;
                          final AppFailure? failure = snapshot.hasError
                              ? snapshot.error is AppFailure
                                    ? snapshot.error! as AppFailure
                                    : const AppFailure.network()
                              : null;
                          return PaperList(
                            loading: loading,
                            failure: failure,
                            papers:
                                snapshot.data?.items ?? const <ExamSummary>[],
                            onRetry: () =>
                                setState(() => _papers = _loadPapers()),
                            onOpen: (ExamSummary exam) =>
                                context.push(Routes.exam(exam.id)),
                            onSeeAll: () => context.go(Routes.exams),
                          );
                        },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


