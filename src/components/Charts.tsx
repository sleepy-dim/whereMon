import { Activity, ArrowUpRight, Calendar } from 'lucide-react-native';
import React, { useMemo, useState } from 'react';
import { Dimensions, Platform, ScrollView, StyleSheet, Text, View } from 'react-native';
import Svg, { G, Circle as SvgCircle } from 'react-native-svg';
import { WebView } from 'react-native-webview';
import { Colors, useTheme } from '../theme';
import { Category, Transaction } from '../types';
import { formatCurrency, parseLocalDate, stringToColor } from '../utils';
import { Icon } from './Icon';

const SCREEN_WIDTH = Dimensions.get('window').width;

const DonutChart = ({
    data,
    total,
    currency
}: {
    data: { name: string; value: number; color: string; percent: number }[],
    total: number,
    currency: string
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const radius = 65; // Further reduced to maximize space for legend
    const strokeWidth = 14; // Thinner for better fit
    const center = radius + strokeWidth;
    const size = center * 2;
    const circumference = 2 * Math.PI * radius;

    let currentAngle = -90;

    return (
        <View style={styles.donutContainer}>
            <View style={styles.donutWrapper}>
                <Svg width={size} height={size} viewBox={`0 0 ${size} ${size}`}>
                    <G rotation="0" origin={`${center}, ${center}`}>
                        {/* Background Circle */}
                        {total === 0 && (
                            <SvgCircle
                                cx={center}
                                cy={center}
                                r={radius}
                                stroke={theme === 'dark' ? "#333" : "#e0e0e0"}
                                strokeWidth={strokeWidth}
                                fill="transparent"
                            />
                        )}

                        {/* Data Segments */}
                        {data.map((item, index) => {
                            const strokeDashoffset = circumference - (circumference * item.percent) / 100;
                            const angle = currentAngle;
                            currentAngle += (item.percent / 100) * 360;

                            return (
                                <SvgCircle
                                    key={`segment-${index}`}
                                    cx={center}
                                    cy={center}
                                    r={radius}
                                    stroke={item.color}
                                    strokeWidth={strokeWidth}
                                    fill="transparent"
                                    strokeDasharray={circumference}
                                    strokeDashoffset={strokeDashoffset}
                                    rotation={angle}
                                    origin={`${center}, ${center}`}
                                />
                            );
                        })}
                    </G>
                </Svg>

                <View style={styles.donutCenterOverlay}>
                    <Text style={[styles.donutTotalValue, { color: colors.text, fontSize: 20 }]}>
                        {formatCurrency(total, currency as any).replace(/[^0-9.,]/g, '')}
                    </Text>
                    <Text style={[styles.donutTotalLabel, { color: colors.textSecondary }]}>Total</Text>
                </View>
            </View>

            {/* Legend Area - More Spaced */}
            <View style={styles.legendContainer}>
                {data.slice(0, 4).map((item, i) => (
                    <View key={i} style={styles.legendItem}>
                        <View style={{ flexDirection: 'row', alignItems: 'center', flex: 1 }}>
                            <View style={[styles.legendDot, { backgroundColor: item.color }]} />
                            <Text
                                style={[styles.legendText, { color: colors.text }]}
                                numberOfLines={1}
                                ellipsizeMode="tail"
                            >
                                {item.name}
                            </Text>
                        </View>
                        <Text style={[styles.legendPercent, { color: colors.textSecondary }]}>
                            {item.percent.toFixed(1)}%
                        </Text>
                    </View>
                ))}
            </View>
        </View>
    );
};

const ComparisonBarChart = ({ data }: { data: { label: string, income: number, expense: number }[] }) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const maxVal = Math.max(...data.map(d => Math.max(d.income, d.expense)), 100);
    const BAR_AREA_HEIGHT = 160;

    const gridLines = [0, 0.25, 0.5, 0.75, 1];

    return (
        <View style={styles.trendChartWrapper}>
            {/* Legend */}
            <View style={styles.trendLegend}>
                <View style={styles.trendLegendItem}>
                    <View style={[styles.trendLegendDot, { backgroundColor: '#4ecdc4' }]} />
                    <Text style={[styles.trendLegendText, { color: colors.textSecondary }]}>Income</Text>
                </View>
                <View style={styles.trendLegendItem}>
                    <View style={[styles.trendLegendDot, { backgroundColor: '#ff6b6b' }]} />
                    <Text style={[styles.trendLegendText, { color: colors.textSecondary }]}>Expense</Text>
                </View>
            </View>

            <View style={styles.barChartContainer}>
                {/* Grid Lines */}
                <View style={styles.gridLinesContainer}>
                    {gridLines.map((line, idx) => (
                        <View
                            key={idx}
                            style={[
                                styles.gridLine,
                                {
                                    bottom: line * BAR_AREA_HEIGHT,
                                    borderTopColor: colors.border,
                                    borderTopWidth: line === 0 ? 1 : StyleSheet.hairlineWidth,
                                    opacity: line === 0 ? 1 : 0.5
                                }
                            ]}
                        />
                    ))}
                </View>

                {data.map((d, i) => (
                    <View key={i} style={styles.barGroup}>
                        <View style={styles.barsArea}>
                            {/* Income Bar */}
                            <View style={styles.barWrapper}>
                                {d.income > 0 && (
                                    <Text style={[styles.barValueLabel, { color: colors.textSecondary }]}>
                                        {d.income > 1000 ? `${(d.income / 1000).toFixed(0)}k` : d.income.toFixed(0)}
                                    </Text>
                                )}
                                <View style={[styles.bar, {
                                    height: Math.max((d.income / maxVal) * BAR_AREA_HEIGHT, 2),
                                    backgroundColor: '#4ecdc4',
                                    borderTopLeftRadius: 4, borderTopRightRadius: 4
                                }]} />
                            </View>
                            {/* Expense Bar */}
                            <View style={styles.barWrapper}>
                                {d.expense > 0 && (
                                    <Text style={[styles.barValueLabel, { color: colors.textSecondary }]}>
                                        {d.expense > 1000 ? `${(d.expense / 1000).toFixed(0)}k` : d.expense.toFixed(0)}
                                    </Text>
                                )}
                                <View style={[styles.bar, {
                                    height: Math.max((d.expense / maxVal) * BAR_AREA_HEIGHT, 2),
                                    backgroundColor: '#ff6b6b',
                                    borderTopLeftRadius: 4, borderTopRightRadius: 4
                                }]} />
                            </View>
                        </View>
                        <Text style={[styles.barLabel, { color: colors.textSecondary }]}>{d.label}</Text>
                    </View>
                ))}
            </View>
        </View>
    );
};

const SankeyChart = ({ transactions, categories, currency, reportType }: { transactions: Transaction[], categories: Category[], currency: string, reportType: 'income' | 'expense' }) => {
    const theme = useTheme();
    const colors = Colors[theme];

    // Aggregate flow data
    const flowData = useMemo(() => {
        const dataRows: string[] = [];

        if (reportType === 'expense') {
            const categoryTotals: Record<string, number> = {};
            transactions.forEach(t => {
                if (t.type === 'expense') {
                    const cat = categories.find(c => c.id === t.categoryId);
                    const isOther = cat?.name === 'Other' || t.categoryId === 'other' || !cat;
                    const name = (isOther && t.note) ? t.note : (cat ? cat.name : 'Unknown');
                    categoryTotals[name] = (categoryTotals[name] || 0) + t.amount;
                }
            });

            let totalMapped = 0;
            Object.entries(categoryTotals).forEach(([catName, amount]) => {
                dataRows.push(`['Total Funds', '${catName}', ${amount}]`);
                totalMapped += amount;
            });
            if (totalMapped === 0) return "[['Total Funds', 'Expenses', 0.01]]";
        } else {
            // Income
            const incTotals: Record<string, number> = {};
            let incMapped = 0;
            transactions.filter(t => t.type === 'income').forEach(t => {
                const cat = categories.find(c => c.id === t.categoryId);
                const isOther = cat?.name === 'Other' || t.categoryId === 'other' || !cat;
                const name = (isOther && t.note) ? t.note : (cat ? cat.name : 'Unknown');
                // Group by source category
                incTotals[name] = (incTotals[name] || 0) + t.amount;
            });

            Object.entries(incTotals).forEach(([catName, amount]) => {
                dataRows.push(`['${catName}', 'Total Funds', ${amount}]`);
                incMapped += amount;
            });
            if (incMapped === 0) return "[['Income Sources', 'Total Funds', 0.01]]";
        }

        return `[${dataRows.join(',')}]`;

    }, [transactions, categories, reportType]);
    const htmlContent = `
    <html>
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=5.0, user-scalable=yes">
        <script type="text/javascript" src="https://www.gstatic.com/charts/loader.js"></script>
        <script type="text/javascript">
          google.charts.load('current', {'packages':['sankey']});
          google.charts.setOnLoadCallback(drawChart);

          function drawChart() {
            var data = new google.visualization.DataTable();
            data.addColumn('string', 'From');
            data.addColumn('string', 'To');
            data.addColumn('number', 'Amount');
            data.addRows(${flowData});

            var colors = ['#4ecdc4', '#ff6b6b', '#ffd700', '#1A535C', '#F7FFF7', '#FF6B6B', '#FFE66D'];
            
            // Custom colors for specific nodes if they are "Other" sub-items
            var nodeColors = {};
            ${reportType === 'expense' ? `
            transactions.filter(function(t) { return t.type === 'expense'; }).forEach(function(t) {
                const cat = categories.find(function(c) { return c.id === t.categoryId; });
                const isOther = (cat && cat.name === 'Other') || t.categoryId === 'other' || !cat;
                if (isOther && t.note) {
                    const cleanName = t.note.trim();
                    nodeColors[cleanName] = '${stringToColor(' + "t.note.trim().toLowerCase()" + ', categories.find(function(c) { return c.id === "other"; })?.color || "#6b7280", categories)}';
                }
            });
            ` : `
            transactions.filter(function(t) { return t.type === 'income'; }).forEach(function(t) {
                const cat = categories.find(function(c) { return c.id === t.categoryId; });
                const isOther = (cat && cat.name === 'Other') || t.categoryId === 'other' || !cat;
                if (isOther && t.note) {
                    const cleanName = t.note.trim();
                    nodeColors[cleanName] = '${stringToColor(' + "t.note.trim().toLowerCase()" + ', categories.find(function(c) { return c.id === "other"; })?.color || "#6b7280", categories)}';
                }
            });
            `}

            var options = {
              width: ${SCREEN_WIDTH - 32},
              height: 250,
              backgroundColor: 'transparent',
              sankey: {
                node: {
                  colors: colors,
                  label: { color: '${colors.text}', fontSize: 12, bold: true },
                  nodePadding: 20,
                  width: 15,
                  interactivity: true
                },
                link: {
                  colorMode: 'gradient',
                  colors: colors
                }
              }
            };

            // Apply custom node colors if any
            if (Object.keys(nodeColors).length > 0) {
              options.sankey.node.getColor = function(node) {
                return nodeColors[node.name] || colors[node.index % colors.length];
              };
            }

            var chart = new google.visualization.Sankey(document.getElementById('sankey_basic'));
            chart.draw(data, options);
          }
        </script>
        <style>
          body, html { margin: 0; padding: 0; background-color: transparent; overflow: hidden; display: flex; justify-content: center; align-items: center; height: 100%; }
        </style>
      </head>
      <body>
        <div id="sankey_basic" style="width: ${SCREEN_WIDTH - 32}px; height: 250px;"></div>
      </body>
    </html>
    `;

    return (
        <View style={{ height: 250, width: SCREEN_WIDTH - 32 }}>
            {(Platform.OS === 'ios' || Platform.OS === 'android') ? (
                <WebView
                    originWhitelist={['*']}
                    source={{ html: htmlContent }}
                    style={{ backgroundColor: 'transparent' }}
                    scrollEnabled={true}
                    showsHorizontalScrollIndicator={false}
                    showsVerticalScrollIndicator={false}
                    scalesPageToFit={true}
                    bounces={false}
                />
            ) : (
                <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center' }}>
                    <Text style={{ color: colors.textSecondary }}>Sankey diagram not supported on Web.</Text>
                </View>
            )}
        </View>
    );
};

export const ReportCharts = ({
    categories,
    filteredData,
    allTransactions,
    reportPeriod,
    viewDate,
    currency,
    reportType
}: {
    categories: Category[],
    filteredData: Transaction[],
    allTransactions: Transaction[],
    reportPeriod: any,
    viewDate: Date,
    currency: string,
    reportType: 'expense' | 'income'
}) => {
    const theme = useTheme();
    const [currentPage, setCurrentPage] = useState(0);
    const colors = Colors[theme];

    const chartData = useMemo(() => {
        const totalAmount = filteredData.filter(t => t.type === reportType).reduce((sum, t) => sum + t.amount, 0);
        
        const grouped: Record<string, { id: string, name: string, icon: string, type: string, color: string, value: number, categoryId: string }> = {};

        filteredData.filter(t => t.type === reportType && t.categoryId !== 'transfer').forEach(t => {
            const cat = categories.find(c => c.id === t.categoryId);
            
            let id = t.categoryId;
            let name = cat ? cat.name : 'Unknown';
            let icon = cat ? cat.icon : 'MoreHorizontal';
            let color = cat ? cat.color : '#888888';

            const isOther = (cat?.name === 'Other' || t.categoryId === 'other' || !cat);

            // If it's 'other' and has a note, treat the note as a unique sub-category
            if (isOther && t.note) {
                const cleanName = t.note.trim();
                name = cleanName;
                id = `other_${cleanName.toLowerCase()}`;
                color = stringToColor(cleanName.toLowerCase(), color, categories);
            } else if (isOther) {
                name = 'Other/Unknown';
                id = 'other_misc';
            }

            if (!grouped[id]) {
                grouped[id] = {
                    id,
                    name,
                    icon,
                    type: reportType,
                    color,
                    value: 0,
                    categoryId: t.categoryId
                };
            }
            grouped[id].value += t.amount;
        });

        return Object.values(grouped)
            .map(item => ({
                ...item,
                percent: totalAmount > 0 ? (item.value / totalAmount) * 100 : 0
            }))
            .sort((a, b) => b.value - a.value);
    }, [categories, filteredData, reportType]);

    const total = chartData.reduce((sum, item) => sum + item.value, 0);

    // Insights
    const dailyAvg = useMemo(() => {
        let days = 30;
        if (reportPeriod === 'week') days = 7;
        else if (reportPeriod === 'year') {
            const now = new Date();
            if (now.getFullYear() === viewDate.getFullYear()) {
                const start = new Date(now.getFullYear(), 0, 0);
                const diff = now.getTime() - start.getTime();
                days = Math.max(1, Math.floor(diff / (1000 * 60 * 60 * 24)));
            } else {
                days = 365;
            }
        }
        else if (reportPeriod === 'month') {
            const now = new Date();
            if (now.getMonth() === viewDate.getMonth() && now.getFullYear() === viewDate.getFullYear()) {
                days = Math.max(1, now.getDate()); // Days passed so far this month
            } else {
                days = new Date(viewDate.getFullYear(), viewDate.getMonth() + 1, 0).getDate(); // Total days in that month
            }
        }
        return total / days;
    }, [total, reportPeriod, viewDate]);

    // Real Trend Data
    const monthlyTrendData = useMemo(() => {
        const data = [];
        const currentMonth = viewDate.getMonth();
        const currentYear = viewDate.getFullYear();

        // Generate last 6 months
        for (let i = 5; i >= 0; i--) {
            const d = new Date(currentYear, currentMonth - i, 1);
            const y = d.getFullYear();
            const m = d.getMonth();
            const label = d.toLocaleDateString('default', { month: 'short' });

            const transInMonth = allTransactions.filter(t => {
                const tDate = parseLocalDate(t.date);
                return tDate.getFullYear() === y && tDate.getMonth() === m;
            });

            const income = transInMonth.filter(t => t.type === 'income').reduce((sum, t) => sum + t.amount, 0);
            const expense = transInMonth.filter(t => t.type === 'expense').reduce((sum, t) => sum + t.amount, 0);

            data.push({ label, income, expense });
        }
        return data;
    }, [allTransactions, viewDate]);

    const handleScroll = (event: any) => {
        const x = event.nativeEvent.contentOffset.x;
        const page = Math.round(x / (SCREEN_WIDTH - 32)); // 32 is padding
        setCurrentPage(page);
    };

    return (
        <View style={styles.container}>

            {/* 2. Ratio Bar (New - "Expense/Income Bar") */}
            {/* Show this even if total is 0 to show the structure if needed? No, only id data exists */}
            <View style={styles.ratioBarContainer}>
                <View style={styles.ratioBarHeader}>
                    <Text style={[styles.ratioBarLabel, { color: colors.textSecondary }]}>Income</Text>
                    <Text style={[styles.ratioBarLabel, { color: colors.textSecondary }]}>Expenses</Text>
                </View>
                <View style={[styles.ratioBarTrack, { backgroundColor: theme === 'dark' ? '#333' : '#e0e0e0' }]}>
                    {(() => {
                        const inc = filteredData.filter(t => t.type === 'income').reduce((s, t) => s + t.amount, 0);
                        const exp = filteredData.filter(t => t.type === 'expense').reduce((s, t) => s + t.amount, 0);
                        const tot = inc + exp;

                        if (tot === 0) {
                            return <View style={{ flex: 1, backgroundColor: 'transparent' }} />;
                        }

                        const incPct = (inc / tot) * 100;
                        const expPct = (exp / tot) * 100;

                        return (
                            <>
                                <View style={{ width: `${incPct}%`, backgroundColor: '#4ecdc4', height: '100%' }} />
                                <View style={{ width: `${expPct}%`, backgroundColor: '#ff6b6b', height: '100%' }} />
                            </>
                        );
                    })()}
                </View>
            </View>

            {/* 1. Stats Grid (Restored) */}
            {total > 0 && (
                <View style={styles.statsGrid}>
                    <View style={[styles.statCard, { backgroundColor: colors.card, borderColor: colors.border }]}>
                        <View style={styles.statHeader}>
                            <Calendar size={14} color={colors.textSecondary} />
                            <Text style={[styles.statLabel, { color: colors.textSecondary }]}>Daily Avg</Text>
                        </View>
                        <Text style={[styles.statValue, { color: colors.text }]}>{formatCurrency(dailyAvg, currency as any)}</Text>
                    </View>
                    <View style={[styles.statCard, { backgroundColor: colors.card, borderColor: colors.border }]}>
                        <View style={styles.statHeader}>
                            <ArrowUpRight size={14} color={reportType === 'expense' ? "#ff6b6b" : "#4ecdc4"} />
                            <Text style={[styles.statLabel, { color: colors.textSecondary }]}>{reportType === 'expense' ? 'Top Spend' : 'Top Source'}</Text>
                        </View>
                        <Text style={[styles.statValue, { color: colors.text }]} numberOfLines={1}>{chartData[0]?.name || '-'}</Text>
                        <Text style={[styles.statSub, { color: colors.textSecondary }]}>{chartData[0] ? formatCurrency(chartData[0].value, currency as any) : ''}</Text>
                    </View>
                </View>
            )}

            {/* 3. Swipeable Charts (Moved to Top) */}
            <View style={[styles.carouselContainer, { backgroundColor: 'transparent' }]}>
                <ScrollView
                    horizontal
                    pagingEnabled
                    showsHorizontalScrollIndicator={false}
                    onScroll={handleScroll}
                    scrollEventThrottle={16}
                    contentContainerStyle={{ width: (SCREEN_WIDTH - 32) * 3 }}
                >
                    {/* PAGE 1: DONUT MAIN */}
                    <View style={[styles.page, { width: SCREEN_WIDTH - 32 }]}>
                        <DonutChart
                            data={chartData.map(e => ({ name: e.name, value: e.value, color: e.color, percent: e.percent }))}
                            total={total}
                            currency={currency}
                        />
                    </View>

                    {/* PAGE 2: SANKEY FLOW (SWAPPED TO 2nd) */}
                    <View style={[styles.page, { width: SCREEN_WIDTH - 32 }]}>
                        <View style={{ flexDirection: 'row', alignItems: 'center', justifyContent: 'center', marginBottom: 20, gap: 8 }}>
                            <Activity size={18} color={colors.textSecondary} />
                            <Text style={[styles.pageTitle, { color: colors.textSecondary, marginBottom: 0 }]}>Cash Flow Analysis</Text>
                        </View>
                        <SankeyChart
                            transactions={filteredData}
                            categories={categories}
                            currency={currency}
                            reportType={reportType}
                        />
                    </View>

                    {/* PAGE 3: TRENDS (SWAPPED TO 3rd) */}
                    <View style={[styles.page, { width: SCREEN_WIDTH - 32 }]}>
                        <Text style={[styles.pageTitle, { color: colors.textSecondary }]}>Income & Expense Trend</Text>
                        <View style={{ flex: 1, justifyContent: 'center' }}>
                            <ComparisonBarChart data={monthlyTrendData} />
                        </View>
                    </View>
                </ScrollView>

                {/* Pagination Dots */}
                <View style={styles.pagination}>
                    <View style={[styles.dot, currentPage === 0 ? styles.dotActive : { backgroundColor: colors.border }]} />
                    <View style={[styles.dot, currentPage === 1 ? styles.dotActive : { backgroundColor: colors.border }]} />
                    <View style={[styles.dot, currentPage === 2 ? styles.dotActive : { backgroundColor: colors.border }]} />
                </View>
            </View>
            {/* Breakdown List */}
            <View style={{ marginTop: 20 }}>
                <Text style={[styles.sectionTitle, { color: colors.text }]}>
                    {reportType === 'expense' ? 'Spending' : 'Income'} Breakdown
                </Text>
                {total > 0 ? (
                    chartData.map((item) => (
                        <View key={item.id} style={[styles.breakdownItem, { borderBottomColor: colors.border }]}>
                            <View style={[styles.breakdownIcon, { backgroundColor: item.color }]}>
                                <Icon name={item.icon as any} size={16} />
                            </View>
                            <View style={{ flex: 1 }}>
                                <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                                    <Text style={[styles.breakdownName, { color: colors.text }]}>{item.name}</Text>
                                    <Text style={[styles.breakdownAmount, { color: colors.text }]}>
                                        {formatCurrency(item.value, currency as any)}
                                    </Text>
                                </View>
                                <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginTop: 2 }}>
                                    <Text style={[styles.breakdownNote, { color: colors.textSecondary }]}>
                                        {filteredData.filter(t => {
                                            if (item.id.startsWith('other_')) {
                                                return t.type === reportType && t.note?.toLowerCase().trim() === item.name.toLowerCase().trim() && (t.categoryId === 'other' || !categories.find(c => c.id === t.categoryId));
                                            }
                                            return t.categoryId === item.id && t.type === reportType;
                                        }).length} transactions
                                    </Text>
                                    <Text style={[styles.breakdownPercent, { color: colors.textSecondary }]}>
                                        {item.percent.toFixed(1)}%
                                    </Text>
                                </View>
                                <View style={[styles.progressBg, { backgroundColor: theme === 'dark' ? '#333' : '#e0e0e0', marginTop: 6 }]}>
                                    <View style={[styles.progressFill, { width: `${item.percent}%`, backgroundColor: item.color }]} />
                                </View>
                            </View>
                        </View>
                    ))
                ) : (
                    <Text style={[styles.noData, { color: colors.textSecondary }]}>No data available for this period</Text>
                )}
            </View>

        </View>
    );
};

const styles = StyleSheet.create({
    container: { padding: 16 },
    // Toggle styles removed from here

    // Stats Grid
    statsGrid: { flexDirection: 'row', gap: 12, marginBottom: 24 },
    statCard: { flex: 1, borderRadius: 12, padding: 12, borderWidth: 1 },
    statHeader: { flexDirection: 'row', alignItems: 'center', gap: 6, marginBottom: 8 },
    statLabel: { fontSize: 10, fontWeight: 'bold', textTransform: 'uppercase' },
    statValue: { fontSize: 18, fontWeight: 'bold' },
    statSub: { fontSize: 10 },

    // Donut Styles
    donutContainer: {
        flexDirection: 'row',
        alignItems: 'center',
        justifyContent: 'space-between',
        width: '100%',
        paddingHorizontal: 16,
        marginVertical: 16
    },
    donutWrapper: {
        alignItems: 'center',
        justifyContent: 'center',
        position: 'relative'
    },
    donutCenterOverlay: {
        position: 'absolute',
        top: 0, left: 0, right: 0, bottom: 0,
        justifyContent: 'center',
        alignItems: 'center'
    },
    donutTotalLabel: {
        fontSize: 10,
        textTransform: 'uppercase',
        marginTop: 4
    },
    donutTotalValue: {
        fontSize: 20, // Reduced to fit smaller donut
        fontWeight: 'bold'
    },
    legendContainer: {
        flex: 1.2, // Increased priority to prevent text wrapping
        paddingLeft: 16,
        justifyContent: 'center',
        gap: 12
    },
    legendItem: {
        flexDirection: 'row',
        alignItems: 'center',
        justifyContent: 'space-between',
        width: '100%'
    },
    legendDot: { width: 12, height: 12, borderRadius: 6, marginRight: 10 },
    legendText: {
        fontSize: 13,
        fontWeight: '600',
        flexShrink: 1
    },
    legendPercent: {
        fontSize: 13,
        fontWeight: '400',
        minWidth: 42,
        textAlign: 'right',
        marginLeft: 8
    },

    // Ratio Bar Styles
    ratioBarContainer: { marginBottom: 24 },
    ratioBarHeader: { flexDirection: 'row', justifyContent: 'space-between', marginBottom: 8 },
    ratioBarLabel: { fontSize: 12, fontWeight: 'bold', textTransform: 'uppercase' },
    ratioBarTrack: { height: 12, borderRadius: 6, overflow: 'hidden', flexDirection: 'row' },

    // List Styles
    listContainer: { marginBottom: 24 },
    sectionTitle: { fontSize: 18, fontWeight: 'bold', marginBottom: 16 },
    listItem: { marginBottom: 20 },
    listIcon: { width: 40, height: 40, borderRadius: 20, alignItems: 'center', justifyContent: 'center', marginRight: 12 },
    listContent: { flex: 1 },
    listRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 },
    itemName: { fontSize: 16, fontWeight: 'bold', marginRight: 8 },
    itemPercent: { fontSize: 14 },
    itemAmount: { fontSize: 16, fontWeight: 'bold' },
    progressBg: { height: 8, borderRadius: 4, width: '100%' },
    progressFill: { height: 8, borderRadius: 4 },
    noData: { textAlign: 'center', fontStyle: 'italic', marginTop: 10 },

    // Carousel Styles
    carouselContainer: {
        borderRadius: 0,
        paddingTop: 8,
        marginBottom: 24,
    },
    page: {
        alignItems: 'center',
        justifyContent: 'center',
        paddingVertical: 10
    },
    pageTitle: {
        fontSize: 14,
        fontWeight: 'bold',
        marginBottom: 20,
        textAlign: 'center'
    },
    pagination: {
        flexDirection: 'row',
        justifyContent: 'center',
        gap: 6,
        marginTop: 10
    },
    dot: { width: 6, height: 6, borderRadius: 3 },
    dotActive: { backgroundColor: '#ffd700' },

    // Bar Chart Styles
    trendChartWrapper: {
        width: '100%',
        paddingTop: 10,
    },
    trendLegend: {
        flexDirection: 'row',
        justifyContent: 'center',
        gap: 20,
        marginBottom: 15,
    },
    trendLegendItem: {
        flexDirection: 'row',
        alignItems: 'center',
        gap: 6,
    },
    trendLegendDot: {
        width: 8,
        height: 8,
        borderRadius: 4,
    },
    trendLegendText: {
        fontSize: 11,
        fontWeight: '600',
    },
    barChartContainer: {
        height: 200,
        width: '100%',
        flexDirection: 'row',
        alignItems: 'flex-end',
        justifyContent: 'space-around',
        paddingHorizontal: 8,
        paddingBottom: 20,
        position: 'relative',
    },
    gridLinesContainer: {
        position: 'absolute',
        top: 0,
        left: 0,
        right: 0,
        height: 160,
        zIndex: 0,
    },
    gridLine: {
        position: 'absolute',
        left: 0,
        right: 0,
        height: 0,
    },
    barGroup: {
        flex: 1,
        alignItems: 'center',
        paddingHorizontal: 4,
        zIndex: 1,
    },
    barsArea: {
        flexDirection: 'row',
        alignItems: 'flex-end',
        gap: 4,
        flex: 1,
        height: 160,
        width: '100%',
        justifyContent: 'center',
    },
    barWrapper: {
        alignItems: 'center',
        justifyContent: 'flex-end',
    },
    barValueLabel: {
        fontSize: 8,
        fontWeight: 'bold',
        marginBottom: 2,
    },
    bar: {
        width: 14,
        minHeight: 2,
    },
    barLabel: {
        fontSize: 10,
        marginTop: 8,
        fontWeight: '600',
    },

    // Breakdown Item Styles
    breakdownItem: {
        flexDirection: 'row',
        alignItems: 'center',
        paddingVertical: 12,
        borderBottomWidth: 1,
        gap: 12
    },
    breakdownIcon: {
        width: 32,
        height: 32,
        borderRadius: 8,
        alignItems: 'center',
        justifyContent: 'center'
    },
    breakdownName: { fontSize: 14, fontWeight: 'bold' },
    breakdownNote: { fontSize: 11 },
    breakdownAmount: { fontSize: 14, fontWeight: 'bold' },
    breakdownPercent: { fontSize: 11 },
});
