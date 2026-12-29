/// Short, non-musical cues that mark an answer or a finished session.
library;

enum SoundCue { correct, incorrect, sent, complete }

/// An objective answer carries a verdict; an open one is only saved for now
/// and must not sound like either right or wrong.
SoundCue cueForAnswer(bool? correct) {
  if (correct == null) return SoundCue.sent;
  return correct ? SoundCue.correct : SoundCue.incorrect;
}
