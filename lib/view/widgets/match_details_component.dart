import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MatchDetailsComponent {
  static Widget buildContent(dynamic fixture) {
    final home = fixture['teams']?['home'] ?? {};
    final away = fixture['teams']?['away'] ?? {};
    final goals = fixture['goals'] ?? {};
    final league = fixture['league'] ?? {};
    final status = fixture['fixture']?['status']?['short'];
    final elapsed = fixture['fixture']?['status']?['elapsed'];
    final date = DateTime.tryParse(fixture['fixture']?['date'] ?? '') ?? DateTime.now();
    final events = fixture['events'] ?? [];
    final lineups = fixture['lineups'] ?? [];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          _buildLeagueHeader(league, date),
          const SizedBox(height: 24),
          _buildScoreSection(home, away, goals, status, elapsed),
          const SizedBox(height: 16),
          _buildWinProbability(fixture),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text('Match Statistics', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          _buildMatchStats(fixture),
          const SizedBox(height: 24),
          const Text('Match Timeline', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          _buildTimelineEvents(events, home['name'] ?? ''),
          const SizedBox(height: 24),
          const Text('Lineups', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          _buildLineupsSection(lineups),
          const SizedBox(height: 16),
          _buildAdditionalInfo(fixture),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // --- PRE-MATCH PROBABILITY ---
  static Widget _buildWinProbability(dynamic fixture) {
    final predictions = fixture['predictions'] ?? {};
    final percent = predictions['percent'] ?? {};

    String hP = percent['home']?.toString() ?? "33%";
    String dP = percent['draw']?.toString() ?? "33%";
    String aP = percent['away']?.toString() ?? "34%";

    int hF = int.tryParse(hP.replaceAll('%', '')) ?? 33;
    int dF = int.tryParse(dP.replaceAll('%', '')) ?? 33;
    int aF = int.tryParse(aP.replaceAll('%', '')) ?? 34;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          const Text("WIN PROBABILITY (PRE-MATCH)", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 12),
          Row(
            children: [
              _probSegment(hP, Colors.blue, fixture['teams']['home']['name'], flex: hF, isFirst: true),
              _probSegment(dP, Colors.grey, "Draw", flex: dF),
              _probSegment(aP, Colors.red, fixture['teams']['away']['name'], flex: aF, isLast: true),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _probSegment(String val, Color color, String label, {required int flex, bool isFirst = false, bool isLast = false}) {
    return Expanded(
      flex: flex > 0 ? flex : 1,
      child: Column(
        children: [
          Text(val, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
          Container(
            height: 6,
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.horizontal(
                left: isFirst ? const Radius.circular(4) : Radius.zero,
                right: isLast ? const Radius.circular(4) : Radius.zero,
              ),
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 9), overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  // --- TIMELINE WITH ICONS ---
  static Widget _buildTimelineEvents(List<dynamic> events, String homeTeamName) {
    if (events.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Center(child: Text("No events recorded")));
    return Column(
      children: events.map<Widget>((e) {
        bool isHome = e['team']['name'] == homeTeamName;
        IconData eventIcon;
        Color iconColor;

        switch (e['type']) {
          case 'Goal':
            eventIcon = Icons.sports_soccer;
            iconColor = Colors.black;
            break;
          case 'Card':
            eventIcon = Icons.style;
            iconColor = e['detail'] == 'Yellow Card' ? Colors.amber : Colors.red;
            break;
          case 'subst':
            eventIcon = Icons.swap_vert;
            iconColor = Colors.blue;
            break;
          default:
            eventIcon = Icons.info_outline;
            iconColor = Colors.grey;
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(child: isHome ? _eventDetail(e, CrossAxisAlignment.end) : const SizedBox()),
              SizedBox(
                width: 60,
                child: Column(
                  children: [
                    Text("${e['time']['elapsed']}'", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    Icon(eventIcon, color: iconColor, size: 18),
                  ],
                ),
              ),
              Expanded(child: !isHome ? _eventDetail(e, CrossAxisAlignment.start) : const SizedBox()),
            ],
          ),
        );
      }).toList(),
    );
  }

  static Widget _eventDetail(dynamic e, CrossAxisAlignment align) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(e['player']['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), textAlign: align == CrossAxisAlignment.end ? TextAlign.right : TextAlign.left),
        Text(e['detail'] ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
      ],
    );
  }

  // --- STATS WITH PROGRESS BARS ---
  static Widget _buildMatchStats(dynamic fixture) {
    final stats = fixture['statistics'];
    if (stats == null || stats is! List || stats.isEmpty) return const Center(child: Text("Stats not available"));

    String getValue(List<dynamic> list, String type) {
      final entry = list.firstWhere((s) => s['type'] == type, orElse: () => null);
      return entry?['value']?.toString() ?? '0';
    }

    final hS = stats[0]['statistics'] ?? [];
    final aS = stats.length > 1 ? stats[1]['statistics'] : [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        _statProgressRow('Possession', getValue(hS, 'Ball Possession'), getValue(aS, 'Ball Possession')),
        _statProgressRow('Total Shots', getValue(hS, 'Total Shots'), getValue(aS, 'Total Shots')),
        _statProgressRow('Shots on Target', getValue(hS, 'Shots on Goal'), getValue(aS, 'Shots on Goal')),
        _statProgressRow('Corners', getValue(hS, 'Corner Kicks'), getValue(aS, 'Corner Kicks')),
      ]),
    );
  }

  static Widget _statProgressRow(String label, String hV, String aV) {
    double h = double.tryParse(hV.replaceAll('%', '')) ?? 0;
    double a = double.tryParse(aV.replaceAll('%', '')) ?? 0;
    double total = h + a;
    double progress = (total == 0) ? 0.5 : h / total;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(hV, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              Text(aV, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.red.withOpacity(0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
            ),
          ),
        ],
      ),
    );
  }

  // --- REUSED HEADER & SCORE ---
  static Widget _buildLeagueHeader(dynamic league, DateTime date) {
    return Row(children: [
      Image.network(league['logo'] ?? '', height: 40, width: 40, errorBuilder: (_, __, ___) => const Icon(Icons.emoji_events)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(league['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(DateFormat('EEEE, MMM d').format(date), style: TextStyle(color: Colors.grey[600], fontSize: 13)),
      ])),
    ]);
  }

  static Widget _buildScoreSection(dynamic home, dynamic away, dynamic goals, String? status, dynamic elapsed) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      Expanded(child: _detailedTeamColumn(home)),
      Column(children: [
        Text('${goals['home'] ?? '0'} - ${goals['away'] ?? '0'}', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
        if (status != 'NS') Text(status == 'FT' ? 'FINISHED' : "$elapsed'", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
      ]),
      Expanded(child: _detailedTeamColumn(away)),
    ]);
  }

  static Widget _detailedTeamColumn(Map<String, dynamic> team) => Column(children: [Image.network(team['logo'] ?? '', height: 60, width: 60, errorBuilder: (_, __, ___) => const Icon(Icons.sports_soccer, size: 40)), const SizedBox(height: 8), Text(team['name'] ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))]);

  static Widget _buildLineupsSection(List<dynamic> lineups) {
    if (lineups.isEmpty) return const Padding(padding: EdgeInsets.all(8.0), child: Text("Lineup details pending"));
    return Column(
      children: lineups.map((l) => Padding(
        padding: const EdgeInsets.only(top: 12.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("${l['team']['name']} (${l['formation']})", style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text("Coach: ${l['coach']['name'] ?? 'N/A'}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
      )).toList(),
    );
  }

  static Widget _buildAdditionalInfo(dynamic fixture) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Match Officials', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      const SizedBox(height: 8),
      if (fixture['fixture']?['referee'] != null) Text('Referee: ${fixture['fixture']['referee']}', style: const TextStyle(fontSize: 14)),
    ]);
  }
}