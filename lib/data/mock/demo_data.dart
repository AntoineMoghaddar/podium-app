import 'dart:math';
import '../models/models.dart';

class DemoData {
  DemoData._();
  static final _r = Random(42);

  // ── System user ──
  static final user = SystemUser(
    id: 'demo-001',
    systemNumber: '4521',
    driverName: 'Alex Hartmann',
    teamName: 'Apex Dynamics',
    country: 'Germany',
    preferredCar: 'Ferrari 296 GT3',
    preferredTrack: 'Monza',
    driverLevel: 'Advanced',
    createdAt: DateTime(2026, 1, 15),
  );

  // ── Tracks ──
  static final tracks = [
    const Track(id: 't1', name: 'Monza', country: 'Italy', lengthKm: 5.793, turns: 11, dataLoggedCount: 48),
    const Track(id: 't2', name: 'Suzuka', country: 'Japan', lengthKm: 5.807, turns: 18, dataLoggedCount: 31),
    const Track(id: 't3', name: 'Imola', country: 'Italy', lengthKm: 4.909, turns: 19, dataLoggedCount: 27),
    const Track(id: 't4', name: 'Nürburgring', country: 'Germany', lengthKm: 5.148, turns: 15, dataLoggedCount: 22),
    const Track(id: 't5', name: 'Donington Park', country: 'UK', lengthKm: 4.023, turns: 12, dataLoggedCount: 15),
    const Track(id: 't6', name: 'Spa-Francorchamps', country: 'Belgium', lengthKm: 7.004, turns: 19, dataLoggedCount: 39),
    const Track(id: 't7', name: 'Silverstone', country: 'UK', lengthKm: 5.891, turns: 18, dataLoggedCount: 18),
    const Track(id: 't8', name: 'Brands Hatch', country: 'UK', lengthKm: 3.908, turns: 9, dataLoggedCount: 12),
  ];

  // ── Crew candidates / members ──
  static final crewCandidates = [
    const CrewMember(
      id: 'c1',
      name: 'Jonas Keller',
      role: 'Race Engineer',
      country: 'Germany',
      personalityType: 'Analytical & Focused',
      background: 'Former sim racing data engineer at Team Redline. Specialized in ACC telemetry analysis and race strategy development across endurance events.',
      voice: 'Clear, neutral, German-accented English',
      training: 'Advanced Telemetry Analysis, Race Strategy Certification',
      simTitles: ['Assetto Corsa Competizione', 'iRacing'],
      seriesFocus: 'GT3 Endurance',
      sessionsSupported: 347,
      strengths: ['Braking zone optimization', 'Fuel strategy', 'Consistency coaching'],
      badge: 'Elite Engineer',
    ),
    const CrewMember(
      id: 'c2',
      name: 'Noor Rahimi',
      role: 'Strategist',
      country: 'Netherlands',
      personalityType: 'Calm & Methodical',
      background: 'Real-world motorsport strategist background. Adapted to sim racing with focus on weather prediction and pit window optimization.',
      voice: 'Warm, supportive, Dutch-accented English',
      training: 'Race Strategy, Weather Modeling, Pit Window Analysis',
      simTitles: ['iRacing', 'rFactor 2', 'LMU'],
      seriesFocus: 'Multi-class Endurance',
      sessionsSupported: 218,
      strengths: ['Pit strategy', 'Traffic management', 'Tire degradation modeling'],
      badge: 'Master Strategist',
    ),
    const CrewMember(
      id: 'c3',
      name: 'Luca Fabbri',
      role: 'Performance Analyst',
      country: 'Italy',
      personalityType: 'Energetic & Direct',
      background: 'Former karting coach turned sim racing performance analyst. Known for aggressive improvement programs and quick driver development.',
      voice: 'Energetic, Italian-accented English',
      training: 'Driver Performance Analysis, Coaching Methodology',
      simTitles: ['Assetto Corsa', 'Assetto Corsa Competizione'],
      seriesFocus: 'Sprint GT Racing',
      sessionsSupported: 156,
      strengths: ['Racecraft improvement', 'Overtaking strategy', 'Mental performance'],
      badge: 'Rising Analyst',
    ),
    const CrewMember(
      id: 'c4',
      name: 'Elina Vuorinen',
      role: 'Spotter',
      country: 'Finland',
      personalityType: 'Calm & Precise',
      background: 'Professional esports spotter with experience in top-tier iRacing events. Excellent spatial awareness and calm under pressure.',
      voice: 'Calm, precise, Finnish-accented English',
      training: 'Advanced Spotting, Race Awareness Certification',
      simTitles: ['iRacing', 'RaceRoom'],
      seriesFocus: 'Oval & Road Mixed',
      sessionsSupported: 412,
      strengths: ['Gap calling', 'Incident avoidance', 'Track awareness'],
      badge: 'Eagle Eye',
    ),
    const CrewMember(
      id: 'c5',
      name: 'Marcus Webb',
      role: 'Driver Coach',
      country: 'UK',
      personalityType: 'Supportive & Detailed',
      background: 'Former racing driver turned coach. 8 years of sim coaching experience across all major platforms.',
      voice: 'Clear, British English',
      training: 'Advanced Driver Coaching, Telemetry Interpretation',
      simTitles: ['Assetto Corsa Competizione', 'iRacing', 'rFactor 2'],
      seriesFocus: 'GT3 & GTE',
      sessionsSupported: 523,
      strengths: ['Braking technique', 'Trail braking', 'Race pace development'],
      badge: 'Master Coach',
    ),
  ];

  // ── Mail messages ──
  static final mails = [
    MailMessage(
      id: 'm1', from: 'Pod1um Ai', subject: 'Welcome to Pod1um.ai',
      body: 'Welcome to Pod1um.ai, your AI-powered sim racing assistant. Your system has been activated and is ready for use.\n\nGet started by building your team and heading to the track.',
      date: DateTime.now().subtract(const Duration(hours: 2)),
      isRead: true,
    ),
    MailMessage(
      id: 'm2', from: 'Pod1um Ai', subject: 'Your team is waiting',
      body: 'You haven\'t hired your first assistant yet. Head to the Team section to browse candidates and build your crew.',
      date: DateTime.now().subtract(const Duration(hours: 5)),
    ),
    MailMessage(
      id: 'm3', from: 'Jonas Keller', subject: 'Application: Race Engineer',
      body: 'Hello,\n\nI\'d like to apply for the Race Engineer position on your team. I have extensive experience in GT3 endurance telemetry analysis and race strategy development.\n\nI\'ve supported over 347 sessions and specialize in braking zone optimization, fuel strategy, and consistency coaching.\n\nI believe my analytical approach and focus on data-driven improvement would be a great fit for your team.\n\nLooking forward to hearing from you.\n\nBest regards,\nJonas Keller',
      date: DateTime.now().subtract(const Duration(hours: 8)),
      applicantId: 'c1',
    ),
    MailMessage(
      id: 'm4', from: 'Noor Rahimi', subject: 'Application: Strategist',
      body: 'Hi there,\n\nI\'m writing to express my interest in the Strategist position. With a background in real-world motorsport strategy, I bring a unique perspective to sim racing.\n\nMy strengths include pit window optimization, weather prediction, and tire degradation modeling across multi-class endurance events.\n\nI\'ve supported 218 sessions and am confident I can help elevate your race results.\n\nWarm regards,\nNoor Rahimi',
      date: DateTime.now().subtract(const Duration(hours: 12)),
      applicantId: 'c2',
    ),
    MailMessage(
      id: 'm5', from: 'Luca Fabbri', subject: 'Application: Performance Analyst',
      body: 'Ciao!\n\nI\'m excited to apply for the Performance Analyst role. My background in karting coaching combined with sim racing analysis gives me a unique edge.\n\nI focus on aggressive improvement — racecraft, overtaking strategy, and mental performance.\n\nLet\'s make you faster!\n\nLuca Fabbri',
      date: DateTime.now().subtract(const Duration(days: 1)),
      applicantId: 'c3',
    ),
    MailMessage(
      id: 'm6', from: 'Elina Vuorinen', subject: 'Application: Spotter',
      body: 'Hello,\n\nI would like to apply for the Spotter position. I have extensive experience in professional esports spotting for top-tier iRacing events.\n\nMy calm demeanor and precise communication style help drivers stay focused and avoid incidents.\n\nBest,\nElina Vuorinen',
      date: DateTime.now().subtract(const Duration(days: 1, hours: 6)),
      applicantId: 'c4',
    ),
    MailMessage(
      id: 'm7', from: 'Marcus Webb', subject: 'Application: Driver Coach',
      body: 'Good day,\n\nI\'m writing regarding the Driver Coach position. With 8 years of sim coaching and a background in real racing, I offer comprehensive driver development.\n\nMy focus areas include braking technique, trail braking, and race pace development.\n\nI look forward to discussing how I can help you reach the podium.\n\nCheers,\nMarcus Webb',
      date: DateTime.now().subtract(const Duration(days: 2)),
      applicantId: 'c5',
    ),
    MailMessage(
      id: 'm8', from: 'Pod1um Ai', subject: 'New track data available',
      body: 'New reference data is available for Monza. Your telemetry sessions can now be compared against updated reference laps.\n\nHead to Telemetry to review your latest sessions.',
      date: DateTime.now().subtract(const Duration(days: 3)),
      isRead: true,
    ),
  ];

  // ── Achievements ──
  static final achievements = [
    // Voice Use & Curiosity
    const Achievement(id: 'a1', title: 'Talk to Me, Goose', category: 'Voice Use & Curiosity', isUnlocked: true, description: 'Use the voice assistant for the first time'),
    const Achievement(id: 'a2', title: 'Chatterbox', category: 'Voice Use & Curiosity', isUnlocked: true, description: 'Have 50 voice conversations'),
    const Achievement(id: 'a3', title: 'The Negotiator', category: 'Voice Use & Curiosity', description: 'Change strategy mid-race via voice'),
    const Achievement(id: 'a4', title: 'Repeat Offender', category: 'Voice Use & Curiosity', description: 'Ask the same question 10 times'),
    // Easter Egg Hunters
    const Achievement(id: 'a5', title: 'Secret Sauce', category: 'Easter Egg Hunters', isUnlocked: true, description: 'Find a hidden feature'),
    const Achievement(id: 'a6', title: 'Codebreaker', category: 'Easter Egg Hunters', description: 'Enter a secret system code'),
    const Achievement(id: 'a7', title: 'Ghost in the Shell', category: 'Easter Egg Hunters', description: 'Discover the ghost lap'),
    const Achievement(id: 'a8', title: 'Crash Cash', category: 'Easter Egg Hunters', description: 'Crash in a spectacular way'),
    // Deep Cuts & Wild Cards
    const Achievement(id: 'a9', title: 'Senna Mode', category: 'Deep Cuts & Wild Cards', isUnlocked: true, description: 'Set a lap time in the rain'),
    const Achievement(id: 'a10', title: 'Zen Racer', category: 'Deep Cuts & Wild Cards', description: 'Complete 10 laps without incidents'),
    const Achievement(id: 'a11', title: 'Track Prophet', category: 'Deep Cuts & Wild Cards', isUnlocked: true, description: 'Predict the race winner correctly'),
    const Achievement(id: 'a12', title: 'Tire Whisperer', category: 'Deep Cuts & Wild Cards', description: 'Manage tires perfectly for an entire stint'),
    const Achievement(id: 'a13', title: 'Lap DJ', category: 'Deep Cuts & Wild Cards', description: 'Set a personal best while playing music'),
  ];

  // ── Race sessions ──
  static final raceSessions = [
    RaceSession(
      id: 'r1', trackName: 'Monza', car: 'Ferrari 296 GT3',
      date: DateTime.now().subtract(const Duration(hours: 3)),
      qualifyingPosition: 4, finishPosition: 2, totalLaps: 18,
      cleanLaps: 16, bestLapTime: 108.234, previousLapTime: 109.012,
      fastestLapTime: 107.891,
    ),
    RaceSession(
      id: 'r2', trackName: 'Suzuka', car: 'Ferrari 296 GT3',
      date: DateTime.now().subtract(const Duration(days: 1)),
      qualifyingPosition: 7, finishPosition: 5, totalLaps: 15,
      cleanLaps: 13, bestLapTime: 122.567, previousLapTime: 123.411,
      fastestLapTime: 121.998,
    ),
    RaceSession(
      id: 'r3', trackName: 'Imola', car: 'Ferrari 296 GT3',
      date: DateTime.now().subtract(const Duration(days: 3)),
      qualifyingPosition: 3, finishPosition: 3, totalLaps: 20,
      cleanLaps: 19, bestLapTime: 100.123, previousLapTime: 100.876,
      fastestLapTime: 99.871,
    ),
  ];

  // ── Telemetry sessions ──
  static List<TelemetrySession> get telemetrySessions => [
    TelemetrySession(
      id: 'ts1', trackName: 'Monza', car: 'Ferrari 296 GT3',
      date: DateTime.now().subtract(const Duration(hours: 3)),
      lapCount: 18, bestLapTime: 108.234,
      userTrace: _generateTrace(seed: 1),
      referenceTrace: _generateTrace(seed: 100, faster: true),
    ),
    TelemetrySession(
      id: 'ts2', trackName: 'Suzuka', car: 'Ferrari 296 GT3',
      date: DateTime.now().subtract(const Duration(days: 1)),
      lapCount: 15, bestLapTime: 122.567,
      userTrace: _generateTrace(seed: 2),
      referenceTrace: _generateTrace(seed: 200, faster: true),
    ),
    TelemetrySession(
      id: 'ts3', trackName: 'Imola', car: 'Ferrari 296 GT3',
      date: DateTime.now().subtract(const Duration(days: 3)),
      lapCount: 20, bestLapTime: 100.123,
      userTrace: _generateTrace(seed: 3),
      referenceTrace: _generateTrace(seed: 300, faster: true),
    ),
    TelemetrySession(
      id: 'ts4', trackName: 'Spa-Francorchamps', car: 'Ferrari 296 GT3',
      date: DateTime.now().subtract(const Duration(days: 5)),
      lapCount: 12, bestLapTime: 138.456,
      userTrace: _generateTrace(seed: 4),
      referenceTrace: _generateTrace(seed: 400, faster: true),
    ),
  ];

  static List<TelemetryPoint> _generateTrace({required int seed, bool faster = false}) {
    final r = Random(seed);
    const count = 200;
    return List.generate(count, (i) {
      final d = i / count;
      // Simulate braking zones at ~0.15, 0.4, 0.65, 0.85
      final isBraking = _nearBrakeZone(d);
      final baseSpeed = isBraking ? 80 + r.nextDouble() * 40 : 220 + r.nextDouble() * 60;
      final offset = faster ? 5 : 0;
      return TelemetryPoint(
        distance: d,
        speed: baseSpeed + offset + (r.nextDouble() - 0.5) * 10,
        braking: isBraking ? 60 + r.nextDouble() * 35 : r.nextDouble() * 5,
        throttle: isBraking ? r.nextDouble() * 15 : 70 + r.nextDouble() * 30,
        diffToRef: faster ? -(r.nextDouble() * 0.3) : (r.nextDouble() - 0.3) * 0.8,
        gear: isBraking ? 2 + r.nextInt(2) : 4 + r.nextInt(2),
      );
    });
  }

  static bool _nearBrakeZone(double d) {
    const zones = [0.15, 0.4, 0.65, 0.85];
    return zones.any((z) => (d - z).abs() < 0.04);
  }
}
