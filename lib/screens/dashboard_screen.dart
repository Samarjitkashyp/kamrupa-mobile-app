import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/api_client.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _activityTabs;
  Map<String, dynamic>? _data;
  bool _loading = true;
  String _range = 'daily'; // daily | weekly | monthly

  @override
  void initState() {
    super.initState();
    _activityTabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _activityTabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.getDashboardAnalytics();
      if (mounted) {
        setState(() {
          _data = res;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Creator Analytics')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _data == null
              ? Center(
                  child: FilledButton(onPressed: _load, child: const Text('Retry')),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      _buildKpis(),
                      const SizedBox(height: 14),
                      _buildViewsChart(),
                      const SizedBox(height: 14),
                      _buildLocationChart(),
                      const SizedBox(height: 14),
                      _buildActivityCard(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildKpis() {
    final s = (_data!['summary'] as Map<String, dynamic>?) ?? {};
    final items = [
      ('Posts', '${s['total_posts'] ?? 0}', Icons.article_outlined, KamrupaTheme.fbBlue),
      ('Views', '${s['total_views'] ?? 0}', Icons.visibility_outlined, Colors.indigo),
      ('Likes', '${s['total_likes'] ?? 0}', Icons.thumb_up_outlined, KamrupaTheme.fbGreen),
      ('Comments', '${s['total_comments'] ?? 0}', Icons.comment_outlined, Colors.deepPurple),
      ('Shares', '${s['total_shares'] ?? 0}', Icons.share_outlined, Colors.orange),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.1,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final (label, val, icon, color) = items[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(label, style: const TextStyle(fontSize: 12, color: KamrupaTheme.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildViewsChart() {
    final key = switch (_range) {
      'weekly' => 'views_weekly',
      'monthly' => 'views_monthly',
      _ => 'views_daily',
    };
    final raw = (_data![key] as List<dynamic>?) ?? [];
    final spots = <FlSpot>[];
    final labels = <String>[];
    for (var i = 0; i < raw.length; i++) {
      final m = raw[i] as Map<String, dynamic>;
      spots.add(FlSpot(i.toDouble(), ((m['count'] ?? 0) as num).toDouble()));
      labels.add((m['label'] ?? '').toString());
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Post Views', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const Spacer(),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'daily', label: Text('Day')),
                    ButtonSegment(value: 'weekly', label: Text('Week')),
                    ButtonSegment(value: 'monthly', label: Text('Month')),
                  ],
                  selected: {_range},
                  onSelectionChanged: (v) => setState(() => _range = v.first),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: spots.isEmpty
                  ? const Center(child: Text('No view data yet'))
                  : LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: true, drawVerticalLine: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 26,
                              getTitlesWidget: (val, _) {
                                final idx = val.toInt();
                                if (idx < 0 || idx >= labels.length) return const SizedBox.shrink();
                                return Text(labels[idx], style: const TextStyle(fontSize: 10));
                              },
                            ),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: spots,
                            isCurved: true,
                            color: KamrupaTheme.fbBlue,
                            barWidth: 3,
                            belowBarData: BarAreaData(
                              show: true,
                              color: KamrupaTheme.fbBlue.withValues(alpha: 0.15),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationChart() {
    final raw = (_data!['views_by_location'] as List<dynamic>?) ?? [];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Location-wise Views', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            if (raw.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: Text('No location data yet')),
              )
            else
              SizedBox(
                height: 190,
                child: BarChart(
                  BarChartData(
                    gridData: const FlGridData(show: true, drawVerticalLine: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (val, _) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= raw.length) return const SizedBox.shrink();
                            final loc = (raw[idx]['location'] ?? 'Unknown').toString();
                            return Text(
                              loc.length > 8 ? loc.substring(0, 8) : loc,
                              style: const TextStyle(fontSize: 10),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < raw.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: ((raw[i]['count'] ?? 0) as num).toDouble(),
                              color: KamrupaTheme.fbGreen,
                              width: 18,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityCard() {
    final likes = (_data!['likes_activity'] as List<dynamic>?) ?? [];
    final comments = (_data!['comments_activity'] as List<dynamic>?) ?? [];
    final shares = (_data!['shares_activity'] as List<dynamic>?) ?? [];

    return Card(
      child: Column(
        children: [
          TabBar(
            controller: _activityTabs,
            labelColor: KamrupaTheme.fbBlue,
            unselectedLabelColor: KamrupaTheme.textSecondary,
            tabs: [
              Tab(text: 'Likes (${likes.length})'),
              Tab(text: 'Comments (${comments.length})'),
              Tab(text: 'Shares (${shares.length})'),
            ],
          ),
          SizedBox(
            height: 240,
            child: TabBarView(
              controller: _activityTabs,
              children: [
                _activityList(likes, 'No likes yet'),
                _activityList(comments, 'No comments yet'),
                _activityList(shares, 'No shares yet'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _activityList(List<dynamic> rows, String emptyLabel) {
    if (rows.isEmpty) return Center(child: Text(emptyLabel));
    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final r = rows[i] as Map<String, dynamic>;
        final actor = (r['actor_username'] ?? r['username'] ?? 'User').toString();
        final detail = (r['text'] ?? r['post_caption'] ?? r['reaction_type'] ?? '').toString();
        final when = (r['created_at'] ?? '').toString();
        return ListTile(
          dense: true,
          title: Text(actor, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: Text(
            when.length >= 10 ? when.substring(0, 10) : when,
            style: const TextStyle(fontSize: 11, color: KamrupaTheme.textSecondary),
          ),
        );
      },
    );
  }
}
