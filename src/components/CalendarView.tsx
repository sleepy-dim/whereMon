import React, { useMemo } from 'react';
import { StyleSheet, View } from 'react-native';
import { Calendar } from 'react-native-calendars';
import { Colors, useTheme } from '../theme';
import { Transaction } from '../types';

export const CalendarView = ({
  viewDate,
  transactions,
  selectedSpecificDate,
  onDayClick,
  onMonthChange
}: {
  viewDate: Date,
  transactions: Transaction[],
  selectedSpecificDate: Date | null,
  onDayClick: (date: Date) => void,
  onMonthChange: (date: Date) => void
}) => {
  const theme = useTheme();
  const colors = Colors[theme];

  // Generate marked dates for the calendar
  const markedDates = useMemo(() => {
    const marks: any = {};
    const todayStr = new Date().toISOString().split('T')[0];

    // Group transactions by date string YYYY-MM-DD
    const dailyTotals = transactions.reduce((acc, t) => {
      if (!acc[t.date]) {
        acc[t.date] = { inc: 0, exp: 0 };
      }
      if (t.type === 'income') acc[t.date].inc += t.amount;
      else acc[t.date].exp += t.amount;
      return acc;
    }, {} as Record<string, { inc: number, exp: number }>);

    // Process each date to determine heat-map color
    Object.keys(dailyTotals).forEach(dateStr => {
      const { inc, exp } = dailyTotals[dateStr];

      let backgroundColor = colors.background;
      let textColor = colors.textSecondary;

      // High intensity boundaries (e.g. over 500)
      const HIGH_INC = 500;
      const HIGH_EXP = 300;

      if (exp > HIGH_EXP) {
        backgroundColor = colors.danger + '50'; // heavy red
        textColor = colors.danger;
      } else if (inc > HIGH_INC) {
        backgroundColor = colors.success + '50'; // heavy green
        textColor = colors.success;
      } else if (exp > 0) {
        backgroundColor = colors.danger + '20'; // light red
      } else if (inc > 0) {
        backgroundColor = colors.success + '20'; // light green
      }

      marks[dateStr] = {
        customStyles: {
          container: {
            backgroundColor,
            borderRadius: 8
          },
          text: {
            color: textColor,
            fontWeight: (exp > 0 || inc > 0) ? 'bold' : 'normal'
          }
        }
      };
    });

    // Add today styling if not already marked heavily
    if (!marks[todayStr]) {
      marks[todayStr] = { customStyles: { container: { borderWidth: 1, borderColor: colors.primary, borderRadius: 8 }, text: { color: colors.primary, fontWeight: 'bold' } } };
    } else {
      marks[todayStr].customStyles.container.borderWidth = 1;
      marks[todayStr].customStyles.container.borderColor = colors.primary;
    }

    // Add selected date styling
    if (selectedSpecificDate) {
      // Need to handle timezone offset safely strictly YYYY-MM-DD
      const year = selectedSpecificDate.getFullYear();
      const month = String(selectedSpecificDate.getMonth() + 1).padStart(2, '0');
      const day = String(selectedSpecificDate.getDate()).padStart(2, '0');
      const selStr = `${year}-${month}-${day}`;

      marks[selStr] = {
        customStyles: {
          container: {
            backgroundColor: colors.primary,
            borderRadius: 8
          },
          text: {
            color: '#000',
            fontWeight: 'bold'
          }
        }
      };
    }

    return marks;
  }, [transactions, selectedSpecificDate, colors]);

  return (
    <View style={[styles.container, { backgroundColor: colors.card, borderColor: colors.border }]}>
      <Calendar
        current={viewDate.toISOString().split('T')[0]}
        onDayPress={(day: any) => {
          // Construct a local date at noon to avoid timezone shift to previous day
          const d = new Date(`${day.dateString}T12:00:00`);
          onDayClick(d);
        }}
        onMonthChange={(month: any) => {
          const d = new Date(`${month.dateString}T12:00:00`);
          onMonthChange(d);
        }}
        markingType={'custom'}
        markedDates={markedDates}
        theme={{
          backgroundColor: colors.card,
          calendarBackground: colors.card,
          textSectionTitleColor: colors.textSecondary,
          selectedDayBackgroundColor: colors.primary,
          selectedDayTextColor: '#000000',
          todayTextColor: colors.primary,
          dayTextColor: colors.text,
          textDisabledColor: colors.border,
          monthTextColor: colors.text,
          arrowColor: colors.text,
          textDayFontWeight: '500',
          textMonthFontWeight: 'bold',
          textDayHeaderFontWeight: '600',
          textDayFontSize: 14,
          textMonthFontSize: 16,
          textDayHeaderFontSize: 12
        }}
      />
    </View>
  );
};

const styles = StyleSheet.create({
  container: {
    borderRadius: 16,
    paddingVertical: 8,
    paddingHorizontal: 0, // Calendar library handles its own padding well
    marginBottom: 16,
    borderWidth: 1,
    overflow: 'hidden'
  }
});
