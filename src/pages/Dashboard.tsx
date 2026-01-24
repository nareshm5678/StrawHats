import { useEffect, useState } from "react";
import { 
  Wallet, 
  PiggyBank, 
  Utensils, 
  Coins, 
  Ban, 
  TrendingUp,
  Eye,
  AlertTriangle,
  Clock,
  Zap
} from "lucide-react";
import { KPICard } from "@/components/ui/KPICard";
import { Badge } from "@/components/ui/StatusBadge";
import { Modal } from "@/components/ui/Modal";
import { Button } from "@/components/ui/button";
import { MonthlyTrendChart } from "@/components/charts/MonthlyTrendChart";
import { CategoryPieChart } from "@/components/charts/CategoryPieChart";
import { TopMerchantsChart } from "@/components/charts/TopMerchantsChart";
import {
  kpiData,
  transactions,
  nudges,
  monthlyTrendData,
  categoryData,
  topMerchantsData,
  microSpendCategories,
} from "@/data/mockData";
import { auth, db } from "@/firebase/firebase";
import { onAuthStateChanged } from "firebase/auth";
import {
  collection,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  where,
  writeBatch,
} from "firebase/firestore";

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

const normalizeNudgeType = (value?: string) => {
  if (!value) return "";
  const trimmed = String(value).trim();
  const lower = trimmed.toLowerCase();
  if (lower === "duplicate" || lower === "duplicate_payment") return "DUPLICATE_PAYMENT";
  if (lower === "monthly_budget" || lower === "month_budget") return "MONTHLY_BUDGET";
  if (lower === "micro" || lower === "micro_spend") return "MICRO_SPEND";
  if (lower === "food" || lower === "food_repeat") return "FOOD_REPEAT";
  if (lower === "budget" || lower === "budget_limit") return "BUDGET_LIMIT";
  return trimmed.toUpperCase();
};

export default function Dashboard() {
  type Transaction = (typeof transactions)[number];
  type Nudge = (typeof nudges)[number] & { typeOfNudge?: string };

  const SEED_USER_ID = "LW03WNDOujazMNgw31Xktpjt2YK2";

  const [selectedTransaction, setSelectedTransaction] = useState<Transaction | null>(null);
  const [userName, setUserName] = useState("User");
  const [txData, setTxData] = useState<Transaction[]>(transactions);
  const [kpis, setKpis] = useState(kpiData);
  const [smartNudges, setSmartNudges] = useState<Nudge[]>(nudges);
  const [monthlyTrend, setMonthlyTrend] = useState(monthlyTrendData);
  const [categorySplit, setCategorySplit] = useState(categoryData);
  const [topMerchants, setTopMerchants] = useState(topMerchantsData);
  const [todaySpent, setTodaySpent] = useState<number>(1250);
  const [monthlyBudget, setMonthlyBudget] = useState(0);
  const [budgetRemaining, setBudgetRemaining] = useState(0);

  const [isSeeding, setIsSeeding] = useState(false);
  const [refreshKey, setRefreshKey] = useState(0);

  useEffect(() => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") {
      setUserName("Demo User");
      setTxData(transactions);
      setKpis(kpiData);
      setSmartNudges(nudges);
      setMonthlyTrend(monthlyTrendData);
      setCategorySplit(categoryData);
      setTopMerchants(topMerchantsData);
      setTodaySpent(1250);
      setMonthlyBudget(0);
      setBudgetRemaining(kpiData.remainingBudget);
      return;
    }

    setTxData([]);
    setSmartNudges([]);
    setMonthlyTrend([]);
    setCategorySplit([]);
    setTopMerchants([]);
    setTodaySpent(0);
    setMonthlyBudget(0);
    setBudgetRemaining(0);

    const unsub = onAuthStateChanged(auth, async (user) => {
      if (!user) {
        setUserName("User");
        setTxData([]);
        setSmartNudges([]);
        setMonthlyTrend([]);
        setCategorySplit([]);
        setTopMerchants([]);
        setTodaySpent(0);
        setMonthlyBudget(0);
        setBudgetRemaining(0);
        return;
      }

      const email = user.email || "";
      const inferredName = email ? email.split("@")[0] : "User";
      const display = (user.displayName || inferredName || "User").trim();
      setUserName(display.charAt(0).toUpperCase() + display.slice(1));

      try {
        const q = query(collection(db, "transactions"), where("userId", "==", user.uid));
        const snapshot = await getDocs(q);
        const rawTx = snapshot.docs.map((docSnap) => {
          const data: any = docSnap.data();
          const dt: Date | null = data.date?.toDate
            ? data.date.toDate()
            : (typeof data.date === "string" ? new Date(data.date) : null);
          const amount = Number(data.amount) || 0;
          const merchant = data.merchant || data.receiver || "Unknown";
          const category = data.category || "Other";
          return {
            id: docSnap.id,
            dt,
            amount,
            merchant,
            category,
            derivedCategory: categorizeMerchant(merchant, category),
            warning: data.warning || null,
            status: data.status || "Success",
          };
        });

        const docs: Transaction[] = rawTx.map((t) => ({
          id: t.id,
          date: t.dt instanceof Date && !Number.isNaN(t.dt.getTime())
            ? t.dt.toISOString().slice(0, 10)
            : "",
          merchant: t.merchant,
          category: t.category,
          amount: t.amount,
          warning: t.warning,
          status: t.status,
        }));

        setTxData(docs);

        const now = new Date();
        const todayKey = now.toISOString().slice(0, 10);
        const month = now.getMonth();
        const year = now.getFullYear();

        const totalSpent = rawTx.reduce((sum, t) => sum + t.amount, 0);
        const todaySpend = rawTx
          .filter((t) => t.dt instanceof Date && !Number.isNaN(t.dt.getTime()) && t.dt.toISOString().slice(0, 10) === todayKey)
          .reduce((sum, t) => sum + t.amount, 0);

        const weekAgo = new Date(now);
        weekAgo.setDate(weekAgo.getDate() - 7);
        const foodWeek = rawTx
          .filter((t) => t.derivedCategory === "Food" && t.dt instanceof Date && !Number.isNaN(t.dt.getTime()) && t.dt >= weekAgo)
          .reduce((sum, t) => sum + t.amount, 0);

        const microTx = rawTx.filter((t) => t.amount > 0 && t.amount < 100);

        const budgetSnap = await getDoc(doc(db, "budgets", user.uid));
        const budgetData: any = budgetSnap.exists() ? budgetSnap.data() : null;
        const monthlyBudget = typeof budgetData?.monthlyBudget === "number" ? budgetData.monthlyBudget : 0;
        const monthSpend = rawTx
          .filter((t) => t.dt instanceof Date && !Number.isNaN(t.dt.getTime()) && t.dt.getMonth() === month && t.dt.getFullYear() === year)
          .reduce((sum, t) => sum + t.amount, 0);
        const remainingBudget = monthlyBudget > 0 ? Math.max(0, monthlyBudget - monthSpend) : 0;

        setTodaySpent(todaySpend);
        setMonthlyBudget(monthlyBudget);
        setBudgetRemaining(remainingBudget);
        setKpis({
          totalSpent,
          remainingBudget,
          foodSpendWeek: foodWeek,
          microSpendsCount: microTx.length,
          microSpendsTotal: microTx.reduce((sum, t) => sum + t.amount, 0),
          duplicatesPrevented: 0,
        });

        const monthLabels = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        const monthBuckets = new Map<string, number>();
        for (let i = 5; i >= 0; i--) {
          const d = new Date(year, month - i, 1);
          const key = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}`;
          monthBuckets.set(key, 0);
        }

        for (const t of rawTx) {
          if (!(t.dt instanceof Date) || Number.isNaN(t.dt.getTime())) continue;
          const key = `${t.dt.getFullYear()}-${String(t.dt.getMonth() + 1).padStart(2, "0")}`;
          if (monthBuckets.has(key)) monthBuckets.set(key, (monthBuckets.get(key) || 0) + t.amount);
        }

        const monthlySeries = [...monthBuckets.entries()].map(([key, amount]) => {
          const m = Number(key.split("-")[1]) - 1;
          return { month: monthLabels[m] || key, amount };
        });

        const colorMap: Record<string, string> = {
          Food: "#f97316",
          Shopping: "#8b5cf6",
          Travel: "#06b6d4",
          Bills: "#22c55e",
          Entertainment: "#ec4899",
          Transfer: "#94a3b8",
          Other: "#64748b",
        };

        const categoryTotals = new Map<string, number>();
        for (const t of rawTx) {
          if (!(t.dt instanceof Date) || Number.isNaN(t.dt.getTime())) continue;
          if (t.dt.getMonth() !== month || t.dt.getFullYear() !== year) continue;
          categoryTotals.set(t.derivedCategory, (categoryTotals.get(t.derivedCategory) || 0) + t.amount);
        }

        const categorySeries = [...categoryTotals.entries()]
          .sort((a, b) => b[1] - a[1])
          .slice(0, 8)
          .map(([name, value]) => ({ name, value, color: colorMap[name] || "#64748b" }));

        const merchantTotals = new Map<string, number>();
        for (const t of rawTx) {
          merchantTotals.set(t.merchant, (merchantTotals.get(t.merchant) || 0) + t.amount);
        }
        const merchantsSeries = [...merchantTotals.entries()]
          .sort((a, b) => b[1] - a[1])
          .slice(0, 6)
          .map(([merchant, amount]) => ({ merchant, amount }));

        setMonthlyTrend(monthlySeries);
        setCategorySplit(categorySeries);
        setTopMerchants(merchantsSeries);

        const nudgesQ = query(collection(db, "nudges"), where("userId", "==", user.uid));
        const nudgesSnap = await getDocs(nudgesQ);
        const nudgeDocs = nudgesSnap.docs
          .map((docSnap) => {
            const data: any = docSnap.data();
            const created = data.createdAt?.toDate ? data.createdAt.toDate() : null;
            const ts = created instanceof Date && !Number.isNaN(created.getTime())
              ? created.toLocaleString("en-IN")
              : (data.timestamp || "");
            return {
              id: docSnap.id,
              message: data.message || "",
              timestamp: ts,
              severity: data.severity || "Low",
              typeOfNudge: normalizeNudgeType(data.type || data.type_of_nudge || data.typeOfNudge || data.trigger),
            };
          });
        const duplicateCount = nudgeDocs.filter((nudge) => nudge.typeOfNudge === "DUPLICATE_PAYMENT").length;
        setSmartNudges(
          nudgeDocs
            .sort((a, b) => (b.timestamp || "").localeCompare(a.timestamp || ""))
            .slice(0, 6)
        );
        setKpis((prev) => ({ ...prev, duplicatesPrevented: duplicateCount }));
      } catch (e) {
        console.error("Failed to load dashboard transactions", e);
        setTxData([]);
        setSmartNudges([]);
      }
    });

    return () => unsub();
  }, [refreshKey]);

  const handleSeedSampleData = async () => {
    const mode = localStorage.getItem("spendguard_mode");
    if (mode === "demo") return;

    if (!auth.currentUser?.uid) {
      alert("Please sign in first.");
      return;
    }

    if (auth.currentUser.uid !== SEED_USER_ID) {
      alert(`Please sign in as ${SEED_USER_ID} before seeding data.`);
      return;
    }

    setIsSeeding(true);
    try {
      const uid = SEED_USER_ID;
      const batch = writeBatch(db);
      const now = new Date();

      batch.set(
        doc(db, "users", uid),
        {
          email: auth.currentUser.email || `seeded-${uid}@spendguard.dev`,
          plan: "free",
          emailNotifications: true,
          pushNotifications: true,
          weeklyDigest: true,
          createdAt: serverTimestamp(),
          updatedAt: serverTimestamp(),
        },
        { merge: true }
      );

      const mkDate = (monthOffset: number, day: number, hour: number) => {
        const d = new Date(now.getFullYear(), now.getMonth() + monthOffset, day, hour, 15, 0, 0);
        return d;
      };

      const txSeed = [
        { id: `${uid}_tx_1`, amount: 450, merchant: "Swiggy", receiver: "Swiggy", category: "Food", warning: "food_repeat", status: "Success", date: mkDate(0, 20, 20) },
        { id: `${uid}_tx_2`, amount: 2999, merchant: "Amazon", receiver: "Amazon", category: "Shopping", warning: null, status: "Success", date: mkDate(0, 19, 14) },
        { id: `${uid}_tx_3`, amount: 49, merchant: "Tea Stall", receiver: "Tea Stall", category: "Food", warning: "micro_spend", status: "Success", date: mkDate(0, 18, 10) },
        { id: `${uid}_tx_4`, amount: 649, merchant: "Netflix", receiver: "Netflix", category: "Entertainment", warning: null, status: "Success", date: mkDate(0, 17, 22) },
        { id: `${uid}_tx_5`, amount: 1850, merchant: "Electricity Bill", receiver: "Electricity Bill", category: "Bills", warning: null, status: "Success", date: mkDate(0, 16, 9) },
        { id: `${uid}_tx_6`, amount: 1000, merchant: "Paytm Transfer", receiver: "Paytm Transfer", category: "Transfer", warning: "duplicate", status: "Success", date: mkDate(0, 15, 12) },
        { id: `${uid}_tx_7`, amount: 520, merchant: "Zomato", receiver: "Zomato", category: "Food", warning: null, status: "Success", date: mkDate(-1, 22, 21) },
        { id: `${uid}_tx_8`, amount: 245, merchant: "Uber", receiver: "Uber", category: "Travel", warning: null, status: "Success", date: mkDate(-2, 12, 8) },
        { id: `${uid}_tx_9`, amount: 5499, merchant: "Flipkart", receiver: "Flipkart", category: "Shopping", warning: "big_payment", status: "Success", date: mkDate(-3, 9, 19) },
      ];

      for (const t of txSeed) {
        batch.set(doc(db, "transactions", t.id), {
          userId: uid,
          amount: String(t.amount),
          merchant: t.merchant,
          receiver: t.receiver,
          category: t.category,
          warning: t.warning,
          status: t.status,
          date: t.date,
          createdAt: serverTimestamp(),
          updatedAt: serverTimestamp(),
        });
      }

      batch.set(doc(db, "budgets", uid), {
        userId: uid,
        monthlyBudget: 70000,
        weeklyFoodLimit: 5000,
        shoppingMonthlyLimit: 15000,
        bigPaymentThreshold: 5000,
        duplicateWindowMinutes: 60,
        coolingTimerSeconds: 10,
        enableBudgetWarning: true,
        enableFoodRepeatWarning: true,
        enableMicroSpendReminders: true,
        enableDuplicateShield: true,
        enableGhostMoney: false,
        enableSpendingWrapped: true,
        microCategories: microSpendCategories,
        updatedAt: serverTimestamp(),
        createdAt: serverTimestamp(),
      }, { merge: true });

      const nudgesSeed = [
        { id: `${uid}_nudge_1`, message: "Monthly budget 85% utilized", severity: "High", trigger: "budget", action: "Proceed" },
        { id: `${uid}_nudge_2`, message: "Third food delivery today", severity: "Medium", trigger: "food", action: "Cancel" },
        { id: `${uid}_nudge_3`, message: "₹49 micro-spend detected", severity: "Low", trigger: "micro", action: "Proceed" },
        { id: `${uid}_nudge_4`, message: "Duplicate payment detected and blocked", severity: "High", trigger: "duplicate", action: "Cancel" },
      ];
      for (const n of nudgesSeed) {
        batch.set(doc(db, "nudges", n.id), {
          userId: uid,
          message: n.message,
          severity: n.severity,
          trigger: n.trigger,
          action: n.action,
          createdAt: serverTimestamp(),
        });
      }

      const expensesSeed = [
        { id: `${uid}_expense_1`, amount: 500, category: "Food", note: "Lunch with friends", date: now.toISOString().slice(0, 10) },
        { id: `${uid}_expense_2`, amount: 200, category: "Travel", note: "Auto rickshaw", date: now.toISOString().slice(0, 10) },
      ];
      for (const e of expensesSeed) {
        batch.set(doc(db, "manualExpenses", e.id), {
          userId: uid,
          amount: e.amount,
          category: e.category,
          note: e.note,
          date: e.date,
          createdAt: serverTimestamp(),
          updatedAt: serverTimestamp(),
        });
      }

      batch.set(doc(db, "challenges", `${uid}_challenge_1`), {
        userId: uid,
        title: "No Zomato for 3 Days",
        description: "Skip food delivery and cook at home",
        target: 3,
        progress: 1,
        unit: "days",
        reward: "badge",
        category: "Food",
        emoji: "🍳",
        endsAt: mkDate(0, now.getDate() + 2, 23),
        status: "active",
        streakDays: 2,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });

      batch.set(doc(db, "challenges", `${uid}_challenge_2`), {
        userId: uid,
        title: "Weekend Wallet Lock",
        description: "Spend less than ₹500 this weekend",
        target: 500,
        progress: 320,
        unit: "₹",
        reward: "scratch_card",
        category: "Budget",
        emoji: "🔒",
        endsAt: mkDate(0, now.getDate() + 4, 23),
        status: "active",
        streakDays: 4,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });

      batch.set(doc(db, "challenges", `${uid}_challenge_done_1`), {
        userId: uid,
        title: "Coffee Shop Detox",
        status: "completed",
        badge: "Caffeine Free ☕",
        savedAmount: 250,
        completedAt: serverTimestamp(),
        createdAt: serverTimestamp(),
      });

      batch.set(doc(db, "reports_weekly", `${uid}_weekly_1`), {
        userId: uid,
        totalSpend: 12450,
        createdAt: serverTimestamp(),
      });

      batch.set(doc(db, "reports_monthly", `${uid}_monthly_1`), {
        userId: uid,
        budgetCompliance: 78,
        createdAt: serverTimestamp(),
      });

      batch.set(doc(db, "wrapped_summary", `${uid}_wrapped_1`), {
        userId: uid,
        month: now.getMonth() + 1,
        year: now.getFullYear(),
        createdAt: serverTimestamp(),
      });

      batch.set(doc(db, "billingHistory", `${uid}_bill_1`), {
        userId: uid,
        plan: "Premium",
        amount: 199,
        status: "Paid",
        createdAt: serverTimestamp(),
      });

      await batch.commit();
      alert("Seeded sample data in Firestore for the specified userId.");
      setRefreshKey((k) => k + 1);
    } catch (e) {
      console.error("Failed to seed sample data", e);
      alert("Failed to seed sample data. Check Firestore permissions.");
    } finally {
      setIsSeeding(false);
    }
  };

  const getWarningBadge = (warning: string | null) => {
    if (!warning) return null;
    const warningLabels: Record<string, { label: string; variant: 'warning' | 'destructive' | 'info' }> = {
      food_repeat: { label: "Repeat Order", variant: "warning" },
      micro_spend: { label: "Micro Spend", variant: "info" },
      big_payment: { label: "Big Payment", variant: "destructive" },
      duplicate: { label: "Duplicate", variant: "destructive" },
    };
    const w = warningLabels[warning];
    return w ? <Badge variant={w.variant}>{w.label}</Badge> : null;
  };

  const getSeverityBadge = (severity: string) => {
    const variants: Record<string, 'destructive' | 'warning' | 'info'> = {
      High: 'destructive',
      Medium: 'warning',
      Low: 'info',
    };
    return <Badge variant={variants[severity] || 'default'}>{severity}</Badge>;
  };

  const isBudgetDepleted = monthlyBudget > 0 && budgetRemaining <= 0;
  const isBudgetLow = monthlyBudget > 0 && budgetRemaining > 0 && budgetRemaining <= monthlyBudget * 0.2;
  const overviewClass = isBudgetDepleted
    ? "bg-destructive text-white"
    : isBudgetLow
      ? "gradient-warning text-white"
      : "gradient-primary text-white";
  const overviewMessage = isBudgetDepleted
    ? "Monthly budget exhausted. Review your spending to avoid overshoot."
    : monthlyBudget > 0
      ? `₹${budgetRemaining.toLocaleString('en-IN')} left out of ₹${monthlyBudget.toLocaleString('en-IN')} this month.`
      : "Set a monthly budget to track your spending goals.";

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Welcome Banner */}
      <div className={`card-brutal p-6 ${overviewClass} relative overflow-hidden`}>
        <div className="absolute right-0 top-0 w-40 h-40 bg-white/10 rounded-full -mr-20 -mt-20" />
        <div className="absolute right-20 bottom-0 w-24 h-24 bg-white/5 rounded-full -mb-12" />
        <div className="relative z-10">
          <div className="flex items-center gap-2 mb-1">
            <Zap className="h-5 w-5" />
            <span className="text-sm font-medium text-white/80">Today's Overview</span>
          </div>
          <h2 className="text-2xl font-bold">Good afternoon, {userName}! 👋</h2>
          <p className="text-white/80 mt-1">You've spent ₹{todaySpent.toLocaleString('en-IN')} today.</p>
          <p className="text-white/80 mt-1">{overviewMessage}</p>
          <div className="mt-4">
            <Button
              onClick={handleSeedSampleData}
              disabled={isSeeding}
              variant="secondary"
              size="sm"
              className="rounded-xl"
            >
              {isSeeding ? "Seeding..." : "Seed Sample Data"}
            </Button>
          </div>
        </div>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-6 gap-4">
        <KPICard
          title="Total Spent"
          value={kpis.totalSpent}
          icon={Wallet}
          variant="primary"
          trend={-12}
          trendLabel="vs last month"
        />
        <KPICard
          title="Remaining Budget"
          value={kpis.remainingBudget}
          icon={PiggyBank}
          variant="success"
        />
        <KPICard
          title="Food This Week"
          value={kpis.foodSpendWeek}
          icon={Utensils}
          trend={8}
          trendLabel="vs last week"
        />
        <KPICard
          title="Micro-Spends"
          value={kpis.microSpendsCount}
          icon={Coins}
        />
        <KPICard
          title="Micro Total"
          value={kpis.microSpendsTotal}
          icon={TrendingUp}
          variant="warning"
        />
        <KPICard
          title="Duplicates Blocked"
          value={kpis.duplicatesPrevented}
          icon={Ban}
        />
      </div>

      {/* Charts Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <MonthlyTrendChart data={monthlyTrend} />
        <CategoryPieChart data={categorySplit} />
        <TopMerchantsChart data={topMerchants} />
      </div>

      {/* Transactions and Nudges */}
      <div className="grid grid-cols-1 xl:grid-cols-3 gap-6">
        {/* Recent Transactions */}
        <div className="xl:col-span-2 card-brutal overflow-hidden">
          <div className="px-5 py-4 border-b border-border flex items-center justify-between">
            <h3 className="text-base font-bold text-foreground">Recent Transactions</h3>
            <Button variant="ghost" size="sm" className="text-primary font-semibold">
              View All
            </Button>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="border-b border-border bg-secondary/30">
                  <th className="px-5 py-3 text-left text-xs font-bold text-muted-foreground uppercase tracking-wide">Date</th>
                  <th className="px-5 py-3 text-left text-xs font-bold text-muted-foreground uppercase tracking-wide">Merchant</th>
                  <th className="px-5 py-3 text-left text-xs font-bold text-muted-foreground uppercase tracking-wide">Category</th>
                  <th className="px-5 py-3 text-left text-xs font-bold text-muted-foreground uppercase tracking-wide">Amount</th>
                  <th className="px-5 py-3 text-left text-xs font-bold text-muted-foreground uppercase tracking-wide">Warning</th>
                  <th className="px-5 py-3 text-left text-xs font-bold text-muted-foreground uppercase tracking-wide">Status</th>
                  <th className="px-5 py-3 text-left text-xs font-bold text-muted-foreground uppercase tracking-wide"></th>
                </tr>
              </thead>
              <tbody className="divide-y divide-border">
                {txData.slice(0, 8).map((tx) => (
                  <tr key={tx.id} className="hover:bg-secondary/20 transition-colors">
                    <td className="px-5 py-3 text-sm text-muted-foreground">{tx.date}</td>
                    <td className="px-5 py-3 text-sm font-semibold text-foreground">{tx.merchant}</td>
                    <td className="px-5 py-3 text-sm text-muted-foreground">{tx.category}</td>
                    <td className="px-5 py-3 text-sm font-bold text-foreground">
                      ₹{tx.amount.toLocaleString('en-IN')}
                    </td>
                    <td className="px-5 py-3">{getWarningBadge(tx.warning)}</td>
                    <td className="px-5 py-3">
                      <Badge variant={tx.status === 'Success' ? 'success' : 'warning'}>
                        {tx.status}
                      </Badge>
                    </td>
                    <td className="px-5 py-3">
                      <Button 
                        variant="ghost" 
                        size="sm"
                        onClick={() => setSelectedTransaction(tx)}
                        className="text-primary"
                      >
                        <Eye className="h-4 w-4" />
                      </Button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>

        {/* Smart Nudges Panel */}
        <div className="card-brutal">
          <div className="px-5 py-4 border-b border-border flex items-center gap-2">
            <AlertTriangle className="h-5 w-5 text-warning" />
            <h3 className="text-base font-bold text-foreground">Smart Nudges</h3>
          </div>
          <div className="p-4 space-y-3">
            {smartNudges.map((nudge) => (
              <div 
                key={nudge.id}
                className="p-4 rounded-xl bg-secondary/50 border-2 border-border/50 hover:border-primary/30 transition-colors"
              >
                <p className="text-sm font-medium text-foreground mb-2">{nudge.message}</p>
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-2 text-xs text-muted-foreground">
                    <Clock className="h-3 w-3" />
                    {nudge.timestamp}
                  </div>
                  {getSeverityBadge(nudge.severity)}
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* Transaction Detail Modal */}
      <Modal
        isOpen={!!selectedTransaction}
        onClose={() => setSelectedTransaction(null)}
        title="Transaction Details"
        size="md"
      >
        {selectedTransaction && (
          <div className="space-y-4">
            <div className="grid grid-cols-2 gap-4">
              <div>
                <p className="text-sm text-muted-foreground">Merchant</p>
                <p className="text-lg font-bold text-foreground">{selectedTransaction.merchant}</p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Amount</p>
                <p className="text-lg font-bold text-foreground">
                  ₹{selectedTransaction.amount.toLocaleString('en-IN')}
                </p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Category</p>
                <p className="font-semibold text-foreground">{selectedTransaction.category}</p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Date</p>
                <p className="font-semibold text-foreground">{selectedTransaction.date}</p>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Status</p>
                <Badge variant={selectedTransaction.status === 'Success' ? 'success' : 'warning'}>
                  {selectedTransaction.status}
                </Badge>
              </div>
              <div>
                <p className="text-sm text-muted-foreground">Warning</p>
                {getWarningBadge(selectedTransaction.warning) || (
                  <span className="text-muted-foreground">None</span>
                )}
              </div>
            </div>
            <div className="pt-4 border-t border-border">
              <p className="text-sm text-muted-foreground mb-2">Transaction ID</p>
              <p className="text-xs font-mono bg-secondary px-3 py-2 rounded-lg">
                TXN-{selectedTransaction.id.padStart(8, '0')}-UPI-{Date.now()}
              </p>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
