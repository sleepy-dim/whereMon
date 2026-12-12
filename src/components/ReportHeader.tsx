
import { ChevronDown, Download } from 'lucide-react-native';
import React, { useEffect, useMemo, useRef } from 'react';
import { Dimensions, ScrollView, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { ReportPeriod } from '../types';
import { getEndOfWeek, getStartOfWeek } from '../utils';

const SCREEN_WIDTH = Dimensions.get('window').width;
const ITEM_ESTIMATED_WIDTH = 70; // Approx width of a timeline item including margins

export const ReportHeader = ({
   reportPeriod,
   setReportPeriod,
   viewDate,
   setViewDate,
   detailedTimeline,
   onExport,
   reportType,
   setReportType
}: {
   reportPeriod: ReportPeriod,
   setReportPeriod: (p: ReportPeriod) => void,
   viewDate: Date,
   setViewDate: (d: Date) => void,
   detailedTimeline: boolean,
   onExport: () => void,
   reportType: 'expense' | 'income',
   setReportType: (t: 'expense' | 'income') => void
}) => {
   const theme = useTheme();
   const scrollViewRef = useRef<ScrollView>(null);
   const colors = Colors[theme];

   const timelineItems = useMemo(() => {
      const items = [];
      // -- YEAR LOGIC --
      if (reportPeriod === 'year') {
         const centerYear = viewDate.getFullYear();
         // Generate a wider range so we can scroll
         for (let i = -2; i <= 2; i++) {
            const y = centerYear + i;
            items.push({
               top: y.toString(),
               bottom: '',
               value: new Date(y, 0, 1),
               active: i === 0
            });
         }
      }
      // -- MONTH LOGIC --
      else if (reportPeriod === 'month') {
         if (detailedTimeline) {
            for (let i = -2; i <= 2; i++) {
               const d = new Date(viewDate);
               d.setMonth(d.getMonth() + i);
               d.setDate(1);
               items.push({
                  top: d.toLocaleDateString('default', { month: 'short' }),
                  bottom: d.getFullYear().toString(),
                  value: d,
                  active: i === 0
               });
            }
         } else {
            const currentYear = viewDate.getFullYear();
            const currentMonthIndex = viewDate.getMonth();
            for (let i = 0; i < 12; i++) {
               const d = new Date(currentYear, i, 1);
               items.push({
                  top: d.toLocaleDateString('default', { month: 'short' }),
                  bottom: '',
                  value: d,
                  active: i === currentMonthIndex
               });
            }
         }
      }
      // -- WEEK LOGIC --
      else {
         if (detailedTimeline) {
            for (let i = -2; i <= 2; i++) {
               const d = new Date(viewDate);
               d.setDate(d.getDate() + (i * 7));
               const start = getStartOfWeek(d);
               const end = getEndOfWeek(d);

               const startDay = start.getDate();
               const endDay = end.getDate();
               const monthStr = end.toLocaleDateString('default', { month: 'short' });

               items.push({
                  top: `${startDay}-${endDay}`,
                  bottom: monthStr,
                  value: d,
                  active: i === 0
               });
            }
         } else {
            const year = viewDate.getFullYear();
            const month = viewDate.getMonth();
            let d = new Date(year, month, 1);
            d = getStartOfWeek(d);

            // Fix: Strip time from viewDate for comparison
            const vDate = new Date(viewDate);
            vDate.setHours(0, 0, 0, 0);
            const currentViewTime = getStartOfWeek(vDate).getTime();

            // Generate weeks for the month, plus some buffer
            while (true) {
               const start = new Date(d);
               const end = getEndOfWeek(d);
               const weekMid = new Date(start);
               weekMid.setDate(weekMid.getDate() + 3);

               // Stop if we are well into the next year or next month group
               if (weekMid.getFullYear() > year) break;
               // Ideally we want all weeks that have days in this month
               if (weekMid.getMonth() > month && weekMid.getDate() > 7) break;

               const startDay = start.getDate();
               const endDay = end.getDate();

               // Basic check to include relevant weeks
               items.push({
                  top: `${startDay}-${endDay}`,
                  bottom: start.toLocaleDateString('default', { month: 'short' }),
                  value: new Date(start),
                  active: start.getTime() === currentViewTime
               });

               d.setDate(d.getDate() + 7);
            }
         }
      }
      return items;
   }, [viewDate, reportPeriod, detailedTimeline]);

   // Auto-scroll to active item
   useEffect(() => {
      const activeIndex = timelineItems.findIndex(i => i.active);
      if (activeIndex >= 0 && scrollViewRef.current) {
         // Calculate position to center the item
         // x = (index * width) - (screen_width / 2) + (item_width / 2)
         const xPos = (activeIndex * ITEM_ESTIMATED_WIDTH) - (SCREEN_WIDTH / 2) + (ITEM_ESTIMATED_WIDTH / 2);
         setTimeout(() => {
            scrollViewRef.current?.scrollTo({
               x: Math.max(0, xPos),
               animated: true
            });
         }, 100);
      }
   }, [timelineItems, reportPeriod]);

   return (
      <View style={[styles.container, { backgroundColor: colors.card }]}>

         {/* Report Type Toggle */}
         <TouchableOpacity
            style={[styles.typeToggleBtn, { backgroundColor: reportType === 'expense' ? 'rgba(255,107,107,0.15)' : 'rgba(78,205,196,0.15)', alignSelf: 'center', marginBottom: 12, paddingHorizontal: 16, paddingVertical: 6, borderRadius: 16, flexDirection: 'row', alignItems: 'center', gap: 4 }]}
            onPress={() => setReportType(reportType === 'expense' ? 'income' : 'expense')}
         >
            <Text style={[styles.typeToggleText, { color: reportType === 'expense' ? colors.danger : colors.success, fontSize: 13 }]}>
               {reportType === 'expense' ? 'Expenses' : 'Income'}
            </Text>
            <ChevronDown size={14} color={reportType === 'expense' ? colors.danger : colors.success} />
         </TouchableOpacity>

         <View style={styles.topRow}>
            <View style={[styles.segmentControl, { backgroundColor: theme === 'dark' ? 'rgba(0,0,0,0.4)' : 'rgba(0,0,0,0.05)' }]}>
               {(['week', 'month', 'year'] as ReportPeriod[]).map(p => (
                  <TouchableOpacity
                     key={p}
                     onPress={() => setReportPeriod(p)}
                     style={[styles.segmentBtn, reportPeriod === p && { backgroundColor: theme === 'dark' ? 'white' : 'white', shadowColor: '#000', shadowOpacity: 0.1, shadowRadius: 2 }]}
                  >
                     <Text style={[styles.segmentText, { color: reportPeriod === p ? 'black' : colors.textSecondary }, reportPeriod === p && styles.segmentTextActive]}>{p}</Text>
                  </TouchableOpacity>
               ))}
            </View>
            <TouchableOpacity style={[styles.calendarBtn, { backgroundColor: theme === 'dark' ? 'rgba(0,0,0,0.4)' : 'rgba(0,0,0,0.05)' }]} onPress={onExport}>
               <Download size={16} color={colors.text} />
            </TouchableOpacity>
         </View>
         <ScrollView
            ref={scrollViewRef}
            horizontal
            showsHorizontalScrollIndicator={false}
            contentContainerStyle={styles.scrollContent}
         >
            {timelineItems.map((item, idx) => (
               <TouchableOpacity
                  key={idx}
                  onPress={() => setViewDate(item.value)}
                  style={[styles.timeItem, { backgroundColor: theme === 'dark' ? 'rgba(255,255,255,0.03)' : 'rgba(0,0,0,0.03)' }, item.active && styles.timeItemActive]}
               >
                  <Text style={[styles.timeTop, { color: colors.textSecondary }, item.active && { color: 'white' }]}>{item.top}</Text>
                  {item.bottom ? <Text style={[styles.timeBottom, { color: colors.textSecondary }]}>{item.bottom}</Text> : null}
               </TouchableOpacity>
            ))}
         </ScrollView>
      </View>
   );
};

const styles = StyleSheet.create({
   container: { paddingBottom: 12, paddingTop: 16 },

   // New Toggle Styles
   typeToggleContainer: { flexDirection: 'row', paddingHorizontal: 16, marginBottom: 12, gap: 12 },
   typeToggleBtn: { paddingVertical: 8, alignItems: 'center', borderRadius: 8, borderWidth: 1, borderColor: 'transparent' },
   typeToggleText: { fontSize: 14, fontWeight: 'bold' },

   topRow: { flexDirection: 'row', paddingHorizontal: 16, marginTop: 4, gap: 12 },
   segmentControl: { flex: 1, flexDirection: 'row', borderRadius: 8, padding: 2 },
   segmentBtn: { flex: 1, paddingVertical: 6, alignItems: 'center', borderRadius: 6 },
   segmentText: { fontSize: 12, textTransform: 'capitalize' },
   segmentTextActive: { fontWeight: 'bold' },
   calendarBtn: { padding: 8, borderRadius: 8 },
   scrollContent: { paddingHorizontal: 16, gap: 8, marginTop: 12, paddingRight: 60 },
   timeItem: { alignItems: 'center', justifyContent: 'center', paddingHorizontal: 12, paddingVertical: 8, borderRadius: 8, minWidth: 50 },
   timeItemActive: { backgroundColor: '#ffd700', transform: [{ scale: 1.05 }] },
   timeTop: { fontSize: 12, fontWeight: 'bold' },
   timeBottom: { fontSize: 9, opacity: 0.7, marginTop: 2 }
});
