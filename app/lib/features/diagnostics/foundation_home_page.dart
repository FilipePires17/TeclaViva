import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';

import '../../core/database/app_database.dart';
import '../../core/music/note_utils.dart';
import '../../core/theme/tecla_theme.dart';
import '../../core/theme/tecla_widgets.dart';
import '../audio/audio_calibration.dart';
import '../audio/calibration_page.dart';
import '../audio/microphone_pitch_service.dart';
import '../audio/pitch_result.dart';
import '../midi/midi_event.dart';
import '../midi/midi_service.dart';
import '../sync/api_client.dart';
import '../sync/sync_manager.dart';

class FoundationHomePage extends StatefulWidget {
  const FoundationHomePage({
    super.key,
    this.database,
    this.midiService,
    this.pitchService,
    this.apiClient,
    this.calibrationController,
    this.syncManager,
    this.bottomPadding = 32,
    this.enableAutoDatabaseWatch = true,
  });

  final AppDatabase? database;
  final MidiService? midiService;
  final MicrophonePitchService? pitchService;
  final TeclaApiClient? apiClient;
  final AudioCalibrationController? calibrationController;
  final OfflineSyncManager? syncManager;
  final double bottomPadding;
  final bool enableAutoDatabaseWatch;

  @override
  State<FoundationHomePage> createState() => _FoundationHomePageState();
}

class _FoundationHomePageState extends State<FoundationHomePage> {
  late final AppDatabase? _database;
  late final bool _ownsDatabase;
  late final MidiService _midiService;
  late final bool _ownsMidi;
  late final MicrophonePitchService _pitchService;
  late final bool _ownsPitch;
  late final TeclaApiClient _apiClient;

  StreamSubscription<PitchResult>? _pitchSub;
  StreamSubscription<MidiMessageEvent>? _midiSub;
  StreamSubscription<({int total, int unsynced})>? _dbCountsSub;

  final _apiUrlController =
      TextEditingController(text: 'https://teclaviva-api.onrender.com');

  PitchResult _latestPitch = PitchResult.unvoiced();
  bool _micActive = false;
  String? _micError;

  List<MidiDevice> _midiDevices = const [];
  final List<MidiMessageEvent> _recentMidiEvents = <MidiMessageEvent>[];
  String? _connectedDeviceId;

  int _totalEvents = 0;
  int _unsyncedEvents = 0;
  String _apiStatus = 'Não testada';

  @override
  void initState() {
    super.initState();
    _database = widget.database ??
        (widget.enableAutoDatabaseWatch
            ? AppDatabase.openPlatformDefault()
            : null);
    _ownsDatabase = widget.database == null && _database != null;

    _ownsMidi = widget.midiService == null;
    _midiService = widget.midiService ?? MidiService();

    _ownsPitch = widget.pitchService == null;
    _pitchService = widget.pitchService ?? MicrophonePitchService();

    _apiClient = widget.apiClient ?? TeclaApiClient();

    _pitchSub = _pitchService.pitchStream.listen((result) {
      if (!mounted) return;
      setState(() => _latestPitch = result);
    });

    _midiSub = _midiService.messages.listen((event) {
      if (!mounted) return;
      setState(() {
        _recentMidiEvents.insert(0, event);
        if (_recentMidiEvents.length > 8) {
          _recentMidiEvents.removeLast();
        }
      });
    });

    if (_database != null) {
      _dbCountsSub = _database.watchEventCounts().listen(
        (counts) {
          if (!mounted) return;
          setState(() {
            _totalEvents = counts.total;
            _unsyncedEvents = counts.unsynced;
          });
        },
        onError: (_) {},
      );
    }
  }

  @override
  void dispose() {
    _pitchSub?.cancel();
    _midiSub?.cancel();
    _dbCountsSub?.cancel();
    _apiUrlController.dispose();
    if (_ownsPitch) {
      _pitchService.dispose();
    }
    if (_ownsMidi) {
      _midiService.dispose();
    }
    if (_ownsDatabase) {
      _database?.close();
    }
    super.dispose();
  }

  Future<void> _toggleMic() async {
    setState(() => _micError = null);
    if (_micActive) {
      await _pitchService.stop();
      if (!mounted) return;
      setState(() {
        _micActive = false;
        _latestPitch = PitchResult.unvoiced();
      });
      return;
    }

    try {
      final started = await _pitchService.start();
      if (!mounted) return;
      if (!started) {
        setState(() {
          _micError = 'Permissão de microfone negada ou indisponível.';
        });
      } else {
        setState(() => _micActive = true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _micError = 'Erro ao iniciar microfone: $e');
    }
  }

  Future<void> _scanMidi() async {
    HapticFeedback.selectionClick();
    final devices = await _midiService.startScan();
    if (!mounted) return;
    setState(() => _midiDevices = devices);
  }

  Future<void> _toggleMidiConnection(MidiDevice device) async {
    if (_connectedDeviceId == device.id) {
      await _midiService.disconnectDevice(device);
      if (!mounted) return;
      setState(() => _connectedDeviceId = null);
    } else {
      await _midiService.connectToDevice(device);
      if (!mounted) return;
      setState(() => _connectedDeviceId = device.id);
    }
  }

  Future<void> _recordTestEvent() async {
    final db = _database;
    if (db == null) return;
    HapticFeedback.selectionClick();
    final midi = _latestPitch.isVoiced ? _latestPitch.midiNote : 60;
    await db.recordPracticeEvent(
      lessonId: 'p1-do-central',
      eventType: 'nota_acertada',
      payload: {
        'midi': midi,
        'source': _micActive ? 'microphone' : 'manual_test',
      },
    );
  }

  Future<void> _testApi() async {
    setState(() => _apiStatus = 'Testando...');
    try {
      final health = await _apiClient.checkHealth(_apiUrlController.text.trim());
      if (!mounted) return;
      setState(() {
        _apiStatus =
            'OK (${health['service']}) — Banco: ${health['database']}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _apiStatus = 'Falha: $e');
    }
  }

  Color _apiStatusColor() {
    if (_apiStatus.startsWith('OK')) return TeclaColors.emerald;
    if (_apiStatus.startsWith('Falha')) return TeclaColors.rose;
    if (_apiStatus == 'Testando...') return TeclaColors.amber;
    return TeclaColors.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final voiced = _latestPitch.isVoiced;
    final noteLabel = voiced
        ? '${noteNamePt(_latestPitch.midiNote)} (${noteNameIntl(_latestPitch.midiNote)})'
        : '—';
    final freqLabel =
        voiced ? '${_latestPitch.frequencyHz.toStringAsFixed(1)} Hz' : '— Hz';
    final confPct = voiced ? (_latestPitch.confidence * 100).round() : 0;
    final cents = voiced ? _latestPitch.centsOffset.clamp(-50.0, 50.0) : 0.0;
    final apiColor = _apiStatusColor();

    return TeclaAmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          titleSpacing: 16,
          toolbarHeight: 62,
          title: const Text(
            'TeclaViva — Fase 1: Diagnóstico',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              letterSpacing: -0.3,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: _StatusLedPill(
                  label: _micActive ? 'Ao vivo' : 'Studio',
                  active: _micActive,
                  color: _micActive ? TeclaColors.emerald : TeclaColors.cyan,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final sidePadding = constraints.maxWidth > 792
                  ? (constraints.maxWidth - 760) / 2
                  : 16.0;
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  6,
                  sidePadding,
                  widget.bottomPadding,
                ),
                children: [
            // 1. Microfone (Detecção Monofônica — YIN)
            TeclaEntrance(
              index: 0,
              child: TeclaGlassCard(
                accentColor: _micActive ? TeclaColors.emerald : TeclaColors.cyan,
                enableGlow: _micActive,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TeclaIconBadge(
                          icon: Icons.mic_rounded,
                          color: _micActive
                              ? TeclaColors.emerald
                              : TeclaColors.cyan,
                          size: 38,
                          iconSize: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Microfone (Detecção Monofônica — YIN)',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: TeclaColors.cyan.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: TeclaColors.cyan.withValues(alpha: 0.38),
                            ),
                          ),
                          child: Text(
                            _pitchService.isNativeLoaded
                                ? 'C++ FFI'
                                : 'Dart Fallback',
                            style: const TextStyle(
                              color: TeclaColors.cyan,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Chromatic studio display.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: TeclaColors.bgDeep.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: TeclaColors.borderSubtle),
                      ),
                      child: Column(
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 140),
                            child: Text(
                              noteLabel,
                              key: ValueKey(noteLabel),
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                color: voiced
                                    ? TeclaColors.emerald
                                    : TeclaColors.textPrimary,
                                fontFeatures: TeclaColors.tabularNumbers,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$freqLabel  •  Confiança: $confPct%',
                            style: const TextStyle(
                              color: TeclaColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: TeclaColors.tabularNumbers,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Text(
                                '-50¢',
                                style: TextStyle(
                                  color: TeclaColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: TeclaColors.tabularNumbers,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: SizedBox(
                                  height: 22,
                                  child: _ChromaticTunerBar(
                                    centsOffset: cents,
                                    isVoiced: voiced,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                '+50¢',
                                style: TextStyle(
                                  color: TeclaColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: TeclaColors.tabularNumbers,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    if (_micError != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: TeclaColors.rose.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: TeclaColors.rose.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          _micError!,
                          style: const TextStyle(
                            color: Color(0xFFFDA4AF),
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TeclaGradientButton(
                      label:
                          _micActive ? 'Parar Microfone' : 'Iniciar Microfone',
                      icon: _micActive
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                      gradient: _micActive
                          ? TeclaColors.dangerGradient
                          : TeclaColors.primaryGradient,
                      foregroundColor: _micActive
                          ? Colors.white
                          : const Color(0xFF04111E),
                      onPressed: _toggleMic,
                    ),
                    if (widget.calibrationController != null) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              TeclaPageRoute<void>(
                                builder: (_) => CalibrationPage(
                                  calibration: widget.calibrationController!,
                                  pitchService: _pitchService,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.graphic_eq_rounded, size: 18),
                          label: const Text('Calibrar Microfone e Latência'),
                        ),
                      ),
                    ],
                    if (_pitchService.lastProcessingMicros > 0) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Latência DSP (YIN): ${_pitchService.lastProcessingMicros} µs',
                            style: const TextStyle(
                              color: TeclaColors.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: TeclaColors.tabularNumbers,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. MIDI (CoreMIDI / Android MIDI)
            TeclaEntrance(
              index: 1,
              child: TeclaGlassCard(
                accentColor: _connectedDeviceId != null
                    ? TeclaColors.violet
                    : null,
                enableGlow: _connectedDeviceId != null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const TeclaIconBadge(
                          icon: Icons.piano,
                          color: TeclaColors.violet,
                          size: 38,
                          iconSize: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'MIDI (CoreMIDI / Android MIDI)',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusLedPill(
                          label: 'Sustain CC64',
                          active: _midiService.sustainPedalDown,
                          color: TeclaColors.violet,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _scanMidi,
                        icon: const Icon(Icons.search_rounded, size: 18),
                        label: const Text('Buscar Dispositivos MIDI'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_midiDevices.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: TeclaColors.bgDeep.withValues(alpha: 0.52),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: TeclaColors.borderSubtle),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.usb_rounded,
                              size: 18,
                              color: TeclaColors.textMuted,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Nenhum dispositivo MIDI listado.',
                                style: TextStyle(
                                  color: TeclaColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final device in _midiDevices)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _connectedDeviceId == device.id
                                    ? TeclaColors.violet.withValues(alpha: 0.5)
                                    : TeclaColors.borderSubtle,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.piano,
                                  size: 18,
                                  color: _connectedDeviceId == device.id
                                      ? TeclaColors.violet
                                      : TeclaColors.textSecondary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        device.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        device.type.name,
                                        style: const TextStyle(
                                          color: TeclaColors.textMuted,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                FilledButton.tonal(
                                  onPressed: () =>
                                      _toggleMidiConnection(device),
                                  child: Text(
                                    _connectedDeviceId == device.id
                                        ? 'Desconectar'
                                        : 'Conectar',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    if (_midiService.activeNotes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _midiService.activeNotes
                            .map(
                              (n) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      TeclaColors.cyan.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color:
                                        TeclaColors.cyan.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Text(
                                  noteNamePt(n),
                                  style: const TextStyle(
                                    color: TeclaColors.cyan,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    if (_recentMidiEvents.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: TeclaColors.bgDeep.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: TeclaColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: _recentMidiEvents
                              .take(4)
                              .map(
                                (e) => Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 1.5),
                                  child: Text(
                                    '${e.type.name} ch:${e.channel + 1} nota:${noteNameIntl(e.midiNote)} vel:${e.velocity}',
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      color: TeclaColors.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 3. Banco Local (Drift/SQLite) & API
            TeclaEntrance(
              index: 2,
              child: TeclaGlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const TeclaIconBadge(
                          icon: Icons.storage_rounded,
                          color: TeclaColors.emerald,
                          size: 38,
                          iconSize: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Banco Local (Drift/SQLite) & API',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: TeclaColors.bgDeep.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: TeclaColors.borderSubtle),
                      ),
                      child: Text(
                        _database == null
                            ? 'SQLite/Drift local ativo no Android/iOS (Web em memória).'
                            : 'Eventos locais: $_totalEvents  •  Pendentes de sync: $_unsyncedEvents',
                        style: const TextStyle(
                          color: TeclaColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFeatures: TeclaColors.tabularNumbers,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: _database == null ? null : _recordTestEvent,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Registrar evento teste'),
                      ),
                    ),
                    if (widget.syncManager != null) ...[
                      const SizedBox(height: 10),
                      ListenableBuilder(
                        listenable: widget.syncManager!,
                        builder: (context, _) {
                          final sm = widget.syncManager!;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Fila offline: ${sm.pendingCount} pendente(s) • ${sm.syncedCount} sincronizado(s)',
                                style: const TextStyle(
                                  color: TeclaColors.textSecondary,
                                  fontSize: 12,
                                  fontFeatures: TeclaColors.tabularNumbers,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: sm.syncNow,
                                icon: const Icon(Icons.sync_rounded, size: 16),
                                label: const Text('Sincronizar fila'),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Divider(height: 1),
                    ),
                    TextField(
                      controller: _apiUrlController,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: const InputDecoration(
                        labelText: 'URL base da API',
                        prefixIcon: Icon(
                          Icons.link_rounded,
                          size: 18,
                          color: TeclaColors.textSecondary,
                        ),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _testApi,
                          icon: const Icon(
                            Icons.cloud_done_outlined,
                            size: 18,
                          ),
                          label: const Text('Testar API'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: apiColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: apiColor.withValues(alpha: 0.34),
                              ),
                            ),
                            child: Text(
                              _apiStatus,
                              style: TextStyle(
                                color: apiColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  ),
),
    );
  }
}

class _StatusLedPill extends StatelessWidget {
  const _StatusLedPill({
    required this.label,
    required this.active,
    required this.color,
  });

  final String label;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: (active ? color : Colors.white).withValues(alpha: active ? 0.16 : 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (active ? color : Colors.white)
              .withValues(alpha: active ? 0.45 : 0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? color : TeclaColors.textMuted,
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.75),
                        blurRadius: 6,
                      ),
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: active ? color : TeclaColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChromaticTunerBar extends StatelessWidget {
  const _ChromaticTunerBar({
    required this.centsOffset,
    required this.isVoiced,
  });

  final double centsOffset;
  final bool isVoiced;

  @override
  Widget build(BuildContext context) {
    final target = isVoiced ? ((centsOffset + 50.0) / 100.0).clamp(0.0, 1.0) : 0.5;
    final absCents = centsOffset.abs();
    final indicatorColor = !isVoiced
        ? TeclaColors.textMuted
        : (absCents <= 10
            ? TeclaColors.emerald
            : (absCents <= 25 ? TeclaColors.amber : TeclaColors.rose));

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: target),
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return CustomPaint(
          painter: _TunerBarPainter(
            normalized: value,
            color: indicatorColor,
            isVoiced: isVoiced,
          ),
        );
      },
    );
  }
}

class _TunerBarPainter extends CustomPainter {
  _TunerBarPainter({
    required this.normalized,
    required this.color,
    required this.isVoiced,
  });

  final double normalized;
  final Color color;
  final bool isVoiced;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final trackRect = Rect.fromCenter(
      center: Offset(size.width / 2, midY),
      width: size.width,
      height: 6,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(trackRect, const Radius.circular(3)),
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );

    // Subtle green in-tune zone around 0¢.
    final centerZone = Rect.fromCenter(
      center: Offset(size.width / 2, midY),
      width: size.width * 0.20,
      height: 6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(centerZone, const Radius.circular(3)),
      Paint()..color = TeclaColors.emerald.withValues(alpha: 0.22),
    );

    // Tick marks.
    for (var i = 0; i <= 10; i++) {
      final x = (size.width / 10) * i;
      final isCenter = i == 5;
      canvas.drawLine(
        Offset(x, midY - (isCenter ? 9 : 5)),
        Offset(x, midY + (isCenter ? 9 : 5)),
        Paint()
          ..color = isCenter
              ? TeclaColors.emerald.withValues(alpha: 0.8)
              : Colors.white.withValues(alpha: 0.16)
          ..strokeWidth = isCenter ? 1.8 : 1.0,
      );
    }

    // Active indicator needle.
    final markerX = normalized * size.width;
    if (isVoiced) {
      canvas.drawCircle(
        Offset(markerX, midY),
        8,
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawCircle(
      Offset(markerX, midY),
      isVoiced ? 6.5 : 4.5,
      Paint()..color = color,
    );
    canvas.drawCircle(
      Offset(markerX, midY),
      isVoiced ? 6.5 : 4.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: isVoiced ? 0.85 : 0.3),
    );
  }

  @override
  bool shouldRepaint(covariant _TunerBarPainter oldDelegate) =>
      oldDelegate.normalized != normalized ||
      oldDelegate.color != color ||
      oldDelegate.isVoiced != isVoiced;
}
