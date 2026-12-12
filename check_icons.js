const fs = require('fs');

try {
    const content = fs.readFileSync('src/constants.tsx', 'utf8');

    // Parse INITIAL_CATEGORIES
    const initCatsMatch = content.match(/export const INITIAL_CATEGORIES: Category\[\] = \[([\s\S]*?)\];/);
    if (!initCatsMatch) { console.log('Could not find INITIAL_CATEGORIES'); process.exit(1); }
    const initCatsContent = initCatsMatch[1];
    const usedIcons = new Set();

    // Find icon: 'Name' or icon: "Name"
    const usedMatches = initCatsContent.matchAll(/icon:\s*['"]([^'"]+)['"]/g);
    for (const match of usedMatches) {
        usedIcons.add(match[1]);
    }

    // Parse CATEGORY_ICONS_GROUPS
    const groupsMatch = content.match(/export const CATEGORY_ICONS_GROUPS = \[([\s\S]*?)\];/);
    if (!groupsMatch) { console.log('Could not find CATEGORY_ICONS_GROUPS'); process.exit(1); }
    const groupsContent = groupsMatch[1];
    const groupDataMatches = groupsContent.matchAll(/data:\s*\[([\s\S]*?)\]/g);
    const availableIcons = new Set();

    for (const match of groupDataMatches) {
        const dataContent = match[1];
        const itemMatches = dataContent.matchAll(/'([^']+)'/g);
        for (const item of itemMatches) {
            availableIcons.add(item[1]);
        }
    }

    // Check missing
    const missing = [...usedIcons].filter(icon => !availableIcons.has(icon));
    console.log('Total unique icons used in INITIAL_CATEGORIES:', usedIcons.size);
    console.log('Total icons available in CATEGORY_ICONS_GROUPS:', availableIcons.size);
    console.log('Icons used but not in groups:', JSON.stringify(missing));
} catch (e) {
    console.error(e);
}
