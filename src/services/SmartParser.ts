
import { TransactionType } from '../types';

export interface SmartParseResult {
    amount: number;
    type: TransactionType;
    categoryId: string;
    note: string;
    confidence: number;
    isQuery: boolean;
    queryType?: 'spend_category' | 'spend_total' | 'balance' | 'budget_status';
    queryTarget?: string; // category ID
    timePeriod?: 'today' | 'week' | 'month' | 'year' | 'all';
}

const CATEGORY_KEYWORDS: Record<string, string[]> = {
    food: ['food', 'lunch', 'dinner', 'breakfast', 'meal', 'restaurant', 'groceries', 'snack', 'coffee', 'cafe', 'drink', 'burger', 'pizza'],
    transport: ['transport', 'taxi', 'uber', 'bus', 'train', 'ticket', 'gas', 'fuel', 'petrol', 'parking', 'flight'],
    shopping: ['shopping', 'bought', 'buy', 'purchase', 'clothes', 'shoes', 'amazon', 'mall'],
    entertainment: ['movie', 'cinema', 'game', 'fun', 'party', 'netflix', 'subscription', 'spotify'],
    home: ['rent', 'bill', 'electric', 'water', 'internet', 'wifi', 'house', 'cleaning'],
    health: ['doctor', 'medicine', 'pill', 'hospital', 'clinic', 'gym', 'sport', 'fitness'],
    education: ['book', 'course', 'class', 'school', 'tuition'],
    salary: ['salary', 'wage', 'paycheck', 'earned', 'income'],
    gift: ['gift', 'present', 'donation'],
};

export const parseSmartInput = (text: string): SmartParseResult => {
    const lower = text.toLowerCase().trim();

    // 0. Detect if it's a Query
    const queryPhrases = ['how much', 'what is', 'am i', 'did i', 'show me', 'what\'s', 'whats'];
    const isQuery = queryPhrases.some(p => lower.startsWith(p)) || lower.endsWith('?');

    let queryType: SmartParseResult['queryType'];
    let queryTarget: string | undefined;
    let timePeriod: SmartParseResult['timePeriod'] = 'month'; // default

    if (isQuery) {
        if (lower.includes('balance') || lower.includes('total money') || lower.includes('left in my account')) {
            queryType = 'balance';
        } else if (lower.includes('budget') || lower.includes('on track')) {
            queryType = 'budget_status';
        } else if (lower.includes('spent') || lower.includes('spend') || lower.includes('cost')) {
            // Check if specific category mentioned
            for (const [catId, keywords] of Object.entries(CATEGORY_KEYWORDS)) {
                if (keywords.some(k => lower.includes(k))) {
                    queryType = 'spend_category';
                    queryTarget = catId;
                    break;
                }
            }
            if (!queryType) queryType = 'spend_total';
        } else {
            // Fallback
            queryType = 'balance'; 
        }

        // Time periods
        if (lower.includes('today')) timePeriod = 'today';
        else if (lower.includes('this week') || lower.includes('the week')) timePeriod = 'week';
        else if (lower.includes('this year') || lower.includes('the year')) timePeriod = 'year';
        else if (lower.includes('all time') || lower.includes('ever')) timePeriod = 'all';

        return {
            amount: 0,
            type: 'expense',
            categoryId: 'other',
            note: text,
            confidence: 1.0,
            isQuery,
            queryType,
            queryTarget,
            timePeriod
        };
    }

    // 1. Extract Amount
    // Matches: digits, optional decimals. Handles thousands separators (comma or dot)
    const amountMatchFull = lower.match(/(?:\d{1,3}(?:[.,]\d{3})*(?:[.,]\d+)?|\d+(?:[.,]\d+)?)/);
    let amount = 0;
    if (amountMatchFull) {
        const s = amountMatchFull[0];
        const commas = (s.match(/,/g) || []).length;
        const dots = (s.match(/\./g) || []).length;

        if (commas > 0 && dots > 0) {
            // Both exist. The last one is the decimal separator.
            const lastComma = s.lastIndexOf(',');
            const lastDot = s.lastIndexOf('.');
            if (lastDot > lastComma) {
                // US style: 1,234.56
                amount = parseFloat(s.replace(/,/g, ''));
            } else {
                // European style: 1.234,56
                amount = parseFloat(s.replace(/\./g, '').replace(',', '.'));
            }
        } else if (commas > 0) {
            // Only commas. 
            // If there's more than one comma OR if it's followed by exactly 3 digits (typical thousands separator), 
            // we treat it as thousands.
            const parts = s.split(',');
            const lastPart = parts[parts.length - 1];
            if (commas > 1 || lastPart.length === 3) {
                amount = parseFloat(s.replace(/,/g, ''));
            } else {
                // Probably decimal: 5,50
                amount = parseFloat(s.replace(',', '.'));
            }
        } else if (dots > 0) {
            // Only dots. 
            // If dots > 1, it's thousands: 1.000.000
            const parts = s.split('.');
            const lastPart = parts[parts.length - 1];
            if (dots > 1 || lastPart.length === 3) {
                // Common case for dictation "5.000" often means 5000 in European STT settings
                // But in US "5.000" is 5.
                // However, the reported issue is specifically about "5,000" and "7,950".
                // If there's only one dot and it's followed by 3 digits, it's ambiguous.
                // Standard parseFloat will treat 5.000 as 5.
                // We'll follow standard rules unless it's clearly European thousands.
                if (dots > 1) {
                    amount = parseFloat(s.replace(/\./g, ''));
                } else {
                    amount = parseFloat(s);
                }
            } else {
                amount = parseFloat(s);
            }
        } else {
            amount = parseFloat(s);
        }
    }

    // 2. Determine Type
    let type: TransactionType = 'expense';
    if (lower.match(/(earned|income|salary|received|sold|deposit)/)) {
        type = 'income';
    }

    // 3. Determine Category
    let categoryId = 'other'; // default
    let foundCategory = false;

    // First check specific income categories if type is income
    if (type === 'income') {
        if (lower.includes('salary') || lower.includes('wage')) categoryId = 'salary';
        else if (lower.includes('gift') || lower.includes('received')) categoryId = 'gift';
        else if (lower.includes('invest')) categoryId = 'investment';
    } else {
        // Check expense categories
        for (const [catId, keywords] of Object.entries(CATEGORY_KEYWORDS)) {
            if (keywords.some(k => lower.includes(k))) {
                categoryId = catId;
                foundCategory = true;
                break; // Stop at first match
            }
        }
    }

    // 4. Generate Note
    // Capitalize first letter, maybe keep original text or clean it?
    // Keeping original text is safer context.
    const note = text.charAt(0).toUpperCase() + text.slice(1);

    return {
        amount,
        type,
        categoryId,
        note,
        confidence: amount > 0 ? 0.8 : 0.0,
        isQuery: false
    };
};
