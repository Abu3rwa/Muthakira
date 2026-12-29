/// The steps every review run shares: walking the frozen queue and applying
/// one rating, so the subject session and the lesson round cannot drift apart.
library;

import '../domain/srs.dart';
import '../domain/study_entities.dart';
import '../domain/study_repository.dart';

/// A queued card can be deleted between sessions; the run advances past it and
/// shows the next card that still exists.
Future<CardWithState?> nextExistingCard(
  StudyCardRepository cards,
  StudySession session,
) async {
  for (
    int index = session.cursor;
    index < session.queueCardIds.length;
    index++
  ) {
    final CardWithState? item = await cards.cardWithState(
      session.queueCardIds[index],
    );
    if (item != null) return item;
  }
  return null;
}

/// Rates the card the run is showing and returns the refreshed session.
Future<StudySession> rateStudyCard({
  required StudyCardRepository cards,
  required StudySession session,
  required CardWithState item,
  required SrsGrade grade,
}) async {
  await cards.rateCard(
    sessionId: session.id,
    // Stable per card revision, so a retry after a lost response is a no-op
    // instead of a second rating.
    eventId: '${session.id}:${item.card.id}:${item.state.revision}',
    cardId: item.card.id,
    grade: grade,
    expectedRevision: item.state.revision,
  );
  return await cards.findSession(session.id) ?? session;
}
