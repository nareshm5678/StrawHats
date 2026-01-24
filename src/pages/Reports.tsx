import { useEffect, useState } from "react";
import { Download, TrendingUp, TrendingDown, Calendar, Target, ShoppingBag, Utensils, Coins, Play } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/StatusBadge";
import { KPICard } from "@/components/ui/KPICard";
import { LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, BarChart, Bar, Legend } from 'recharts';
import { weeklyReportData, monthlyReportData, microSpendByCategoryData } from "@/data/mockData";
import { auth, db } from "@/firebase/firebase";
import { onAuthStateChanged } from "firebase/auth";
import { collection, doc, getDoc, getDocs, query, where } from "firebase/firestore";
import { printTokenInConsole } from "@/firebase/firebase";
import jsPDF from 'jspdf';
import html2canvas from 'html2canvas';

const MERCHANT_CATEGORY_RULES: Array<{ category: string; keywords: string[] }> = [
  { category: "Food", keywords: ["swiggy", "zomato", "zepto", "tea stall", "starbucks", "domino", "pizza", "kfc", "mcdonald"] },
  { category: "Entertainment", keywords: ["netflix", "hotstar", "jio hotstar", "prime", "prime video", "amazon prime", "sony liv"] },
  { category: "Shopping", keywords: ["amazon", "flipkart", "myntra", "ajio"] },
  { category: "Travel", keywords: ["uber", "ola", "rapido"] },
  { category: "Bills", keywords: ["electricity", "bill", "broadband", "recharge", "gas", "water"] },
  { category: "Transfer", keywords: ["transfer", "paytm", "upi"] },
];

const categorizeMerchant = (merchant: string, fallbackCategory?: string) => {
  const normalized = merchant.toLowerCase();
  for (const rule of MERCHANT_CATEGORY_RULES) {
    if (rule.keywords.some((keyword) => normalized.includes(keyword))) {
      return rule.category;
    }
  }

  if (fallbackCategory && fallbackCategory.trim()) {
    return fallbackCategory.trim();
  }

  return "Other";
};

const weeklyComparisonData = [
  { week: 'Week 1', thisMonth: 12500, lastMonth: 14200 },
  { week: 'Week 2', thisMonth: 11800, lastMonth: 13100 },
  { week: 'Week 3', thisMonth: 10900, lastMonth: 12800 },
  { week: 'Week 4', thisMonth: 10400, lastMonth: 11500 },
];

const monthlyTrendData = [
  { month: 'Aug', budget: 70000, actual: 65000 },
  { month: 'Sep', budget: 70000, actual: 72000 },
  { month: 'Oct', budget: 70000, actual: 68000 },
  { month: 'Nov', budget: 70000, actual: 74000 },
  { month: 'Dec', budget: 75000, actual: 82000 },
  { month: 'Jan', budget: 70000, actual: 45670 },
];

const insights = [
  { type: 'warning', message: 'You exceeded food budget by ₹2,340 this month', icon: Utensils },
  { type: 'info', message: 'Micro-spends increased by 12% compared to last month', icon: TrendingUp },
  { type: 'success', message: 'Shopping expenses are 15% lower than usual', icon: ShoppingBag },
  { type: 'warning', message: 'Weekend spending is 40% higher than weekdays', icon: Calendar },
];

// Micro-spend colors
const MICRO_COLORS = {
  food: '#f97316',
  shopping: '#8b5cf6',
  travel: '#06b6d4',
  entertainment: '#ec4899',
  bills: '#22c55e',
};

export default function Reports() {
  const [weekly, setWeekly] = useState(weeklyReportData);
  const [monthly, setMonthly] = useState(monthlyReportData);
  const [microByCategory, setMicroByCategory] = useState(microSpendByCategoryData);
  const [weeklyComparison, setWeeklyComparison] = useState(weeklyComparisonData);
  const [budgetVsActual, setBudgetVsActual] = useState(monthlyTrendData);
  const [insightItems, setInsightItems] = useState(insights);
  const [savedAmount, setSavedAmount] = useState(15400);
  const [cronLoading, setCronLoading] = useState(false);
  const [cronReport, setCronReport] = useState(null);

  useEffect(() => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      setWeekly(weeklyReportData);
      setMonthly(monthlyReportData);
      setMicroByCategory(microSpendByCategoryData);
      setWeeklyComparison(weeklyComparisonData);
      setBudgetVsActual(monthlyTrendData);
      setInsightItems(insights);
      setSavedAmount(15400);
      return;
    }

    setWeekly({ totalSpend: 0, topCategory: "-", topMerchant: "-", avgMicroSpends: 0, comparison: 0 });
    setMonthly({ budgetCompliance: 0, overspendCategories: [], savingsRate: 0, trend: 0 });
    setMicroByCategory(microSpendByCategoryData.map((r) => ({ ...r, food: 0, shopping: 0, travel: 0, entertainment: 0, bills: 0 })));
    setWeeklyComparison(weeklyComparisonData.map((r) => ({ ...r, thisMonth: 0, lastMonth: 0 })));
    setBudgetVsActual(monthlyTrendData.map((r) => ({ ...r, actual: 0 })));
    setInsightItems([]);
    setSavedAmount(0);

    const ranges = [
      { key: '₹10-20', min: 10, max: 20 },
      { key: '₹21-30', min: 21, max: 30 },
      { key: '₹31-40', min: 31, max: 40 },
      { key: '₹41-50', min: 41, max: 50 },
      { key: '₹51-70', min: 51, max: 70 },
      { key: '₹71-99', min: 71, max: 99 },
    ];

    const findRange = (amt: number) => ranges.find((r) => amt >= r.min && amt <= r.max)?.key;

    const unsub = onAuthStateChanged(auth, async (user) => {
      if (!user) {
        setWeekly({ totalSpend: 0, topCategory: "-", topMerchant: "-", avgMicroSpends: 0, comparison: 0 });
        setMonthly({ budgetCompliance: 0, overspendCategories: [], savingsRate: 0, trend: 0 });
        setMicroByCategory(microSpendByCategoryData.map((r) => ({ ...r, food: 0, shopping: 0, travel: 0, entertainment: 0, bills: 0 })));
        setWeeklyComparison(weeklyComparisonData.map((r) => ({ ...r, thisMonth: 0, lastMonth: 0 })));
        setBudgetVsActual(monthlyTrendData.map((r) => ({ ...r, actual: 0 })));
        setInsightItems([]);
        setSavedAmount(0);
        return;
      }

      try {
        const txQ = query(collection(db, "transactions"), where("userId", "==", user.uid));
        const txSnap = await getDocs(txQ);
        const tx = txSnap.docs.map((docSnap) => {
          const d: any = docSnap.data();
          const amount = Number(d.amount) || 0;
          const merchant = d.merchant || d.receiver || "Unknown";
          const category = d.category || "Other";
          const dt: Date | null = d.date?.toDate
            ? d.date.toDate()
            : (typeof d.date === "string" ? new Date(d.date) : null);
          return {
            amount,
            merchant,
            category,
            dt,
            derivedCategory: categorizeMerchant(merchant, category),
          };
        });

        const now = new Date();
        const month = now.getMonth();
        const year = now.getFullYear();
        const weekAgo = new Date(now);
        weekAgo.setDate(weekAgo.getDate() - 7);

        const monthTx = tx.filter((t) => t.dt instanceof Date && !Number.isNaN(t.dt.getTime()) && t.dt.getMonth() === month && t.dt.getFullYear() === year);
        const weekTx = tx.filter((t) => t.dt instanceof Date && !Number.isNaN(t.dt.getTime()) && t.dt >= weekAgo);
        const monthSpend = monthTx.reduce((sum, t) => sum + t.amount, 0);

        const weekCategoryTotals = new Map<string, number>();
        const weekMerchantCount = new Map<string, number>();
        for (const t of weekTx) {
          weekCategoryTotals.set(t.derivedCategory, (weekCategoryTotals.get(t.derivedCategory) || 0) + t.amount);
          weekMerchantCount.set(t.merchant, (weekMerchantCount.get(t.merchant) || 0) + 1);
        }

        const topCategory = [...weekCategoryTotals.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] || "-";
        const topMerchant = [...weekMerchantCount.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] || "-";

        const microTx = monthTx.filter((t) => t.amount >= 10 && t.amount <= 99);
        const weekMicroTx = weekTx.filter((t) => t.amount >= 10 && t.amount <= 99);
        const avgMicroSpends = Number((weekMicroTx.length / 7).toFixed(1));

        setWeekly({
          totalSpend: weekTx.reduce((sum, t) => sum + t.amount, 0),
          topCategory,
          topMerchant,
          avgMicroSpends,
          comparison: 0,
        });

        const budgetSnap = await getDoc(doc(db, "budgets", user.uid));
        const budget = budgetSnap.exists() ? (budgetSnap.data() as any).monthlyBudget : null;
        const monthlyBudget = typeof budget === "number" && budget > 0 ? budget : 0;

        const monthCategoryTotals = new Map<string, number>();
        for (const t of monthTx) {
          monthCategoryTotals.set(t.derivedCategory, (monthCategoryTotals.get(t.derivedCategory) || 0) + t.amount);
        }

        const budgetCompliance = monthlyBudget > 0 ? Math.min(100, Math.round((monthSpend / monthlyBudget) * 100)) : 0;
        const overspendCategories = [...monthCategoryTotals.entries()]
          .sort((a, b) => b[1] - a[1])
          .slice(0, 2)
          .map((x) => x[0]);

        const nudgesQ = query(collection(db, "nudges"), where("userId", "==", user.uid));
        const nudgesSnap = await getDocs(nudgesQ);
        let cancelledAmount = 0;
        for (const docSnap of nudgesSnap.docs) {
          const data: any = docSnap.data();
          const amount = Number(data.amount) || 0;
          const action = String(data.action || "").trim().toLowerCase();
          if (action === "cancel" || action === "cancelled" || action === "canceled") {
            cancelledAmount += amount;
          }
        }
        const savingsRate = monthSpend > 0 ? Math.min(100, Math.round((cancelledAmount / monthSpend) * 100)) : 0;

        setMonthly({
          budgetCompliance,
          overspendCategories,
          savingsRate,
          trend: 0,
        });
        setSavedAmount(cancelledAmount);

        const monthLabels = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        const lastMonthDate = new Date(year, month - 1, 1);
        const lastMonth = lastMonthDate.getMonth();
        const lastMonthYear = lastMonthDate.getFullYear();
        const weekBuckets = Array.from({ length: 4 }, () => ({ thisMonth: 0, lastMonth: 0 }));
        const weekIndex = (d: Date) => Math.min(3, Math.floor((d.getDate() - 1) / 7));

        for (const t of tx) {
          if (!(t.dt instanceof Date) || Number.isNaN(t.dt.getTime())) continue;
          const idx = weekIndex(t.dt);
          if (t.dt.getMonth() === month && t.dt.getFullYear() === year) {
            weekBuckets[idx].thisMonth += t.amount;
          } else if (t.dt.getMonth() === lastMonth && t.dt.getFullYear() === lastMonthYear) {
            weekBuckets[idx].lastMonth += t.amount;
          }
        }

        setWeeklyComparison(
          weekBuckets.map((bucket, index) => ({
            week: `Week ${index + 1}`,
            thisMonth: bucket.thisMonth,
            lastMonth: bucket.lastMonth,
          }))
        );

        setBudgetVsActual(
          Array.from({ length: 6 }, (_, i) => {
            const d = new Date(year, month - (5 - i), 1);
            const m = d.getMonth();
            const y = d.getFullYear();
            const actual = tx
              .filter((t) => t.dt instanceof Date && !Number.isNaN(t.dt.getTime()) && t.dt.getMonth() === m && t.dt.getFullYear() === y)
              .reduce((sum, t) => sum + t.amount, 0);
            return {
              month: monthLabels[m] || `${m + 1}`,
              budget: monthlyBudget,
              actual,
            };
          })
        );

        const topMonthCategory = [...monthCategoryTotals.entries()].sort((a, b) => b[1] - a[1])[0];
        const topMonthCategoryLabel = topMonthCategory?.[0] || "";
        const topMonthCategorySpend = topMonthCategory?.[1] || 0;
        const topMonthShare = monthSpend > 0 ? Math.round((topMonthCategorySpend / monthSpend) * 100) : 0;

        let weekendSpend = 0;
        let weekdaySpend = 0;
        for (const t of monthTx) {
          if (!(t.dt instanceof Date) || Number.isNaN(t.dt.getTime())) continue;
          const day = t.dt.getDay();
          if (day === 0 || day === 6) weekendSpend += t.amount;
          else weekdaySpend += t.amount;
        }

        const nextInsights = [] as typeof insights;
        if (topMonthCategoryLabel) {
          nextInsights.push({
            type: "warning",
            message: `${topMonthCategoryLabel} accounts for ${topMonthShare}% of this month's spend`,
            icon: topMonthCategoryLabel === "Food" ? Utensils : ShoppingBag,
          });
        }
        if (microTx.length > 0) {
          nextInsights.push({
            type: "info",
            message: `${microTx.length} micro-spends recorded this month`,
            icon: Coins,
          });
        }
        if (cancelledAmount > 0) {
          nextInsights.push({
            type: "success",
            message: `You saved ₹${cancelledAmount.toLocaleString('en-IN')} by cancelling nudges`,
            icon: Target,
          });
        }
        if (weekendSpend > weekdaySpend) {
          nextInsights.push({
            type: "warning",
            message: "Weekend spending is higher than weekdays",
            icon: Calendar,
          });
        }
        if (nextInsights.length === 0) {
          nextInsights.push({
            type: "info",
            message: "Keep tracking your spending to unlock more insights.",
            icon: TrendingUp,
          });
        }
        setInsightItems(nextInsights);

        const microTemplate = new Map<string, { range: string; food: number; shopping: number; travel: number; entertainment: number; bills: number }>();
        for (const r of ranges) {
          microTemplate.set(r.key, { range: r.key, food: 0, shopping: 0, travel: 0, entertainment: 0, bills: 0 });
        }

        for (const t of microTx) {
          const rk = findRange(t.amount);
          if (!rk) continue;
          const row = microTemplate.get(rk);
          if (!row) continue;

          const cat = String(t.derivedCategory || "").toLowerCase();
          if (cat === "food") row.food += 1;
          else if (cat === "shopping") row.shopping += 1;
          else if (cat === "travel") row.travel += 1;
          else if (cat === "entertainment") row.entertainment += 1;
          else if (cat === "bills") row.bills += 1;
        }

        setMicroByCategory(ranges.map((r) => microTemplate.get(r.key)!).filter(Boolean));
      } catch (e) {
        console.error("Failed to load reports", e);
        setWeekly({ totalSpend: 0, topCategory: "-", topMerchant: "-", avgMicroSpends: 0, comparison: 0 });
        setMonthly({ budgetCompliance: 0, overspendCategories: [], savingsRate: 0, trend: 0 });
        setMicroByCategory(microSpendByCategoryData.map((r) => ({ ...r, food: 0, shopping: 0, travel: 0, entertainment: 0, bills: 0 })));
        setWeeklyComparison(weeklyComparisonData.map((r) => ({ ...r, thisMonth: 0, lastMonth: 0 })));
        setBudgetVsActual(monthlyTrendData.map((r) => ({ ...r, actual: 0 })));
        setInsightItems([]);
        setSavedAmount(0);
      }
    });

    return () => unsub();
  }, []);

  const getWeeksAgo = (weeks: number) => {
    const now = new Date();
    const start = getWeekStart(now);
    start.setDate(start.getDate() - weeks * 7);
    const end = new Date(start);
    end.setDate(end.getDate() + 6);
    return { start, end };
  };

  const getWeekKey = (date: Date) => {
    const now = new Date();
    const start = getWeekStart(now);
    const weekNumber = Math.ceil((date.getTime() - start.getTime()) / (7 * 24 * 60 * 60 * 1000));
    return `${weekNumber}`;
  };

  const getWeekStart = (date: Date) => {
    const day = date.getDay();
    const diff = (day < 1 ? (7 - day) : (1 - day)) * 24 * 60 * 60 * 1000;
    return new Date(date.getTime() - diff);
  };

  const getMicroSpendThreshold = async (uid: string) => {
    try {
      const budgetDoc = await getDoc(doc(db, "budgets", uid));
      const budgetData = budgetDoc.exists() ? budgetDoc.data() : {};
      const microCategories = budgetData.microCategories || [];
      const thresholds = new Map<string, number>();
      microCategories.forEach((cat: any) => {
        thresholds.set(cat.name, cat.threshold);
      });
      return thresholds;
    } catch {
      return new Map<string, number>();
    }
  };

  const triggerCronJob = async () => {
    setCronLoading(true);
    try {
      const user = auth.currentUser;
      if (!user) {
        alert("Please sign in to trigger cron job.");
        return;
      }
      const token = await printTokenInConsole();
      const uid = user.uid;
      const microThresholds = await getMicroSpendThreshold(uid);
      const allTxQuery = query(collection(db, "transactions"), where("userId", "==", uid));
      const allTxSnap = await getDocs(allTxQuery);
      console.log(`Fetched ${allTxSnap.size} transactions for user ${uid}`);
      const txByWeek = new Map<number, any[]>();
      const now = new Date();
      allTxSnap.forEach((docSnap) => {
        const d = docSnap.data();
        const amount = Number(d.amount) || 0;
        const merchant = d.merchant || d.receiver || "Unknown";
        const category = d.category || "Other";
        const derivedCategory = categorizeMerchant(merchant, category);
        const txDate = d.date?.toDate ? d.date.toDate() : (typeof d.date === "string" ? new Date(d.date) : null);
        if (!txDate || Number.isNaN(txDate.getTime())) return;
        const weeksDiff = Math.floor((now.getTime() - txDate.getTime()) / (7 * 24 * 60 * 60 * 1000));
        const arr = txByWeek.get(weeksDiff) || [];
        arr.push({ amount, derivedCategory, merchant });
        txByWeek.set(weeksDiff, arr);
      });
      const weeksToConsider = txByWeek.size || 1;
      console.log(`Actual weeks with transactions: ${weeksToConsider}`);
      const weeksData = [];
      let totalAmount = 0;
      let totalMicroAmount = 0;
      let highestAmount = 0;
      const categoryTotals = new Map<string, number>();
      const merchantTotals = new Map<string, number>();
      // Micro-spend definition: ₹10-99 (same as Micro-Spend Analysis by Category)
      const isMicroSpend = (amt: number) => amt >= 10 && amt <= 99;
      for (const [weekIdx, txs] of txByWeek.entries()) {
        let weekTotal = 0;
        let weekMicro = 0;
        let weekHighest = 0;
        txs.forEach((t) => {
          weekTotal += t.amount;
          weekHighest = Math.max(weekHighest, t.amount);
          categoryTotals.set(t.derivedCategory, (categoryTotals.get(t.derivedCategory) || 0) + t.amount);
          merchantTotals.set(t.merchant, (merchantTotals.get(t.merchant) || 0) + t.amount);
          if (isMicroSpend(t.amount)) {
            weekMicro += t.amount;
          }
        });
        weeksData.push({ week: weekIdx + 1, total: weekTotal, micro: weekMicro, highest: weekHighest });
        totalAmount += weekTotal;
        totalMicroAmount += weekMicro;
        highestAmount = Math.max(highestAmount, weekHighest);
        console.log(`Week ${weekIdx + 1} totals: total=${weekTotal}, micro=${weekMicro}, highest=${weekHighest}`);
      }
      console.log("Aggregates before API:", { totalAmount, totalMicroAmount, highestAmount });
      const topCategory = [...categoryTotals.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] || "other";
      const payload = {
        no_of_weeks: weeksToConsider,
        weeks_total_amount: totalAmount,
        weeks_micro_amount: totalMicroAmount,
        weeks_highest_amount: highestAmount,
        weeks_top_category: topCategory,
      };
      console.log("Sending payload:", payload);
      console.log("Using token (first 20 chars):", token.substring(0, 20) + "...");
      const res = await fetch("https://backendservice-pysa.onrender.com/predict-weekly-spend", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${token}`,
        },
        body: JSON.stringify(payload),
      });
      console.log("API response status:", res.status, res.statusText);
      if (!res.ok) {
        const errorText = await res.text();
        console.error("API error response body:", errorText);
        throw new Error(`API error: ${res.status} - ${errorText}`);
      }
      const apiResult = await res.json();
      console.log("API response data:", apiResult);
      const reportData = {
        payload,
        apiResult,
        weeksData,
        categoryTotals: Object.fromEntries(categoryTotals),
        merchantTotals: Object.fromEntries(merchantTotals),
        topCategory,
        topMerchant: [...merchantTotals.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] || "Unknown",
      };
      console.log("Setting cronReport:", reportData);
      setCronReport(reportData);
    } catch (e) {
      console.error("Cron job failed", e);
      if (e instanceof Error) {
        console.error("Error message:", e.message);
        console.error("Error stack:", e.stack);
      }
      alert(`Failed to trigger cron job: ${e instanceof Error ? e.message : String(e)}. See console for details.`);
    } finally {
      setCronLoading(false);
    }
  };

  const downloadCronReportPDF = async () => {
    if (!cronReport) return;
    const element = document.getElementById('cron-report-section');
    if (!element) {
      alert('Report section not found.');
      return;
    }
    try {
      const canvas = await html2canvas(element, { scale: 2 });
      const imgData = canvas.toDataURL('image/png');
      const pdf = new jsPDF('p', 'mm', 'a4');
      const imgWidth = 210;
      const pageHeight = 297;
      const imgHeight = (canvas.height * imgWidth) / canvas.width;
      let heightLeft = imgHeight;
      let position = 0;
      pdf.addImage(imgData, 'PNG', 0, position, imgWidth, imgHeight);
      heightLeft -= pageHeight;
      while (heightLeft >= 0) {
        position = heightLeft - imgHeight;
        pdf.addPage();
        pdf.addImage(imgData, 'PNG', 0, position, imgWidth, imgHeight);
        heightLeft -= pageHeight;
      }
      pdf.save(`spend-guardian-report-${new Date().toISOString().slice(0, 10)}.pdf`);
    } catch (e) {
      console.error('PDF generation failed', e);
      alert('Failed to generate PDF. See console for details.');
    }
  };

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Weekly Summary */}
      <div className="space-y-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <h2 className="text-xl font-bold text-foreground">Weekly Summary</h2>
            <p className="text-sm text-muted-foreground">Jan 15 - Jan 21, 2024</p>
          </div>
          <div className="flex gap-2">
            <Button className="gradient-primary text-white rounded-xl font-semibold" onClick={triggerCronJob} disabled={cronLoading}>
              <Play className="h-4 w-4 mr-2" />
              {cronLoading ? "Running..." : "Trigger Cron Job"}
            </Button>
            <Button className="gradient-primary text-white rounded-xl font-semibold">
              <Download className="h-4 w-4 mr-2" />
              Download Weekly PDF
            </Button>
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <KPICard
            title="Total Weekly Spend"
            value={weekly.totalSpend}
            icon={TrendingDown}
            trend={weekly.comparison}
            trendLabel="vs last week"
          />
          <div className="card-brutal p-5">
            <p className="text-sm text-muted-foreground mb-1">Top Category</p>
            <p className="text-xl font-bold text-foreground">{weekly.topCategory}</p>
            <div className="mt-2">
              <Badge variant="warning">45% of spend</Badge>
            </div>
          </div>
          <div className="card-brutal p-5">
            <p className="text-sm text-muted-foreground mb-1">Top Merchant</p>
            <p className="text-xl font-bold text-foreground">{weekly.topMerchant}</p>
            <div className="mt-2">
              <Badge>12 transactions</Badge>
            </div>
          </div>
          <div className="card-brutal p-5">
            <p className="text-sm text-muted-foreground mb-1">Avg Micro-Spends/Day</p>
            <p className="text-xl font-bold text-foreground">{weekly.avgMicroSpends}</p>
            <p className="text-xs text-muted-foreground mt-2">₹49 average value</p>
          </div>
        </div>
      </div>

      {/* Micro-Spend Category Analysis - NEW FEATURE */}
      <div className="card-brutal p-6 space-y-4">
        <div className="flex items-center gap-3">
          <div className="h-10 w-10 rounded-xl bg-gradient-to-br from-purple-500 to-pink-500 flex items-center justify-center">
            <Coins className="h-5 w-5 text-white" />
          </div>
          <div>
            <h3 className="text-lg font-bold text-foreground">Micro-Spend Analysis by Category</h3>
            <p className="text-sm text-muted-foreground">Transaction frequency in each spending range (₹10-99)</p>
          </div>
        </div>
        
        <div className="h-80">
          <ResponsiveContainer width="100%" height="100%">
            <BarChart data={microByCategory} margin={{ top: 20, right: 30, left: 0, bottom: 5 }}>
              <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
              <XAxis 
                dataKey="range" 
                stroke="hsl(var(--muted-foreground))" 
                fontSize={12}
                fontWeight={600}
              />
              <YAxis 
                stroke="hsl(var(--muted-foreground))" 
                fontSize={12} 
                tickFormatter={(v) => `${v}`}
                label={{ value: 'Transactions', angle: -90, position: 'insideLeft', fontSize: 11 }}
              />
              <Tooltip 
                contentStyle={{ 
                  backgroundColor: 'hsl(var(--card))',
                  border: '2px solid hsl(var(--border))',
                  borderRadius: '12px',
                  fontWeight: 500
                }}
                formatter={(value: number, name: string) => [`${value} txns`, name.charAt(0).toUpperCase() + name.slice(1)]}
              />
              <Legend 
                wrapperStyle={{ paddingTop: '16px' }}
                formatter={(value) => <span className="text-sm font-medium capitalize">{value}</span>}
              />
              <Bar dataKey="food" name="Food" fill={MICRO_COLORS.food} radius={[4, 4, 0, 0]} />
              <Bar dataKey="shopping" name="Shopping" fill={MICRO_COLORS.shopping} radius={[4, 4, 0, 0]} />
              <Bar dataKey="travel" name="Travel" fill={MICRO_COLORS.travel} radius={[4, 4, 0, 0]} />
              <Bar dataKey="entertainment" name="Entertainment" fill={MICRO_COLORS.entertainment} radius={[4, 4, 0, 0]} />
              <Bar dataKey="bills" name="Bills" fill={MICRO_COLORS.bills} radius={[4, 4, 0, 0]} />
            </BarChart>
          </ResponsiveContainer>
        </div>

        {/* Summary cards for micro-spend ranges */}
        <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3 pt-4 border-t border-border">
          {microByCategory.map((range) => {
            const total = range.food + range.shopping + range.travel + range.entertainment + range.bills;
            return (
              <div key={range.range} className="text-center p-3 bg-secondary/50 rounded-xl">
                <p className="text-xs text-muted-foreground">{range.range}</p>
                <p className="text-lg font-bold text-foreground">{total}</p>
                <p className="text-[10px] text-muted-foreground">transactions</p>
              </div>
            );
          })}
        </div>
      </div>

      {/* Monthly Summary */}
      <div className="space-y-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <h2 className="text-xl font-bold text-foreground">Monthly Summary</h2>
            <p className="text-sm text-muted-foreground">January 2024</p>
          </div>
          <Button variant="outline" className="rounded-xl border-2">
            <Download className="h-4 w-4 mr-2" />
            Download Monthly PDF
          </Button>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <div className="card-brutal p-5">
            <div className="flex items-center justify-between mb-2">
              <p className="text-sm text-muted-foreground">Budget Compliance</p>
              <Target className="h-5 w-5 text-primary" />
            </div>
            <p className="text-3xl font-bold text-foreground">{monthly.budgetCompliance}%</p>
            <div className="mt-3 h-3 bg-secondary rounded-full overflow-hidden">
              <div 
                className="h-full gradient-primary rounded-full transition-all"
                style={{ width: `${monthly.budgetCompliance}%` }}
              />
            </div>
          </div>
          <div className="card-brutal p-5">
            <p className="text-sm text-muted-foreground mb-2">Overspend Categories</p>
            <div className="space-y-2">
              {monthly.overspendCategories.map((cat) => (
                <Badge key={cat} variant="destructive" className="mr-2">{cat}</Badge>
              ))}
            </div>
          </div>
          <div className="card-brutal p-5">
            <p className="text-sm text-muted-foreground mb-1">Savings Rate</p>
            <p className="text-3xl font-bold text-success">{monthly.savingsRate}%</p>
            <p className="text-xs text-muted-foreground mt-2">₹{savedAmount.toLocaleString('en-IN')} saved this month</p>
          </div>
          <div className="card-brutal p-5">
            <p className="text-sm text-muted-foreground mb-1">Monthly Trend</p>
            <div className="flex items-center gap-2">
              <TrendingUp className="h-6 w-6 text-success" />
              <p className="text-3xl font-bold text-success">+{monthly.trend}%</p>
            </div>
            <p className="text-xs text-muted-foreground mt-2">Improvement vs last month</p>
          </div>
        </div>
      </div>

      {/* Charts */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="card-brutal p-5">
          <h3 className="text-base font-bold text-foreground mb-4">Weekly Comparison</h3>
          <div className="h-64">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={weeklyComparison}>
                <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                <XAxis dataKey="week" stroke="hsl(var(--muted-foreground))" fontSize={12} />
                <YAxis stroke="hsl(var(--muted-foreground))" fontSize={12} tickFormatter={(v) => `₹${(v/1000).toFixed(0)}k`} />
                <Tooltip 
                  contentStyle={{ 
                    backgroundColor: 'hsl(var(--card))',
                    border: '2px solid hsl(var(--border))',
                    borderRadius: '12px'
                  }}
                  formatter={(value: number) => [`₹${value.toLocaleString('en-IN')}`, '']}
                />
                <Bar dataKey="thisMonth" name="This Month" fill="hsl(var(--primary))" radius={[6, 6, 0, 0]} />
                <Bar dataKey="lastMonth" name="Last Month" fill="hsl(var(--muted))" radius={[6, 6, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="card-brutal p-5">
          <h3 className="text-base font-bold text-foreground mb-4">Budget vs Actual</h3>
          <div className="h-64">
            <ResponsiveContainer width="100%" height="100%">
              <LineChart data={budgetVsActual}>
                <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                <XAxis dataKey="month" stroke="hsl(var(--muted-foreground))" fontSize={12} />
                <YAxis stroke="hsl(var(--muted-foreground))" fontSize={12} tickFormatter={(v) => `₹${(v/1000).toFixed(0)}k`} />
                <Tooltip 
                  contentStyle={{ 
                    backgroundColor: 'hsl(var(--card))',
                    border: '2px solid hsl(var(--border))',
                    borderRadius: '12px'
                  }}
                  formatter={(value: number) => [`₹${value.toLocaleString('en-IN')}`, '']}
                />
                <Line type="monotone" dataKey="budget" name="Budget" stroke="hsl(var(--muted-foreground))" strokeDasharray="5 5" strokeWidth={2} dot={false} />
                <Line type="monotone" dataKey="actual" name="Actual" stroke="hsl(var(--primary))" strokeWidth={3} dot={{ fill: 'hsl(var(--primary))' }} />
              </LineChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>

      {/* Cron Job Report */}
      {cronReport && (
        <div className="card-brutal p-6 space-y-6" id="cron-report-section">
          <div className="flex items-center justify-between">
            <div>
              <h3 className="text-xl font-bold text-foreground">Spend Analytics & Predictions Report</h3>
              <p className="text-sm text-muted-foreground">Based on the last {cronReport.payload.no_of_weeks} week{cronReport.payload.no_of_weeks > 1 ? 's' : ''} of your transactions</p>
            </div>
            <Button size="sm" onClick={downloadCronReportPDF}>
              <Download className="h-4 w-4 mr-2" />
              Download Report PDF
            </Button>
          </div>
          <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
            <KPICard title="Predicted Weekly Spend" value={`₹${cronReport.apiResult.predicted_weekly_spend.toFixed(0)}`} icon={TrendingUp} />
            <KPICard title="Estimated Monthly Spend" value={`₹${cronReport.apiResult.estimated_monthly_spend.toFixed(0)}`} icon={TrendingUp} />
            <KPICard title="Monthly Budget" value={`₹${cronReport.apiResult.monthly_budget}`} icon={Target} />
            <KPICard title="Budget Impact %" value={`${cronReport.apiResult.budget_impact_percent.toFixed(1)}%`} icon={Coins} />
          </div>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div>
              <h4 className="text-lg font-semibold text-foreground mb-4">Weekly Spend Trend (Last {cronReport.payload.no_of_weeks} Weeks)</h4>
              <ResponsiveContainer width="100%" height={250}>
                <LineChart data={cronReport.weeksData}>
                  <CartesianGrid strokeDasharray="3 3" />
                  <XAxis dataKey="week" />
                  <YAxis />
                  <Tooltip />
                  <Line type="monotone" dataKey="total" stroke="hsl(var(--primary))" strokeWidth={2} />
                  <Line type="monotone" dataKey="micro" stroke="hsl(var(--warning))" strokeWidth={2} />
                </LineChart>
              </ResponsiveContainer>
            </div>
            <div>
              <h4 className="text-lg font-semibold text-foreground mb-4">Category Spend</h4>
              <ResponsiveContainer width="100%" height={250}>
                <BarChart data={Object.entries(cronReport.categoryTotals).map(([cat, val]) => ({ category: cat, amount: val }))}>
                  <CartesianGrid strokeDasharray="3 3" />
                  <XAxis dataKey="category" />
                  <YAxis />
                  <Tooltip />
                  <Bar dataKey="amount" fill="hsl(var(--primary))" />
                </BarChart>
              </ResponsiveContainer>
            </div>
          </div>
          <div className="bg-secondary/30 rounded-xl p-4">
            <h4 className="text-md font-semibold text-foreground mb-2">Summary</h4>
            <ul className="text-sm text-muted-foreground space-y-1">
              <li>• Total spend (last {cronReport.payload.no_of_weeks} weeks): ₹{cronReport.payload.weeks_total_amount}</li>
              <li>• Micro spends: ₹{cronReport.payload.weeks_micro_amount}</li>
              <li>• Highest payment: ₹{cronReport.payload.weeks_highest_amount}</li>
              <li>• Top category: {cronReport.topCategory}</li>
              <li>• Top merchant: {cronReport.topMerchant}</li>
            </ul>
          </div>
        </div>
      )}

      {/* Insights */}
      <div className="card-brutal p-6">
        <h3 className="text-lg font-bold text-foreground mb-4">Key Insights</h3>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {insightItems.map((insight, i) => (
            <div 
              key={i}
              className={`flex items-start gap-3 p-4 rounded-xl border-2 ${
                insight.type === 'warning' 
                  ? 'bg-warning/5 border-warning/20' 
                  : insight.type === 'success'
                  ? 'bg-success/5 border-success/20'
                  : 'bg-info/5 border-info/20'
              }`}
            >
              <insight.icon className={`h-5 w-5 mt-0.5 ${
                insight.type === 'warning' 
                  ? 'text-warning' 
                  : insight.type === 'success'
                  ? 'text-success'
                  : 'text-info'
              }`} />
              <p className="text-sm font-medium text-foreground">{insight.message}</p>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
