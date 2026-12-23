class PitchResult {
  const PitchResult({
    required this.frequencyHz,
    required this.confidence,
    required this.midiNote,
    required this.centsOffset,
    required this.isVoiced,
    this.rms = 0.0,
  });

  factory PitchResult.unvoiced({double rms = 0.0}) => PitchResult(
        frequencyHz: 0,
        confidence: 0,
        midiNote: -1,
        centsOffset: 0,
        isVoiced: false,
        rms: rms,
      );

  final double frequencyHz;
  final double confidence;
  final int midiNote;
  final double centsOffset;
  final bool isVoiced;
  final double rms;

  PitchResult copyWith({double? rms}) {
    return PitchResult(
      frequencyHz: frequencyHz,
      confidence: confidence,
      midiNote: midiNote,
      centsOffset: centsOffset,
      isVoiced: isVoiced,
      rms: rms ?? this.rms,
    );
  }
}
