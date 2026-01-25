// Mock data for SpendGuard Dashboard

export const kpiData = {
  totalSpent: 45670,
  remainingBudget: 24330,
  foodSpendWeek: 3420,
  microSpendsCount: 47,
  microSpendsTotal: 2340,
  duplicatesPrevented: 3,
};

export const transactions = [
  { id: '1', date: '2024-01-20', merchant: 'Swiggy', category: 'Food', amount: 450, warning: 'food_repeat', status: 'Success' },
  { id: '2', date: '2024-01-20', merchant: 'Amazon', category: 'Shopping', amount: 2999, warning: null, status: 'Success' },
  { id: '3', date: '2024-01-19', merchant: 'Zomato', category: 'Food', amount: 380, warning: 'micro_spend', status: 'Success' },
  { id: '4', date: '2024-01-19', merchant: 'Netflix', category: 'Entertainment', amount: 649, warning: null, status: 'Success' },
  { id: '5', date: '2024-01-19', merchant: 'Uber', category: 'Travel', amount: 245, warning: null, status: 'Success' },
  { id: '6', date: '2024-01-18', merchant: 'Flipkart', category: 'Shopping', amount: 5499, warning: 'big_payment', status: 'Success' },
  { id: '7', date: '2024-01-18', merchant: 'Swiggy', category: 'Food', amount: 520, warning: 'food_repeat', status: 'Success' },
  { id: '8', date: '2024-01-18', merchant: 'Paytm Transfer', category: 'Transfer', amount: 1000, warning: 'duplicate', status: 'Pending' },
  { id: '9', date: '2024-01-17', merchant: 'Electricity Bill', category: 'Bills', amount: 1850, warning: null, status: 'Success' },
  { id: '10', date: '2024-01-17', merchant: 'Starbucks', category: 'Food', amount: 450, warning: 'micro_spend', status: 'Success' },
];

export const nudges = [
  { id: '1', message: 'Budget exceeded for Shopping category', timestamp: '2 hours ago', severity: 'High' },
  { id: '2', message: 'Third Swiggy order this week - consider cooking?', timestamp: '5 hours ago', severity: 'Medium' },
  { id: '3', message: 'Micro-spend reminder: 12 small transactions today', timestamp: '1 day ago', severity: 'Low' },
  { id: '4', message: 'Duplicate payment detected and blocked', timestamp: '2 days ago', severity: 'High' },
  { id: '5', message: 'Weekend spending 40% higher than weekdays', timestamp: '3 days ago', severity: 'Medium' },
];

export const monthlyTrendData = [
  { month: 'Aug', amount: 42000 },
  { month: 'Sep', amount: 38500 },
  { month: 'Oct', amount: 51200 },
  { month: 'Nov', amount: 44800 },
  { month: 'Dec', amount: 58900 },
  { month: 'Jan', amount: 45670 },
];

export const categoryData = [
  { name: 'Food', value: 12500, color: '#f97316' },
  { name: 'Shopping', value: 15800, color: '#8b5cf6' },
  { name: 'Travel', value: 6200, color: '#06b6d4' },
  { name: 'Bills', value: 8400, color: '#22c55e' },
  { name: 'Entertainment', value: 2770, color: '#ec4899' },
];

export const topMerchantsData = [
  { merchant: 'Swiggy', amount: 4500 },
  { merchant: 'Amazon', amount: 8999 },
  { merchant: 'Zomato', amount: 3200 },
  { merchant: 'Uber', amount: 2400 },
  { merchant: 'Flipkart', amount: 5499 },
];

export const heatmapData = [
  { day: 'Mon', hours: [0, 0, 0, 0, 0, 0, 1, 2, 3, 2, 1, 3, 4, 2, 1, 0, 0, 1, 2, 3, 4, 2, 1, 0] },
  { day: 'Tue', hours: [0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 2, 4, 3, 2, 1, 0, 0, 2, 3, 4, 3, 2, 0, 0] },
  { day: 'Wed', hours: [0, 0, 0, 0, 0, 0, 1, 2, 2, 3, 2, 3, 4, 3, 2, 1, 0, 1, 2, 4, 5, 3, 1, 0] },
  { day: 'Thu', hours: [0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 3, 4, 3, 2, 1, 1, 0, 2, 3, 3, 4, 2, 1, 0] },
  { day: 'Fri', hours: [0, 0, 0, 0, 0, 0, 1, 2, 3, 3, 2, 3, 4, 3, 2, 1, 1, 3, 4, 5, 5, 4, 2, 1] },
  { day: 'Sat', hours: [0, 0, 1, 0, 0, 0, 0, 0, 1, 2, 3, 4, 5, 4, 3, 2, 2, 3, 4, 5, 4, 3, 2, 1] },
  { day: 'Sun', hours: [0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 2, 3, 4, 5, 4, 3, 2, 2, 3, 4, 3, 2, 1, 0] },
];

export const manualExpenses = [
  { id: '1', amount: 500, category: 'Food', note: 'Lunch with friends', date: '2024-01-20' },
  { id: '2', amount: 200, category: 'Transport', note: 'Auto rickshaw', date: '2024-01-19' },
  { id: '3', amount: 1500, category: 'Shopping', note: 'Groceries', date: '2024-01-18' },
];

export const nudgesLog = [
  { id: '1', time: '2024-01-20 14:32', trigger: 'budget', message: 'Monthly budget 85% utilized', severity: 'High', action: 'Proceed' },
  { id: '2', time: '2024-01-20 12:15', trigger: 'food', message: 'Third food delivery today', severity: 'Medium', action: 'Cancel' },
  { id: '3', time: '2024-01-19 22:45', trigger: 'micro', message: '₹49 micro-spend detected', severity: 'Low', action: 'Proceed' },
  { id: '4', time: '2024-01-19 18:20', trigger: 'duplicate', message: 'Same amount to same receiver', severity: 'High', action: 'Cancel' },
  { id: '5', time: '2024-01-18 20:10', trigger: 'budget', message: 'Shopping category limit exceeded', severity: 'High', action: 'Proceed' },
];

export const weeklyReportData = {
  totalSpend: 12450,
  topCategory: 'Food',
  topMerchant: 'Swiggy',
  avgMicroSpends: 6.2,
  comparison: -8, // percentage change from last week
};

export const monthlyReportData = {
  budgetCompliance: 78,
  overspendCategories: ['Shopping', 'Entertainment'],
  savingsRate: 22,
  trend: 5, // percentage improvement
};

export const wrappedData = {
  topCategory: 'Food Delivery',
  topMerchant: 'Swiggy',
  peakHour: '8 PM - 10 PM',
  biggestLeak: 'Subscription Services',
  totalTransactions: 342,
  totalSpent: 156780,
  badges: [
    { title: 'Midnight Spender', emoji: '🌙', description: 'Most active after midnight' },
    { title: 'Food App Loyalist', emoji: '🍔', description: '45% spending on food apps' },
    { title: 'Micro-Transaction King', emoji: '👑', description: '120+ small transactions' },
    { title: 'Weekend Splurger', emoji: '💸', description: '60% spending on weekends' },
  ],
};

export const billingHistory = [
  { id: '1', date: '2024-01-01', plan: 'Premium', amount: 199, status: 'Paid' },
  { id: '2', date: '2023-12-01', plan: 'Premium', amount: 199, status: 'Paid' },
  { id: '3', date: '2023-11-01', plan: 'Premium', amount: 199, status: 'Paid' },
];

export const categories = ['Food', 'Shopping', 'Travel', 'Bills', 'Entertainment', 'Transfer', 'Other'];

// Micro-spend category data for reports
export const microSpendByCategoryData = [
  { range: '₹10-20', food: 18, shopping: 12, travel: 5, entertainment: 8, bills: 3 },
  { range: '₹21-30', food: 24, shopping: 8, travel: 7, entertainment: 10, bills: 2 },
  { range: '₹31-40', food: 15, shopping: 14, travel: 9, entertainment: 6, bills: 4 },
  { range: '₹41-50', food: 12, shopping: 10, travel: 6, entertainment: 5, bills: 3 },
  { range: '₹51-70', food: 8, shopping: 6, travel: 4, entertainment: 3, bills: 2 },
  { range: '₹71-99', food: 5, shopping: 4, travel: 2, entertainment: 2, bills: 1 },
];

// Micro-spend config default values
export const microSpendCategories = [
  { id: '1', range: '₹10-20', minAmount: 10, maxAmount: 20, enabled: true, frequencyThreshold: 5, timeWindow: 'day' },
  { id: '2', range: '₹21-30', minAmount: 21, maxAmount: 30, enabled: true, frequencyThreshold: 4, timeWindow: 'day' },
  { id: '3', range: '₹31-40', minAmount: 31, maxAmount: 40, enabled: true, frequencyThreshold: 4, timeWindow: 'day' },
  { id: '4', range: '₹41-50', minAmount: 41, maxAmount: 50, enabled: true, frequencyThreshold: 3, timeWindow: 'day' },
  { id: '5', range: '₹51-70', minAmount: 51, maxAmount: 70, enabled: false, frequencyThreshold: 3, timeWindow: 'day' },
  { id: '6', range: '₹71-99', minAmount: 71, maxAmount: 99, enabled: false, frequencyThreshold: 2, timeWindow: 'day' },
];
