import * as Print from 'expo-print';
import * as Sharing from 'expo-sharing';
import { Platform } from 'react-native';
import { Category, CurrencyCode, Transaction } from '../types';
import { formatCurrency } from '../utils';

export const generatePDFReport = async (
    transactions: Transaction[],
    categories: Category[],
    viewDate: Date,
    reportPeriod: 'week' | 'month' | 'year',
    currency: CurrencyCode
) => {
    try {
        if (Platform.OS === 'web') {
            console.warn("PDF generation not supported on web natively this way.");
            return false;
        }

        // Aggregate data
        const income = transactions.filter(t => t.type === 'income').reduce((s, t) => s + t.amount, 0);
        const expense = transactions.filter(t => t.type === 'expense').reduce((s, t) => s + t.amount, 0);
        const net = income - expense;

        const expenseCategories = categories.filter(c => c.type === 'expense').map(c => {
            const amount = transactions.filter(t => t.type === 'expense' && t.categoryId === c.id).reduce((s, t) => s + t.amount, 0);
            return { ...c, amount };
        }).filter(c => c.amount > 0).sort((a, b) => b.amount - a.amount);

        const html = `
        <html>
            <head>
                <style>
                    body {
                        font-family: 'Helvetica Neue', Helvetica, Arial, sans-serif;
                        color: #333;
                        margin: 0;
                        padding: 40px;
                        background-color: #fafafa;
                    }
                    .header {
                        text-align: center;
                        border-bottom: 2px solid #ffd700;
                        padding-bottom: 20px;
                        margin-bottom: 30px;
                    }
                    h1 { margin: 0; font-size: 28px; color: #111; }
                    .period { font-size: 14px; color: #666; margin-top: 5px; text-transform: uppercase; }
                    
                    .summary-cards {
                        display: flex;
                        justify-content: space-between;
                        margin-bottom: 40px;
                    }
                    .card {
                        background: #fff;
                        padding: 20px;
                        border-radius: 8px;
                        width: 30%;
                        box-shadow: 0 4px 6px rgba(0,0,0,0.05);
                        text-align: center;
                        border: 1px solid #eee;
                    }
                    .card-label { font-size: 12px; color: #888; text-transform: uppercase; letter-spacing: 1px; }
                    .card-value { font-size: 24px; font-weight: bold; margin-top: 10px; }
                    .income { color: #4ecdc4; }
                    .expense { color: #ff6b6b; }
                    .net { color: ${net >= 0 ? '#4ecdc4' : '#ff6b6b'}; }

                    h2 { font-size: 18px; color: #222; border-bottom: 1px solid #eee; padding-bottom: 10px; margin-top: 30px; }
                    
                    table {
                        width: 100%;
                        border-collapse: collapse;
                        margin-top: 15px;
                        background: #fff;
                        box-shadow: 0 2px 4px rgba(0,0,0,0.02);
                        border-radius: 8px;
                        overflow: hidden;
                    }
                    th, td {
                        padding: 12px 15px;
                        text-align: left;
                        border-bottom: 1px solid #eee;
                    }
                    th { background-color: #f9f9f9; font-weight: 600; color: #555; font-size: 12px; text-transform: uppercase; }
                    tr:last-child td { border-bottom: none; }
                    .amount-cell { text-align: right; font-weight: bold; }
                    .tx-inc { color: #4ecdc4; }
                    .tx-exp { color: #ff6b6b; }

                    .footer { text-align: center; margin-top: 50px; font-size: 10px; color: #aaa; }
                </style>
            </head>
            <body>
                <div class="header">
                    <h1>Where Money</h1>
                    <div class="period">Financial Report: ${reportPeriod} of ${viewDate.toLocaleDateString()}</div>
                </div>

                <div class="summary-cards">
                    <div class="card">
                        <div class="card-label">Total Income</div>
                        <div class="card-value income">+${formatCurrency(income, currency)}</div>
                    </div>
                    <div class="card">
                        <div class="card-label">Total Expenses</div>
                        <div class="card-value expense">-${formatCurrency(expense, currency)}</div>
                    </div>
                    <div class="card">
                        <div class="card-label">Net Cash Flow</div>
                        <div class="card-value net">${formatCurrency(net, currency)}</div>
                    </div>
                </div>

                <h2>Top Expenses by Category</h2>
                <table>
                    <thead>
                        <tr>
                            <th>Category</th>
                            <th style="text-align: right;">Amount</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${expenseCategories.map(c => `
                            <tr>
                                <td>${c.name}</td>
                                <td class="amount-cell tx-exp">-${formatCurrency(c.amount, currency)}</td>
                            </tr>
                        `).join('')}
                        ${expenseCategories.length === 0 ? '<tr><td colspan="2" style="text-align:center;color:#999;">No expenses recorded in this period.</td></tr>' : ''}
                    </tbody>
                </table>

                <h2>Transaction Log</h2>
                <table>
                    <thead>
                        <tr>
                            <th>Date</th>
                            <th>Category/Note</th>
                            <th style="text-align: right;">Amount</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${transactions.map(t => {
            const catName = categories.find(c => c.id === t.categoryId)?.name || t.categoryId;
            const noteStr = t.note ? ` - ${t.note}` : '';
            const amtClass = t.type === 'income' ? 'tx-inc' : 'tx-exp';
            const sign = t.type === 'income' ? '+' : '-';
            return `
                                <tr>
                                    <td>${new Date(t.date).toLocaleDateString()}</td>
                                    <td>${catName}${noteStr}</td>
                                    <td class="amount-cell ${amtClass}">${sign}${formatCurrency(t.amount, currency)}</td>
                                </tr>
                            `;
        }).join('')}
                    </tbody>
                </table>

                <div class="footer">
                    Generated by Where Money App on ${new Date().toLocaleDateString()}<br/>
                    Confidential Report
                </div>
            </body>
        </html>
        `;

        const { uri } = await Print.printToFileAsync({ html });

        if (await Sharing.isAvailableAsync()) {
            await Sharing.shareAsync(uri, { UTI: '.pdf', mimeType: 'application/pdf', dialogTitle: 'Share Financial Report' });
            return true;
        } else {
            console.warn("Sharing is not available on this device.");
            return false;
        }

    } catch (e) {
        console.error("Failed to generate PDF", e);
        return false;
    }
};
